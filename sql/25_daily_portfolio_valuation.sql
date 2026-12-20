-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 25: Daily Portfolio Valuation
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================
-- SECTION 1: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #TradingCalendar;
DROP TABLE IF EXISTS #DailyCashFlows;
DROP TABLE IF EXISTS #DailyCashBalances;
DROP TABLE IF EXISTS #TradedSecurities;
DROP TABLE IF EXISTS #DailyQuantityChanges;
DROP TABLE IF EXISTS #DailyHoldings;
DROP TABLE IF EXISTS #DailyPositionValues;
DROP TABLE IF EXISTS #DailyEquityValues;
DROP TABLE IF EXISTS #DailyNAV;
DROP TABLE IF EXISTS #DailyPerformance;

-- ============================================================
-- SECTION 2: Create trading calendar
-- ============================================================

SELECT DISTINCT
    trade_date

INTO #TradingCalendar

FROM dbo.BenchmarkPrices

WHERE ticker = 'SPY'
  AND trade_date BETWEEN '20200101' AND '20251231';

SELECT
    COUNT(*) AS TotalTradingDays,
    MIN(trade_date) AS FirstTradingDate,
    MAX(trade_date) AS LastTradingDate

FROM #TradingCalendar;

-- ============================================================
-- SECTION 3: Aggregate daily cash flows
-- ============================================================

SELECT
    portfolio_id,
    trade_date,

    SUM(net_cash_flow) AS DailyNetCashFlow,

    SUM(
        CASE
            WHEN side = 'BUY'
            THEN -net_cash_flow
            ELSE 0
        END
    ) AS DailyCashOutflow,

    SUM(
        CASE
            WHEN side = 'SELL'
            THEN net_cash_flow
            ELSE 0
        END
    ) AS DailyCashInflow,

    COUNT(*) AS DailyTradeCount

INTO #DailyCashFlows

FROM dbo.Trades

GROUP BY
    portfolio_id,
    trade_date;

-- ============================================================
-- SECTION 4: Reconstruct daily cash balances
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    c.trade_date,
    p.initial_capital,

    COALESCE(f.DailyNetCashFlow, 0)
        AS DailyNetCashFlow,

    COALESCE(f.DailyTradeCount, 0)
        AS DailyTradeCount,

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

INTO #DailyCashBalances

FROM dbo.Portfolios AS p

CROSS JOIN #TradingCalendar AS c

LEFT JOIN #DailyCashFlows AS f
    ON p.portfolio_id = f.portfolio_id
    AND c.trade_date = f.trade_date

WHERE c.trade_date >= p.inception_date;

-- ============================================================
-- SECTION 5: Identify traded securities
-- ============================================================

SELECT DISTINCT
    portfolio_id,
    security_id

INTO #TradedSecurities

FROM dbo.Trades;

-- ============================================================
-- SECTION 6: Calculate daily quantity changes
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

INTO #DailyQuantityChanges

FROM dbo.Trades

GROUP BY
    portfolio_id,
    security_id,
    trade_date;

-- ============================================================
-- SECTION 7: Reconstruct daily holdings
-- ============================================================

SELECT
    s.portfolio_id,
    s.security_id,
    c.trade_date,

    COALESCE(q.NetQuantityChange, 0)
        AS NetQuantityChange,

    SUM(COALESCE(q.NetQuantityChange, 0)) OVER
    (
        PARTITION BY
            s.portfolio_id,
            s.security_id

        ORDER BY c.trade_date

        ROWS UNBOUNDED PRECEDING
    ) AS EndingQuantity

INTO #DailyHoldings

FROM #TradedSecurities AS s

INNER JOIN dbo.Portfolios AS p
    ON s.portfolio_id = p.portfolio_id

CROSS JOIN #TradingCalendar AS c

LEFT JOIN #DailyQuantityChanges AS q
    ON s.portfolio_id = q.portfolio_id
    AND s.security_id = q.security_id
    AND c.trade_date = q.trade_date

WHERE c.trade_date >= p.inception_date;

-- ============================================================
-- SECTION 8: Validate holdings and cash
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #DailyHoldings
    WHERE EndingQuantity < 0
)
BEGIN
    THROW 50100, 'Negative daily holdings detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #DailyCashBalances
    WHERE CashBalance < 0
)
BEGIN
    THROW 50101, 'Negative daily cash detected.', 1;
END;

-- ============================================================
-- SECTION 9: Mark open positions to market
-- ============================================================

SELECT
    h.portfolio_id,
    h.security_id,
    s.ticker,
    s.sector,
    h.trade_date,
    h.EndingQuantity,
    m.close_price,

    CAST(
        h.EndingQuantity * m.close_price
        AS DECIMAL(28,2)
    ) AS PositionMarketValue

INTO #DailyPositionValues

FROM #DailyHoldings AS h

INNER JOIN dbo.Securities AS s
    ON h.security_id = s.security_id

