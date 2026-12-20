
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 19: Portfolio Holdings Reconstruction

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- ==========================================
-- SECTION 1: RECONSTRUCT POSITION HISTORY
-- ==========================================

DROP TABLE IF EXISTS #PositionLedger;

SELECT
    t.trade_id,
    t.portfolio_id,
    p.portfolio_name,
    t.security_id,
    s.ticker,
    s.sector,
    t.trade_date,
    t.side,
    t.quantity,
    t.execution_price,

    CASE
        WHEN t.side = 'BUY'
        THEN CAST(t.quantity AS BIGINT)
        ELSE -CAST(t.quantity AS BIGINT)
    END AS SignedQuantity,

    SUM(
        CASE
            WHEN t.side = 'BUY'
            THEN CAST(t.quantity AS BIGINT)
            ELSE -CAST(t.quantity AS BIGINT)
        END
    ) OVER
    (
        PARTITION BY t.portfolio_id, t.security_id
        ORDER BY t.trade_date, t.trade_id
        ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
    ) AS RunningQuantity,

    ROW_NUMBER() OVER
    (
        PARTITION BY t.portfolio_id, t.security_id
        ORDER BY t.trade_date DESC, t.trade_id DESC
    ) AS ReversePositionSequence

INTO #PositionLedger

FROM dbo.Trades AS t

INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON t.security_id = s.security_id;

-- ==========================================
-- SECTION 2: POSITION LEDGER PREVIEW
-- ==========================================

SELECT TOP 30
    trade_id,
    portfolio_name,
    ticker,
    trade_date,
    side,
    quantity,
    SignedQuantity,
    RunningQuantity

FROM #PositionLedger

ORDER BY
    portfolio_id,
    security_id,
    trade_date,
    trade_id;

-- ==========================================
-- SECTION 3: FINAL PORTFOLIO POSITIONS
-- ==========================================

DROP TABLE IF EXISTS #EndingPositions;

SELECT
    portfolio_id,
    portfolio_name,
    security_id,
    ticker,
    sector,
    trade_date AS LastTradeDate,
    RunningQuantity AS EndingQuantity

INTO #EndingPositions

FROM #PositionLedger

WHERE ReversePositionSequence = 1;

SELECT *
FROM #EndingPositions
ORDER BY portfolio_id, ticker;

-- ==========================================
-- SECTION 4: OPEN POSITIONS
-- ==========================================

SELECT
    portfolio_id,
    portfolio_name,
    security_id,
    ticker,
    sector,
    EndingQuantity,
    LastTradeDate

FROM #EndingPositions

WHERE EndingQuantity > 0

ORDER BY portfolio_id, ticker;

-- ==========================================
-- SECTION 5: PORTFOLIO HOLDINGS SUMMARY
-- ==========================================

SELECT
    portfolio_id,
    portfolio_name,

    COUNT(*) AS SecuritiesEverTraded,

    SUM(
        CASE WHEN EndingQuantity > 0
        THEN 1 ELSE 0 END
    ) AS OpenPositions,

    SUM(
        CASE WHEN EndingQuantity = 0
        THEN 1 ELSE 0 END
    ) AS ClosedPositions,

    SUM(
        CASE WHEN EndingQuantity < 0
        THEN 1 ELSE 0 END
    ) AS ShortPositions,

    SUM(EndingQuantity) AS TotalEndingUnits

FROM #EndingPositions

GROUP BY portfolio_id, portfolio_name

ORDER BY portfolio_id;

-- ==========================================
-- SECTION 6: NEGATIVE HOLDINGS VALIDATION
-- ==========================================

SELECT
    trade_id,
    portfolio_name,
    ticker,
    trade_date,
    side,
    quantity,
    RunningQuantity

FROM #PositionLedger

WHERE RunningQuantity < 0

ORDER BY trade_date, trade_id;

-- ==========================================
-- SECTION 7: INDEPENDENT POSITION CALCULATION
-- ==========================================

DROP TABLE IF EXISTS #IndependentPositions;

SELECT
    portfolio_id,
    security_id,

    SUM(
        CASE WHEN side = 'BUY'
        THEN CAST(quantity AS BIGINT)
        ELSE 0 END
    ) AS TotalPurchasedUnits,

    SUM(
        CASE WHEN side = 'SELL'
        THEN CAST(quantity AS BIGINT)
        ELSE 0 END
    ) AS TotalSoldUnits,

    SUM(
        CASE WHEN side = 'BUY'
        THEN CAST(quantity AS BIGINT)
        ELSE -CAST(quantity AS BIGINT) END
    ) AS NetQuantity

INTO #IndependentPositions

FROM dbo.Trades

GROUP BY portfolio_id, security_id;

-- ==========================================
-- SECTION 8: QUANTITY RECONCILIATION
-- ==========================================

DROP TABLE IF EXISTS #QuantityReconciliation;

