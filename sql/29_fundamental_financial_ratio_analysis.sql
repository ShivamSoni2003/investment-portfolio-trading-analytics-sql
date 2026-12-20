-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 29: Fundamental Financial Ratio Analysis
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

DROP TABLE IF EXISTS #AnnualFinancials;
DROP TABLE IF EXISTS #FinancialRatios;
DROP TABLE IF EXISTS #LatestFinancialRatios;

-- ============================================================
-- SECTION 3: Validate source records
-- ============================================================

IF (SELECT COUNT(*) FROM dbo.CompanyFundamentals) <> 5858
BEGIN
    THROW 50500, 'Fundamental record count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM dbo.CompanyFundamentals
    WHERE filing_date < fiscal_period_end
)
BEGIN
    THROW 50501, 'Invalid financial filing date.', 1;
END;

-- Prevent duplicate financial facts from being
-- silently aggregated.

IF EXISTS
(
    SELECT
        security_id,
        cik,
        fiscal_period_end,
        metric
    FROM dbo.CompanyFundamentals
    WHERE filing_date <= @InformationCutoff
    GROUP BY
        security_id,
        cik,
        fiscal_period_end,
        metric
    HAVING COUNT(*) > 1
)
BEGIN
    THROW 50502, 'Duplicate financial facts detected.', 1;
END;

-- ============================================================
-- SECTION 4: Financial statement reconstruction
-- ============================================================

-- Keep reporting entities separate using CIK.
-- Missing financial metrics remain NULL.

SELECT
    f.security_id,
    s.ticker,
    s.sector,
    f.cik,
    f.fiscal_period_end,

    YEAR(f.fiscal_period_end) AS FiscalYear,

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

    MAX(CASE WHEN f.metric = 'long_term_debt'
        THEN f.value_usd END) AS LongTermDebt,

    MAX(CASE WHEN f.metric = 'operating_cash_flow'
        THEN f.value_usd END) AS OperatingCashFlow,

    MAX(CASE WHEN f.metric = 'capital_expenditures'
        THEN f.value_usd END) AS CapitalExpenditures

INTO #AnnualFinancials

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
-- SECTION 5: Preview reconstructed financial statements
-- ============================================================

SELECT TOP 20 *
FROM #AnnualFinancials
ORDER BY ticker, fiscal_period_end;

-- ============================================================
-- SECTION 6: Financial ratio calculations
-- ============================================================

SELECT
    a.*,

    -- Profitability ratios

    CASE WHEN Revenue > 0
        THEN CAST(NetIncome AS FLOAT) /
             Revenue * 100
    END AS NetProfitMarginPct,

    CASE WHEN Revenue > 0
        THEN CAST(OperatingIncome AS FLOAT) /
             Revenue * 100
    END AS OperatingMarginPct,

    CASE WHEN TotalAssets > 0
        THEN CAST(NetIncome AS FLOAT) /
             TotalAssets * 100
    END AS ReturnOnAssetsPct,

    CASE WHEN StockholdersEquity > 0
        THEN CAST(NetIncome AS FLOAT) /
             StockholdersEquity * 100
    END AS ReturnOnEquityPct,

    -- Liquidity ratios

    CASE WHEN CurrentLiabilities > 0
        THEN CAST(CurrentAssets AS FLOAT) /
             CurrentLiabilities
    END AS CurrentRatio,

    CurrentAssets - CurrentLiabilities
        AS WorkingCapital,

    -- Leverage ratios

    CASE WHEN TotalAssets > 0
        THEN CAST(TotalLiabilities AS FLOAT) /
             TotalAssets * 100
    END AS LiabilitiesToAssetsPct,

    CASE WHEN StockholdersEquity > 0
        THEN CAST(TotalLiabilities AS FLOAT) /
             StockholdersEquity
    END AS LiabilitiesToEquity,

    CASE WHEN StockholdersEquity > 0
        THEN CAST(LongTermDebt AS FLOAT) /
             StockholdersEquity
    END AS LongTermDebtToEquity,

    -- Interest coverage proxy

    CASE WHEN InterestExpense > 0
        THEN CAST(OperatingIncome AS FLOAT) /
             InterestExpense
    END AS InterestCoverageRatio,

    -- Cash flow metrics

    CASE WHEN CapitalExpenditures >= 0
        THEN OperatingCashFlow -
             CapitalExpenditures
    END AS FreeCashFlow,

    CASE WHEN Revenue > 0
        THEN CAST(OperatingCashFlow AS FLOAT) /
             Revenue * 100
    END AS OperatingCashFlowMarginPct,

    CASE WHEN Revenue > 0
              AND CapitalExpenditures >= 0
        THEN CAST(
            OperatingCashFlow -
            CapitalExpenditures AS FLOAT
        ) / Revenue * 100
    END AS FreeCashFlowMarginPct

