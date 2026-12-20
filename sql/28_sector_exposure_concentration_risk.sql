-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 28: Sector Exposure and Concentration Risk
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================
-- SECTION 1: Analysis parameters
-- ============================================================

DECLARE @ValuationDate DATE = '20251231';

-- ============================================================
-- SECTION 2: Remove existing temporary tables
-- ============================================================

DROP TABLE IF EXISTS #EndingHoldings;
DROP TABLE IF EXISTS #PositionValues;
DROP TABLE IF EXISTS #EndingCash;
DROP TABLE IF EXISTS #PortfolioNAV;
DROP TABLE IF EXISTS #SecurityExposure;
DROP TABLE IF EXISTS #SectorExposure;
DROP TABLE IF EXISTS #SecurityConcentration;
DROP TABLE IF EXISTS #SectorConcentration;
DROP TABLE IF EXISTS #ConcentrationSummary;

-- ============================================================
-- SECTION 3: Reconstruct ending holdings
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
    ) AS EndingQuantity

INTO #EndingHoldings

FROM dbo.Trades

WHERE trade_date <= @ValuationDate

GROUP BY
    portfolio_id,
    security_id;

-- Validate holdings

IF EXISTS
(
    SELECT 1
    FROM #EndingHoldings
    WHERE EndingQuantity < 0
)
BEGIN
    THROW 50400, 'Negative holdings detected.', 1;
END;

DELETE FROM #EndingHoldings
WHERE EndingQuantity = 0;

-- ============================================================
-- SECTION 4: Validate market prices
-- ============================================================

IF EXISTS
(
    SELECT 1
    FROM #EndingHoldings AS h

    LEFT JOIN dbo.MarketPrices AS m
        ON h.security_id = m.security_id
        AND m.trade_date = @ValuationDate

    WHERE m.close_price IS NULL
       OR m.close_price <= 0
)
BEGIN
    THROW 50401, 'Missing valuation prices.', 1;
END;

-- ============================================================
-- SECTION 5: Calculate security market values
-- ============================================================

SELECT
    h.portfolio_id,
    p.portfolio_name,
    p.strategy,
    h.security_id,
    s.ticker,
    s.sector,
    h.EndingQuantity,

    m.close_price AS ClosingPrice,

    CAST(
        h.EndingQuantity * m.close_price
        AS DECIMAL(28,2)
    ) AS MarketValue

INTO #PositionValues

FROM #EndingHoldings AS h

INNER JOIN dbo.Portfolios AS p
    ON h.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON h.security_id = s.security_id

INNER JOIN dbo.MarketPrices AS m
    ON h.security_id = m.security_id
    AND m.trade_date = @ValuationDate;

-- ============================================================
-- SECTION 6: Reconstruct ending cash balances
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital,

    CAST(
        p.initial_capital +
        COALESCE(SUM(t.net_cash_flow), 0)
        AS DECIMAL(28,2)
    ) AS EndingCash

INTO #EndingCash

FROM dbo.Portfolios AS p

LEFT JOIN dbo.Trades AS t
    ON p.portfolio_id = t.portfolio_id
    AND t.trade_date <= @ValuationDate

WHERE p.inception_date <= @ValuationDate

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital;

-- ============================================================
-- SECTION 7: Calculate portfolio net asset values
-- ============================================================

;WITH EquityTotals AS
(
    SELECT
        portfolio_id,
        COUNT(*) AS OpenPositions,
        SUM(MarketValue) AS EquityMarketValue

    FROM #PositionValues

    GROUP BY portfolio_id
)

SELECT
    c.portfolio_id,
    c.portfolio_name,
    c.initial_capital,
    c.EndingCash,

    COALESCE(e.OpenPositions, 0)
        AS OpenPositions,

    CAST(
        COALESCE(e.EquityMarketValue, 0)
        AS DECIMAL(28,2)
    ) AS EquityMarketValue,

    CAST(
        c.EndingCash +
        COALESCE(e.EquityMarketValue, 0)
        AS DECIMAL(28,2)
    ) AS NetAssetValue

INTO #PortfolioNAV

FROM #EndingCash AS c

