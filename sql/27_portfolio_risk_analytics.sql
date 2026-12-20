-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 27: Portfolio Risk Analytics
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================
-- SECTION 1: Risk model assumptions
-- ============================================================

DECLARE @TradingDays FLOAT = 252;
DECLARE @RiskFreeRate FLOAT = 0.02;
DECLARE @DailyRiskFreeRate FLOAT =
    POWER(1.0 + @RiskFreeRate, 1.0 / @TradingDays) - 1;

DECLARE @StartDate DATE = '20200102';
DECLARE @EndDate DATE = '20251231';

-- ============================================================
-- SECTION 2: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #Calendar;
DROP TABLE IF EXISTS #CashFlows;
DROP TABLE IF EXISTS #CashBalances;
DROP TABLE IF EXISTS #QuantityChanges;
DROP TABLE IF EXISTS #Holdings;
DROP TABLE IF EXISTS #EquityValues;
DROP TABLE IF EXISTS #DailyNAV;
DROP TABLE IF EXISTS #BenchmarkReturns;
DROP TABLE IF EXISTS #DailyReturns;
DROP TABLE IF EXISTS #Drawdowns;
DROP TABLE IF EXISTS #RiskStatistics;
DROP TABLE IF EXISTS #TailThresholds;
DROP TABLE IF EXISTS #TailRisk;
DROP TABLE IF EXISTS #RiskMetrics;

-- ============================================================
-- SECTION 3: Trading calendar
-- ============================================================

SELECT DISTINCT trade_date
INTO #Calendar
FROM dbo.BenchmarkPrices
WHERE ticker = 'SPY'
  AND trade_date BETWEEN @StartDate AND @EndDate;

-- ============================================================
-- SECTION 4: Daily cash flows
-- ============================================================

SELECT
    portfolio_id,
    trade_date,
    SUM(net_cash_flow) AS DailyNetCashFlow
INTO #CashFlows
FROM dbo.Trades
GROUP BY
    portfolio_id,
    trade_date;

-- ============================================================
-- SECTION 5: Daily cash balances
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital,
    c.trade_date,

    CAST(
        p.initial_capital +
        SUM(COALESCE(f.DailyNetCashFlow, 0)) OVER
        (
            PARTITION BY p.portfolio_id
            ORDER BY c.trade_date
            ROWS UNBOUNDED PRECEDING
        )
        AS DECIMAL(28,2)
    ) AS CashBalance

INTO #CashBalances

FROM dbo.Portfolios AS p
CROSS JOIN #Calendar AS c

LEFT JOIN #CashFlows AS f
    ON p.portfolio_id = f.portfolio_id
    AND c.trade_date = f.trade_date

WHERE c.trade_date >= p.inception_date;

-- ============================================================
-- SECTION 6: Daily quantity changes
-- ============================================================

SELECT
    portfolio_id,
    security_id,
    trade_date,

    SUM(
        CASE
            WHEN side = 'BUY'
            THEN CAST(quantity AS BIGINT)
            ELSE -CAST(quantity AS BIGINT)
        END
    ) AS NetQuantityChange

INTO #QuantityChanges

FROM dbo.Trades

GROUP BY
    portfolio_id,
    security_id,
    trade_date;

-- ============================================================
-- SECTION 7: Reconstruct daily holdings
-- ============================================================

;WITH TradedSecurities AS
(
    SELECT DISTINCT
        portfolio_id,
        security_id
    FROM dbo.Trades
)

SELECT
    s.portfolio_id,
    s.security_id,
    c.trade_date,

    SUM(COALESCE(q.NetQuantityChange, 0)) OVER
    (
        PARTITION BY
            s.portfolio_id,
            s.security_id

        ORDER BY c.trade_date

        ROWS UNBOUNDED PRECEDING
    ) AS EndingQuantity

INTO #Holdings

FROM TradedSecurities AS s

INNER JOIN dbo.Portfolios AS p
    ON s.portfolio_id = p.portfolio_id

CROSS JOIN #Calendar AS c

LEFT JOIN #QuantityChanges AS q
    ON s.portfolio_id = q.portfolio_id
    AND s.security_id = q.security_id
    AND c.trade_date = q.trade_date

WHERE c.trade_date >= p.inception_date;