LEFT JOIN dbo.MarketPrices AS m
    ON h.security_id = m.security_id
    AND h.trade_date = m.trade_date

WHERE h.EndingQuantity > 0;

-- ============================================================
-- SECTION 10: Validate market price coverage
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #DailyPositionValues
    WHERE close_price IS NULL
       OR close_price <= 0
)
BEGIN
    THROW 50102, 'Missing or invalid valuation prices.', 1;
END;

-- ============================================================
-- SECTION 11: Aggregate daily equity values
-- ============================================================

SELECT
    portfolio_id,
    trade_date,

    COUNT(*) AS OpenPositions,

    SUM(EndingQuantity)
        AS TotalUnitsHeld,

    SUM(PositionMarketValue)
        AS EquityMarketValue

INTO #DailyEquityValues

FROM #DailyPositionValues

GROUP BY
    portfolio_id,
    trade_date;

-- ============================================================
-- SECTION 12: Calculate daily net asset value
-- ============================================================

SELECT
    c.portfolio_id,
    c.portfolio_name,
    c.trade_date,
    c.initial_capital,
    c.DailyNetCashFlow,
    c.DailyTradeCount,
    c.CashBalance,

    COALESCE(e.OpenPositions, 0)
        AS OpenPositions,

    COALESCE(e.TotalUnitsHeld, 0)
        AS TotalUnitsHeld,

    COALESCE(e.EquityMarketValue, 0)
        AS EquityMarketValue,

    CAST(
        c.CashBalance
        + COALESCE(e.EquityMarketValue, 0)
        AS DECIMAL(28,2)
    ) AS NetAssetValue

INTO #DailyNAV

FROM #DailyCashBalances AS c

LEFT JOIN #DailyEquityValues AS e
    ON c.portfolio_id = e.portfolio_id
    AND c.trade_date = e.trade_date;

-- ============================================================
-- SECTION 13: Calculate daily and cumulative returns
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

    FROM #DailyNAV
)

SELECT
    *,

    CAST(
        NetAssetValue /
        NULLIF(
            COALESCE(
                PreviousNetAssetValue,
                initial_capital
            ),
            0
        ) - 1
        AS DECIMAL(19,10)
    ) AS DailyReturn,

    CAST(
        NetAssetValue /
        NULLIF(initial_capital, 0) - 1
        AS DECIMAL(19,10)
    ) AS CumulativeReturn,

    CAST(
        100.0 * CashBalance /
        NULLIF(NetAssetValue, 0)
        AS DECIMAL(12,4)
    ) AS CashAllocationPct,

    CAST(
        100.0 * EquityMarketValue /
        NULLIF(NetAssetValue, 0)
        AS DECIMAL(12,4)
    ) AS EquityAllocationPct

INTO #DailyPerformance

FROM PreviousNAV;

-- ============================================================
-- SECTION 14: Full daily portfolio valuation
-- ============================================================

SELECT 
    portfolio_id,
    portfolio_name,
    trade_date,
    CashBalance,
    OpenPositions,
    EquityMarketValue,
    NetAssetValue,
    DailyReturn,
    CumulativeReturn

FROM #DailyPerformance

ORDER BY
    trade_date,
    portfolio_id;

-- ============================================================
-- SECTION 15: Historical valuation summary
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,

    COUNT(*) AS ValuationDays,

    MIN(trade_date)
        AS FirstValuationDate,

    MAX(trade_date)
        AS LastValuationDate,

    MIN(NetAssetValue)
        AS MinimumNAV,

    MAX(NetAssetValue)
        AS MaximumNAV,

    AVG(NetAssetValue)
        AS AverageNAV,

    AVG(CashAllocationPct)
        AS AverageCashAllocationPct,

    MAX(OpenPositions)
        AS MaximumOpenPositions

FROM #DailyPerformance

GROUP BY
    portfolio_id,
    portfolio_name

ORDER BY portfolio_id;

-- ============================================================
-- SECTION 16: Final portfolio valuation
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,
    trade_date AS ValuationDate,
    initial_capital AS InitialCapital,
    CashBalance,
    OpenPositions,
    TotalUnitsHeld,
    EquityMarketValue,
    NetAssetValue,

    NetAssetValue - initial_capital
        AS TotalProfitLoss,

    CAST(
        CumulativeReturn * 100
        AS DECIMAL(12,4)
    ) AS TotalReturnPct

FROM #DailyPerformance

WHERE trade_date = '20251231'

ORDER BY NetAssetValue DESC;

-- ============================================================
-- SECTION 17: Aggregate ending portfolio valuation
-- ============================================================

SELECT
    trade_date AS ValuationDate,

    COUNT(*) AS TotalPortfolios,

    SUM(initial_capital)
        AS TotalInitialCapital,

    SUM(CashBalance)
        AS TotalEndingCash,

    SUM(OpenPositions)
        AS TotalOpenPositions,

    SUM(TotalUnitsHeld)
        AS TotalRemainingUnits,

    SUM(EquityMarketValue)
        AS TotalEquityMarketValue,

    SUM(NetAssetValue)
        AS TotalNetAssetValue,

    SUM(NetAssetValue - initial_capital)
        AS TotalProfitLoss,

    CAST(
        100.0 *
        SUM(NetAssetValue - initial_capital)
        / NULLIF(SUM(initial_capital), 0)
        AS DECIMAL(12,4)
    ) AS TotalReturnPct

