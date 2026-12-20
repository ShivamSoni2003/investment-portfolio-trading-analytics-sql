
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 20: FIFO Trade Matching

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- ==========================================
-- SECTION 1: CONSTRUCT PURCHASE LOTS
-- ==========================================

DROP TABLE IF EXISTS #BuyLots;

SELECT
    trade_id AS BuyTradeID,
    portfolio_id,
    security_id,
    trade_date AS BuyDate,
    quantity AS BuyQuantity,
    execution_price AS BuyPrice,
    gross_amount AS BuyGrossAmount,
    commission AS BuyCommission,

    SUM(CAST(quantity AS BIGINT)) OVER
    (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS UNBOUNDED PRECEDING
    ) - quantity AS BuyStart,

    SUM(CAST(quantity AS BIGINT)) OVER
    (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS UNBOUNDED PRECEDING
    ) AS BuyEnd

INTO #BuyLots

FROM dbo.Trades

WHERE side = 'BUY';

-- ==========================================
-- SECTION 2: CONSTRUCT SALE LOTS
-- ==========================================

DROP TABLE IF EXISTS #SellLots;

SELECT
    trade_id AS SellTradeID,
    portfolio_id,
    security_id,
    trade_date AS SellDate,
    quantity AS SellQuantity,
    execution_price AS SellPrice,
    gross_amount AS SellGrossAmount,
    commission AS SellCommission,

    SUM(CAST(quantity AS BIGINT)) OVER
    (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS UNBOUNDED PRECEDING
    ) - quantity AS SellStart,

    SUM(CAST(quantity AS BIGINT)) OVER
    (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS UNBOUNDED PRECEDING
    ) AS SellEnd

INTO #SellLots

FROM dbo.Trades

WHERE side = 'SELL';

-- ==========================================
-- SECTION 3: FIFO INTERVAL MATCHING
-- ==========================================

DROP TABLE IF EXISTS #FIFOMatches;

SELECT
    b.portfolio_id,
    b.security_id,
    b.BuyTradeID,
    s.SellTradeID,
    b.BuyDate,
    s.SellDate,
    b.BuyQuantity,
    s.SellQuantity,
    b.BuyPrice,
    s.SellPrice,
    b.BuyGrossAmount,
    s.SellGrossAmount,
    b.BuyCommission,
    s.SellCommission,

    CASE
        WHEN b.BuyEnd < s.SellEnd
        THEN b.BuyEnd
        ELSE s.SellEnd
    END
    -
    CASE
        WHEN b.BuyStart > s.SellStart
        THEN b.BuyStart
        ELSE s.SellStart
    END AS MatchedQuantity,

    DATEDIFF(
        DAY,
        b.BuyDate,
        s.SellDate
    ) AS HoldingPeriodDays

INTO #FIFOMatches

FROM #BuyLots AS b

INNER JOIN #SellLots AS s
    ON b.portfolio_id = s.portfolio_id
    AND b.security_id = s.security_id

    AND b.BuyStart < s.SellEnd
    AND s.SellStart < b.BuyEnd

    AND
    (
        b.BuyDate < s.SellDate

        OR
        (
            b.BuyDate = s.SellDate
            AND b.BuyTradeID < s.SellTradeID
        )
    );

-- ==========================================
-- SECTION 4: FIFO MATCH PREVIEW
-- ==========================================

SELECT TOP 30
    p.portfolio_name,
    sec.ticker,
    f.BuyTradeID,
    f.SellTradeID,
    f.BuyDate,
    f.SellDate,
    f.BuyPrice,
    f.SellPrice,
    f.MatchedQuantity,
    f.HoldingPeriodDays

FROM #FIFOMatches AS f

INNER JOIN dbo.Portfolios AS p
    ON f.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS sec
    ON f.security_id = sec.security_id

ORDER BY
    f.portfolio_id,
    f.security_id,
    f.SellDate,
    f.SellTradeID,
    f.BuyDate,
    f.BuyTradeID;

-- ==========================================
-- SECTION 5: RECONCILE EVERY SALE
-- ==========================================

DROP TABLE IF EXISTS #SellReconciliation;

SELECT
    s.SellTradeID,
    s.portfolio_id,
    s.security_id,
    s.SellQuantity,

    COALESCE(
        SUM(f.MatchedQuantity), 0
    ) AS TotalMatchedQuantity,

    s.SellQuantity -
    COALESCE(
        SUM(f.MatchedQuantity), 0
    ) AS UnmatchedQuantity

