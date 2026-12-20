-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 24: FIFO Cost Basis and P&L Reconciliation
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ValuationDate DATE = '2025-12-31';

-- ============================================================
-- SECTION 1: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #BuyLots;
DROP TABLE IF EXISTS #SellLots;
DROP TABLE IF EXISTS #FIFOMatches;
DROP TABLE IF EXISTS #MatchCosts;
DROP TABLE IF EXISTS #LotReconciliation;
DROP TABLE IF EXISTS #PortfolioReconciliation;

-- ============================================================
-- SECTION 2: Construct FIFO purchase intervals
-- ============================================================

;WITH Purchases AS
(
    SELECT
        trade_id AS BuyTradeID,
        portfolio_id,
        security_id,
        trade_date AS BuyDate,
        quantity AS BuyQuantity,
        gross_amount AS PurchaseAmount,
        commission AS BuyCommission,

        SUM(CAST(quantity AS BIGINT)) OVER
        (
            PARTITION BY portfolio_id, security_id
            ORDER BY trade_date, trade_id
            ROWS UNBOUNDED PRECEDING
        ) AS BuyEnd

    FROM dbo.Trades

    WHERE side = 'BUY'
      AND trade_date <= @ValuationDate
)

SELECT
    *,
    BuyEnd - BuyQuantity AS BuyStart

INTO #BuyLots

FROM Purchases;

-- ============================================================
-- SECTION 3: Construct FIFO sale intervals
-- ============================================================

;WITH Sales AS
(
    SELECT
        trade_id AS SellTradeID,
        portfolio_id,
        security_id,
        trade_date AS SellDate,
        quantity AS SellQuantity,
        gross_amount AS SaleAmount,
        commission AS SellCommission,

        SUM(CAST(quantity AS BIGINT)) OVER
        (
            PARTITION BY portfolio_id, security_id
            ORDER BY trade_date, trade_id
            ROWS UNBOUNDED PRECEDING
        ) AS SellEnd

    FROM dbo.Trades

    WHERE side = 'SELL'
      AND trade_date <= @ValuationDate
)

SELECT
    *,
    SellEnd - SellQuantity AS SellStart

INTO #SellLots

FROM Sales;

-- ============================================================
-- SECTION 4: Match purchase and sale intervals
-- ============================================================

;WITH MatchIntervals AS
(
    SELECT
        b.BuyTradeID,
        s.SellTradeID,
        b.portfolio_id,
        b.security_id,
        b.BuyDate,
        s.SellDate,
        b.BuyQuantity,
        s.SellQuantity,
        b.PurchaseAmount,
        b.BuyCommission,
        s.SaleAmount,
        s.SellCommission,
        b.BuyStart,
        s.SellStart,

        CASE
            WHEN b.BuyStart > s.SellStart
            THEN b.BuyStart
            ELSE s.SellStart
        END AS MatchStart,

        CASE
            WHEN b.BuyEnd < s.SellEnd
            THEN b.BuyEnd
            ELSE s.SellEnd
        END AS MatchEnd

    FROM #BuyLots AS b

    INNER JOIN #SellLots AS s
        ON b.portfolio_id = s.portfolio_id
        AND b.security_id = s.security_id

        AND b.BuyStart < s.SellEnd
        AND s.SellStart < b.BuyEnd
)

SELECT
    *,
    MatchEnd - MatchStart AS MatchedQuantity

INTO #FIFOMatches

FROM MatchIntervals

WHERE MatchEnd > MatchStart;

-- ============================================================
-- SECTION 5: Validate FIFO chronology
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #FIFOMatches

    WHERE BuyDate > SellDate

       OR (
           BuyDate = SellDate
           AND BuyTradeID > SellTradeID
       )
)
BEGIN
    THROW 50080, 'FIFO chronology validation failed.', 1;
END;

-- ============================================================
-- SECTION 6: Validate sale quantity reconciliation
-- ============================================================

IF EXISTS
(
    SELECT
        s.SellTradeID

    FROM #SellLots AS s

    LEFT JOIN #FIFOMatches AS f
        ON s.SellTradeID = f.SellTradeID

    GROUP BY
        s.SellTradeID,
        s.SellQuantity

    HAVING SUM(COALESCE(f.MatchedQuantity, 0))
           <> s.SellQuantity
)
BEGIN
    THROW 50081, 'Unmatched sale quantities detected.', 1;