-- ============================================================
-- SECTION 8: Holdings validation
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #Holdings
    WHERE EndingQuantity < 0
)
BEGIN
    THROW 50300, 'Negative holdings detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #Holdings AS h

    LEFT JOIN dbo.MarketPrices AS m
        ON h.security_id = m.security_id
        AND h.trade_date = m.trade_date

    WHERE h.EndingQuantity > 0
      AND (
          m.close_price IS NULL
          OR m.close_price <= 0
      )
)
BEGIN
    THROW 50301, 'Missing valuation prices.', 1;
END;

-- ============================================================
-- SECTION 9: Daily equity valuation
-- ============================================================

SELECT
    h.portfolio_id,
    h.trade_date,

    SUM(
        CAST(
            h.EndingQuantity * m.close_price
            AS DECIMAL(28,2)
        )
    ) AS EquityMarketValue

INTO #EquityValues

FROM #Holdings AS h

INNER JOIN dbo.MarketPrices AS m
    ON h.security_id = m.security_id
    AND h.trade_date = m.trade_date

WHERE h.EndingQuantity > 0

GROUP BY
    h.portfolio_id,
    h.trade_date;

-- ============================================================
-- SECTION 10: Daily net asset values
-- ============================================================

SELECT
    c.portfolio_id,
    c.portfolio_name,
    c.initial_capital,
    c.trade_date,
    c.CashBalance,

    COALESCE(e.EquityMarketValue, 0)
        AS EquityMarketValue,

    CAST(
        c.CashBalance +
        COALESCE(e.EquityMarketValue, 0)
        AS DECIMAL(28,2)
    ) AS NetAssetValue

INTO #DailyNAV

FROM #CashBalances AS c

LEFT JOIN #EquityValues AS e
    ON c.portfolio_id = e.portfolio_id
    AND c.trade_date = e.trade_date;

-- ============================================================
-- SECTION 11: Benchmark daily returns
-- ============================================================

;WITH BenchmarkHistory AS
(
    SELECT
        trade_date,
        close_price,

        LAG(close_price) OVER
        (
            ORDER BY trade_date
        ) AS PreviousClose

    FROM dbo.BenchmarkPrices

    WHERE ticker = 'SPY'
      AND trade_date BETWEEN @StartDate AND @EndDate
)

SELECT
    trade_date,

    CAST(close_price AS FLOAT)
    / NULLIF(CAST(PreviousClose AS FLOAT), 0)
    - 1.0 AS BenchmarkReturn

INTO #BenchmarkReturns

FROM BenchmarkHistory;

-- ============================================================
-- SECTION 12: Portfolio daily returns
-- ============================================================

;WITH PortfolioHistory AS
(
    SELECT
        *,

        LAG(NetAssetValue) OVER
        (
            PARTITION BY portfolio_id
            ORDER BY trade_date
        ) AS PreviousNAV

    FROM #DailyNAV
),

PortfolioReturns AS
(
    SELECT
        portfolio_id,
        portfolio_name,
        trade_date,
        NetAssetValue,

        CAST(NetAssetValue AS FLOAT)
        / NULLIF(CAST(PreviousNAV AS FLOAT), 0)
        - 1.0 AS PortfolioReturn

    FROM PortfolioHistory
)

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.trade_date,
    p.NetAssetValue,
    p.PortfolioReturn,
    b.BenchmarkReturn,

    p.PortfolioReturn - b.BenchmarkReturn
        AS ActiveReturn,

    p.PortfolioReturn - @DailyRiskFreeRate
        AS ExcessRiskFreeReturn,

    CASE
        WHEN p.PortfolioReturn < @DailyRiskFreeRate
        THEN POWER(
            p.PortfolioReturn - @DailyRiskFreeRate,
            2
        )
        ELSE 0.0
    END AS DownsideSquaredReturn

INTO #DailyReturns

FROM PortfolioReturns AS p

INNER JOIN #BenchmarkReturns AS b
    ON p.trade_date = b.trade_date

WHERE p.PortfolioReturn IS NOT NULL
  AND b.BenchmarkReturn IS NOT NULL;

-- ============================================================
-- SECTION 13: Daily return preview
-- ============================================================

SELECT * 
FROM #DailyReturns
ORDER BY trade_date, portfolio_id;

-- ============================================================
-- SECTION 14: Running portfolio peaks and drawdowns
-- ============================================================

;WITH RunningPeaks AS
(
    SELECT
        *,

        MAX(NetAssetValue) OVER
        (
            PARTITION BY portfolio_id
            ORDER BY trade_date
            ROWS UNBOUNDED PRECEDING
        ) AS ObservedPeak

    FROM #DailyNAV
),

