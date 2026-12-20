-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 22: FIFO Unrealized Profit and Loss
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================
-- SECTION 1: Set valuation date
-- ============================================================

DECLARE @ValuationDate DATE = '2025-12-31';

-- ============================================================
-- SECTION 2: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #BuyLots;
DROP TABLE IF EXISTS #TotalSales;
DROP TABLE IF EXISTS #RemainingLots;
DROP TABLE IF EXISTS #PositionValuation;
DROP TABLE IF EXISTS #PortfolioValuation;
DROP TABLE IF EXISTS #ExpectedPositions;

-- ============================================================
-- SECTION 3: Construct cumulative FIFO purchase lots
-- ============================================================

SELECT
    trade_id AS BuyTradeID,
    portfolio_id,
    security_id,
    trade_date AS BuyDate,
    quantity AS BuyQuantity,
    execution_price AS BuyPrice,
    gross_amount AS PurchaseAmount,
    commission AS BuyCommission,

    SUM(CAST(quantity AS BIGINT)) OVER (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS CumulativeBuyQuantity

INTO #BuyLots

FROM dbo.Trades
WHERE side = 'BUY'
  AND trade_date <= @ValuationDate;

-- ============================================================
-- SECTION 4: Calculate total units sold
-- ============================================================

SELECT
    portfolio_id,
    security_id,
    SUM(CAST(quantity AS BIGINT)) AS TotalSoldQuantity

INTO #TotalSales

FROM dbo.Trades
WHERE side = 'SELL'
  AND trade_date <= @ValuationDate

GROUP BY
    portfolio_id,
    security_id;

-- ============================================================
-- SECTION 5: Determine remaining FIFO quantities
-- ============================================================

;WITH LotQuantities AS
(
    SELECT
        b.*,

        COALESCE(s.TotalSoldQuantity, 0)
            AS TotalSoldQuantity,

        CASE
            WHEN COALESCE(s.TotalSoldQuantity, 0)
                 >= b.CumulativeBuyQuantity
            THEN 0

            WHEN COALESCE(s.TotalSoldQuantity, 0)
                 <= b.CumulativeBuyQuantity - b.BuyQuantity
            THEN b.BuyQuantity

            ELSE b.CumulativeBuyQuantity
                 - COALESCE(s.TotalSoldQuantity, 0)

        END AS RemainingQuantity

    FROM #BuyLots AS b

    LEFT JOIN #TotalSales AS s
        ON b.portfolio_id = s.portfolio_id
        AND b.security_id = s.security_id
)

SELECT
    *,
    BuyQuantity - RemainingQuantity AS SoldQuantity

INTO #RemainingLots

FROM LotQuantities;

-- ============================================================
-- SECTION 6: Validate FIFO lot quantities
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #RemainingLots
    WHERE RemainingQuantity < 0
       OR RemainingQuantity > BuyQuantity
)
BEGIN
    THROW 50061, 'Invalid remaining FIFO lot quantity.', 1;
END;

-- ============================================================
-- SECTION 7: Allocate remaining purchase cost
-- ============================================================

ALTER TABLE #RemainingLots
ADD
    RemainingPurchaseCost DECIMAL(28,2),
    RemainingCommission DECIMAL(28,2),
    RemainingCostBasis DECIMAL(28,2),
    RealizedCostBasis DECIMAL(28,2);

UPDATE #RemainingLots
SET
    RemainingPurchaseCost =
        ROUND(
            PurchaseAmount *
            CAST(RemainingQuantity AS DECIMAL(19,8))
            / NULLIF(BuyQuantity, 0),
            2
        ),

    RemainingCommission =
        ROUND(
            BuyCommission *
            CAST(RemainingQuantity AS DECIMAL(19,8))
            / NULLIF(BuyQuantity, 0),
            2
        );

UPDATE #RemainingLots
SET
    RemainingCostBasis =
        RemainingPurchaseCost + RemainingCommission,

    RealizedCostBasis =
        PurchaseAmount + BuyCommission
        - RemainingPurchaseCost
        - RemainingCommission;

-- ============================================================
-- SECTION 8: Preview remaining FIFO lots
-- ============================================================

