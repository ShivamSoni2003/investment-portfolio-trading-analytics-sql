-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 31: Portfolio Fundamental Risk Exposure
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
-- SECTION 2: Remove temporary tables
-- ============================================================

DROP TABLE IF EXISTS #FinancialStatements;
DROP TABLE IF EXISTS #LatestStatements;
DROP TABLE IF EXISTS #RiskRatios;
DROP TABLE IF EXISTS #ComponentScores;
DROP TABLE IF EXISTS #FinancialHealth;
DROP TABLE IF EXISTS #EndingPositions;
DROP TABLE IF EXISTS #PortfolioCash;
DROP TABLE IF EXISTS #HoldingExposure;
DROP TABLE IF EXISTS #PortfolioExposure;
DROP TABLE IF EXISTS #PortfolioRiskSummary;

-- ============================================================
-- SECTION 3: Reconstruct available financial statements
-- ============================================================

SELECT
    f.security_id,
    s.ticker,
    s.sector,
    f.cik,
    f.fiscal_period_end,

    MAX(f.filing_date) AS LatestFilingDate,

    COUNT(DISTINCT f.metric) AS AvailableMetrics,

    MAX(CASE WHEN f.metric = 'revenue'
        THEN f.value_usd END) AS Revenue,

    MAX(CASE WHEN f.metric = 'net_income'
        THEN f.value_usd END) AS NetIncome,

    MAX(CASE WHEN f.metric = 'operating_income'
        THEN f.value_usd END) AS OperatingIncome,

    MAX(CASE WHEN f.metric = 'interest_expense'
        THEN f.value_usd END) AS InterestExpense,

    MAX(CASE WHEN f.metric = 'total_assets'
        THEN f.value_usd END) AS TotalAssets,

    MAX(CASE WHEN f.metric = 'total_liabilities'
        THEN f.value_usd END) AS TotalLiabilities,

    MAX(CASE WHEN f.metric = 'current_assets'
        THEN f.value_usd END) AS CurrentAssets,

    MAX(CASE WHEN f.metric = 'current_liabilities'
        THEN f.value_usd END) AS CurrentLiabilities,

    MAX(CASE WHEN f.metric = 'operating_cash_flow'
        THEN f.value_usd END) AS OperatingCashFlow,

    MAX(CASE WHEN f.metric = 'capital_expenditures'
        THEN f.value_usd END) AS CapitalExpenditures

INTO #FinancialStatements

FROM dbo.CompanyFundamentals AS f

INNER JOIN dbo.Securities AS s
    ON f.security_id = s.security_id

WHERE f.filing_date <= @ValuationDate
  AND f.fiscal_period_end <= @ValuationDate

GROUP BY
    f.security_id,
    s.ticker,
    s.sector,
    f.cik,
    f.fiscal_period_end;

-- ============================================================
-- SECTION 4: Select latest available financial statements
-- ============================================================

;WITH RankedStatements AS
(
    SELECT
        *,

        ROW_NUMBER() OVER
        (
            PARTITION BY security_id
            ORDER BY
                fiscal_period_end DESC,
                LatestFilingDate DESC,
                cik
        ) AS StatementRank

    FROM #FinancialStatements
)

SELECT *
INTO #LatestStatements

FROM RankedStatements

WHERE StatementRank = 1;

-- ============================================================
-- SECTION 5: Calculate financial ratios
-- ============================================================

SELECT
    *,

    CASE WHEN Revenue > 0
        THEN CAST(NetIncome AS FLOAT)
             / Revenue * 100
    END AS NetProfitMarginPct,

    CASE WHEN CurrentLiabilities > 0
        THEN CAST(CurrentAssets AS FLOAT)
             / CurrentLiabilities
    END AS CurrentRatio,

    CASE WHEN TotalAssets > 0
        THEN CAST(TotalLiabilities AS FLOAT)
             / TotalAssets * 100
    END AS LiabilitiesToAssetsPct,

    CASE WHEN InterestExpense > 0
        THEN CAST(OperatingIncome AS FLOAT)
             / InterestExpense
    END AS InterestCoverageRatio,

    CASE WHEN Revenue > 0
              AND CapitalExpenditures >= 0
        THEN CAST(
            OperatingCashFlow -
            CapitalExpenditures AS FLOAT
        ) / Revenue * 100
    END AS FreeCashFlowMarginPct