INTO #FinancialRatios

FROM #AnnualFinancials AS a;

-- ============================================================
-- SECTION 7: Financial ratio preview
-- ============================================================

SELECT TOP 30
    ticker,
    sector,
    cik,
    fiscal_period_end,
    AvailableMetrics,

    ROUND(NetProfitMarginPct, 2)
        AS NetProfitMarginPct,

    ROUND(OperatingMarginPct, 2)
        AS OperatingMarginPct,

    ROUND(ReturnOnAssetsPct, 2)
        AS ROAPct,

    ROUND(ReturnOnEquityPct, 2)
        AS ROEPct,

    ROUND(CurrentRatio, 2)
        AS CurrentRatio,

    ROUND(LiabilitiesToAssetsPct, 2)
        AS LiabilitiesToAssetsPct,

    ROUND(InterestCoverageRatio, 2)
        AS InterestCoverageRatio,

    FreeCashFlow

FROM #FinancialRatios

ORDER BY
    ticker,
    fiscal_period_end,
    cik;

-- ============================================================
-- SECTION 8: Latest available financial statements
-- ============================================================

;WITH RankedFinancials AS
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
        ) AS FinancialRank

    FROM #FinancialRatios
)

SELECT *
INTO #LatestFinancialRatios
FROM RankedFinancials
WHERE FinancialRank = 1;

-- ============================================================
-- SECTION 9: Dataset coverage summary
-- ============================================================

SELECT
    COUNT(*) AS TotalFinancialStatements,

    COUNT(DISTINCT security_id)
        AS UniqueCompanies,

    COUNT(DISTINCT cik)
        AS ReportingEntities,

    MIN(fiscal_period_end)
        AS FirstFiscalPeriod,

    MAX(fiscal_period_end)
        AS LastFiscalPeriod,

    AVG(CAST(AvailableMetrics AS FLOAT))
        AS AverageAvailableMetrics

FROM #FinancialRatios;

-- ============================================================
-- SECTION 10: Financial ratio availability
-- ============================================================

SELECT
    COUNT(*) AS TotalStatements,

    COUNT(NetProfitMarginPct)
        AS NetProfitMarginAvailable,

    COUNT(OperatingMarginPct)
        AS OperatingMarginAvailable,

    COUNT(ReturnOnAssetsPct)
        AS ROAAvailable,

    COUNT(ReturnOnEquityPct)
        AS ROEAvailable,

    COUNT(CurrentRatio)
        AS CurrentRatioAvailable,

    COUNT(LiabilitiesToAssetsPct)
        AS LeverageAvailable,

    COUNT(InterestCoverageRatio)
        AS InterestCoverageAvailable,

    COUNT(FreeCashFlow)
        AS FreeCashFlowAvailable

FROM #FinancialRatios;

-- ============================================================
-- SECTION 11: Latest company financial performance
-- ============================================================