SELECT TOP 25
    p.portfolio_name,
    s.ticker,
    r.BuyTradeID,
    r.BuyDate,
    r.BuyQuantity,
    r.SoldQuantity,
    r.RemainingQuantity,
    r.BuyPrice,
    r.RemainingPurchaseCost,
    r.RemainingCommission,
    r.RemainingCostBasis,

    DATEDIFF(
        DAY,
        r.BuyDate,
        @ValuationDate
    ) AS HoldingPeriodDays

FROM #RemainingLots AS r

INNER JOIN dbo.Portfolios AS p
    ON r.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON r.security_id = s.security_id

WHERE r.RemainingQuantity > 0

ORDER BY
    r.portfolio_id,
    s.ticker,
    r.BuyDate,
    r.BuyTradeID;

-- ============================================================
-- SECTION 9: Aggregate remaining positions
-- ============================================================

;WITH OpenPositions AS
(
    SELECT
        portfolio_id,
        security_id,

        COUNT(*) AS OpenPurchaseLots,

        SUM(RemainingQuantity)
            AS EndingQuantity,

        SUM(RemainingPurchaseCost)
            AS RemainingPurchaseCost,

        SUM(RemainingCommission)
            AS RemainingCommission,

        SUM(RemainingCostBasis)
            AS RemainingCostBasis

    FROM #RemainingLots

    WHERE RemainingQuantity > 0

    GROUP BY
        portfolio_id,
        security_id
)

SELECT
    o.portfolio_id,
    p.portfolio_name,
    o.security_id,
    s.ticker,
    s.sector,
    o.OpenPurchaseLots,
    o.EndingQuantity,
    o.RemainingPurchaseCost,
    o.RemainingCommission,
    o.RemainingCostBasis,

    CAST(
        o.RemainingCostBasis
        / NULLIF(o.EndingQuantity, 0)
        AS DECIMAL(19,4)
    ) AS AverageCostBasis,

    m.close_price AS ValuationPrice,

    CAST(
        o.EndingQuantity * m.close_price
        AS DECIMAL(28,2)
    ) AS MarketValue

INTO #PositionValuation

FROM OpenPositions AS o

INNER JOIN dbo.Portfolios AS p
    ON o.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON o.security_id = s.security_id

LEFT JOIN dbo.MarketPrices AS m
    ON o.security_id = m.security_id
    AND m.trade_date = @ValuationDate;

-- ============================================================
-- SECTION 10: Validate market price availability
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #PositionValuation
    WHERE ValuationPrice IS NULL
       OR ValuationPrice <= 0
)
BEGIN
    THROW 50063, 'Missing or invalid valuation price.', 1;
END;

-- ============================================================
-- SECTION 11: Calculate unrealized profit and loss
-- ============================================================

ALTER TABLE #PositionValuation
ADD
    UnrealizedPnL DECIMAL(28,2),
    UnrealizedReturnPct DECIMAL(19,4);

UPDATE #PositionValuation
SET
    UnrealizedPnL =
        MarketValue - RemainingCostBasis,

    UnrealizedReturnPct =
        100.0 *
        (MarketValue - RemainingCostBasis)
        / NULLIF(RemainingCostBasis, 0);

-- ============================================================
-- SECTION 12: Overall unrealized P&L summary
-- ============================================================

SELECT
    @ValuationDate AS ValuationDate,

    COUNT(*) AS TotalOpenPositions,

    SUM(OpenPurchaseLots)
        AS TotalOpenPurchaseLots,

    SUM(EndingQuantity)
        AS TotalRemainingUnits,

    SUM(RemainingPurchaseCost)
        AS TotalRemainingPurchaseCost,

    SUM(RemainingCommission)
        AS TotalRemainingCommission,

    SUM(RemainingCostBasis)
        AS TotalRemainingCostBasis,

    SUM(MarketValue)
        AS TotalMarketValue,

    SUM(UnrealizedPnL)
        AS TotalUnrealizedPnL,

    CAST(
        100.0 * SUM(UnrealizedPnL)
        / NULLIF(SUM(RemainingCostBasis), 0)
        AS DECIMAL(19,4)
    ) AS UnrealizedReturnPct

FROM #PositionValuation;

