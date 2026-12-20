-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 26: Portfolio and Benchmark Performance
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================
-- SECTION 1: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #Calendar;
DROP TABLE IF EXISTS #CashFlows;
DROP TABLE IF EXISTS #CashBalances;
DROP TABLE IF EXISTS #QuantityChanges;
DROP TABLE IF EXISTS #Holdings;
DROP TABLE IF EXISTS #EquityValues;
DROP TABLE IF EXISTS #PortfolioNAV;
DROP TABLE IF EXISTS #BenchmarkPerformance;
DROP TABLE IF EXISTS #Performance;
DROP TABLE IF EXISTS #AnnualPerformance;
DROP TABLE IF EXISTS #FinalPerformance;

-- ============================================================
-- SECTION 2: Trading calendar
-- ============================================================

SELECT DISTINCT trade_date
INTO #Calendar
FROM dbo.BenchmarkPrices
WHERE ticker = 'SPY'
  AND trade_date BETWEEN '20200101' AND '20251231';

-- ============================================================
-- SECTION 3: Daily cash flows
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
-- SECTION 4: Daily cash balances
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital,
    c.trade_date,

    CAST(
        p.initial_capital
        +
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
-- SECTION 5: Daily quantity changes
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
-- SECTION 6: Daily portfolio holdings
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
-- SECTION 7: Validate holdings and market prices
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #Holdings
    WHERE EndingQuantity < 0
)
BEGIN
    THROW 50200, 'Negative holdings detected.', 1;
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
    THROW 50201, 'Missing valuation prices.', 1;
END;

-- ============================================================
-- SECTION 8: Daily equity market values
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
-- SECTION 9: Daily portfolio NAV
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
        c.CashBalance
        + COALESCE(e.EquityMarketValue, 0)
        AS DECIMAL(28,2)
    ) AS NetAssetValue

INTO #PortfolioNAV

FROM #CashBalances AS c

LEFT JOIN #EquityValues AS e
    ON c.portfolio_id = e.portfolio_id
    AND c.trade_date = e.trade_date;

-- ============================================================
-- SECTION 10: Benchmark performance
-- ============================================================

;WITH BenchmarkHistory AS
(
    SELECT
        trade_date,
        close_price,

        LAG(close_price) OVER
        (
            ORDER BY trade_date
        ) AS PreviousClose,

        FIRST_VALUE(close_price) OVER
        (
            ORDER BY trade_date
            ROWS UNBOUNDED PRECEDING
        ) AS InitialClose

    FROM dbo.BenchmarkPrices

    WHERE ticker = 'SPY'
      AND trade_date BETWEEN '20200101' AND '20251231'
)

SELECT
    trade_date,
    close_price,

    CAST(
        CAST(close_price AS FLOAT)
        / NULLIF(CAST(PreviousClose AS FLOAT), 0)
        - 1
        AS DECIMAL(19,10)
    ) AS BenchmarkDailyReturn,

    CAST(
        CAST(close_price AS FLOAT)
        / NULLIF(CAST(InitialClose AS FLOAT), 0)
        - 1
        AS DECIMAL(19,10)
    ) AS BenchmarkCumulativeReturn,

    CAST(
        1000000.0 * CAST(close_price AS FLOAT)
        / NULLIF(CAST(InitialClose AS FLOAT), 0)
        AS DECIMAL(28,2)
    ) AS BenchmarkInvestmentValue

INTO #BenchmarkPerformance

FROM BenchmarkHistory;

-- ============================================================
-- SECTION 11: Portfolio daily and cumulative returns
-- ============================================================

;WITH PreviousNAV AS
(
    SELECT
        *,

        LAG(NetAssetValue) OVER
        (
            PARTITION BY portfolio_id
            ORDER BY trade_date
        ) AS PreviousNetAssetValue

    FROM #PortfolioNAV
)

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.trade_date,
    p.initial_capital,
    p.NetAssetValue,

    CAST(
        CAST(p.NetAssetValue AS FLOAT)
        /
        NULLIF(
            CAST(
                p.PreviousNetAssetValue AS FLOAT
            ), 0
        ) - 1
        AS DECIMAL(19,10)
    ) AS PortfolioDailyReturn,

    CAST(
        CAST(p.NetAssetValue AS FLOAT)
        / NULLIF(CAST(p.initial_capital AS FLOAT), 0)
        - 1
        AS DECIMAL(19,10)
    ) AS PortfolioCumulativeReturn,

    b.BenchmarkDailyReturn,
    b.BenchmarkCumulativeReturn,
    b.BenchmarkInvestmentValue