AdjustedPeaks AS
(
    SELECT
        *,

        CASE
            WHEN ObservedPeak < initial_capital
            THEN initial_capital
            ELSE ObservedPeak
        END AS RunningPeak

    FROM RunningPeaks
)

SELECT
    portfolio_id,
    portfolio_name,
    trade_date,
    NetAssetValue,
    RunningPeak,

    CAST(NetAssetValue AS FLOAT)
    / NULLIF(CAST(RunningPeak AS FLOAT), 0)
    - 1.0 AS Drawdown

INTO #Drawdowns

FROM AdjustedPeaks;

-- ============================================================
-- SECTION 15: Maximum drawdown
-- ============================================================

;WITH RankedDrawdowns AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
        (
            PARTITION BY portfolio_id
            ORDER BY Drawdown ASC, trade_date
        ) AS DrawdownRank

    FROM #Drawdowns
)

SELECT
    portfolio_name,
    trade_date AS WorstDrawdownDate,
    RunningPeak,
    NetAssetValue AS TroughNAV,

    CAST(
        Drawdown * 100
        AS DECIMAL(12,4)
    ) AS MaximumDrawdownPct

FROM RankedDrawdowns

WHERE DrawdownRank = 1

ORDER BY MaximumDrawdownPct;

-- ============================================================
-- SECTION 16: Statistical risk calculations
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,

    COUNT(*) AS ReturnObservations,

    AVG(PortfolioReturn)
        AS MeanDailyReturn,

    AVG(BenchmarkReturn)
        AS MeanBenchmarkReturn,

    AVG(ActiveReturn)
        AS MeanActiveReturn,

    AVG(ExcessRiskFreeReturn)
        AS MeanExcessRiskFreeReturn,

    STDEV(PortfolioReturn)
        AS DailyVolatility,

    STDEV(BenchmarkReturn)
        AS BenchmarkDailyVolatility,

    STDEV(ActiveReturn)
        AS DailyTrackingError,

    SQRT(AVG(DownsideSquaredReturn))
        AS DailyDownsideDeviation,

    VAR(BenchmarkReturn)
        AS BenchmarkVariance,

    (
        SUM(PortfolioReturn * BenchmarkReturn)
        -
        SUM(PortfolioReturn) *
        SUM(BenchmarkReturn) / COUNT(*)
    ) / NULLIF(COUNT(*) - 1, 0)
        AS ReturnCovariance,

    MIN(PortfolioReturn)
        AS WorstDailyReturn,

    MAX(PortfolioReturn)
        AS BestDailyReturn,

    SUM(
        CASE
            WHEN PortfolioReturn > 0 THEN 1
            ELSE 0
        END
    ) AS PositiveReturnDays,

    SUM(
        CASE
            WHEN PortfolioReturn < 0 THEN 1
            ELSE 0
        END
    ) AS NegativeReturnDays

INTO #RiskStatistics

FROM #DailyReturns

GROUP BY
    portfolio_id,
    portfolio_name;

-- ============================================================
-- SECTION 17: Historical Value at Risk thresholds
-- ============================================================

SELECT DISTINCT
    portfolio_id,

    PERCENTILE_CONT(0.05)
        WITHIN GROUP
        (
            ORDER BY PortfolioReturn
        )
        OVER
        (
            PARTITION BY portfolio_id
        ) AS ReturnThreshold95,

    PERCENTILE_CONT(0.01)
        WITHIN GROUP
        (
            ORDER BY PortfolioReturn
        )
        OVER
        (
            PARTITION BY portfolio_id
        ) AS ReturnThreshold99

INTO #TailThresholds

FROM #DailyReturns;

-- ============================================================
-- SECTION 18: Historical expected shortfall
-- ============================================================

SELECT
    r.portfolio_id,

    -t.ReturnThreshold95 AS HistoricalVaR95,
    -t.ReturnThreshold99 AS HistoricalVaR99,

    -AVG(
        CASE
            WHEN r.PortfolioReturn <= t.ReturnThreshold95
            THEN r.PortfolioReturn
        END
    ) AS ExpectedShortfall95,

    -AVG(
        CASE
            WHEN r.PortfolioReturn <= t.ReturnThreshold99
            THEN r.PortfolioReturn
        END
    ) AS ExpectedShortfall99,

    SUM(
        CASE
            WHEN r.PortfolioReturn <= t.ReturnThreshold95
            THEN 1
            ELSE 0
        END
    ) AS TailObservations95,

    SUM(
        CASE
            WHEN r.PortfolioReturn <= t.ReturnThreshold99
            THEN 1
            ELSE 0
        END
    ) AS TailObservations99