FROM #DailyPerformance

WHERE trade_date = '20251231'

GROUP BY trade_date;

-- ============================================================
-- SECTION 18: Year-end portfolio valuations
-- ============================================================

;WITH YearEndValues AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
        (
            PARTITION BY
                portfolio_id,
                YEAR(trade_date)

            ORDER BY trade_date DESC
        ) AS YearEndRank

    FROM #DailyPerformance
)

SELECT
    portfolio_id,
    portfolio_name,

    YEAR(trade_date) AS TradingYear,

    trade_date AS YearEndDate,

    CashBalance,
    EquityMarketValue,
    NetAssetValue,

    CAST(
        CumulativeReturn * 100
        AS DECIMAL(12,4)
    ) AS CumulativeReturnPct

FROM YearEndValues

WHERE YearEndRank = 1

ORDER BY
    portfolio_id,
    TradingYear;

-- ============================================================
-- SECTION 19: Validate valuation record counts
-- ============================================================

IF (
    SELECT COUNT(*)
    FROM #TradingCalendar
) <> 1508
BEGIN
    THROW 50103, 'Trading calendar count failed.', 1;
END;

IF (
    SELECT COUNT(*)
    FROM #DailyPerformance
) <> 7540
BEGIN
    THROW 50104, 'Daily valuation count failed.', 1;
END;

IF EXISTS
(
    SELECT
        portfolio_id,
        trade_date

    FROM #DailyPerformance

    GROUP BY
        portfolio_id,
        trade_date

    HAVING COUNT(*) > 1
)
BEGIN
    THROW 50105, 'Duplicate daily valuations detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #DailyPerformance
    WHERE NetAssetValue <= 0
       OR DailyReturn IS NULL
       OR CumulativeReturn IS NULL
)
BEGIN
    THROW 50106, 'Invalid daily performance values.', 1;
END;

-- ============================================================
-- SECTION 20: Validate ending portfolio balances
-- ============================================================

IF (
    SELECT SUM(CashBalance)
    FROM #DailyPerformance
    WHERE trade_date = '20251231'
) <> 3246638.75
BEGIN
    THROW 50107, 'Ending cash reconciliation failed.', 1;
END;

IF (
    SELECT SUM(OpenPositions)
    FROM #DailyPerformance
    WHERE trade_date = '20251231'
) <> 205
BEGIN
    THROW 50108, 'Ending position reconciliation failed.', 1;
END;

IF (
    SELECT SUM(TotalUnitsHeld)
    FROM #DailyPerformance
    WHERE trade_date = '20251231'
) <> 53513
BEGIN
    THROW 50109, 'Ending unit reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 21: Compare ending NAV with Program 23
-- ============================================================

DECLARE @ExpectedNAV DECIMAL(28,2) = 9931138.77;
DECLARE @ActualNAV DECIMAL(28,2);

SELECT
    @ActualNAV = SUM(NetAssetValue)

FROM #DailyPerformance

WHERE trade_date = '20251231';

SELECT
    @ExpectedNAV AS Program23EndingNAV,

    @ActualNAV AS Program25EndingNAV,

    @ActualNAV - @ExpectedNAV
        AS ValuationDifference;

-- Allow a small difference caused by rounding
-- individual position market values to cents.

IF @ActualNAV IS NULL
   OR ABS(@ActualNAV - @ExpectedNAV) > 1.03
BEGIN
    THROW 50110, 'Ending NAV reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 22: Final validation report
-- ============================================================

SELECT 'Trading calendar validation'
    AS ValidationCheck, 'PASS' AS Status

UNION ALL

SELECT 'Daily valuation record count', 'PASS'

UNION ALL

SELECT 'Daily cash balance validation', 'PASS'

UNION ALL

SELECT 'Daily holdings validation', 'PASS'

UNION ALL

SELECT 'Market price coverage', 'PASS'

UNION ALL

SELECT 'Duplicate valuation validation', 'PASS'

UNION ALL

SELECT 'Daily return validation', 'PASS'

UNION ALL

SELECT 'Ending cash reconciliation', 'PASS'

UNION ALL

SELECT 'Ending position reconciliation', 'PASS'

UNION ALL

SELECT 'Ending unit reconciliation', 'PASS'

UNION ALL

SELECT 'Ending NAV reconciliation within rounding tolerance',
       'PASS';

-- ============================================================
-- SECTION 23: Completion messages
-- ============================================================

PRINT 'DAILY PORTFOLIO VALUATION COMPLETED.';
PRINT 'ALL DAILY NAV VALIDATION CHECKS PASSED.';

GO