INTO #Performance

FROM PreviousNAV AS p

INNER JOIN #BenchmarkPerformance AS b
    ON p.trade_date = b.trade_date;

-- ============================================================
-- SECTION 12: Preview daily performance
-- ============================================================

SELECT
    portfolio_name,
    trade_date,
    NetAssetValue,
    PortfolioDailyReturn,
    PortfolioCumulativeReturn,
    BenchmarkDailyReturn,
    BenchmarkCumulativeReturn,
    BenchmarkInvestmentValue

FROM #Performance

ORDER BY
    trade_date,
    portfolio_id;

-- ============================================================
-- SECTION 13: Identify year-end portfolio values
-- ============================================================

;WITH YearEndRank AS
(
    SELECT
        *,

        YEAR(trade_date) AS TradingYear,

        ROW_NUMBER() OVER
        (
            PARTITION BY
                portfolio_id,
                YEAR(trade_date)

            ORDER BY trade_date DESC

        ) AS YearEndRank

    FROM #Performance
),

YearEndValues AS
(
    SELECT
        portfolio_id,
        portfolio_name,
        TradingYear,
        trade_date,
        initial_capital,
        NetAssetValue,
        BenchmarkInvestmentValue

    FROM YearEndRank

    WHERE YearEndRank = 1
),

PreviousYearValues AS
(
    SELECT
        *,

        LAG(NetAssetValue) OVER
        (
            PARTITION BY portfolio_id
            ORDER BY TradingYear
        ) AS PreviousYearNAV,

        LAG(BenchmarkInvestmentValue) OVER
        (
            PARTITION BY portfolio_id
            ORDER BY TradingYear
        ) AS PreviousYearBenchmarkValue

    FROM YearEndValues
)

SELECT
    portfolio_id,
    portfolio_name,
    TradingYear,
    trade_date AS YearEndDate,
    NetAssetValue AS YearEndNAV,

    CAST(
        CAST(NetAssetValue AS FLOAT)
        /
        NULLIF(
            CAST(
                COALESCE(
                    PreviousYearNAV,
                    initial_capital
                ) AS FLOAT
            ), 0
        ) - 1
        AS DECIMAL(19,10)
    ) AS AnnualPortfolioReturn,

    CAST(
        CAST(BenchmarkInvestmentValue AS FLOAT)
        /
        NULLIF(
            CAST(
                COALESCE(
                    PreviousYearBenchmarkValue,
                    1000000
                ) AS FLOAT
            ), 0
        ) - 1
        AS DECIMAL(19,10)
    ) AS AnnualBenchmarkReturn

INTO #AnnualPerformance

FROM PreviousYearValues;

-- ============================================================
-- SECTION 14: Annual portfolio versus benchmark returns
-- ============================================================

SELECT
    portfolio_name,
    TradingYear,
    YearEndNAV,

    CAST(
        AnnualPortfolioReturn * 100
        AS DECIMAL(12,4)
    ) AS PortfolioReturnPct,

    CAST(
        AnnualBenchmarkReturn * 100
        AS DECIMAL(12,4)
    ) AS BenchmarkReturnPct,

    CAST(
        (
            AnnualPortfolioReturn
            - AnnualBenchmarkReturn
        ) * 100
        AS DECIMAL(12,4)
    ) AS ExcessReturnPercentagePoints,

    CASE
        WHEN AnnualPortfolioReturn
             > AnnualBenchmarkReturn
        THEN 'Outperformed'

        WHEN AnnualPortfolioReturn
             < AnnualBenchmarkReturn
        THEN 'Underperformed'

        ELSE 'Matched'
    END AS BenchmarkComparison

FROM #AnnualPerformance