SELECT
    ticker,
    sector,
    cik,
    fiscal_period_end,
    LatestFilingDate,
    Revenue,
    NetIncome,
    TotalAssets,
    TotalLiabilities,

    ROUND(NetProfitMarginPct, 2)
        AS NetProfitMarginPct,

    ROUND(ReturnOnAssetsPct, 2)
        AS ROAPct,

    ROUND(ReturnOnEquityPct, 2)
        AS ROEPct,

    ROUND(CurrentRatio, 2)
        AS CurrentRatio,

    ROUND(LongTermDebtToEquity, 2)
        AS LongTermDebtToEquity,

    ROUND(InterestCoverageRatio, 2)
        AS InterestCoverageRatio,

    FreeCashFlow

FROM #LatestFinancialRatios

ORDER BY ticker;

-- ============================================================
-- SECTION 12: Sector profitability analysis
-- ============================================================

SELECT
    sector,

    COUNT(*) AS NumberOfCompanies,

    COUNT(NetProfitMarginPct)
        AS CompaniesWithMargin,

    ROUND(AVG(NetProfitMarginPct), 2)
        AS AverageNetProfitMarginPct,

    ROUND(AVG(OperatingMarginPct), 2)
        AS AverageOperatingMarginPct,

    ROUND(AVG(ReturnOnAssetsPct), 2)
        AS AverageROAPct,

    ROUND(AVG(ReturnOnEquityPct), 2)
        AS AverageROEPct

FROM #LatestFinancialRatios

GROUP BY sector

ORDER BY AverageNetProfitMarginPct DESC;

-- ============================================================
-- SECTION 13: Sector median financial ratios
-- ============================================================

SELECT DISTINCT
    sector,

    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (ORDER BY NetProfitMarginPct)
        OVER (PARTITION BY sector),
        2
    ) AS MedianNetProfitMarginPct,

    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (ORDER BY ReturnOnAssetsPct)
        OVER (PARTITION BY sector),
        2
    ) AS MedianROAPct,

    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (ORDER BY ReturnOnEquityPct)
        OVER (PARTITION BY sector),
        2
    ) AS MedianROEPct,

    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (ORDER BY CurrentRatio)
        OVER (PARTITION BY sector),
        2
    ) AS MedianCurrentRatio,

    ROUND(
        PERCENTILE_CONT(0.5)
        WITHIN GROUP
        (ORDER BY LiabilitiesToAssetsPct)
        OVER (PARTITION BY sector),
        2
    ) AS MedianLiabilitiesToAssetsPct

FROM #LatestFinancialRatios

ORDER BY sector;

-- ============================================================
-- SECTION 14: Profitability rankings within sectors
-- ============================================================

;WITH ProfitabilityRankings AS
(
    SELECT
        ticker,
        sector,
        fiscal_period_end,
        NetProfitMarginPct,
        ReturnOnAssetsPct,
        ReturnOnEquityPct,

        DENSE_RANK() OVER
        (
            PARTITION BY sector
            ORDER BY NetProfitMarginPct DESC
        ) AS SectorProfitabilityRank

    FROM #LatestFinancialRatios

    WHERE NetProfitMarginPct IS NOT NULL
)

SELECT
    ticker,
    sector,
    fiscal_period_end,
    SectorProfitabilityRank,

    ROUND(NetProfitMarginPct, 2)
        AS NetProfitMarginPct,

    ROUND(ReturnOnAssetsPct, 2)
        AS ROAPct,

    ROUND(ReturnOnEquityPct, 2)
        AS ROEPct

FROM ProfitabilityRankings

WHERE SectorProfitabilityRank <= 3

ORDER BY
    sector,
    SectorProfitabilityRank;

-- ============================================================
-- SECTION 15: Liquidity analysis
-- ============================================================