INTO #TailRisk

FROM #DailyReturns AS r

INNER JOIN #TailThresholds AS t
    ON r.portfolio_id = t.portfolio_id

GROUP BY
    r.portfolio_id,
    t.ReturnThreshold95,
    t.ReturnThreshold99;

-- ============================================================
-- SECTION 19: Consolidated portfolio risk metrics
-- ============================================================

;WITH MaximumDrawdowns AS
(
    SELECT
        portfolio_id,
        MIN(Drawdown) AS MaximumDrawdown

    FROM #Drawdowns

    GROUP BY portfolio_id
),

MarketSensitivity AS
(
    SELECT
        *,

        ReturnCovariance
        / NULLIF(BenchmarkVariance, 0)
            AS Beta,

        ReturnCovariance
        / NULLIF(
            DailyVolatility * BenchmarkDailyVolatility,
            0
        ) AS MarketCorrelation

    FROM #RiskStatistics
)

SELECT
    s.portfolio_id,
    s.portfolio_name,
    s.ReturnObservations,

    s.MeanDailyReturn * @TradingDays
        AS AnnualizedArithmeticReturn,

    s.DailyVolatility * SQRT(@TradingDays)
        AS AnnualizedVolatility,

    s.BenchmarkDailyVolatility * SQRT(@TradingDays)
        AS BenchmarkAnnualizedVolatility,

    s.MeanExcessRiskFreeReturn
    / NULLIF(s.DailyVolatility, 0)
    * SQRT(@TradingDays)
        AS SharpeRatio,

    s.MeanExcessRiskFreeReturn
    / NULLIF(s.DailyDownsideDeviation, 0)
    * SQRT(@TradingDays)
        AS SortinoRatio,

    s.DailyDownsideDeviation * SQRT(@TradingDays)
        AS AnnualizedDownsideDeviation,

    d.MaximumDrawdown,

    s.Beta,
    s.MarketCorrelation,

    (
        s.MeanDailyReturn - @DailyRiskFreeRate
        -
        s.Beta *
        (
            s.MeanBenchmarkReturn - @DailyRiskFreeRate
        )
    ) * @TradingDays
        AS AnnualizedJensenAlpha,

    s.DailyTrackingError * SQRT(@TradingDays)
        AS AnnualizedTrackingError,

    s.MeanActiveReturn
    / NULLIF(s.DailyTrackingError, 0)
    * SQRT(@TradingDays)
        AS InformationRatio,

    t.HistoricalVaR95,
    t.HistoricalVaR99,
    t.ExpectedShortfall95,
    t.ExpectedShortfall99,
    t.TailObservations95,
    t.TailObservations99,

    s.WorstDailyReturn,
    s.BestDailyReturn,

    CAST(s.PositiveReturnDays AS FLOAT)
    / NULLIF(s.ReturnObservations, 0)
        AS PositiveDayRate

INTO #RiskMetrics

FROM MarketSensitivity AS s

INNER JOIN MaximumDrawdowns AS d
    ON s.portfolio_id = d.portfolio_id

INNER JOIN #TailRisk AS t
    ON s.portfolio_id = t.portfolio_id;

-- ============================================================
-- SECTION 20: Main portfolio risk leaderboard
-- ============================================================

SELECT
    DENSE_RANK() OVER
    (
        ORDER BY SharpeRatio DESC
    ) AS RiskAdjustedRank,

    portfolio_name,
    ReturnObservations,

    CAST(
        AnnualizedArithmeticReturn * 100
        AS DECIMAL(12,4)
    ) AS AnnualizedReturnPct,

    CAST(
        AnnualizedVolatility * 100
        AS DECIMAL(12,4)
    ) AS AnnualizedVolatilityPct,

    CAST(SharpeRatio AS DECIMAL(12,4))
        AS SharpeRatio,

    CAST(SortinoRatio AS DECIMAL(12,4))
        AS SortinoRatio,

    CAST(
        MaximumDrawdown * 100
        AS DECIMAL(12,4)
    ) AS MaximumDrawdownPct,

    CAST(Beta AS DECIMAL(12,4))
        AS Beta,

    CAST(
        AnnualizedJensenAlpha * 100
        AS DECIMAL(12,4)
    ) AS JensenAlphaPct,

    CAST(
        MarketCorrelation
        AS DECIMAL(12,4)
    ) AS MarketCorrelation,

    CAST(
        AnnualizedTrackingError * 100
        AS DECIMAL(12,4)
    ) AS TrackingErrorPct,

    CAST(
        InformationRatio
        AS DECIMAL(12,4)
    ) AS InformationRatio

