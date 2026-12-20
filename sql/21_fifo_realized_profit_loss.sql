
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 21: FIFO Realized Profit and Loss

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- ==========================================
-- SECTION 1: RECONSTRUCT PURCHASE LOTS
-- ==========================================

DROP TABLE IF EXISTS #BuyLots;

SELECT
    trade_id AS BuyTradeID,
    portfolio_id,
    security_id,
    trade_date AS BuyDate,
    quantity AS BuyQuantity,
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
-- SECTION 2: RECONSTRUCT SALE LOTS
-- ==========================================

DROP TABLE IF EXISTS #SellLots;

SELECT
    trade_id AS SellTradeID,
    portfolio_id,
    security_id,
    trade_date AS SellDate,
    quantity AS SellQuantity,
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
-- SECTION 3: FIFO MATCHING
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

    DATEDIFF(DAY, b.BuyDate, s.SellDate)
        AS HoldingPeriodDays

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
-- SECTION 4: ALLOCATE TRANSACTION COSTS
-- ==========================================

DROP TABLE IF EXISTS #AllocatedCosts;

SELECT
    *,

    CAST(
        BuyGrossAmount *
        CAST(MatchedQuantity AS DECIMAL(19,8))
        / BuyQuantity
        AS DECIMAL(24,8)
    ) AS AcquisitionCost,

    CAST(
        SellGrossAmount *
        CAST(MatchedQuantity AS DECIMAL(19,8))
        / SellQuantity
        AS DECIMAL(24,8)
    ) AS GrossSaleProceeds,

    CAST(
        BuyCommission *
        CAST(MatchedQuantity AS DECIMAL(19,8))
        / BuyQuantity
        AS DECIMAL(24,8)
    ) AS AllocatedBuyCommission,

    CAST(
        SellCommission *
        CAST(MatchedQuantity AS DECIMAL(19,8))
        / SellQuantity
        AS DECIMAL(24,8)
    ) AS AllocatedSellCommission

INTO #AllocatedCosts

FROM #FIFOMatches;

-- ==========================================
-- SECTION 5: CALCULATE REALIZED P&L
-- ==========================================

DROP TABLE IF EXISTS #RealizedPnL;

SELECT
    portfolio_id,
    security_id,
    BuyTradeID,
    SellTradeID,
    BuyDate,
    SellDate,
    MatchedQuantity,
    HoldingPeriodDays,
    AcquisitionCost,
    GrossSaleProceeds,
    AllocatedBuyCommission,
    AllocatedSellCommission,

    AcquisitionCost + AllocatedBuyCommission
        AS NetCostBasis,

    GrossSaleProceeds - AllocatedSellCommission
        AS NetSaleProceeds,

    GrossSaleProceeds - AcquisitionCost
        AS GrossRealizedPnL,

    GrossSaleProceeds
        - AcquisitionCost
        - AllocatedBuyCommission
        - AllocatedSellCommission
        AS NetRealizedPnL

INTO #RealizedPnL

FROM #AllocatedCosts;

-- Preview individual FIFO profit calculations

SELECT TOP 30
    p.portfolio_name,
    s.ticker,
    r.BuyTradeID,
    r.SellTradeID,
    r.BuyDate,
    r.SellDate,
    r.MatchedQuantity,
    r.HoldingPeriodDays,

    ROUND(r.NetCostBasis, 2)
        AS NetCostBasis,

    ROUND(r.NetSaleProceeds, 2)
        AS NetSaleProceeds,

    ROUND(r.NetRealizedPnL, 2)
        AS NetRealizedPnL,

    ROUND(
        100.0 * r.NetRealizedPnL
        / NULLIF(r.NetCostBasis, 0), 2
    ) AS RealizedReturnPct

FROM #RealizedPnL AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON r.security_id = s.security_id

ORDER BY
    r.portfolio_id,
    r.security_id,
    r.SellDate,
    r.SellTradeID,
    r.BuyTradeID;

-- ==========================================
-- SECTION 6: AGGREGATE BY SALE TRANSACTION
-- ==========================================

DROP TABLE IF EXISTS #SalePnL;

SELECT
    portfolio_id,
    security_id,
    SellTradeID,
    SellDate,

    SUM(MatchedQuantity) AS SoldQuantity,

    COUNT(*) AS PurchaseLotsConsumed,

    SUM(NetCostBasis) AS NetCostBasis,

    SUM(NetSaleProceeds) AS NetSaleProceeds,

    SUM(GrossRealizedPnL) AS GrossRealizedPnL,

    SUM(
        AllocatedBuyCommission
        + AllocatedSellCommission
    ) AS TotalAllocatedCommissions,

    SUM(NetRealizedPnL) AS NetRealizedPnL

INTO #SalePnL

FROM #RealizedPnL

GROUP BY
    portfolio_id,
    security_id,
    SellTradeID,
    SellDate;

-- ==========================================
-- SECTION 7: OVERALL REALIZED P&L
-- ==========================================