SELECT
    ticker,
    sector,
    fiscal_period_end,
    CurrentAssets,
    CurrentLiabilities,
    WorkingCapital,

    ROUND(CurrentRatio, 2)
        AS CurrentRatio,

    CASE
        WHEN sector = 'Financials'
            THEN 'Sector-specific review'

        WHEN CurrentRatio IS NULL
            THEN 'Insufficient data'

        WHEN CurrentRatio < 1
            THEN 'Below 1.0'

        WHEN CurrentRatio < 1.5
            THEN 'Between 1.0 and 1.5'

        ELSE 'At least 1.5'

    END AS LiquidityScreen

FROM #LatestFinancialRatios

ORDER BY
    CASE WHEN CurrentRatio IS NULL
         THEN 1 ELSE 0 END,
    CurrentRatio;

-- ============================================================
-- SECTION 16: Leverage analysis
-- ============================================================

SELECT
    ticker,
    sector,
    fiscal_period_end,
    TotalAssets,
    TotalLiabilities,
    StockholdersEquity,
    LongTermDebt,

    ROUND(LiabilitiesToAssetsPct, 2)
        AS LiabilitiesToAssetsPct,

    ROUND(LiabilitiesToEquity, 2)
        AS LiabilitiesToEquity,

    ROUND(LongTermDebtToEquity, 2)
        AS LongTermDebtToEquity,

    CASE
        WHEN StockholdersEquity IS NULL
            THEN 'Insufficient data'

        WHEN StockholdersEquity <= 0
            THEN 'Nonpositive equity'

        WHEN sector = 'Financials'
            THEN 'Sector-specific review'

        WHEN LiabilitiesToAssetsPct IS NULL
            THEN 'Insufficient data'

        WHEN LiabilitiesToAssetsPct >= 80
            THEN 'Elevated liabilities'

        ELSE 'Below screening threshold'

    END AS LeverageScreen

FROM #LatestFinancialRatios

ORDER BY LiabilitiesToAssetsPct DESC;

-- ============================================================
-- SECTION 17: Interest coverage analysis
-- ============================================================

SELECT
    ticker,
    sector,
    fiscal_period_end,
    OperatingIncome,
    InterestExpense,

    ROUND(InterestCoverageRatio, 2)
        AS InterestCoverageRatio,

    CASE
        WHEN sector = 'Financials'
            THEN 'Sector-specific review'

        WHEN InterestCoverageRatio IS NULL
            THEN 'Insufficient data'

        WHEN InterestCoverageRatio < 1
            THEN 'Below 1.0x'

        WHEN InterestCoverageRatio < 3
            THEN 'Between 1.0x and 3.0x'

        ELSE 'At least 3.0x'

    END AS InterestCoverageScreen

FROM #LatestFinancialRatios

ORDER BY
    CASE WHEN InterestCoverageRatio IS NULL
         THEN 1 ELSE 0 END,
    InterestCoverageRatio;

-- ============================================================
-- SECTION 18: Free cash flow rankings
-- ============================================================

SELECT TOP 20

    DENSE_RANK() OVER
    (
        ORDER BY FreeCashFlow DESC
    ) AS FreeCashFlowRank,

    ticker,
    sector,
    fiscal_period_end,
    OperatingCashFlow,
    CapitalExpenditures,
    FreeCashFlow,

    ROUND(FreeCashFlowMarginPct, 2)
        AS FreeCashFlowMarginPct

FROM #LatestFinancialRatios

WHERE FreeCashFlow IS NOT NULL

ORDER BY FreeCashFlow DESC;

-- ============================================================
-- SECTION 19: Annual financial trends
-- ============================================================

SELECT
    FiscalYear,

    COUNT(*) AS FinancialStatements,

    COUNT(DISTINCT security_id)
        AS UniqueCompanies,

    ROUND(AVG(NetProfitMarginPct), 2)
        AS AverageNetProfitMarginPct,

    ROUND(AVG(ReturnOnAssetsPct), 2)
        AS AverageROAPct,

    ROUND(AVG(ReturnOnEquityPct), 2)
        AS AverageROEPct,

    ROUND(AVG(CurrentRatio), 2)
        AS AverageCurrentRatio,

    ROUND(AVG(LiabilitiesToAssetsPct), 2)
        AS AverageLiabilitiesToAssetsPct