INTO #RiskRatios

FROM #LatestStatements;

-- ============================================================
-- SECTION 6: Calculate component scores
-- ============================================================

SELECT
    *,

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN NetProfitMarginPct IS NULL THEN NULL
        WHEN NetProfitMarginPct >= 15 THEN 20
        WHEN NetProfitMarginPct >= 10 THEN 15
        WHEN NetProfitMarginPct >= 5 THEN 10
        WHEN NetProfitMarginPct >= 0 THEN 5
        ELSE 0
    END AS ProfitabilityScore,

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN CurrentRatio IS NULL THEN NULL
        WHEN CurrentRatio >= 2 THEN 20
        WHEN CurrentRatio >= 1.5 THEN 15
        WHEN CurrentRatio >= 1 THEN 10
        WHEN CurrentRatio >= 0.75 THEN 5
        ELSE 0
    END AS LiquidityScore,

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN LiabilitiesToAssetsPct IS NULL THEN NULL
        WHEN LiabilitiesToAssetsPct <= 40 THEN 20
        WHEN LiabilitiesToAssetsPct <= 60 THEN 15
        WHEN LiabilitiesToAssetsPct <= 75 THEN 10
        WHEN LiabilitiesToAssetsPct <= 90 THEN 5
        ELSE 0
    END AS LeverageScore,

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN InterestCoverageRatio IS NULL THEN NULL
        WHEN InterestCoverageRatio >= 8 THEN 20
        WHEN InterestCoverageRatio >= 5 THEN 15
        WHEN InterestCoverageRatio >= 3 THEN 10
        WHEN InterestCoverageRatio >= 1 THEN 5
        ELSE 0
    END AS InterestCoverageScore,

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN FreeCashFlowMarginPct IS NULL THEN NULL
        WHEN FreeCashFlowMarginPct >= 15 THEN 20
        WHEN FreeCashFlowMarginPct >= 10 THEN 15
        WHEN FreeCashFlowMarginPct >= 5 THEN 10
        WHEN FreeCashFlowMarginPct >= 0 THEN 5
        ELSE 0
    END AS CashFlowScore

INTO #ComponentScores

FROM #RiskRatios;

-- ============================================================
-- SECTION 7: Calculate composite financial health
-- ============================================================

;WITH ScoreAvailability AS
(
    SELECT
        *,

        CASE WHEN ProfitabilityScore IS NOT NULL
             THEN 1 ELSE 0 END

        + CASE WHEN LiquidityScore IS NOT NULL
               THEN 1 ELSE 0 END

        + CASE WHEN LeverageScore IS NOT NULL
               THEN 1 ELSE 0 END

        + CASE WHEN InterestCoverageScore IS NOT NULL
               THEN 1 ELSE 0 END

        + CASE WHEN CashFlowScore IS NOT NULL
               THEN 1 ELSE 0 END

            AS AvailableRiskDimensions,

        COALESCE(ProfitabilityScore, 0)
        + COALESCE(LiquidityScore, 0)
        + COALESCE(LeverageScore, 0)
        + COALESCE(InterestCoverageScore, 0)
        + COALESCE(CashFlowScore, 0)

            AS RawScore

    FROM #ComponentScores
),

NormalizedScores AS
(
    SELECT
        *,

        CASE
            WHEN sector = 'Financials' THEN NULL
            WHEN AvailableRiskDimensions < 4 THEN NULL

            ELSE CAST(
                100.0 * RawScore /
                NULLIF(AvailableRiskDimensions * 20, 0)
                AS DECIMAL(10, 2)
            )
        END AS FinancialHealthScore

    FROM ScoreAvailability
)

SELECT
    *,

    CASE
        WHEN sector = 'Financials'
            THEN 'Sector-specific review'

        WHEN FinancialHealthScore IS NULL
            THEN 'Insufficient data'

        WHEN FinancialHealthScore >= 80
            THEN 'Strong financial health'

        WHEN FinancialHealthScore >= 60
            THEN 'Stable financial health'

        WHEN FinancialHealthScore >= 40
            THEN 'Moderate financial risk'

        WHEN FinancialHealthScore >= 20
            THEN 'Elevated financial risk'

        ELSE 'High financial risk'

    END AS RiskClassification