FROM #RiskMetrics

ORDER BY RiskAdjustedRank;

-- ============================================================
-- SECTION 21: Historical tail risk report
-- ============================================================

SELECT
    portfolio_name,

    CAST(
        HistoricalVaR95 * 100
        AS DECIMAL(12,4)
    ) AS DailyVaR95Pct,

    CAST(
        HistoricalVaR99 * 100
        AS DECIMAL(12,4)
    ) AS DailyVaR99Pct,

    CAST(
        ExpectedShortfall95 * 100
        AS DECIMAL(12,4)
    ) AS DailyExpectedShortfall95Pct,

    CAST(
        ExpectedShortfall99 * 100
        AS DECIMAL(12,4)
    ) AS DailyExpectedShortfall99Pct,

    TailObservations95,
    TailObservations99,

    CAST(
        WorstDailyReturn * 100
        AS DECIMAL(12,4)
    ) AS WorstDailyReturnPct,

    CAST(
        BestDailyReturn * 100
        AS DECIMAL(12,4)
    ) AS BestDailyReturnPct,

    CAST(
        PositiveDayRate * 100
        AS DECIMAL(12,4)
    ) AS PositiveTradingDaysPct

FROM #RiskMetrics

ORDER BY HistoricalVaR95;

-- ============================================================
-- SECTION 22: Dollar-denominated risk estimates
-- ============================================================

SELECT
    r.portfolio_name,
    n.NetAssetValue AS EndingNAV,

    CAST(
        n.NetAssetValue * r.HistoricalVaR95
        AS DECIMAL(28,2)
    ) AS EstimatedDailyVaR95USD,

    CAST(
        n.NetAssetValue * r.HistoricalVaR99
        AS DECIMAL(28,2)
    ) AS EstimatedDailyVaR99USD,

    CAST(
        n.NetAssetValue * r.ExpectedShortfall95
        AS DECIMAL(28,2)
    ) AS EstimatedExpectedShortfall95USD,

    CAST(
        n.NetAssetValue * r.ExpectedShortfall99
        AS DECIMAL(28,2)
    ) AS EstimatedExpectedShortfall99USD

FROM #RiskMetrics AS r

INNER JOIN #DailyNAV AS n
    ON r.portfolio_id = n.portfolio_id

WHERE n.trade_date = @EndDate

ORDER BY EstimatedDailyVaR95USD DESC;

-- ============================================================
-- SECTION 23: Risk rankings
-- ============================================================

SELECT
    portfolio_name,

    DENSE_RANK() OVER
    (
        ORDER BY AnnualizedVolatility ASC
    ) AS VolatilityRank,

    DENSE_RANK() OVER
    (
        ORDER BY SharpeRatio DESC
    ) AS SharpeRank,

    DENSE_RANK() OVER
    (
        ORDER BY SortinoRatio DESC
    ) AS SortinoRank,

    DENSE_RANK() OVER
    (
        ORDER BY MaximumDrawdown DESC
    ) AS DrawdownRank,

    DENSE_RANK() OVER
    (
        ORDER BY HistoricalVaR95 ASC
    ) AS VaRRank,

    DENSE_RANK() OVER
    (
        ORDER BY InformationRatio DESC
    ) AS InformationRatioRank

FROM #RiskMetrics

ORDER BY SharpeRank;

-- ============================================================
-- SECTION 24: Annual volatility analysis
-- ============================================================

SELECT
    portfolio_name,
    YEAR(trade_date) AS TradingYear,
    COUNT(*) AS ReturnObservations,

    CAST(
        STDEV(PortfolioReturn)
        * SQRT(@TradingDays) * 100
        AS DECIMAL(12,4)
    ) AS AnnualizedVolatilityPct,

    CAST(
        STDEV(BenchmarkReturn)
        * SQRT(@TradingDays) * 100
        AS DECIMAL(12,4)
    ) AS BenchmarkVolatilityPct,

    CAST(
        AVG(ExcessRiskFreeReturn)
        / NULLIF(STDEV(PortfolioReturn), 0)
        * SQRT(@TradingDays)
        AS DECIMAL(12,4)
    ) AS AnnualSharpeRatio

FROM #DailyReturns