-- ============================================================
-- SECTION 13: Portfolio-level unrealized P&L
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,

    COUNT(*) AS OpenPositions,

    SUM(OpenPurchaseLots)
        AS OpenPurchaseLots,

    SUM(EndingQuantity)
        AS RemainingUnits,

    SUM(RemainingCostBasis)
        AS RemainingCostBasis,

    SUM(MarketValue)
        AS MarketValue,

    SUM(UnrealizedPnL)
        AS UnrealizedPnL,

    CAST(
        100.0 * SUM(UnrealizedPnL)
        / NULLIF(SUM(RemainingCostBasis), 0)
        AS DECIMAL(19,4)
    ) AS UnrealizedReturnPct

INTO #PortfolioValuation

FROM #PositionValuation

GROUP BY
    portfolio_id,
    portfolio_name;

SELECT *
FROM #PortfolioValuation
ORDER BY UnrealizedPnL DESC;

-- ============================================================
-- SECTION 14: Sector-level unrealized P&L
-- ============================================================

SELECT
    sector,

    COUNT(*) AS OpenPositions,

    COUNT(DISTINCT security_id)
        AS UniqueSecurities,

    SUM(EndingQuantity)
        AS RemainingUnits,

    SUM(RemainingCostBasis)
        AS RemainingCostBasis,

    SUM(MarketValue)
        AS MarketValue,

    SUM(UnrealizedPnL)
        AS UnrealizedPnL,

    CAST(
        100.0 * SUM(UnrealizedPnL)
        / NULLIF(SUM(RemainingCostBasis), 0)
        AS DECIMAL(19,4)
    ) AS UnrealizedReturnPct

FROM #PositionValuation

GROUP BY sector

ORDER BY UnrealizedPnL DESC;

-- ============================================================
-- SECTION 15: Largest unrealized gains
-- ============================================================

SELECT TOP 15
    portfolio_name,
    ticker,
    sector,
    EndingQuantity,
    AverageCostBasis,
    ValuationPrice,
    RemainingCostBasis,
    MarketValue,
    UnrealizedPnL,
    UnrealizedReturnPct

FROM #PositionValuation

WHERE UnrealizedPnL > 0

ORDER BY UnrealizedPnL DESC;

-- ============================================================
-- SECTION 16: Largest unrealized losses
-- ============================================================

SELECT TOP 15
    portfolio_name,
    ticker,
    sector,
    EndingQuantity,
    AverageCostBasis,
    ValuationPrice,
    RemainingCostBasis,
    MarketValue,
    UnrealizedPnL,
    UnrealizedReturnPct

FROM #PositionValuation

WHERE UnrealizedPnL < 0

ORDER BY UnrealizedPnL ASC;

-- ============================================================
-- SECTION 17: Profitable and unprofitable positions
-- ============================================================