LEFT JOIN EquityTotals AS e
    ON c.portfolio_id = e.portfolio_id;

-- ============================================================
-- SECTION 8: Cash and equity allocation
-- ============================================================

SELECT
    portfolio_name,
    EndingCash,
    EquityMarketValue,
    NetAssetValue,
    OpenPositions,

    CAST(
        100.0 * EndingCash /
        NULLIF(NetAssetValue, 0)
        AS DECIMAL(12,4)
    ) AS CashAllocationPct,

    CAST(
        100.0 * EquityMarketValue /
        NULLIF(NetAssetValue, 0)
        AS DECIMAL(12,4)
    ) AS EquityAllocationPct

FROM #PortfolioNAV

ORDER BY NetAssetValue DESC;

-- ============================================================
-- SECTION 9: Individual security exposure
-- ============================================================

SELECT
    v.portfolio_id,
    v.portfolio_name,
    v.security_id,
    v.ticker,
    v.sector,
    v.EndingQuantity,
    v.ClosingPrice,
    v.MarketValue,

    CAST(v.MarketValue AS FLOAT) /
    NULLIF(CAST(n.NetAssetValue AS FLOAT), 0)
        AS NAVWeight,

    CAST(v.MarketValue AS FLOAT) /
    NULLIF(CAST(n.EquityMarketValue AS FLOAT), 0)
        AS EquityWeight,

    ROW_NUMBER() OVER
    (
        PARTITION BY v.portfolio_id
        ORDER BY v.MarketValue DESC, v.security_id
    ) AS HoldingRank

INTO #SecurityExposure

FROM #PositionValues AS v

INNER JOIN #PortfolioNAV AS n
    ON v.portfolio_id = n.portfolio_id;

-- ============================================================
-- SECTION 10: Top 10 holdings per portfolio
-- ============================================================

SELECT
    portfolio_name,
    HoldingRank,
    ticker,
    sector,
    EndingQuantity,
    MarketValue,

    CAST(
        NAVWeight * 100
        AS DECIMAL(12,4)
    ) AS NAVWeightPct,

    CAST(
        EquityWeight * 100
        AS DECIMAL(12,4)
    ) AS EquityWeightPct

FROM #SecurityExposure

WHERE HoldingRank <= 10

ORDER BY
    portfolio_id,
    HoldingRank;

-- ============================================================
-- SECTION 11: Sector exposure
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,
    sector,

    COUNT(*) AS NumberOfHoldings,

    SUM(MarketValue)
        AS SectorMarketValue,

    SUM(NAVWeight)
        AS SectorNAVWeight,

    SUM(EquityWeight)
        AS SectorEquityWeight

INTO #SectorExposure

FROM #SecurityExposure

GROUP BY
    portfolio_id,
    portfolio_name,
    sector;

-- ============================================================
-- SECTION 12: Sector allocation rankings
-- ============================================================

SELECT
    portfolio_name,
    sector,
    NumberOfHoldings,
    SectorMarketValue,

    CAST(
        SectorNAVWeight * 100
        AS DECIMAL(12,4)
    ) AS SectorNAVWeightPct,

    CAST(
        SectorEquityWeight * 100
        AS DECIMAL(12,4)
    ) AS SectorEquityWeightPct,

    DENSE_RANK() OVER
    (
        PARTITION BY portfolio_id
        ORDER BY SectorMarketValue DESC
    ) AS SectorExposureRank

FROM #SectorExposure

ORDER BY
    portfolio_id,
    SectorExposureRank;

-- ============================================================
-- SECTION 13: Sector exposure matrix
-- ============================================================