SELECT
    COUNT(*) AS TotalCompletedSales,

    SUM(SoldQuantity) AS TotalUnitsSold,

    ROUND(SUM(NetCostBasis), 2)
        AS TotalNetCostBasis,

    ROUND(SUM(NetSaleProceeds), 2)
        AS TotalNetSaleProceeds,

    ROUND(SUM(GrossRealizedPnL), 2)
        AS GrossRealizedPnL,

    ROUND(SUM(TotalAllocatedCommissions), 2)
        AS RealizedCommissions,

    ROUND(SUM(NetRealizedPnL), 2)
        AS NetRealizedPnL,

    ROUND(
        100.0 * SUM(NetRealizedPnL)
        / NULLIF(SUM(NetCostBasis), 0), 2
    ) AS RealizedReturnPct

FROM #SalePnL;

-- ==========================================
-- SECTION 8: PORTFOLIO PROFITABILITY
-- ==========================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,

    COUNT(*) AS CompletedSales,

    ROUND(SUM(r.NetCostBasis), 2)
        AS NetCostBasis,

    ROUND(SUM(r.NetSaleProceeds), 2)
        AS NetSaleProceeds,

    ROUND(SUM(r.GrossRealizedPnL), 2)
        AS GrossRealizedPnL,

    ROUND(SUM(r.TotalAllocatedCommissions), 2)
        AS RealizedCommissions,

    ROUND(SUM(r.NetRealizedPnL), 2)
        AS NetRealizedPnL,

    ROUND(
        100.0 * SUM(r.NetRealizedPnL)
        / NULLIF(SUM(r.NetCostBasis), 0), 2
    ) AS RealizedReturnPct

FROM #SalePnL AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.strategy

ORDER BY NetRealizedPnL DESC;

-- ==========================================
-- SECTION 9: WIN RATE AND PROFIT FACTOR
-- ==========================================

SELECT
    p.portfolio_name,

    COUNT(*) AS CompletedSales,

    SUM(
        CASE WHEN r.NetRealizedPnL > 0
        THEN 1 ELSE 0 END
    ) AS WinningSales,

    SUM(
        CASE WHEN r.NetRealizedPnL < 0
        THEN 1 ELSE 0 END
    ) AS LosingSales,

    SUM(
        CASE WHEN r.NetRealizedPnL = 0
        THEN 1 ELSE 0 END
    ) AS BreakevenSales,

    ROUND(
        100.0 *
        SUM(
            CASE WHEN r.NetRealizedPnL > 0
            THEN 1 ELSE 0 END
        ) / COUNT(*), 2
    ) AS WinRatePct,

    ROUND(
        AVG(
            CASE WHEN r.NetRealizedPnL > 0
            THEN r.NetRealizedPnL END
        ), 2
    ) AS AverageWinningSale,

    ROUND(
        AVG(
            CASE WHEN r.NetRealizedPnL < 0
            THEN r.NetRealizedPnL END
        ), 2
    ) AS AverageLosingSale,

    ROUND(
        SUM(
            CASE WHEN r.NetRealizedPnL > 0
            THEN r.NetRealizedPnL ELSE 0 END
        )
        /
        NULLIF(
            ABS(
                SUM(
                    CASE WHEN r.NetRealizedPnL < 0
                    THEN r.NetRealizedPnL ELSE 0 END
                )
            ), 0
        ), 4
    ) AS ProfitFactor

FROM #SalePnL AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

GROUP BY p.portfolio_name

ORDER BY ProfitFactor DESC;

-- ==========================================
-- SECTION 10: ANNUAL REALIZED PROFIT
-- ==========================================

SELECT
    YEAR(r.SellDate) AS TradingYear,
    p.portfolio_name,

    COUNT(*) AS CompletedSales,

    ROUND(SUM(r.GrossRealizedPnL), 2)
        AS GrossRealizedPnL,

    ROUND(SUM(r.TotalAllocatedCommissions), 2)
        AS RealizedCommissions,

    ROUND(SUM(r.NetRealizedPnL), 2)
        AS NetRealizedPnL

FROM #SalePnL AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

GROUP BY
    YEAR(r.SellDate),
    p.portfolio_name

ORDER BY
    TradingYear,
    NetRealizedPnL DESC;

-- ==========================================
-- SECTION 11: SECURITY PROFITABILITY
-- ==========================================

SELECT TOP 15
    s.ticker,
    s.sector,

    COUNT(*) AS CompletedSales,

    ROUND(SUM(r.NetRealizedPnL), 2)
        AS NetRealizedPnL

FROM #SalePnL AS r

INNER JOIN dbo.Securities AS s
    ON r.security_id = s.security_id

GROUP BY
    s.ticker,
    s.sector

ORDER BY NetRealizedPnL DESC;

-- Bottom 15 securities

SELECT TOP 15
    s.ticker,
    s.sector,

    COUNT(*) AS CompletedSales,

    ROUND(SUM(r.NetRealizedPnL), 2)
        AS NetRealizedPnL

