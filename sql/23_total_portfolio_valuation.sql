-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 23: Total Portfolio Valuation and Combined P&L
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ValuationDate DATE = '2025-12-31';

-- ============================================================
-- SECTION 1: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #CashBalances;
DROP TABLE IF EXISTS #BuyLots;
DROP TABLE IF EXISTS #Sales;
DROP TABLE IF EXISTS #LotCosts;
DROP TABLE IF EXISTS #CostBasis;
DROP TABLE IF EXISTS #Holdings;
DROP TABLE IF EXISTS #MarketValues;
DROP TABLE IF EXISTS #PortfolioNAV;

-- ============================================================
-- SECTION 2: Reconstruct portfolio cash balances
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.initial_capital AS InitialCapital,

    COALESCE(SUM(t.net_cash_flow), 0)
        AS TotalNetCashFlow,

    p.initial_capital
        + COALESCE(SUM(t.net_cash_flow), 0)
        AS EndingCash

INTO #CashBalances

FROM dbo.Portfolios AS p

LEFT JOIN dbo.Trades AS t
    ON p.portfolio_id = t.portfolio_id
    AND t.trade_date <= @ValuationDate

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.initial_capital;

-- ============================================================
-- SECTION 3: Reconstruct cumulative FIFO purchase lots
-- ============================================================

SELECT
    trade_id,
    portfolio_id,
    security_id,
    trade_date,
    quantity,
    gross_amount,
    commission,

    SUM(CAST(quantity AS BIGINT)) OVER
    (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS UNBOUNDED PRECEDING
    ) AS CumulativeBuyQuantity

INTO #BuyLots

FROM dbo.Trades

WHERE side = 'BUY'
  AND trade_date <= @ValuationDate;

-- ============================================================
-- SECTION 4: Aggregate sales
-- ============================================================

SELECT
    portfolio_id,
    security_id,

    SUM(CAST(quantity AS BIGINT))
        AS TotalSoldQuantity,

    SUM(gross_amount - commission)
        AS NetSaleProceeds

INTO #Sales

FROM dbo.Trades

WHERE side = 'SELL'
  AND trade_date <= @ValuationDate

GROUP BY
    portfolio_id,
    security_id;

-- ============================================================
-- SECTION 5: Calculate remaining FIFO lot quantities
-- ============================================================

;WITH RemainingLots AS
(
    SELECT
        b.*,

        CASE
            WHEN COALESCE(s.TotalSoldQuantity, 0)
                 >= b.CumulativeBuyQuantity
            THEN 0

            WHEN COALESCE(s.TotalSoldQuantity, 0)
                 <= b.CumulativeBuyQuantity - b.quantity
            THEN b.quantity

            ELSE b.CumulativeBuyQuantity
                 - COALESCE(s.TotalSoldQuantity, 0)

        END AS RemainingQuantity

    FROM #BuyLots AS b

    LEFT JOIN #Sales AS s
        ON b.portfolio_id = s.portfolio_id
        AND b.security_id = s.security_id
)

SELECT
    *,

    CAST(
        ROUND(
            gross_amount *
            CAST(RemainingQuantity AS DECIMAL(19,8))
            / NULLIF(quantity, 0),
            2
        )
        AS DECIMAL(28,2)
    ) AS RemainingPurchaseCost,

    CAST(
        ROUND(
            commission *
            CAST(RemainingQuantity AS DECIMAL(19,8))
            / NULLIF(quantity, 0),
            2
        )
        AS DECIMAL(28,2)
    ) AS RemainingCommission

INTO #LotCosts

FROM RemainingLots;

-- ============================================================
-- SECTION 6: Calculate realized and remaining cost basis
-- ============================================================

SELECT
    portfolio_id,

    SUM(gross_amount + commission)
        AS TotalPurchaseCost,

    SUM(RemainingPurchaseCost + RemainingCommission)
        AS RemainingCostBasis,

    SUM(
        gross_amount + commission
        - RemainingPurchaseCost
        - RemainingCommission
    ) AS RealizedCostBasis

INTO #CostBasis

FROM #LotCosts

GROUP BY portfolio_id;

-- ============================================================
-- SECTION 7: Reconstruct ending holdings
-- ============================================================

SELECT
    portfolio_id,
    security_id,

    SUM(RemainingQuantity)
        AS EndingQuantity,

    SUM(RemainingPurchaseCost + RemainingCommission)
        AS RemainingCostBasis

INTO #Holdings

FROM #LotCosts

WHERE RemainingQuantity > 0

GROUP BY
    portfolio_id,
    security_id;

-- ============================================================
-- SECTION 8: Validate valuation price availability
-- ============================================================

IF EXISTS
(
    SELECT 1

    FROM #Holdings AS h

    LEFT JOIN dbo.MarketPrices AS m
        ON h.security_id = m.security_id
        AND m.trade_date = @ValuationDate

    WHERE m.close_price IS NULL
       OR m.close_price <= 0
)
BEGIN
    THROW 50070, 'Missing or invalid market price.', 1;
END;

-- ============================================================
-- SECTION 9: Calculate portfolio market values
-- ============================================================

