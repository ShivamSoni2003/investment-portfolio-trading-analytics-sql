-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 30: Corporate Financial Health and Credit Risk
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

-- ============================================================
-- SECTION 1: Analysis parameters
-- ============================================================

DECLARE @InformationCutoff DATE = '20261220';

-- ============================================================
-- SECTION 2: Remove temporary tables
-- ============================================================

DROP TABLE IF EXISTS #FinancialStatements;
DROP TABLE IF EXISTS #LatestStatements;
DROP TABLE IF EXISTS #RiskRatios;
DROP TABLE IF EXISTS #ComponentScores;
DROP TABLE IF EXISTS #CompositeScores;
DROP TABLE IF EXISTS #CreditRiskScreen;

-- ============================================================
-- SECTION 3: Reconstruct financial statements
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

    MAX(CASE WHEN f.metric = 'stockholders_equity'
        THEN f.value_usd END) AS StockholdersEquity,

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

WHERE f.filing_date <= @InformationCutoff

GROUP BY
    f.security_id,
    s.ticker,
    s.sector,
    f.cik,
    f.fiscal_period_end;

-- ============================================================
-- SECTION 4: Select latest available company statements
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
-- SECTION 5: Calculate credit risk ratios
-- ============================================================

SELECT
    *,

    CASE WHEN Revenue > 0
        THEN CAST(NetIncome AS FLOAT) /
             Revenue * 100
    END AS NetProfitMarginPct,

    CASE WHEN CurrentLiabilities > 0
        THEN CAST(CurrentAssets AS FLOAT) /
             CurrentLiabilities
    END AS CurrentRatio,

    CASE WHEN TotalAssets > 0
        THEN CAST(TotalLiabilities AS FLOAT) /
             TotalAssets * 100
    END AS LiabilitiesToAssetsPct,

    CASE WHEN InterestExpense > 0
        THEN CAST(OperatingIncome AS FLOAT) /
             InterestExpense
    END AS InterestCoverageRatio,

    CASE WHEN CapitalExpenditures >= 0
        THEN OperatingCashFlow -
             CapitalExpenditures
    END AS FreeCashFlow,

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
-- SECTION 6: Calculate individual component scores
-- ============================================================

SELECT
    *,

    -- Profitability score

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN NetProfitMarginPct IS NULL THEN NULL
        WHEN NetProfitMarginPct >= 15 THEN 20
        WHEN NetProfitMarginPct >= 10 THEN 15
        WHEN NetProfitMarginPct >= 5 THEN 10
        WHEN NetProfitMarginPct >= 0 THEN 5
        ELSE 0
    END AS ProfitabilityScore,

    -- Liquidity score

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN CurrentRatio IS NULL THEN NULL
        WHEN CurrentRatio >= 2 THEN 20
        WHEN CurrentRatio >= 1.5 THEN 15
        WHEN CurrentRatio >= 1 THEN 10
        WHEN CurrentRatio >= 0.75 THEN 5
        ELSE 0
    END AS LiquidityScore,

    -- Financial leverage score

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN LiabilitiesToAssetsPct IS NULL THEN NULL
        WHEN LiabilitiesToAssetsPct <= 40 THEN 20
        WHEN LiabilitiesToAssetsPct <= 60 THEN 15
        WHEN LiabilitiesToAssetsPct <= 75 THEN 10
        WHEN LiabilitiesToAssetsPct <= 90 THEN 5
        ELSE 0
    END AS LeverageScore,

    -- Interest coverage score

    CASE
        WHEN sector = 'Financials' THEN NULL
        WHEN InterestCoverageRatio IS NULL THEN NULL
        WHEN InterestCoverageRatio >= 8 THEN 20
        WHEN InterestCoverageRatio >= 5 THEN 15
        WHEN InterestCoverageRatio >= 3 THEN 10
        WHEN InterestCoverageRatio >= 1 THEN 5
        ELSE 0
    END AS InterestCoverageScore,

    -- Cash flow score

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
-- SECTION 7: Calculate score availability
-- ============================================================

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

        AS RawFinancialHealthScore

INTO #CompositeScores

FROM #ComponentScores;

-- ============================================================
-- SECTION 8: Normalize composite financial health scores
-- ============================================================