FROM #SalePnL AS r

INNER JOIN dbo.Securities AS s
    ON r.security_id = s.security_id

GROUP BY
    s.ticker,
    s.sector

ORDER BY NetRealizedPnL ASC;

-- ==========================================
-- SECTION 12: FINANCIAL RECONCILIATION
-- ==========================================

DROP TABLE IF EXISTS #SaleValidation;

SELECT
    t.trade_id,

    t.quantity AS ExpectedQuantity,

    r.SoldQuantity AS MatchedQuantity,

    t.gross_amount - t.commission
        AS ExpectedNetProceeds,

    r.NetSaleProceeds AS AllocatedNetProceeds,

    CAST(
        (t.gross_amount - t.commission)
        - r.NetSaleProceeds
        AS DECIMAL(24,8)
    ) AS ProceedsDifference,

    CASE
        WHEN r.SellTradeID IS NULL
        THEN 'FAIL'

        WHEN t.quantity <> r.SoldQuantity
        THEN 'FAIL'

        WHEN ABS(
            (t.gross_amount - t.commission)
            - r.NetSaleProceeds
        ) > 0.001
        THEN 'FAIL'

        ELSE 'PASS'
    END AS ValidationStatus

INTO #SaleValidation

FROM dbo.Trades AS t

LEFT JOIN #SalePnL AS r
    ON t.trade_id = r.SellTradeID

WHERE t.side = 'SELL';

-- ==========================================
-- SECTION 13: VALIDATE PURCHASE ALLOCATIONS
-- ==========================================

DROP TABLE IF EXISTS #BuyValidation;

SELECT
    b.BuyTradeID,
    b.BuyQuantity,

    COALESCE(SUM(r.MatchedQuantity), 0)
        AS AllocatedQuantity,

    CASE
        WHEN COALESCE(
            SUM(r.MatchedQuantity), 0
        ) > b.BuyQuantity
        THEN 'FAIL'
        ELSE 'PASS'
    END AS ValidationStatus

INTO #BuyValidation

FROM #BuyLots AS b

LEFT JOIN #RealizedPnL AS r
    ON b.BuyTradeID = r.BuyTradeID

GROUP BY
    b.BuyTradeID,
    b.BuyQuantity;

-- ==========================================
-- SECTION 14: FINAL VALIDATION SUMMARY
-- ==========================================

SELECT
    (SELECT COUNT(*) FROM #SalePnL)
        AS CompletedSales,

    (SELECT COUNT(*) FROM #RealizedPnL)
        AS FIFOMatchRecords,

    (SELECT COUNT(*)
     FROM #SaleValidation
     WHERE ValidationStatus = 'FAIL')
        AS FailedSaleReconciliations,

    (SELECT COUNT(*)
     FROM #BuyValidation
     WHERE ValidationStatus = 'FAIL')
        AS OverallocatedPurchaseLots,

    (SELECT COUNT(*)
     FROM #RealizedPnL
     WHERE NetCostBasis <= 0
        OR MatchedQuantity <= 0
        OR HoldingPeriodDays < 0)
        AS InvalidFinancialRecords,

    (SELECT COUNT(*)
     FROM #RealizedPnL
     WHERE ABS(
        NetRealizedPnL -
        (NetSaleProceeds - NetCostBasis)
     ) > 0.000001)
        AS FailedPnLIdentities,

    (SELECT ROUND(
        SUM(AllocatedSellCommission), 2
     )
     FROM #RealizedPnL)
        AS AllocatedSellCommissions;

-- ==========================================
-- SECTION 15: ENFORCE VALIDATION
-- ==========================================

IF (SELECT COUNT(*) FROM #SalePnL) <> 4560
BEGIN
    THROW 50055, 'Completed sale count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #SaleValidation
    WHERE ValidationStatus = 'FAIL'
)
BEGIN
    THROW 50056, 'Sale reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #BuyValidation
    WHERE ValidationStatus = 'FAIL'
)
BEGIN
    THROW 50057, 'Purchase allocation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RealizedPnL
    WHERE NetCostBasis <= 0
        OR MatchedQuantity <= 0
        OR HoldingPeriodDays < 0
)
BEGIN
    THROW 50058, 'Invalid financial records.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #RealizedPnL
    WHERE ABS(
        NetRealizedPnL -
        (NetSaleProceeds - NetCostBasis)
    ) > 0.000001
)
BEGIN
    THROW 50059, 'Profit and loss identity failed.', 1;
END;

IF ABS(
    (SELECT SUM(AllocatedSellCommission)
     FROM #RealizedPnL)
    -
    (SELECT SUM(commission)
     FROM dbo.Trades
     WHERE side = 'SELL')
) > 0.01
BEGIN
    THROW 50060, 'Commission reconciliation failed.', 1;
END;

PRINT 'FIFO REALIZED PROFIT AND LOSS COMPLETED.';
PRINT 'ALL REALIZED P&L VALIDATION CHECKS PASSED.';
GO
S