INTO #FinancialHealth

FROM NormalizedScores;

-- ============================================================
-- SECTION 8: Reconstruct ending portfolio holdings
-- ============================================================

SELECT
    portfolio_id,
    security_id,

    SUM(
        CASE
            WHEN side = 'BUY' THEN quantity
            WHEN side = 'SELL' THEN -quantity
            ELSE 0
        END
    ) AS EndingQuantity

INTO #EndingPositions

FROM dbo.Trades

WHERE trade_date <= @ValuationDate

GROUP BY
    portfolio_id,
    security_id;

-- Validate long-only positions

IF EXISTS
(
    SELECT 1
    FROM #EndingPositions
    WHERE EndingQuantity < 0
)
BEGIN
    THROW 50700, 'Negative ending position detected.', 1;
END;

DELETE FROM #EndingPositions
WHERE EndingQuantity = 0;

-- ============================================================
-- SECTION 9: Reconstruct portfolio cash
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.initial_capital,

    CAST(
        p.initial_capital +
        COALESCE(SUM(t.net_cash_flow), 0)
        AS DECIMAL(19, 2)
    ) AS EndingCash

INTO #PortfolioCash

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
-- SECTION 10: Connect holdings with financial health
-- ============================================================

SELECT
    e.portfolio_id,
    p.portfolio_name,
    e.security_id,
    s.ticker,
    s.sector,
    e.EndingQuantity,

    m.close_price AS ValuationPrice,

    CAST(
        e.EndingQuantity * m.close_price
        AS DECIMAL(19, 2)
    ) AS MarketValue,

    f.fiscal_period_end,
    f.LatestFilingDate,
    f.AvailableRiskDimensions,
    f.FinancialHealthScore,

    CASE
        WHEN s.sector = 'Financials'
            THEN 'Sector-specific review'

        ELSE COALESCE(
            f.RiskClassification,
            'Insufficient data'
        )
    END AS RiskClassification

INTO #HoldingExposure

FROM #EndingPositions AS e

INNER JOIN dbo.Portfolios AS p
    ON e.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON e.security_id = s.security_id

LEFT JOIN dbo.MarketPrices AS m
    ON e.security_id = m.security_id
    AND m.trade_date = @ValuationDate

LEFT JOIN #FinancialHealth AS f
    ON e.security_id = f.security_id;

-- Validate market price coverage

IF EXISTS
(
    SELECT 1
    FROM #HoldingExposure
    WHERE ValuationPrice IS NULL
       OR ValuationPrice <= 0
)
BEGIN
    THROW 50701, 'Missing or invalid valuation price.', 1;
END;

-- ============================================================
-- SECTION 11: Calculate portfolio market values
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.initial_capital,
    p.EndingCash,

    COUNT(h.security_id) AS OpenPositions,

    COALESCE(SUM(h.MarketValue), 0)
        AS EquityMarketValue,

    p.EndingCash +
        COALESCE(SUM(h.MarketValue), 0)
        AS NetAssetValue

INTO #PortfolioExposure

FROM #PortfolioCash AS p

LEFT JOIN #HoldingExposure AS h
    ON p.portfolio_id = h.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.initial_capital,
    p.EndingCash;

-- ============================================================
-- SECTION 12: Calculate weighted fundamental risk
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.EndingCash,
    p.OpenPositions,
    p.EquityMarketValue,
    p.NetAssetValue,

    SUM(
        CASE WHEN h.FinancialHealthScore IS NOT NULL
             THEN h.MarketValue ELSE 0 END
    ) AS ScoredMarketValue,

    SUM(
        CASE WHEN h.RiskClassification =
                  'Insufficient data'
             THEN h.MarketValue ELSE 0 END
    ) AS InsufficientDataMarketValue,

    SUM(
        CASE WHEN h.RiskClassification =
                  'Sector-specific review'
             THEN h.MarketValue ELSE 0 END
    ) AS FinancialSectorMarketValue,

    SUM(
        CASE WHEN h.RiskClassification IN
        (
            'Elevated financial risk',
            'High financial risk'
        )
        THEN h.MarketValue ELSE 0 END
    ) AS ElevatedRiskMarketValue,

    CAST(
        SUM(
            CASE WHEN h.FinancialHealthScore IS NOT NULL
                 THEN h.MarketValue *
                      h.FinancialHealthScore
                 ELSE 0 END
        )
        /
        NULLIF(
            SUM(
                CASE
                    WHEN h.FinancialHealthScore IS NOT NULL
                    THEN h.MarketValue
                    ELSE 0
                END
            ), 0
        )
        AS DECIMAL(10, 2)
    ) AS WeightedFinancialHealthScore