ORDER BY
    TradingYear,
    portfolio_id;

-- ============================================================
-- SECTION 15: Annual performance rankings
-- ============================================================

SELECT
    TradingYear,
    portfolio_name,

    CAST(
        AnnualPortfolioReturn * 100
        AS DECIMAL(12,4)
    ) AS AnnualReturnPct,

    DENSE_RANK() OVER
    (
        PARTITION BY TradingYear
        ORDER BY AnnualPortfolioReturn DESC
    ) AS AnnualPerformanceRank

FROM #AnnualPerformance

ORDER BY
    TradingYear,
    AnnualPerformanceRank;

-- ============================================================
-- SECTION 16: Calculate investment duration
-- ============================================================

DECLARE @StartDate DATE = '20200102';
DECLARE @EndDate DATE = '20251231';

DECLARE @InvestmentYears FLOAT =
    DATEDIFF(DAY, @StartDate, @EndDate) / 365.25;

-- ============================================================
-- SECTION 17: Final cumulative performance and CAGR
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,
    initial_capital,
    NetAssetValue AS EndingNAV,

    NetAssetValue - initial_capital
        AS TotalProfitLoss,

    PortfolioCumulativeReturn,
    BenchmarkCumulativeReturn,

    PortfolioCumulativeReturn
        - BenchmarkCumulativeReturn
        AS ExcessCumulativeReturn,

    CAST(
        POWER(
            CAST(NetAssetValue AS FLOAT)
            / NULLIF(CAST(initial_capital AS FLOAT), 0),

            1.0 / @InvestmentYears
        ) - 1
        AS DECIMAL(19,10)
    ) AS PortfolioCAGR,

    CAST(
        POWER(
            1.0 + CAST(
                BenchmarkCumulativeReturn AS FLOAT
            ),

            1.0 / @InvestmentYears
        ) - 1
        AS DECIMAL(19,10)
    ) AS BenchmarkCAGR,

    BenchmarkInvestmentValue

INTO #FinalPerformance

FROM #Performance

WHERE trade_date = @EndDate;

-- ============================================================
-- SECTION 18: Final portfolio performance leaderboard
-- ============================================================

SELECT
    DENSE_RANK() OVER
    (
        ORDER BY PortfolioCumulativeReturn DESC
    ) AS PerformanceRank,

    portfolio_name,
    initial_capital,
    EndingNAV,
    TotalProfitLoss,

    CAST(
        PortfolioCumulativeReturn * 100
        AS DECIMAL(12,4)
    ) AS TotalReturnPct,

    CAST(
        BenchmarkCumulativeReturn * 100
        AS DECIMAL(12,4)
    ) AS BenchmarkReturnPct,

    CAST(
        ExcessCumulativeReturn * 100
        AS DECIMAL(12,4)
    ) AS ExcessReturnPercentagePoints,

    CAST(
        PortfolioCAGR * 100
        AS DECIMAL(12,4)
    ) AS PortfolioCAGRPct,

    CAST(
        BenchmarkCAGR * 100
        AS DECIMAL(12,4)
    ) AS BenchmarkCAGRPct,

    BenchmarkInvestmentValue,

    EndingNAV - BenchmarkInvestmentValue
        AS BenchmarkWealthDifference

FROM #FinalPerformance

ORDER BY PerformanceRank;

-- ============================================================
-- SECTION 19: Benchmark outperformance consistency
-- ============================================================

SELECT
    portfolio_name,

    COUNT(*) AS YearsEvaluated,

    SUM(
        CASE
            WHEN AnnualPortfolioReturn
                 > AnnualBenchmarkReturn
            THEN 1
            ELSE 0
        END
    ) AS YearsOutperformed,

    SUM(
        CASE
            WHEN AnnualPortfolioReturn
                 < AnnualBenchmarkReturn
            THEN 1
            ELSE 0
        END
    ) AS YearsUnderperformed,

    CAST(
        100.0 *
        SUM(
            CASE
                WHEN AnnualPortfolioReturn
                     > AnnualBenchmarkReturn
                THEN 1
                ELSE 0
            END
        ) / NULLIF(COUNT(*), 0)
        AS DECIMAL(12,2)
    ) AS AnnualOutperformanceRatePct