INTO #SellReconciliation

FROM #SellLots AS s

LEFT JOIN #FIFOMatches AS f
    ON s.SellTradeID = f.SellTradeID

GROUP BY
    s.SellTradeID,
    s.portfolio_id,
    s.security_id,
    s.SellQuantity;

SELECT
    COUNT(*) AS TotalSellTrades,

    SUM(
        CASE WHEN UnmatchedQuantity = 0
        THEN 1 ELSE 0 END
    ) AS FullyMatchedSales,

    SUM(
        CASE WHEN UnmatchedQuantity <> 0
        THEN 1 ELSE 0 END
    ) AS FailedSaleMatches

FROM #SellReconciliation;

-- Display any unmatched sales

SELECT *
FROM #SellReconciliation
WHERE UnmatchedQuantity <> 0;

-- ==========================================
-- SECTION 6: REMAINING PURCHASE LOTS
-- ==========================================

DROP TABLE IF EXISTS #RemainingLots;

SELECT
    b.BuyTradeID,
    b.portfolio_id,
    b.security_id,
    b.BuyDate,
    b.BuyQuantity,
    b.BuyPrice,
    b.BuyGrossAmount,
    b.BuyCommission,

    COALESCE(
        SUM(f.MatchedQuantity), 0
    ) AS SoldQuantity,

    b.BuyQuantity -
    COALESCE(
        SUM(f.MatchedQuantity), 0
    ) AS RemainingQuantity

INTO #RemainingLots

FROM #BuyLots AS b

LEFT JOIN #FIFOMatches AS f
    ON b.BuyTradeID = f.BuyTradeID

GROUP BY
    b.BuyTradeID,
    b.portfolio_id,
    b.security_id,
    b.BuyDate,
    b.BuyQuantity,
    b.BuyPrice,
    b.BuyGrossAmount,
    b.BuyCommission;

SELECT TOP 30
    p.portfolio_name,
    s.ticker,
    r.BuyTradeID,
    r.BuyDate,
    r.BuyPrice,
    r.BuyQuantity,
    r.SoldQuantity,
    r.RemainingQuantity

FROM #RemainingLots AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON r.security_id = s.security_id

WHERE r.RemainingQuantity > 0

ORDER BY
    r.portfolio_id,
    r.security_id,
    r.BuyDate,
    r.BuyTradeID;

-- ==========================================
-- SECTION 7: FIFO ENDING HOLDINGS
-- ==========================================

DROP TABLE IF EXISTS #FIFOPositions;

SELECT
    portfolio_id,
    security_id,
    SUM(RemainingQuantity) AS FIFOEndingQuantity

INTO #FIFOPositions

FROM #RemainingLots

GROUP BY portfolio_id, security_id;

-- Independent transaction-based calculation

DROP TABLE IF EXISTS #NetPositions;

SELECT
    portfolio_id,
    security_id,

    SUM(
        CASE
            WHEN side = 'BUY'
            THEN CAST(quantity AS BIGINT)
            ELSE -CAST(quantity AS BIGINT)
        END
    ) AS NetQuantity

INTO #NetPositions

FROM dbo.Trades

GROUP BY portfolio_id, security_id;

-- ==========================================
-- SECTION 8: RECONCILE FIFO HOLDINGS
-- ==========================================

DROP TABLE IF EXISTS #FIFOReconciliation;

SELECT
    COALESCE(f.portfolio_id, n.portfolio_id)
        AS portfolio_id,

    COALESCE(f.security_id, n.security_id)
        AS security_id,

    f.FIFOEndingQuantity,
    n.NetQuantity,

    f.FIFOEndingQuantity - n.NetQuantity
        AS QuantityDifference,

    CASE
        WHEN f.FIFOEndingQuantity = n.NetQuantity
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ReconciliationStatus

INTO #FIFOReconciliation

FROM #FIFOPositions AS f

FULL OUTER JOIN #NetPositions AS n
    ON f.portfolio_id = n.portfolio_id
    AND f.security_id = n.security_id;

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

FROM #FIFOReconciliation;

-- ==========================================
-- SECTION 9: PORTFOLIO FIFO SUMMARY
-- ==========================================