;WITH NormalizedScores AS
(
    SELECT
        *,

        AvailableRiskDimensions * 20
            AS MaximumAvailableScore,

        CASE
            WHEN sector = 'Financials'
                THEN NULL

            WHEN AvailableRiskDimensions < 4
                THEN NULL

            ELSE CAST(
                100.0 * RawFinancialHealthScore /
                NULLIF(AvailableRiskDimensions * 20, 0)
                AS DECIMAL(10, 2)
            )

        END AS FinancialHealthScore

    FROM #CompositeScores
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

    END AS RiskClassification,

    CASE
        WHEN sector = 'Financials'
            THEN 'Not applicable'

        WHEN AvailableRiskDimensions = 5
            THEN 'Complete'

        WHEN AvailableRiskDimensions = 4
            THEN 'Partial'

        ELSE 'Insufficient'

    END AS ScoreCoverage

INTO #CreditRiskScreen

FROM NormalizedScores;

-- ============================================================
-- SECTION 9: Corporate credit risk screening results
-- ============================================================

SELECT
    ticker,
    sector,
    cik,
    fiscal_period_end,
    LatestFilingDate,

    ROUND(NetProfitMarginPct, 2)
        AS NetProfitMarginPct,

    ROUND(CurrentRatio, 2)
        AS CurrentRatio,

    ROUND(LiabilitiesToAssetsPct, 2)
        AS LiabilitiesToAssetsPct,

    ROUND(InterestCoverageRatio, 2)
        AS InterestCoverageRatio,

    ROUND(FreeCashFlowMarginPct, 2)
        AS FreeCashFlowMarginPct,

    AvailableRiskDimensions,
    FinancialHealthScore,
    RiskClassification,
    ScoreCoverage

FROM #CreditRiskScreen

ORDER BY
    CASE WHEN FinancialHealthScore IS NULL
         THEN 1 ELSE 0 END,
    FinancialHealthScore DESC,
    ticker;

-- ============================================================
-- SECTION 10: Overall screening summary
-- ============================================================

SELECT
    COUNT(*) AS TotalCompanies,

    COUNT(FinancialHealthScore)
        AS ScoredCompanies,

    SUM(CASE WHEN sector = 'Financials'
             THEN 1 ELSE 0 END)
        AS SectorSpecificReviews,

    SUM(CASE WHEN RiskClassification =
             'Insufficient data'
             THEN 1 ELSE 0 END)
        AS InsufficientDataCompanies,

    ROUND(AVG(FinancialHealthScore), 2)
        AS AverageFinancialHealthScore,

    MIN(FinancialHealthScore)
        AS MinimumFinancialHealthScore,

    MAX(FinancialHealthScore)
        AS MaximumFinancialHealthScore

FROM #CreditRiskScreen;

-- ============================================================
-- SECTION 11: Risk classification distribution
-- ============================================================

SELECT
    RiskClassification,

    COUNT(*) AS NumberOfCompanies,

    CAST(
        COUNT(*) * 100.0 /
        (SELECT COUNT(*) FROM #CreditRiskScreen)
        AS DECIMAL(10, 2)
    ) AS PercentageOfCompanies,

    ROUND(AVG(FinancialHealthScore), 2)
        AS AverageFinancialHealthScore

FROM #CreditRiskScreen

GROUP BY RiskClassification

ORDER BY AverageFinancialHealthScore DESC;

-- ============================================================
-- SECTION 12: Individual risk component scores
-- ============================================================

SELECT
    ticker,
    sector,
    ProfitabilityScore,
    LiquidityScore,
    LeverageScore,
    InterestCoverageScore,
    CashFlowScore,
    RawFinancialHealthScore,
    MaximumAvailableScore,
    FinancialHealthScore,
    RiskClassification

FROM #CreditRiskScreen

ORDER BY FinancialHealthScore DESC;

-- ============================================================
-- SECTION 13: Sector financial health summary
-- ============================================================

SELECT
    sector,

    COUNT(*) AS TotalCompanies,

    COUNT(FinancialHealthScore)
        AS ScoredCompanies,

    ROUND(AVG(FinancialHealthScore), 2)
        AS AverageFinancialHealthScore,

    ROUND(AVG(CAST(ProfitabilityScore AS FLOAT)), 2)
        AS AverageProfitabilityScore,

    ROUND(AVG(CAST(LiquidityScore AS FLOAT)), 2)
        AS AverageLiquidityScore,

    ROUND(AVG(CAST(LeverageScore AS FLOAT)), 2)
        AS AverageLeverageScore,

    ROUND(AVG(CAST(InterestCoverageScore AS FLOAT)), 2)
        AS AverageInterestCoverageScore,

    ROUND(AVG(CAST(CashFlowScore AS FLOAT)), 2)
        AS AverageCashFlowScore

FROM #CreditRiskScreen

GROUP BY sector

ORDER BY AverageFinancialHealthScore DESC;

-- ============================================================
-- SECTION 14: Financial health rankings
-- ============================================================

SELECT TOP 15

    DENSE_RANK() OVER
    (
        ORDER BY FinancialHealthScore DESC
    ) AS FinancialHealthRank,

    ticker,
    sector,
    FinancialHealthScore,
    AvailableRiskDimensions,
    RiskClassification,
    ScoreCoverage

FROM #CreditRiskScreen

WHERE FinancialHealthScore IS NOT NULL

ORDER BY FinancialHealthScore DESC, ticker;

-- ============================================================
-- SECTION 15: Highest financial risk companies
-- ============================================================

SELECT TOP 15

    DENSE_RANK() OVER
    (
        ORDER BY FinancialHealthScore ASC
    ) AS FinancialRiskRank,

    ticker,
    sector,
    FinancialHealthScore,
    AvailableRiskDimensions,
    RiskClassification,
    ScoreCoverage

FROM #CreditRiskScreen

WHERE FinancialHealthScore IS NOT NULL

ORDER BY FinancialHealthScore ASC, ticker;

-- ============================================================
-- SECTION 16: Financial warning indicators
-- ============================================================

SELECT
    ticker,
    sector,
    FinancialHealthScore,
    RiskClassification,

    CASE WHEN NetIncome < 0
         THEN 1 ELSE 0 END
        AS NegativeNetIncomeFlag,

    CASE WHEN StockholdersEquity <= 0
         THEN 1 ELSE 0 END
        AS NonpositiveEquityFlag,

    CASE WHEN CurrentRatio < 1
         THEN 1 ELSE 0 END
        AS LowLiquidityFlag,

    CASE WHEN LiabilitiesToAssetsPct >= 80
         THEN 1 ELSE 0 END
        AS ElevatedLeverageFlag,

    CASE WHEN InterestCoverageRatio < 1
         THEN 1 ELSE 0 END
        AS WeakInterestCoverageFlag,

    CASE WHEN FreeCashFlow < 0
         THEN 1 ELSE 0 END
        AS NegativeFreeCashFlowFlag,

    AvailableRiskDimensions

FROM #CreditRiskScreen

WHERE sector <> 'Financials'

ORDER BY FinancialHealthScore ASC;

-- ============================================================
-- SECTION 17: Financial sector review
-- ============================================================

SELECT
    ticker,
    sector,
    fiscal_period_end,
    TotalAssets,
    TotalLiabilities,
    StockholdersEquity,
    NetIncome,
    OperatingCashFlow,
    RiskClassification

FROM #CreditRiskScreen

WHERE sector = 'Financials'

ORDER BY ticker;

-- ============================================================
-- SECTION 18: Missing data review
-- ============================================================

SELECT
    ticker,
    sector,
    fiscal_period_end,
    AvailableMetrics,
    AvailableRiskDimensions,
    ScoreCoverage,
    RiskClassification,

    CASE WHEN ProfitabilityScore IS NULL
         THEN 'Unavailable' ELSE 'Available' END
        AS ProfitabilityCoverage,

    CASE WHEN LiquidityScore IS NULL
         THEN 'Unavailable' ELSE 'Available' END
        AS LiquidityCoverage,

    CASE WHEN LeverageScore IS NULL
         THEN 'Unavailable' ELSE 'Available' END
        AS LeverageCoverage,

    CASE WHEN InterestCoverageScore IS NULL
         THEN 'Unavailable' ELSE 'Available' END
        AS InterestCoverageCoverage,

    CASE WHEN CashFlowScore IS NULL
         THEN 'Unavailable' ELSE 'Available' END
        AS CashFlowCoverage

FROM #CreditRiskScreen

WHERE AvailableRiskDimensions < 5
  AND sector <> 'Financials'

ORDER BY AvailableRiskDimensions, ticker;

-- ============================================================
-- SECTION 19: Score coverage distribution
-- ============================================================

SELECT
    ScoreCoverage,

    COUNT(*) AS NumberOfCompanies,

    ROUND(AVG(FinancialHealthScore), 2)
        AS AverageFinancialHealthScore

FROM #CreditRiskScreen

GROUP BY ScoreCoverage;

-- ============================================================
-- SECTION 20: Validation checks
-- ============================================================

-- Check 1: Company count

IF (SELECT COUNT(*) FROM #CreditRiskScreen) <> 100
BEGIN
    THROW 50600, 'Company count failed.', 1;
END;

-- Check 2: Unique company coverage

IF
(
    SELECT COUNT(DISTINCT security_id)
    FROM #CreditRiskScreen
) <> 100
BEGIN
    THROW 50601, 'Unique company count failed.', 1;
END;

-- Check 3: Score boundaries

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE FinancialHealthScore < 0
       OR FinancialHealthScore > 100
)
BEGIN
    THROW 50602, 'Financial score range failed.', 1;
END;

-- Check 4: Financial sector exclusion

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE sector = 'Financials'
      AND FinancialHealthScore IS NOT NULL
)
BEGIN
    THROW 50603, 'Financial sector exclusion failed.', 1;
END;

-- Check 5: Minimum data requirements

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE AvailableRiskDimensions < 4
      AND FinancialHealthScore IS NOT NULL
)
BEGIN
    THROW 50604, 'Minimum data requirement failed.', 1;