SELECT
    portfolio_name,

    COUNT(*) AS TotalPositions,

    SUM(
        CASE WHEN UnrealizedPnL > 0
             THEN 1 ELSE 0 END
    ) AS ProfitablePositions,

    SUM(
        CASE WHEN UnrealizedPnL < 0
             THEN 1 ELSE 0 END
    ) AS UnprofitablePositions,

    SUM(
        CASE WHEN UnrealizedPnL = 0
             THEN 1 ELSE 0 END
    ) AS BreakEvenPositions,

    CAST(
        100.0 *
        SUM(
            CASE WHEN UnrealizedPnL > 0
                 THEN 1 ELSE 0 END
        )
        / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS ProfitablePositionPct

FROM #PositionValuation

GROUP BY portfolio_name

ORDER BY ProfitablePositionPct DESC;

-- ============================================================
-- SECTION 18: Independent position reconstruction
-- ============================================================

SELECT
    portfolio_id,
    security_id,

    SUM(
        CASE
            WHEN side = 'BUY'
            THEN CAST(quantity AS BIGINT)

            ELSE -CAST(quantity AS BIGINT)
        END
    ) AS ExpectedQuantity

INTO #ExpectedPositions

FROM dbo.Trades

WHERE trade_date <= @ValuationDate

GROUP BY
    portfolio_id,
    security_id;

-- ============================================================
-- SECTION 19: Corrected remaining unit validation
-- ============================================================

DECLARE @ExpectedRemainingUnits BIGINT;
DECLARE @ActualRemainingUnits BIGINT;

SELECT
    @ExpectedRemainingUnits =
        COALESCE(SUM(ExpectedQuantity), 0)

FROM #ExpectedPositions;

SELECT
    @ActualRemainingUnits =
        COALESCE(SUM(EndingQuantity), 0)

FROM #PositionValuation;

SELECT
    @ExpectedRemainingUnits AS ExpectedRemainingUnits,
    @ActualRemainingUnits AS ActualRemainingUnits,

    @ActualRemainingUnits - @ExpectedRemainingUnits
        AS QuantityDifference,

    CASE
        WHEN @ActualRemainingUnits =
             @ExpectedRemainingUnits
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus;

IF @ActualRemainingUnits <> @ExpectedRemainingUnits
BEGIN
    THROW 50062, 'Remaining unit count failed.', 1;
END;

-- ============================================================
-- SECTION 20: Position-level reconciliation
-- ============================================================

IF EXISTS
(
    SELECT 1

    FROM #ExpectedPositions AS e

    FULL OUTER JOIN #PositionValuation AS v
        ON e.portfolio_id = v.portfolio_id
        AND e.security_id = v.security_id

    WHERE COALESCE(e.ExpectedQuantity, 0)
          <> COALESCE(v.EndingQuantity, 0)
)
BEGIN
    THROW 50064, 'Position reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 21: Open position count validation
-- ============================================================

DECLARE @ExpectedOpenPositions INT;
DECLARE @ActualOpenPositions INT;

SELECT
    @ExpectedOpenPositions = COUNT(*)

FROM #ExpectedPositions

WHERE ExpectedQuantity > 0;

SELECT
    @ActualOpenPositions = COUNT(*)

FROM #PositionValuation;

IF @ActualOpenPositions <> @ExpectedOpenPositions
BEGIN
    THROW 50065, 'Open position count failed.', 1;
END;

-- ============================================================
-- SECTION 22: Validate position valuation
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #PositionValuation

    WHERE EndingQuantity <= 0
       OR RemainingCostBasis <= 0
       OR MarketValue <= 0
       OR UnrealizedPnL IS NULL
       OR UnrealizedPnL <>
          MarketValue - RemainingCostBasis
)
BEGIN
    THROW 50066, 'Invalid position valuation.', 1;
END;

-- ============================================================
-- SECTION 23: Purchase cost basis reconciliation
-- ============================================================

DECLARE @TotalPurchaseCost DECIMAL(28,2);
DECLARE @RealizedCostBasis DECIMAL(28,2);
DECLARE @RemainingCostBasis DECIMAL(28,2);

SELECT
    @TotalPurchaseCost =
        SUM(gross_amount + commission)

FROM dbo.Trades

WHERE side = 'BUY'
  AND trade_date <= @ValuationDate;

SELECT
    @RealizedCostBasis =
        SUM(RealizedCostBasis)

FROM #RemainingLots;

SELECT
    @RemainingCostBasis =
        SUM(RemainingCostBasis)

FROM #PositionValuation;

SELECT
    @TotalPurchaseCost AS TotalPurchaseCost,

    @RealizedCostBasis AS AllocatedRealizedCostBasis,

    @RemainingCostBasis AS RemainingCostBasis,

    @TotalPurchaseCost
        - @RealizedCostBasis
        - @RemainingCostBasis
        AS CostBasisDifference,

    CASE
        WHEN ABS(
            @TotalPurchaseCost
            - @RealizedCostBasis
            - @RemainingCostBasis
        ) <= 0.01

        THEN 'PASS'
        ELSE 'FAIL'
    END AS ValidationStatus;

IF ABS(
    @TotalPurchaseCost
    - @RealizedCostBasis
    - @RemainingCostBasis
) > 0.01
BEGIN
    THROW 50067, 'Cost basis reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 24: Final validation report
-- ============================================================

SELECT
    'Remaining unit reconciliation'
        AS ValidationCheck,
    'PASS' AS Status

UNION ALL

SELECT
    'FIFO lot quantity validation',
    'PASS'

UNION ALL

SELECT
    'Market price availability',
    'PASS'

UNION ALL

SELECT
    'Position-level reconciliation',
    'PASS'

UNION ALL

SELECT
    'Open position count',
    'PASS'

UNION ALL

SELECT
    'Position valuation',
    'PASS'

UNION ALL

SELECT
    'Purchase cost basis reconciliation',
    'PASS';

-- ============================================================
-- SECTION 25: Completion messages
-- ============================================================

PRINT 'FIFO UNREALIZED PROFIT AND LOSS COMPLETED.';
PRINT 'ALL UNREALIZED P&L VALIDATION CHECKS PASSED.';

GO