INTO #PortfolioRiskSummary

FROM #PortfolioExposure AS p

LEFT JOIN #HoldingExposure AS h
    ON p.portfolio_id = h.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    p.risk_profile,
    p.EndingCash,
    p.OpenPositions,
    p.EquityMarketValue,
    p.NetAssetValue;

-- ============================================================
-- SECTION 13: Portfolio fundamental risk dashboard
-- ============================================================

SELECT
    portfolio_name,
    strategy,
    risk_profile,
    OpenPositions,
    NetAssetValue,
    EquityMarketValue,
    ScoredMarketValue,
    WeightedFinancialHealthScore,

    CAST(
        100.0 * ScoredMarketValue /
        NULLIF(EquityMarketValue, 0)
        AS DECIMAL(10, 4)
    ) AS ScoredEquityCoveragePct,

    CAST(
        100.0 * InsufficientDataMarketValue /
        NULLIF(EquityMarketValue, 0)
        AS DECIMAL(10, 4)
    ) AS InsufficientDataEquityPct,

    CAST(
        100.0 * FinancialSectorMarketValue /
        NULLIF(EquityMarketValue, 0)
        AS DECIMAL(10, 4)
    ) AS FinancialSectorEquityPct,

    CAST(
        100.0 * ElevatedRiskMarketValue /
        NULLIF(NetAssetValue, 0)
        AS DECIMAL(10, 4)
    ) AS ElevatedRiskNAVPct,

    CAST(
        100.0 * EndingCash /
        NULLIF(NetAssetValue, 0)
        AS DECIMAL(10, 4)
    ) AS CashAllocationPct

FROM #PortfolioRiskSummary

ORDER BY WeightedFinancialHealthScore DESC;

-- ============================================================
-- SECTION 14: Overall portfolio fundamental risk
-- ============================================================

SELECT
    @ValuationDate AS ValuationDate,

    COUNT(*) AS TotalPortfolios,

    SUM(OpenPositions) AS TotalOpenPositions,

    SUM(NetAssetValue) AS TotalNetAssetValue,

    SUM(EquityMarketValue) AS TotalEquityMarketValue,

    SUM(ScoredMarketValue) AS TotalScoredMarketValue,

    CAST(
        100.0 * SUM(ScoredMarketValue) /
        NULLIF(SUM(EquityMarketValue), 0)
        AS DECIMAL(10, 4)
    ) AS OverallScoredCoveragePct,

    CAST(
        (
            SELECT SUM(
                MarketValue * FinancialHealthScore
            )
            FROM #HoldingExposure
            WHERE FinancialHealthScore IS NOT NULL
        )
        / NULLIF(SUM(ScoredMarketValue), 0)
        AS DECIMAL(10, 2)
    ) AS OverallWeightedFinancialHealthScore

FROM #PortfolioRiskSummary;

-- ============================================================
-- SECTION 15: Risk classification exposure
-- ============================================================

SELECT
    h.portfolio_name,
    h.RiskClassification,

    COUNT(*) AS NumberOfHoldings,

    SUM(h.MarketValue) AS ExposureMarketValue,

    CAST(
        100.0 * SUM(h.MarketValue) /
        NULLIF(p.EquityMarketValue, 0)
        AS DECIMAL(10, 4)
    ) AS EquityExposurePct,

    CAST(
        100.0 * SUM(h.MarketValue) /
        NULLIF(p.NetAssetValue, 0)
        AS DECIMAL(10, 4)
    ) AS NAVExposurePct

FROM #HoldingExposure AS h

INNER JOIN #PortfolioExposure AS p
    ON h.portfolio_id = p.portfolio_id

GROUP BY
    h.portfolio_name,
    h.RiskClassification,
    p.EquityMarketValue,
    p.NetAssetValue