END;

-- Check 6: Raw score boundaries

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE RawFinancialHealthScore < 0
       OR RawFinancialHealthScore >
          MaximumAvailableScore
)
BEGIN
    THROW 50605, 'Raw score validation failed.', 1;
END;

-- Check 7: Risk dimension count

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE AvailableRiskDimensions < 0
       OR AvailableRiskDimensions > 5
)
BEGIN
    THROW 50606, 'Risk dimension count failed.', 1;
END;

-- Check 8: Information cutoff

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE LatestFilingDate > @InformationCutoff
)
BEGIN
    THROW 50607, 'Information cutoff failed.', 1;
END;

-- Check 9: Classification completeness

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen
    WHERE RiskClassification IS NULL
)
BEGIN
    THROW 50608, 'Risk classification failed.', 1;
END;

-- Check 10: Normalized score reconciliation

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen

    WHERE FinancialHealthScore IS NOT NULL

      AND ABS(
          FinancialHealthScore -
          CAST(
              100.0 * RawFinancialHealthScore /
              NULLIF(MaximumAvailableScore, 0)
              AS DECIMAL(10, 2)
          )
      ) > 0.01
)
BEGIN
    THROW 50609, 'Score reconciliation failed.', 1;
END;

-- Check 11: Classification consistency

IF EXISTS
(
    SELECT 1
    FROM #CreditRiskScreen

    WHERE FinancialHealthScore IS NOT NULL

      AND RiskClassification <>

        CASE
            WHEN FinancialHealthScore >= 80
                THEN 'Strong financial health'

            WHEN FinancialHealthScore >= 60
                THEN 'Stable financial health'

            WHEN FinancialHealthScore >= 40
                THEN 'Moderate financial risk'

            WHEN FinancialHealthScore >= 20
                THEN 'Elevated financial risk'

            ELSE 'High financial risk'
        END
)
BEGIN
    THROW 50610, 'Classification consistency failed.', 1;