SELECT
    h.portfolio_id,

    COUNT(*) AS OpenPositions,

    SUM(h.EndingQuantity)
        AS RemainingUnits,

    SUM(
        CAST(
            h.EndingQuantity * m.close_price
            AS DECIMAL(28,2)
        )
    ) AS EquityMarketValue

INTO #MarketValues

FROM #Holdings AS h

INNER JOIN dbo.MarketPrices AS m
    ON h.security_id = m.security_id
    AND m.trade_date = @ValuationDate

GROUP BY h.portfolio_id;

-- ============================================================
-- SECTION 10: Combine portfolio financial information
-- ============================================================

;WITH PortfolioSales AS
(
    SELECT
        portfolio_id,

        SUM(NetSaleProceeds)
            AS NetSaleProceeds

    FROM #Sales

    GROUP BY portfolio_id
),

PortfolioFinancials AS
(
    SELECT
        c.portfolio_id,
        c.portfolio_name,
        c.strategy,
        c.risk_profile,
        c.InitialCapital,
        c.EndingCash,

        COALESCE(m.OpenPositions, 0)
            AS OpenPositions,

        COALESCE(m.RemainingUnits, 0)
            AS RemainingUnits,

        CAST(
            COALESCE(m.EquityMarketValue, 0)
            AS DECIMAL(28,2)
        ) AS EquityMarketValue,

        CAST(
            COALESCE(b.RemainingCostBasis, 0)
            AS DECIMAL(28,2)
        ) AS RemainingCostBasis,

        CAST(
            COALESCE(s.NetSaleProceeds, 0)
            - COALESCE(b.RealizedCostBasis, 0)
            AS DECIMAL(28,2)
        ) AS RealizedPnL

    FROM #CashBalances AS c

    LEFT JOIN #MarketValues AS m
        ON c.portfolio_id = m.portfolio_id

    LEFT JOIN #CostBasis AS b
        ON c.portfolio_id = b.portfolio_id

    LEFT JOIN PortfolioSales AS s
        ON c.portfolio_id = s.portfolio_id
)

SELECT
    *,

    EquityMarketValue - RemainingCostBasis
        AS UnrealizedPnL,

    EndingCash + EquityMarketValue
        AS NetAssetValue,

    EndingCash + EquityMarketValue - InitialCapital
        AS TotalPnL

INTO #PortfolioNAV

FROM PortfolioFinancials;

-- ============================================================
-- SECTION 11: Overall portfolio financial summary
-- ============================================================

SELECT
    @ValuationDate AS ValuationDate,

    COUNT(*) AS TotalPortfolios,

    SUM(InitialCapital)
        AS TotalInitialCapital,

    SUM(EndingCash)
        AS TotalEndingCash,

    SUM(EquityMarketValue)
        AS TotalEquityMarketValue,

    SUM(NetAssetValue)
        AS TotalNetAssetValue,

    SUM(RealizedPnL)
        AS TotalRealizedPnL,

    SUM(UnrealizedPnL)
        AS TotalUnrealizedPnL,

    SUM(TotalPnL)
        AS CombinedPnL,

    CAST(
        100.0 * SUM(TotalPnL)
        / NULLIF(SUM(InitialCapital), 0)
        AS DECIMAL(19,4)
    ) AS TotalReturnPct

FROM #PortfolioNAV;

-- ============================================================
-- SECTION 12: Individual portfolio performance
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,
    strategy,
    risk_profile,
    InitialCapital,
    EndingCash,
    OpenPositions,
    RemainingUnits,
    EquityMarketValue,
    RemainingCostBasis,
    RealizedPnL,
    UnrealizedPnL,
    TotalPnL,
    NetAssetValue,

    CAST(
        100.0 * TotalPnL
        / NULLIF(InitialCapital, 0)
        AS DECIMAL(19,4)
    ) AS TotalReturnPct

FROM #PortfolioNAV

ORDER BY TotalPnL DESC;

-- ============================================================
-- SECTION 13: Portfolio asset allocation
-- ============================================================

SELECT
    portfolio_name,
    EndingCash,
    EquityMarketValue,
    NetAssetValue,

    CAST(
        100.0 * EndingCash
        / NULLIF(NetAssetValue, 0)
        AS DECIMAL(10,4)
    ) AS CashAllocationPct,

    CAST(
        100.0 * EquityMarketValue
        / NULLIF(NetAssetValue, 0)
        AS DECIMAL(10,4)
    ) AS EquityAllocationPct

FROM #PortfolioNAV

ORDER BY EquityAllocationPct DESC;

-- ============================================================
-- SECTION 14: Annualized portfolio returns
-- ============================================================

SELECT
    n.portfolio_name,
    p.inception_date,
    @ValuationDate AS ValuationDate,

    DATEDIFF(
        DAY,
        p.inception_date,
        @ValuationDate
    ) AS InvestmentDays,

    n.InitialCapital,
    n.NetAssetValue,

    CAST(
        100.0 *
        (
            POWER(
                CAST(n.NetAssetValue AS FLOAT)
                / NULLIF(n.InitialCapital, 0),

                365.25 /
                NULLIF(
                    DATEDIFF(
                        DAY,
                        p.inception_date,
                        @ValuationDate
                    ),
                    0
                )
            ) - 1
        )
        AS DECIMAL(19,4)
    ) AS AnnualizedReturnPct