SELECT
    p.portfolio_id,
    p.portfolio_name,

    COUNT(*) AS TotalPurchaseLots,

    SUM(
        CASE WHEN r.RemainingQuantity = 0
        THEN 1 ELSE 0 END
    ) AS FullySoldLots,

    SUM(
        CASE
            WHEN r.RemainingQuantity > 0
            AND r.SoldQuantity > 0
            THEN 1 ELSE 0
        END
    ) AS PartiallySoldLots,

    SUM(
        CASE WHEN r.SoldQuantity = 0
        THEN 1 ELSE 0 END
    ) AS UntouchedLots,

    SUM(r.BuyQuantity) AS TotalPurchasedUnits,
    SUM(r.SoldQuantity) AS TotalSoldUnits,
    SUM(r.RemainingQuantity) AS RemainingUnits

FROM #RemainingLots AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name

ORDER BY p.portfolio_id;

-- ==========================================
-- SECTION 10: HOLDING PERIOD ANALYSIS
-- ==========================================

SELECT
    p.portfolio_name,

    COUNT(*) AS FIFOMatchRecords,

    SUM(f.MatchedQuantity) AS MatchedUnits,

    MIN(f.HoldingPeriodDays)
        AS MinimumHoldingDays,

    MAX(f.HoldingPeriodDays)
        AS MaximumHoldingDays,

    CAST(
        AVG(
            CAST(f.HoldingPeriodDays AS DECIMAL(18,4))
        )
        AS DECIMAL(18,2)
    ) AS AverageLotMatchHoldingDays,

    CAST(
        SUM(
            CAST(f.MatchedQuantity AS DECIMAL(28,4))
            * f.HoldingPeriodDays
        )
        /
        NULLIF(SUM(f.MatchedQuantity), 0)
        AS DECIMAL(18,2)
    ) AS QuantityWeightedHoldingDays

FROM #FIFOMatches AS f

INNER JOIN dbo.Portfolios AS p
    ON f.portfolio_id = p.portfolio_id

GROUP BY p.portfolio_name

ORDER BY QuantityWeightedHoldingDays DESC;

-- ==========================================
-- SECTION 11: FINAL VALIDATION SUMMARY
-- ==========================================

SELECT
    (SELECT COUNT(*) FROM #BuyLots)
        AS TotalBuyTrades,

    (SELECT COUNT(*) FROM #SellLots)
        AS TotalSellTrades,

    (SELECT COUNT(*) FROM #FIFOMatches)
        AS TotalFIFOMatches,

    (SELECT SUM(MatchedQuantity) FROM #FIFOMatches)
        AS TotalMatchedUnits,

    (SELECT COUNT(*)
     FROM #SellReconciliation
     WHERE UnmatchedQuantity <> 0)
        AS UnmatchedSales,

    (SELECT COUNT(*)
     FROM #RemainingLots
     WHERE RemainingQuantity < 0)
        AS OverallocatedPurchaseLots,

    (SELECT COUNT(*)
     FROM #FIFOMatches
     WHERE MatchedQuantity <= 0
        OR HoldingPeriodDays < 0)
        AS InvalidMatches,

    (SELECT COUNT(*)
     FROM #FIFOPositions
     WHERE FIFOEndingQuantity > 0)
        AS TotalOpenPositions,

    (SELECT COUNT(*)
     FROM #FIFOReconciliation
     WHERE ReconciliationStatus = 'FAIL')
        AS FailedPositionReconciliations;

-- ==========================================
-- SECTION 12: ENFORCE VALIDATION
-- ==========================================

IF (SELECT COUNT(*) FROM #BuyLots) <> 5440
BEGIN
    THROW 50048, 'Purchase lot count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #SellLots) <> 4560
BEGIN
    THROW 50049, 'Sale lot count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #SellReconciliation
    WHERE UnmatchedQuantity <> 0
)
BEGIN
    THROW 50050, 'Unmatched sale quantities detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RemainingLots
    WHERE RemainingQuantity < 0
)
BEGIN
    THROW 50051, 'Purchase lot overallocation detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #FIFOMatches
    WHERE MatchedQuantity <= 0
        OR HoldingPeriodDays < 0
)
BEGIN
    THROW 50052, 'Invalid FIFO matches detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #FIFOReconciliation
    WHERE ReconciliationStatus = 'FAIL'
)
BEGIN
    THROW 50053, 'FIFO holdings reconciliation failed.', 1;
END;

IF
(
    SELECT COUNT(*)
    FROM #FIFOPositions
    WHERE FIFOEndingQuantity > 0
) <> 205
BEGIN
    THROW 50054, 'FIFO open position count failed.', 1;
END;

PRINT 'FIFO TRADE MATCHING COMPLETED.';
PRINT 'ALL FIFO VALIDATION CHECKS PASSED.';
GO