ORDER BY
    h.portfolio_name,
    ExposureMarketValue DESC;

-- ============================================================
-- SECTION 16: Individual holding risk exposure
-- ============================================================

SELECT
    h.portfolio_name,
    h.ticker,
    h.sector,
    h.EndingQuantity,
    h.ValuationPrice,
    h.MarketValue,
    h.fiscal_period_end,
    h.LatestFilingDate,
    h.AvailableRiskDimensions,
    h.FinancialHealthScore,
    h.RiskClassification,

    CAST(
        100.0 * h.MarketValue /
        NULLIF(p.NetAssetValue, 0)
        AS DECIMAL(10, 4)
    ) AS NAVWeightPct

FROM #HoldingExposure AS h

INNER JOIN #PortfolioExposure AS p
    ON h.portfolio_id = p.portfolio_id

ORDER BY
    h.portfolio_name,
    h.MarketValue DESC;

-- ============================================================
-- SECTION 17: Elevated financial risk holdings
-- ============================================================

SELECT
    h.portfolio_name,
    h.ticker,
    h.sector,
    h.MarketValue,
    h.FinancialHealthScore,
    h.RiskClassification,

    CAST(
        100.0 * h.MarketValue /
        NULLIF(p.NetAssetValue, 0)
        AS DECIMAL(10, 4)
    ) AS NAVWeightPct

FROM #HoldingExposure AS h

INNER JOIN #PortfolioExposure AS p
    ON h.portfolio_id = p.portfolio_id

WHERE h.RiskClassification IN
(
    'Elevated financial risk',
    'High financial risk'
)

ORDER BY
    h.FinancialHealthScore,
    h.MarketValue DESC;

-- ============================================================
-- SECTION 18: Holdings requiring additional review
-- ============================================================

SELECT
    portfolio_name,
    ticker,
    sector,
    MarketValue,
    fiscal_period_end,
    AvailableRiskDimensions,
    RiskClassification

FROM #HoldingExposure

WHERE FinancialHealthScore IS NULL

ORDER BY MarketValue DESC;

-- ============================================================
-- SECTION 19: Sector fundamental risk exposure
-- ============================================================

SELECT
    portfolio_name,
    sector,

    COUNT(*) AS NumberOfHoldings,

    SUM(MarketValue) AS SectorMarketValue,

    SUM(
        CASE WHEN FinancialHealthScore IS NOT NULL
             THEN MarketValue ELSE 0 END
    ) AS ScoredMarketValue,

    CAST(
        SUM(
            CASE WHEN FinancialHealthScore IS NOT NULL
                 THEN MarketValue * FinancialHealthScore
                 ELSE 0 END
        )
        /
        NULLIF(
            SUM(
                CASE WHEN FinancialHealthScore IS NOT NULL
                     THEN MarketValue ELSE 0 END
            ), 0
        )
        AS DECIMAL(10, 2)
    ) AS WeightedSectorFinancialHealthScore

FROM #HoldingExposure

GROUP BY
    portfolio_name,
    sector

ORDER BY
    portfolio_name,
    SectorMarketValue DESC;

-- ============================================================
-- SECTION 20: Validation checks
-- ============================================================

-- Check 1: Portfolio count