FROM #PortfolioNAV AS n

INNER JOIN dbo.Portfolios AS p
    ON n.portfolio_id = p.portfolio_id

ORDER BY AnnualizedReturnPct DESC;

-- ============================================================
-- SECTION 15: Portfolio performance rankings
-- ============================================================

SELECT
    portfolio_name,
    strategy,
    NetAssetValue,
    RealizedPnL,
    UnrealizedPnL,
    TotalPnL,

    CAST(
        100.0 * TotalPnL
        / NULLIF(InitialCapital, 0)
        AS DECIMAL(19,4)
    ) AS TotalReturnPct,

    DENSE_RANK() OVER
    (
        ORDER BY
            TotalPnL / NULLIF(InitialCapital, 0) DESC
    ) AS PerformanceRank,

    DENSE_RANK() OVER
    (
        ORDER BY NetAssetValue DESC
    ) AS NAVRank

FROM #PortfolioNAV

ORDER BY PerformanceRank;

-- ============================================================
-- SECTION 16: Independent P&L reconciliation
-- ============================================================

SELECT
    portfolio_name,
    InitialCapital,
    EndingCash,
    EquityMarketValue,
    NetAssetValue,
    RealizedPnL,
    UnrealizedPnL,

    RealizedPnL + UnrealizedPnL
        AS AccountingPnL,

    NetAssetValue - InitialCapital
        AS EconomicPnL,

    (RealizedPnL + UnrealizedPnL)
        - (NetAssetValue - InitialCapital)
        AS ReconciliationDifference,

    CASE
        WHEN ABS(
            (RealizedPnL + UnrealizedPnL)
            - (NetAssetValue - InitialCapital)
        ) <= 0.01
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ReconciliationStatus

FROM #PortfolioNAV

ORDER BY portfolio_id;

-- ============================================================
-- SECTION 17: Compare realized P&L with Program 21
-- ============================================================

DECLARE @Program21RealizedPnL DECIMAL(28,2)
    = 4174389.30;

SELECT
    @Program21RealizedPnL
        AS Program21RealizedPnL,

    SUM(RealizedPnL)
        AS Program23RealizedPnL,

    SUM(RealizedPnL) - @Program21RealizedPnL
        AS RealizedPnLDifference,

    CASE
        WHEN ABS(
            SUM(RealizedPnL) - @Program21RealizedPnL
        ) <= 0.01
        THEN 'PASS'
        ELSE 'REVIEW ROUNDING'
    END AS ComparisonStatus

FROM #PortfolioNAV;

-- ============================================================
-- SECTION 18: Final financial validation
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #PortfolioNAV

    WHERE ABS(
        RealizedPnL + UnrealizedPnL - TotalPnL
    ) > 0.01
)
BEGIN
    THROW 50071, 'Portfolio P&L reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #PortfolioNAV

    WHERE EndingCash < 0
       OR EquityMarketValue < 0
       OR NetAssetValue <= 0
)
BEGIN
    THROW 50072, 'Invalid portfolio valuation.', 1;
END;

IF (SELECT COUNT(*) FROM #PortfolioNAV) <> 5
BEGIN
    THROW 50073, 'Portfolio count failed.', 1;
END;

IF (SELECT SUM(InitialCapital)
    FROM #PortfolioNAV) <> 5000000.00
BEGIN
    THROW 50074, 'Initial capital reconciliation failed.', 1;
END;

IF (SELECT SUM(EndingCash)
    FROM #PortfolioNAV) <> 3246638.75
BEGIN
    THROW 50075, 'Ending cash reconciliation failed.', 1;
END;

IF (SELECT SUM(OpenPositions)
    FROM #PortfolioNAV) <> 205
BEGIN
    THROW 50076, 'Open position count failed.', 1;
END;

IF (SELECT SUM(RemainingUnits)
    FROM #PortfolioNAV) <> 53513
BEGIN
    THROW 50077, 'Remaining unit count failed.', 1;
END;

-- ============================================================
-- SECTION 19: Final validation report
-- ============================================================

SELECT
    'Portfolio P&L reconciliation'
        AS ValidationCheck,
    'PASS' AS Status

UNION ALL

SELECT 'Valid portfolio valuations', 'PASS'

UNION ALL

SELECT 'Portfolio count', 'PASS'

UNION ALL

SELECT 'Initial capital reconciliation', 'PASS'

UNION ALL

SELECT 'Ending cash reconciliation', 'PASS'

UNION ALL

SELECT 'Open position reconciliation', 'PASS'

UNION ALL

SELECT 'Remaining unit reconciliation', 'PASS';

-- ============================================================
-- SECTION 20: Completion messages
-- ============================================================

PRINT 'TOTAL PORTFOLIO VALUATION COMPLETED.';
PRINT 'ALL INTERNAL PORTFOLIO VALUATION CHECKS PASSED.';
PRINT 'REVIEW PROGRAM 21 COMPARISON SEPARATELY.';

GO