END;

-- ============================================================
-- SECTION 7: Compare cost allocation methods
-- ============================================================

SELECT
    *,

    -- Method A: Round each FIFO match independently

    CAST(
        ROUND(
            PurchaseAmount *
            CAST(MatchedQuantity AS DECIMAL(19,8))
            / BuyQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS MatchRoundedPurchaseCost,

    CAST(
        ROUND(
            BuyCommission *
            CAST(MatchedQuantity AS DECIMAL(19,8))
            / BuyQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS MatchRoundedBuyCommission,

    -- Method B: Allocate cost using differences
    -- between cumulative rounded remaining balances

    CAST(
        ROUND(
            PurchaseAmount *
            CAST(
                BuyQuantity - (MatchStart - BuyStart)
                AS DECIMAL(19,8)
            ) / BuyQuantity,
            2
        )
        -
        ROUND(
            PurchaseAmount *
            CAST(
                BuyQuantity - (MatchEnd - BuyStart)
                AS DECIMAL(19,8)
            ) / BuyQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS ReconciledPurchaseCost,

    CAST(
        ROUND(
            BuyCommission *
            CAST(
                BuyQuantity - (MatchStart - BuyStart)
                AS DECIMAL(19,8)
            ) / BuyQuantity,
            2
        )
        -
        ROUND(
            BuyCommission *
            CAST(
                BuyQuantity - (MatchEnd - BuyStart)
                AS DECIMAL(19,8)
            ) / BuyQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS ReconciledBuyCommission,

    -- Allocate sale proceeds cumulatively

    CAST(
        ROUND(
            SaleAmount *
            CAST(MatchEnd - SellStart AS DECIMAL(19,8))
            / SellQuantity,
            2
        )
        -
        ROUND(
            SaleAmount *
            CAST(MatchStart - SellStart AS DECIMAL(19,8))
            / SellQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS ReconciledSaleProceeds,

    CAST(
        ROUND(
            SellCommission *
            CAST(MatchEnd - SellStart AS DECIMAL(19,8))
            / SellQuantity,
            2
        )
        -
        ROUND(
            SellCommission *
            CAST(MatchStart - SellStart AS DECIMAL(19,8))
            / SellQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS ReconciledSellCommission

INTO #MatchCosts

FROM #FIFOMatches;

-- ============================================================
-- SECTION 8: Compare rounding methods
-- ============================================================

SELECT
    COUNT(*) AS TotalFIFOMatches,

    COUNT(DISTINCT SellTradeID)
        AS TotalMatchedSales,

    SUM(MatchedQuantity)
        AS TotalMatchedUnits,

    SUM(MatchRoundedPurchaseCost)
        AS MatchRoundedPurchaseCost,

    SUM(ReconciledPurchaseCost)
        AS ReconciledPurchaseCost,

    SUM(MatchRoundedBuyCommission)
        AS MatchRoundedBuyCommission,

    SUM(ReconciledBuyCommission)
        AS ReconciledBuyCommission,

    SUM(
        MatchRoundedPurchaseCost
        + MatchRoundedBuyCommission
        - ReconciledPurchaseCost
        - ReconciledBuyCommission
    ) AS TotalCostAllocationDifference

FROM #MatchCosts;

-- ============================================================
-- SECTION 9: Identify affected purchase lots
-- ============================================================

SELECT TOP 30
    p.portfolio_name,
    s.ticker,
    m.BuyTradeID,
    m.SellTradeID,
    m.MatchedQuantity,

    m.MatchRoundedPurchaseCost,
    m.ReconciledPurchaseCost,

    m.MatchRoundedBuyCommission,
    m.ReconciledBuyCommission,

    m.MatchRoundedPurchaseCost
        + m.MatchRoundedBuyCommission
        - m.ReconciledPurchaseCost
        - m.ReconciledBuyCommission
        AS CostDifference

FROM #MatchCosts AS m

INNER JOIN dbo.Portfolios AS p
    ON m.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON m.security_id = s.security_id

WHERE m.MatchRoundedPurchaseCost
      <> m.ReconciledPurchaseCost

   OR m.MatchRoundedBuyCommission
      <> m.ReconciledBuyCommission

ORDER BY
    ABS(
        m.MatchRoundedPurchaseCost
        + m.MatchRoundedBuyCommission
        - m.ReconciledPurchaseCost
        - m.ReconciledBuyCommission
    ) DESC,
    m.BuyTradeID,
    m.SellTradeID;

-- ============================================================
-- SECTION 10: Reconcile each purchase lot
-- ============================================================

;WITH AllocatedCosts AS
(
    SELECT
        BuyTradeID,

        SUM(MatchedQuantity)
            AS SoldQuantity,

        SUM(ReconciledPurchaseCost)
            AS AllocatedPurchaseCost,

        SUM(ReconciledBuyCommission)
            AS AllocatedBuyCommission

    FROM #MatchCosts

    GROUP BY BuyTradeID
)

SELECT
    b.BuyTradeID,
    b.portfolio_id,
    b.security_id,
    b.BuyQuantity,
    b.PurchaseAmount,
    b.BuyCommission,

    COALESCE(a.SoldQuantity, 0)
        AS SoldQuantity,

    b.BuyQuantity
        - COALESCE(a.SoldQuantity, 0)
        AS RemainingQuantity,

    COALESCE(a.AllocatedPurchaseCost, 0)
        AS AllocatedPurchaseCost,

    COALESCE(a.AllocatedBuyCommission, 0)
        AS AllocatedBuyCommission,

    CAST(
        ROUND(
            b.PurchaseAmount *
            CAST(
                b.BuyQuantity
                - COALESCE(a.SoldQuantity, 0)
                AS DECIMAL(19,8)
            ) / b.BuyQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS RemainingPurchaseCost,

    CAST(
        ROUND(
            b.BuyCommission *
            CAST(
                b.BuyQuantity
                - COALESCE(a.SoldQuantity, 0)
                AS DECIMAL(19,8)
            ) / b.BuyQuantity,
            2
        )
        AS DECIMAL(28,2)
    ) AS RemainingBuyCommission

INTO #LotReconciliation

FROM #BuyLots AS b

LEFT JOIN AllocatedCosts AS a
    ON b.BuyTradeID = a.BuyTradeID;

-- ============================================================
-- SECTION 11: Validate purchase lot accounting
-- ============================================================

IF EXISTS
(
    SELECT 1

    FROM #LotReconciliation

    WHERE RemainingQuantity < 0

       OR AllocatedPurchaseCost
          + RemainingPurchaseCost
          <> PurchaseAmount

       OR AllocatedBuyCommission
          + RemainingBuyCommission
          <> BuyCommission
)
BEGIN
    THROW 50082, 'Purchase lot reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 12: Validate sale proceeds and commissions
-- ============================================================

IF EXISTS
(
    SELECT
        s.SellTradeID

    FROM #SellLots AS s

    LEFT JOIN #MatchCosts AS m
        ON s.SellTradeID = m.SellTradeID

    GROUP BY
        s.SellTradeID,
        s.SaleAmount,
        s.SellCommission

    HAVING SUM(COALESCE(m.ReconciledSaleProceeds, 0))
           <> s.SaleAmount

        OR SUM(COALESCE(m.ReconciledSellCommission, 0))
           <> s.SellCommission
)
BEGIN
    THROW 50083, 'Sale proceeds reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 13: Aggregate purchase cost reconciliation
-- ============================================================

SELECT
    SUM(BuyQuantity) AS TotalPurchasedUnits,

    SUM(SoldQuantity) AS TotalSoldUnits,

    SUM(RemainingQuantity) AS TotalRemainingUnits,

    SUM(PurchaseAmount) AS TotalPurchaseAmount,

    SUM(AllocatedPurchaseCost)
        AS RealizedPurchaseCost,

    SUM(RemainingPurchaseCost)
        AS RemainingPurchaseCost,

    SUM(BuyCommission)
        AS TotalBuyCommissions,

    SUM(AllocatedBuyCommission)
        AS RealizedBuyCommissions,

    SUM(RemainingBuyCommission)
        AS RemainingBuyCommissions,

    SUM(
        PurchaseAmount
        - AllocatedPurchaseCost
        - RemainingPurchaseCost
    ) AS PurchaseCostDifference,

    SUM(
        BuyCommission
        - AllocatedBuyCommission
        - RemainingBuyCommission
    ) AS BuyCommissionDifference

FROM #LotReconciliation;

-- ============================================================
-- SECTION 14: Calculate reconciled realized P&L
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,

    SUM(m.ReconciledSaleProceeds)
        AS GrossSaleProceeds,

    SUM(m.ReconciledSellCommission)
        AS SellCommissions,

    SUM(m.ReconciledPurchaseCost)
        AS RealizedPurchaseCost,

    SUM(m.ReconciledBuyCommission)
        AS RealizedBuyCommissions,

    SUM(
        m.ReconciledSaleProceeds
        - m.ReconciledSellCommission
        - m.ReconciledPurchaseCost
        - m.ReconciledBuyCommission
    ) AS ReconciledRealizedPnL

INTO #PortfolioReconciliation

FROM #MatchCosts AS m

INNER JOIN dbo.Portfolios AS p
    ON m.portfolio_id = p.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name;

SELECT *
FROM #PortfolioReconciliation
ORDER BY ReconciledRealizedPnL DESC;

-- ============================================================
-- SECTION 15: Compare previous program results
-- ============================================================

DECLARE @Program21PnL DECIMAL(28,2) = 4174389.30;
DECLARE @Program23PnL DECIMAL(28,2) = 4174389.50;

DECLARE @ReconciledPnL DECIMAL(28,2);

SELECT
    @ReconciledPnL = SUM(ReconciledRealizedPnL)

FROM #PortfolioReconciliation;

SELECT
    @Program21PnL AS Program21RealizedPnL,

    @Program23PnL AS Program23RealizedPnL,

    @ReconciledPnL AS ReconciledRealizedPnL,

    @ReconciledPnL - @Program21PnL
        AS DifferenceFromProgram21,

    @ReconciledPnL - @Program23PnL
        AS DifferenceFromProgram23,

    CASE
        WHEN @ReconciledPnL = @Program23PnL
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ReconciliationStatus;

-- ============================================================
-- SECTION 16: Validate remaining quantities
-- ============================================================

DECLARE @ExpectedRemainingUnits BIGINT;

SELECT
    @ExpectedRemainingUnits =
        SUM(
            CASE
                WHEN side = 'BUY'
                THEN CAST(quantity AS BIGINT)
                ELSE -CAST(quantity AS BIGINT)
            END
        )

FROM dbo.Trades

WHERE trade_date <= @ValuationDate;

IF (
    SELECT SUM(RemainingQuantity)
    FROM #LotReconciliation
) <> @ExpectedRemainingUnits
BEGIN
    THROW 50084, 'Remaining quantity reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 17: Validate final realized P&L
-- ============================================================

IF @ReconciledPnL IS NULL
   OR @ReconciledPnL <> @Program23PnL
BEGIN
    THROW 50085, 'Realized P&L reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 18: Final validation report
-- ============================================================

SELECT
    'FIFO chronology validation'
        AS ValidationCheck,
    'PASS' AS Status

UNION ALL

SELECT 'Sale quantity reconciliation', 'PASS'

UNION ALL

SELECT 'Purchase cost reconciliation', 'PASS'

UNION ALL

SELECT 'Buy commission reconciliation', 'PASS'

UNION ALL

SELECT 'Sale proceeds reconciliation', 'PASS'

UNION ALL

SELECT 'Sell commission reconciliation', 'PASS'

UNION ALL

SELECT 'Remaining quantity reconciliation', 'PASS'

UNION ALL

SELECT 'Program 23 realized P&L reconciliation', 'PASS';

-- ============================================================
-- SECTION 19: Completion messages
-- ============================================================

PRINT 'FIFO COST BASIS RECONCILIATION COMPLETED.';
PRINT 'ALL FIFO ACCOUNTING VALIDATION CHECKS PASSED.';

GO