FROM #AnnualPerformance

GROUP BY portfolio_name

ORDER BY AnnualOutperformanceRatePct DESC;

-- ============================================================
-- SECTION 20: Aggregate portfolio performance
-- ============================================================

SELECT
    COUNT(*) AS TotalPortfolios,

    SUM(initial_capital)
        AS TotalInitialCapital,

    SUM(EndingNAV)
        AS TotalEndingNAV,

    SUM(TotalProfitLoss)
        AS TotalProfitLoss,

    CAST(
        100.0 *
        SUM(TotalProfitLoss)
        / NULLIF(SUM(initial_capital), 0)
        AS DECIMAL(12,4)
    ) AS AggregateReturnPct,

    SUM(BenchmarkInvestmentValue)
        AS AggregateBenchmarkValue,

    SUM(EndingNAV)
        - SUM(BenchmarkInvestmentValue)
        AS AggregateBenchmarkDifference,

    CAST(
        (
            POWER(
                CAST(SUM(EndingNAV) AS FLOAT)
                /
                NULLIF(
                    CAST(SUM(initial_capital) AS FLOAT),
                    0
                ),
                1.0 / @InvestmentYears
            ) - 1
        ) * 100
        AS DECIMAL(12,4)
    ) AS AggregateCAGRPct

FROM #FinalPerformance;

-- ============================================================
-- SECTION 21: Validation checks
-- ============================================================

IF (SELECT COUNT(*) FROM #Calendar) <> 1508
BEGIN
    THROW 50202, 'Trading calendar validation failed.', 1;
END;

IF (SELECT COUNT(*) FROM #Performance) <> 7540
BEGIN
    THROW 50203, 'Daily performance count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #AnnualPerformance) <> 30
BEGIN
    THROW 50204, 'Annual performance count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #FinalPerformance) <> 5
BEGIN
    THROW 50205, 'Final portfolio count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #PortfolioNAV
    WHERE NetAssetValue <= 0
       OR CashBalance < 0
)
BEGIN
    THROW 50206, 'Invalid portfolio valuation.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #Performance
    WHERE trade_date > @StartDate
      AND (
          PortfolioDailyReturn IS NULL
          OR BenchmarkDailyReturn IS NULL
      )
)
BEGIN
    THROW 50207, 'Missing daily returns detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #AnnualPerformance
    WHERE AnnualPortfolioReturn IS NULL
       OR AnnualBenchmarkReturn IS NULL
)
BEGIN
    THROW 50208, 'Missing annual returns detected.', 1;
END;

-- ============================================================
-- SECTION 22: Ending NAV reconciliation
-- ============================================================

DECLARE @ActualNAV DECIMAL(28,2);

SELECT @ActualNAV = SUM(EndingNAV)
FROM #FinalPerformance;

SELECT
    CAST(9931138.77 AS DECIMAL(28,2))
        AS ExpectedEndingNAV,

    @ActualNAV AS ActualEndingNAV,

    @ActualNAV - 9931138.77
        AS NAVDifference;

IF @ActualNAV IS NULL
   OR ABS(@ActualNAV - 9931138.77) > 1.03
BEGIN
    THROW 50209, 'Ending NAV reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 23: Validation report
-- ============================================================

SELECT 'Trading calendar' AS ValidationCheck,
       'PASS' AS Status

UNION ALL
SELECT 'Daily performance count', 'PASS'

UNION ALL
SELECT 'Annual performance count', 'PASS'

UNION ALL
SELECT 'Final portfolio count', 'PASS'

UNION ALL
SELECT 'Portfolio valuation integrity', 'PASS'

UNION ALL
SELECT 'Daily return completeness', 'PASS'

UNION ALL
SELECT 'Annual return completeness', 'PASS'

UNION ALL
SELECT 'Ending NAV reconciliation', 'PASS';

-- ============================================================
-- SECTION 24: Completion messages
-- ============================================================

PRINT 'PORTFOLIO BENCHMARK ANALYSIS COMPLETED.';
PRINT 'ALL PERFORMANCE VALIDATION CHECKS PASSED.';

GO