SELECT
    portfolio_name,

    CAST(SUM(
        CASE WHEN sector = 'Information Technology'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS TechnologyPct,

    CAST(SUM(
        CASE WHEN sector = 'Financials'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS FinancialsPct,

    CAST(SUM(
        CASE WHEN sector = 'Health Care'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS HealthCarePct,

    CAST(SUM(
        CASE WHEN sector = 'Consumer Discretionary'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS ConsumerDiscretionaryPct,

    CAST(SUM(
        CASE WHEN sector = 'Industrials'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS IndustrialsPct,

    CAST(SUM(
        CASE WHEN sector = 'Communication Services'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS CommunicationServicesPct,

    CAST(SUM(
        CASE WHEN sector = 'Consumer Staples'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS ConsumerStaplesPct,

    CAST(SUM(
        CASE WHEN sector = 'Energy'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS EnergyPct,

    CAST(SUM(
        CASE WHEN sector = 'Utilities'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS UtilitiesPct,

    CAST(SUM(
        CASE WHEN sector = 'Real Estate'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS RealEstatePct,

    CAST(SUM(
        CASE WHEN sector = 'Materials'
        THEN SectorEquityWeight ELSE 0 END
    ) * 100 AS DECIMAL(12,2))
        AS MaterialsPct

FROM #SectorExposure

GROUP BY
    portfolio_id,
    portfolio_name

ORDER BY portfolio_id;

-- ============================================================
-- SECTION 14: Security concentration metrics
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,

    COUNT(*) AS NumberOfHoldings,

    MAX(EquityWeight)
        AS LargestHoldingWeight,

    SUM(
        CASE WHEN HoldingRank <= 5
        THEN EquityWeight ELSE 0 END
    ) AS Top5Weight,

    SUM(
        CASE WHEN HoldingRank <= 10
        THEN EquityWeight ELSE 0 END
    ) AS Top10Weight,

    SUM(POWER(EquityWeight, 2))
        AS SecurityHHI,

    1.0 /
    NULLIF(SUM(POWER(EquityWeight, 2)), 0)
        AS EffectiveNumberOfHoldings

INTO #SecurityConcentration

FROM #SecurityExposure

GROUP BY
    portfolio_id,
    portfolio_name;

-- ============================================================
-- SECTION 15: Sector concentration metrics
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,

    COUNT(*) AS NumberOfSectors,

    MAX(SectorEquityWeight)
        AS LargestSectorWeight,

    SUM(POWER(SectorEquityWeight, 2))
        AS SectorHHI,

    1.0 /
    NULLIF(SUM(POWER(SectorEquityWeight, 2)), 0)
        AS EffectiveNumberOfSectors

INTO #SectorConcentration

FROM #SectorExposure

GROUP BY
    portfolio_id,
    portfolio_name;

-- ============================================================
-- SECTION 16: Consolidated concentration summary
-- ============================================================

SELECT
    s.portfolio_id,
    s.portfolio_name,
    s.NumberOfHoldings,
    c.NumberOfSectors,
    s.LargestHoldingWeight,
    s.Top5Weight,
    s.Top10Weight,
    s.SecurityHHI,
    s.EffectiveNumberOfHoldings,
    c.LargestSectorWeight,
    c.SectorHHI,
    c.EffectiveNumberOfSectors,

    CASE
        WHEN s.SecurityHHI >= 0.15
            THEN 'High Concentration'

        WHEN s.SecurityHHI >= 0.05
            THEN 'Moderate Concentration'

        ELSE 'Low Concentration'
    END AS SecurityConcentrationCategory,

    CASE
        WHEN c.LargestSectorWeight >= 0.50
            THEN 'High Sector Concentration'

        WHEN c.LargestSectorWeight >= 0.25
            THEN 'Moderate Sector Concentration'

        ELSE 'Low Sector Concentration'
    END AS SectorConcentrationCategory

INTO #ConcentrationSummary

FROM #SecurityConcentration AS s

INNER JOIN #SectorConcentration AS c
    ON s.portfolio_id = c.portfolio_id;

-- ============================================================
-- SECTION 17: Portfolio diversification leaderboard
-- ============================================================

SELECT
    DENSE_RANK() OVER
    (
        ORDER BY SecurityHHI ASC
    ) AS DiversificationRank,

    portfolio_name,
    NumberOfHoldings,
    NumberOfSectors,

    CAST(
        LargestHoldingWeight * 100
        AS DECIMAL(12,4)
    ) AS LargestHoldingPct,

    CAST(
        Top5Weight * 100
        AS DECIMAL(12,4)
    ) AS Top5HoldingsPct,

    CAST(
        Top10Weight * 100
        AS DECIMAL(12,4)
    ) AS Top10HoldingsPct,

    CAST(
        SecurityHHI
        AS DECIMAL(12,6)
    ) AS SecurityHHI,

    CAST(
        EffectiveNumberOfHoldings
        AS DECIMAL(12,2)
    ) AS EffectiveHoldings,

    CAST(
        LargestSectorWeight * 100
        AS DECIMAL(12,4)
    ) AS LargestSectorPct,

    CAST(
        SectorHHI
        AS DECIMAL(12,6)
    ) AS SectorHHI,

    CAST(
        EffectiveNumberOfSectors
        AS DECIMAL(12,2)
    ) AS EffectiveSectors,

    SecurityConcentrationCategory,
    SectorConcentrationCategory

FROM #ConcentrationSummary

ORDER BY DiversificationRank;

-- ============================================================
-- SECTION 18: Illustrative concentration limit monitoring
-- ============================================================

SELECT
    portfolio_name,
    ticker,
    sector,
    MarketValue,

    CAST(
        EquityWeight * 100
        AS DECIMAL(12,4)
    ) AS EquityWeightPct,

    'Single security exceeds 10% of equity'
        AS RiskFlag

FROM #SecurityExposure

WHERE EquityWeight > 0.10

ORDER BY EquityWeight DESC;

SELECT
    portfolio_name,
    sector,
    SectorMarketValue,

    CAST(
        SectorEquityWeight * 100
        AS DECIMAL(12,4)
    ) AS SectorWeightPct,

    'Sector exceeds 35% of equity'
        AS RiskFlag

FROM #SectorExposure

WHERE SectorEquityWeight > 0.35

ORDER BY SectorEquityWeight DESC;

-- ============================================================
-- SECTION 19: Aggregate exposure across all portfolios
-- ============================================================

SELECT
    sector,

    COUNT(DISTINCT security_id)
        AS UniqueSecurities,

    SUM(MarketValue)
        AS TotalSectorMarketValue,

    CAST(
        100.0 * SUM(MarketValue) /
        NULLIF(
            (SELECT SUM(MarketValue)
             FROM #PositionValues), 0
        )
        AS DECIMAL(12,4)
    ) AS AggregateEquityExposurePct

FROM #PositionValues

GROUP BY sector

ORDER BY TotalSectorMarketValue DESC;

-- ============================================================
-- SECTION 20: Portfolio weight reconciliation
-- ============================================================

SELECT
    n.portfolio_name,

    CAST(
        SUM(s.EquityWeight) * 100
        AS DECIMAL(12,6)
    ) AS TotalEquityWeightPct,

    CAST(
        SUM(s.NAVWeight) * 100
        AS DECIMAL(12,6)
    ) AS EquityNAVWeightPct,

    CAST(
        100.0 * n.EndingCash /
        NULLIF(n.NetAssetValue, 0)
        AS DECIMAL(12,6)
    ) AS CashNAVWeightPct,

    CAST(
        (
            SUM(s.NAVWeight) +
            CAST(n.EndingCash AS FLOAT) /
            NULLIF(CAST(n.NetAssetValue AS FLOAT), 0)
        ) * 100
        AS DECIMAL(12,6)
    ) AS TotalNAVWeightPct

FROM #PortfolioNAV AS n

INNER JOIN #SecurityExposure AS s
    ON n.portfolio_id = s.portfolio_id

GROUP BY
    n.portfolio_id,
    n.portfolio_name,
    n.EndingCash,
    n.NetAssetValue

ORDER BY n.portfolio_id;

-- ============================================================
-- SECTION 21: Validation checks
-- ============================================================

IF (SELECT COUNT(*) FROM #PositionValues) <> 205
BEGIN
    THROW 50402, 'Open position count failed.', 1;
END;

IF (SELECT SUM(EndingQuantity)
    FROM #EndingHoldings) <> 53513
BEGIN
    THROW 50403, 'Remaining unit count failed.', 1;
END;

IF (SELECT COUNT(*) FROM #PortfolioNAV) <> 5
BEGIN
    THROW 50404, 'Portfolio count failed.', 1;
END;

IF (SELECT SUM(EndingCash)
    FROM #PortfolioNAV) <> 3246638.75
BEGIN
    THROW 50405, 'Ending cash reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #PortfolioNAV
    WHERE NetAssetValue <= 0
       OR EquityMarketValue <= 0
       OR EndingCash < 0
)
BEGIN
    THROW 50406, 'Invalid portfolio valuation.', 1;
END;

IF EXISTS
(
    SELECT portfolio_id
    FROM #SecurityExposure
    GROUP BY portfolio_id
    HAVING ABS(SUM(EquityWeight) - 1.0) > 0.000001
)
BEGIN
    THROW 50407, 'Security weight reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT portfolio_id
    FROM #SectorExposure
    GROUP BY portfolio_id
    HAVING ABS(SUM(SectorEquityWeight) - 1.0) > 0.000001
)
BEGIN
    THROW 50408, 'Sector weight reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT n.portfolio_id
    FROM #PortfolioNAV AS n

    INNER JOIN #SecurityExposure AS s
        ON n.portfolio_id = s.portfolio_id

    GROUP BY
        n.portfolio_id,
        n.EndingCash,
        n.NetAssetValue

    HAVING ABS(
        SUM(s.NAVWeight) +
        CAST(n.EndingCash AS FLOAT) /
        NULLIF(CAST(n.NetAssetValue AS FLOAT), 0)
        - 1.0
    ) > 0.000001
)
BEGIN
    THROW 50409, 'Total NAV weight reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #ConcentrationSummary
    WHERE SecurityHHI <= 0
       OR SecurityHHI > 1.000001
       OR SectorHHI <= 0
       OR SectorHHI > 1.000001
       OR EffectiveNumberOfHoldings >
          NumberOfHoldings + 0.000001
       OR EffectiveNumberOfSectors >
          NumberOfSectors + 0.000001
       OR Top5Weight > Top10Weight + 0.000001
       OR Top10Weight > 1.000001
)
BEGIN
    THROW 50410, 'Concentration metric integrity failed.', 1;
END;

-- ============================================================
-- SECTION 22: Ending NAV reconciliation
-- ============================================================

DECLARE @ActualEndingNAV DECIMAL(28,2);

SELECT
    @ActualEndingNAV = SUM(NetAssetValue)
FROM #PortfolioNAV;

SELECT
    @ValuationDate AS ValuationDate,

    CAST(9931138.77 AS DECIMAL(28,2))
        AS ExpectedEndingNAV,

    @ActualEndingNAV AS ActualEndingNAV,

    @ActualEndingNAV - 9931138.77
        AS NAVDifference;

IF @ActualEndingNAV IS NULL
   OR ABS(@ActualEndingNAV - 9931138.77) > 1.03
BEGIN
    THROW 50411, 'Ending NAV reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 23: Final validation report
-- ============================================================

SELECT 'Negative holdings' AS ValidationCheck,
       'PASS' AS Status

UNION ALL
SELECT 'Market price availability', 'PASS'

UNION ALL
SELECT 'Open position count', 'PASS'

UNION ALL
SELECT 'Remaining unit count', 'PASS'

UNION ALL
SELECT 'Portfolio count', 'PASS'

UNION ALL
SELECT 'Ending cash reconciliation', 'PASS'

UNION ALL
SELECT 'Portfolio valuation integrity', 'PASS'

UNION ALL
SELECT 'Security weight reconciliation', 'PASS'

UNION ALL
SELECT 'Sector weight reconciliation', 'PASS'

UNION ALL
SELECT 'Total NAV weight reconciliation', 'PASS'

UNION ALL
SELECT 'Concentration metric integrity', 'PASS'

UNION ALL
SELECT 'Ending NAV reconciliation', 'PASS';

-- ============================================================
-- SECTION 24: Completion messages
-- ============================================================

PRINT 'SECTOR EXPOSURE ANALYSIS COMPLETED.';
PRINT 'PORTFOLIO CONCENTRATION ANALYSIS COMPLETED.';
PRINT 'ALL CONCENTRATION VALIDATION CHECKS PASSED.';

GO