END;

-- Check 12: Financial sector company count

IF
(
    SELECT COUNT(*)
    FROM #CreditRiskScreen
    WHERE sector = 'Financials'
) <> 15
BEGIN
    THROW 50611, 'Financial sector count failed.', 1;
END;

-- ============================================================
-- SECTION 21: Final validation report
-- ============================================================

SELECT 'Company count' AS ValidationCheck,
       'PASS' AS Status

UNION ALL
SELECT 'Unique company coverage', 'PASS'

UNION ALL
SELECT 'Score boundaries', 'PASS'

UNION ALL
SELECT 'Financial sector exclusion', 'PASS'

UNION ALL
SELECT 'Minimum data requirements', 'PASS'

UNION ALL
SELECT 'Raw score boundaries', 'PASS'

UNION ALL
SELECT 'Risk dimension count', 'PASS'

UNION ALL
SELECT 'Information cutoff', 'PASS'

UNION ALL
SELECT 'Classification completeness', 'PASS'

UNION ALL
SELECT 'Normalized score reconciliation', 'PASS'

UNION ALL
SELECT 'Classification consistency', 'PASS'

UNION ALL
SELECT 'Financial sector company count', 'PASS';

-- ============================================================
-- SECTION 22: Completion messages
-- ============================================================

PRINT 'CORPORATE FINANCIAL HEALTH SCREENING COMPLETED.';
PRINT 'CORPORATE CREDIT RISK SCREENING COMPLETED.';
PRINT 'ALL CREDIT RISK VALIDATION CHECKS PASSED.';

GO