IF (SELECT COUNT(*) FROM #PortfolioRiskSummary) <> 5
BEGIN
    THROW 50702, 'Portfolio count failed.', 1;
END;

-- Check 2: Open position count

IF (SELECT COUNT(*) FROM #HoldingExposure) <> 205
BEGIN
    THROW 50703, 'Open position count failed.', 1;
END;

-- Check 3: Remaining units

IF
(
    SELECT SUM(EndingQuantity)
    FROM #HoldingExposure
) <> 53513
BEGIN
    THROW 50704, 'Remaining unit count failed.', 1;
END;

-- Check 4: Ending cash reconciliation

IF ABS(
    (SELECT SUM(EndingCash) FROM #PortfolioExposure)
    - 3246638.75
) > 0.01
BEGIN
    THROW 50705, 'Ending cash reconciliation failed.', 1;
END;

-- Check 5: Equity market value reconciliation
-- Allow small differences from lot-level rounding.

IF ABS(
    (SELECT SUM(EquityMarketValue)
     FROM #PortfolioExposure)
    - 6684500.02
) > 5.00
BEGIN
    THROW 50706, 'Equity market value failed.', 1;
END;

-- Check 6: Total NAV reconciliation

IF ABS(
    (SELECT SUM(NetAssetValue)
     FROM #PortfolioExposure)
    - 9931138.77
) > 5.00
BEGIN
    THROW 50707, 'NAV reconciliation failed.', 1;
END;

-- Check 7: No future financial information

IF EXISTS
(
    SELECT 1
    FROM #HoldingExposure
    WHERE LatestFilingDate > @ValuationDate
       OR fiscal_period_end > @ValuationDate
)
BEGIN
    THROW 50708, 'Information cutoff failed.', 1;
END;

-- Check 8: Weighted score boundaries

IF EXISTS
(
    SELECT 1
    FROM #PortfolioRiskSummary
    WHERE WeightedFinancialHealthScore < 0
       OR WeightedFinancialHealthScore > 100
)
BEGIN
    THROW 50709, 'Weighted score range failed.', 1;
END;

-- Check 9: Exposure classification reconciliation

IF EXISTS
(
    SELECT 1
    FROM #PortfolioRiskSummary

    WHERE ABS(
        EquityMarketValue
        - ScoredMarketValue
        - InsufficientDataMarketValue
        - FinancialSectorMarketValue
    ) > 0.01
)
BEGIN
    THROW 50710, 'Exposure reconciliation failed.', 1;
END;

-- Check 10: Financial sector exclusion

IF EXISTS
(
    SELECT 1
    FROM #HoldingExposure
    WHERE sector = 'Financials'
      AND FinancialHealthScore IS NOT NULL
)
BEGIN
    THROW 50711, 'Financial sector exclusion failed.', 1;
END;

-- Check 11: Duplicate holding records

IF EXISTS
(
    SELECT
        portfolio_id,
        security_id

    FROM #HoldingExposure

    GROUP BY
        portfolio_id,
        security_id

    HAVING COUNT(*) > 1
)
BEGIN
    THROW 50712, 'Duplicate holding records detected.', 1;
END;

-- Check 12: Score coverage requirement

IF EXISTS
(
    SELECT 1
    FROM #HoldingExposure
    WHERE FinancialHealthScore IS NOT NULL
      AND (
          AvailableRiskDimensions < 4
          OR AvailableRiskDimensions IS NULL
      )
)
BEGIN
    THROW 50713, 'Score coverage validation failed.', 1;
END;

-- Check 13: Elevated risk exposure boundaries

IF EXISTS
(
    SELECT 1
    FROM #PortfolioRiskSummary
    WHERE ElevatedRiskMarketValue < 0
       OR ElevatedRiskMarketValue > ScoredMarketValue
)
BEGIN
    THROW 50714, 'Elevated risk exposure failed.', 1;
END;

-- ============================================================
-- SECTION 21: Final validation report
-- ============================================================

SELECT 'Portfolio count' AS ValidationCheck,
       'PASS' AS Status

UNION ALL
SELECT 'Open position count', 'PASS'

UNION ALL
SELECT 'Remaining units', 'PASS'

UNION ALL
SELECT 'Ending cash reconciliation', 'PASS'

UNION ALL
SELECT 'Equity market value reconciliation', 'PASS'

UNION ALL
SELECT 'NAV reconciliation', 'PASS'

UNION ALL
SELECT 'Financial information cutoff', 'PASS'

UNION ALL
SELECT 'Weighted score boundaries', 'PASS'

UNION ALL
SELECT 'Exposure classification reconciliation', 'PASS'

UNION ALL
SELECT 'Financial sector exclusion', 'PASS'

UNION ALL
SELECT 'Duplicate holding validation', 'PASS'

UNION ALL
SELECT 'Score coverage requirement', 'PASS'

UNION ALL
SELECT 'Elevated risk exposure boundaries', 'PASS';

-- ============================================================
-- SECTION 22: Completion messages
-- ============================================================

PRINT 'PORTFOLIO FUNDAMENTAL RISK EXPOSURE COMPLETED.';
PRINT 'ALL FUNDAMENTAL EXPOSURE VALIDATION CHECKS PASSED.';

GO