GROUP BY
    portfolio_name,
    YEAR(trade_date)

ORDER BY
    TradingYear,
    portfolio_name;

-- ============================================================
-- SECTION 25: Validation checks
-- ============================================================

IF (SELECT COUNT(*) FROM #Calendar) <> 1508
BEGIN
    THROW 50302, 'Trading calendar count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #DailyNAV) <> 7540
BEGIN
    THROW 50303, 'Daily NAV count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #DailyReturns) <> 7535
BEGIN
    THROW 50304, 'Daily return count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #RiskMetrics) <> 5
BEGIN
    THROW 50305, 'Portfolio risk count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RiskMetrics
    WHERE ReturnObservations <> 1507
)
BEGIN
    THROW 50306, 'Return observation count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RiskMetrics
    WHERE AnnualizedVolatility IS NULL
       OR AnnualizedVolatility <= 0
       OR SharpeRatio IS NULL
       OR SortinoRatio IS NULL
       OR Beta IS NULL
       OR InformationRatio IS NULL
       OR MarketCorrelation IS NULL
       OR ABS(MarketCorrelation) > 1.000001
)
BEGIN
    THROW 50307, 'Invalid statistical risk metrics.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RiskMetrics
    WHERE MaximumDrawdown > 0
       OR MaximumDrawdown < -1
)
BEGIN
    THROW 50308, 'Invalid maximum drawdown.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RiskMetrics
    WHERE HistoricalVaR95 IS NULL
       OR HistoricalVaR99 IS NULL
       OR ExpectedShortfall95 IS NULL
       OR ExpectedShortfall99 IS NULL
       OR HistoricalVaR99 < HistoricalVaR95
       OR ExpectedShortfall95 < HistoricalVaR95
       OR ExpectedShortfall99 < HistoricalVaR99
       OR ExpectedShortfall99 < ExpectedShortfall95
)
BEGIN
    THROW 50309, 'Tail risk consistency failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #DailyNAV
    WHERE NetAssetValue <= 0
       OR CashBalance < 0
)
BEGIN
    THROW 50310, 'Invalid portfolio NAV.', 1;
END;

-- ============================================================
-- SECTION 26: Ending NAV reconciliation
-- ============================================================

DECLARE @ActualEndingNAV DECIMAL(28,2);

SELECT
    @ActualEndingNAV = SUM(NetAssetValue)
FROM #DailyNAV
WHERE trade_date = @EndDate;

SELECT
    CAST(9931138.77 AS DECIMAL(28,2))
        AS ExpectedEndingNAV,

    @ActualEndingNAV AS ActualEndingNAV,

    @ActualEndingNAV - 9931138.77
        AS NAVDifference;

IF @ActualEndingNAV IS NULL
   OR ABS(@ActualEndingNAV - 9931138.77) > 1.03
BEGIN
    THROW 50311, 'Ending NAV reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 27: Risk model assumptions report
-- ============================================================

SELECT
    @StartDate AS AnalysisStartDate,
    @EndDate AS AnalysisEndDate,
    @TradingDays AS AnnualizationFactor,
    @RiskFreeRate * 100 AS AnnualRiskFreeRatePct,
    @DailyRiskFreeRate AS DailyRiskFreeRate,
    'SPY' AS Benchmark,
    'Historical simulation' AS VaRMethod,
    'Price-only returns' AS ReturnMethod;

-- ============================================================
-- SECTION 28: Validation report
-- ============================================================

SELECT 'Trading calendar count' AS ValidationCheck,
       'PASS' AS Status

UNION ALL
SELECT 'Daily NAV count', 'PASS'

UNION ALL
SELECT 'Daily return count', 'PASS'

UNION ALL
SELECT 'Portfolio risk count', 'PASS'

UNION ALL
SELECT 'Return observation count', 'PASS'

UNION ALL
SELECT 'Statistical risk integrity', 'PASS'

UNION ALL
SELECT 'Maximum drawdown integrity', 'PASS'

UNION ALL
SELECT 'Tail risk consistency', 'PASS'

UNION ALL
SELECT 'Portfolio NAV integrity', 'PASS'

UNION ALL
SELECT 'Ending NAV reconciliation', 'PASS';

-- ============================================================
-- SECTION 29: Completion messages
-- ============================================================

PRINT 'PORTFOLIO RISK ANALYTICS COMPLETED.';
PRINT 'ALL PORTFOLIO RISK VALIDATION CHECKS PASSED.';

GO