SELECT
    COALESCE(e.portfolio_id, i.portfolio_id)
        AS portfolio_id,

    COALESCE(e.security_id, i.security_id)
        AS security_id,

    e.ticker,
    i.TotalPurchasedUnits,
    i.TotalSoldUnits,
    i.NetQuantity AS ExpectedQuantity,
    e.EndingQuantity AS ActualQuantity,

    e.EndingQuantity - i.NetQuantity
        AS QuantityDifference,

    CASE
        WHEN e.EndingQuantity = i.NetQuantity
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ReconciliationStatus

INTO #QuantityReconciliation

FROM #EndingPositions AS e

FULL OUTER JOIN #IndependentPositions AS i
    ON e.portfolio_id = i.portfolio_id
    AND e.security_id = i.security_id;

SELECT
    COUNT(*) AS PositionsReconciled,

    SUM(
        CASE WHEN ReconciliationStatus = 'PASS'
        THEN 1 ELSE 0 END
    ) AS PassedReconciliations,

    SUM(
        CASE WHEN ReconciliationStatus = 'FAIL'
        THEN 1 ELSE 0 END
    ) AS FailedReconciliations

FROM #QuantityReconciliation;

-- ==========================================
-- SECTION 9: PYTHON BENCHMARK RECONCILIATION
-- ==========================================

DROP TABLE IF EXISTS #ExpectedPositions;

CREATE TABLE #ExpectedPositions
(
    portfolio_id INT PRIMARY KEY,
    ExpectedOpenPositions INT NOT NULL
);

INSERT INTO #ExpectedPositions
VALUES
    (1, 39),
    (2, 36),
    (3, 15),
    (4, 24),
    (5, 91);

DROP TABLE IF EXISTS #PositionReconciliation;

SELECT
    p.portfolio_id,
    p.portfolio_name,
    x.ExpectedOpenPositions,

    COUNT(e.security_id) AS ActualOpenPositions,

    COUNT(e.security_id) - x.ExpectedOpenPositions
        AS PositionDifference,

    CASE
        WHEN COUNT(e.security_id) =
            x.ExpectedOpenPositions
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ReconciliationStatus

INTO #PositionReconciliation

FROM #ExpectedPositions AS x

INNER JOIN dbo.Portfolios AS p
    ON x.portfolio_id = p.portfolio_id

LEFT JOIN #EndingPositions AS e
    ON p.portfolio_id = e.portfolio_id
    AND e.EndingQuantity > 0

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    x.ExpectedOpenPositions;

SELECT *
FROM #PositionReconciliation
ORDER BY portfolio_id;

-- ==========================================
-- SECTION 10: SECTOR HOLDINGS SUMMARY
-- ==========================================

SELECT
    portfolio_name,
    sector,
    COUNT(*) AS OpenPositions,
    SUM(EndingQuantity) AS TotalUnitsHeld

FROM #EndingPositions

WHERE EndingQuantity > 0

GROUP BY portfolio_name, sector

ORDER BY portfolio_name, OpenPositions DESC, sector;

-- ==========================================
-- SECTION 11: FINAL VALIDATION SUMMARY
-- ==========================================

SELECT
    COUNT(*) AS TotalPositionLedgerRecords,

    COUNT(DISTINCT portfolio_id)
        AS TotalPortfolios,

    COUNT(DISTINCT security_id)
        AS UniqueSecuritiesTraded,

    SUM(
        CASE WHEN RunningQuantity < 0
        THEN 1 ELSE 0 END
    ) AS NegativeHoldingEvents

FROM #PositionLedger;

SELECT
    COUNT(*) AS TotalPortfolioSecurityPairs,

    SUM(
        CASE WHEN EndingQuantity > 0
        THEN 1 ELSE 0 END
    ) AS TotalOpenPositions,

    SUM(
        CASE WHEN EndingQuantity = 0
        THEN 1 ELSE 0 END
    ) AS TotalClosedPositions,

    SUM(
        CASE WHEN EndingQuantity < 0
        THEN 1 ELSE 0 END
    ) AS TotalShortPositions,

    SUM(EndingQuantity) AS TotalEndingUnits

FROM #EndingPositions;

-- ==========================================
-- SECTION 12: ENFORCE VALIDATION
-- ==========================================

IF (SELECT COUNT(*) FROM #PositionLedger) <> 10000
BEGIN
    THROW 50042, 'Position ledger count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #PositionLedger
    WHERE RunningQuantity < 0
)
BEGIN
    THROW 50043, 'Negative holdings detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #QuantityReconciliation
    WHERE ReconciliationStatus = 'FAIL'
)
BEGIN
    THROW 50044, 'Quantity reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #PositionReconciliation
    WHERE ReconciliationStatus = 'FAIL'
)
BEGIN
    THROW 50045, 'Position reconciliation failed.', 1;
END;

IF (SELECT COUNT(*) FROM #PositionReconciliation) <> 5
BEGIN
    THROW 50046, 'Portfolio reconciliation count failed.', 1;
END;

IF
(
    SELECT COUNT(*)
    FROM #EndingPositions
    WHERE EndingQuantity > 0
) <> 205
BEGIN
    THROW 50047, 'Total open positions failed.', 1;
END;

PRINT 'PORTFOLIO HOLDINGS RECONSTRUCTION COMPLETED.';
PRINT 'ALL POSITION RECONCILIATION CHECKS PASSED.';
GO