FROM #FinancialRatios

GROUP BY FiscalYear

ORDER BY FiscalYear;

-- ============================================================
-- SECTION 20: Financial data completeness
-- ============================================================

SELECT
    ticker,
    sector,
    fiscal_period_end,
    AvailableMetrics,

    ROUND(
        100.0 * AvailableMetrics / 12,
        2
    ) AS MetricCoveragePct

FROM #LatestFinancialRatios

ORDER BY AvailableMetrics, ticker;

-- ============================================================
-- SECTION 21: Reporting entity review
-- ============================================================

SELECT
    ticker,
    COUNT(DISTINCT cik) AS ReportingEntities

FROM #AnnualFinancials

GROUP BY ticker

HAVING COUNT(DISTINCT cik) > 1;

-- ============================================================
-- SECTION 22: Validation checks
-- ============================================================

IF
(
    SELECT COUNT(DISTINCT security_id)
    FROM #FinancialRatios
) <> 100
BEGIN
    THROW 50503, 'Company coverage failed.', 1;
END;

IF
(
    SELECT COUNT(*)
    FROM #LatestFinancialRatios
) <> 100
BEGIN
    THROW 50504, 'Latest company count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #AnnualFinancials
    WHERE AvailableMetrics < 1
       OR AvailableMetrics > 12
)
BEGIN
    THROW 50505, 'Metric coverage integrity failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #AnnualFinancials
    WHERE LatestFilingDate > @InformationCutoff
)
BEGIN
    THROW 50506, 'Information cutoff failed.', 1;
END;

IF
(
    SELECT SUM(AvailableMetrics)
    FROM #AnnualFinancials
) <>
(
    SELECT COUNT(*)
    FROM dbo.CompanyFundamentals
    WHERE filing_date <= @InformationCutoff
)
BEGIN
    THROW 50507, 'Financial record reconciliation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #FinancialRatios
    WHERE StockholdersEquity <= 0
      AND ReturnOnEquityPct IS NOT NULL
)
BEGIN
    THROW 50508, 'ROE denominator validation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #FinancialRatios
    WHERE CurrentLiabilities <= 0
      AND CurrentRatio IS NOT NULL
)
BEGIN
    THROW 50509, 'Current ratio validation failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #FinancialRatios
    WHERE FreeCashFlow IS NOT NULL
      AND FreeCashFlow <>
          OperatingCashFlow - CapitalExpenditures
)
BEGIN
    THROW 50510, 'Free cash flow reconciliation failed.', 1;
END;

-- ============================================================
-- SECTION 23: Final validation report
-- ============================================================

SELECT 'Source record count' AS ValidationCheck,
       'PASS' AS Status

UNION ALL
SELECT 'Financial filing dates', 'PASS'

UNION ALL
SELECT 'Duplicate financial facts', 'PASS'

UNION ALL
SELECT 'Company coverage', 'PASS'

UNION ALL
SELECT 'Latest company count', 'PASS'

UNION ALL
SELECT 'Metric coverage integrity', 'PASS'

UNION ALL
SELECT 'Information cutoff', 'PASS'

UNION ALL
SELECT 'Financial record reconciliation', 'PASS'

UNION ALL
SELECT 'ROE denominator validation', 'PASS'

UNION ALL
SELECT 'Current ratio validation', 'PASS'

UNION ALL
SELECT 'Free cash flow reconciliation', 'PASS';

PRINT 'FUNDAMENTAL FINANCIAL RATIO ANALYSIS COMPLETED.';
PRINT 'ALL FINANCIAL RATIO VALIDATION CHECKS PASSED.';

GO