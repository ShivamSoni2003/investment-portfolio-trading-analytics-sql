
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 14: Import Company Fundamentals

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.CompanyFundamentals
    )
    BEGIN

        BULK INSERT dbo.CompanyFundamentals
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\company_fundamentals.csv'
        WITH
        (
            FORMAT = 'CSV',
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            FIELDQUOTE = '"',
            ROWTERMINATOR = '0x0d0a',
            CODEPAGE = '65001',
            CHECK_CONSTRAINTS,
            TABLOCK
        );

    END
    ELSE
    BEGIN

        PRINT 'CompanyFundamentals table already contains data.';

    END;

    -- Validate total financial records

    IF (
        SELECT COUNT(*)
        FROM dbo.CompanyFundamentals
    ) <> 5858
    BEGIN

        THROW 50019,
            'Fundamentals row count validation failed.',
            1;

    END;

    -- Validate company coverage

    IF (
        SELECT COUNT(DISTINCT security_id)
        FROM dbo.CompanyFundamentals
    ) <> 100
    BEGIN

        THROW 50020,
            'Fundamentals company coverage failed.',
            1;

    END;

    -- Validate financial metric coverage

    IF (
        SELECT COUNT(DISTINCT metric)
        FROM dbo.CompanyFundamentals
    ) <> 12
    BEGIN

        THROW 50021,
            'Financial metric coverage failed.',
            1;

    END;

    -- Validate duplicate financial observations

    IF EXISTS (
        SELECT
            security_id,
            fiscal_period_end,
            metric
        FROM dbo.CompanyFundamentals
        GROUP BY
            security_id,
            fiscal_period_end,
            metric
        HAVING COUNT(*) > 1
    )
    BEGIN

        THROW 50022,
            'Duplicate financial observations detected.',
            1;

    END;

    -- Validate filing dates

    IF EXISTS (
        SELECT 1
        FROM dbo.CompanyFundamentals
        WHERE filing_date < fiscal_period_end
    )
    BEGIN

        THROW 50023,
            'Invalid financial filing dates detected.',
            1;

    END;

    -- Validate security and ticker consistency

    IF EXISTS (
        SELECT 1
        FROM dbo.CompanyFundamentals AS f
        LEFT JOIN dbo.Securities AS s
            ON f.security_id = s.security_id
        WHERE s.security_id IS NULL
            OR f.ticker <> s.ticker
    )
    BEGIN

        THROW 50024,
            'Fundamentals security consistency failed.',
            1;

    END;

    -- Validate SEC identifier format

    IF EXISTS (
        SELECT 1
        FROM dbo.CompanyFundamentals
        WHERE cik IS NULL
            OR LEN(cik) <> 10
            OR cik LIKE '%[^0-9]%'
    )
    BEGIN

        THROW 50025,
            'Invalid historical SEC identifiers detected.',
            1;

    END;

    COMMIT TRANSACTION;

    PRINT 'CompanyFundamentals import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify fundamentals summary

SELECT
    COUNT(*) AS TotalFinancialRecords,
    COUNT(DISTINCT security_id) AS UniqueCompanies,
    COUNT(DISTINCT metric) AS UniqueMetrics,
    COUNT(DISTINCT cik) AS ReportingEntities,
    MIN(fiscal_period_end) AS FirstFiscalPeriod,
    MAX(fiscal_period_end) AS LastFiscalPeriod
FROM dbo.CompanyFundamentals;
GO

-- Analyze financial metric coverage

SELECT
    metric,
    COUNT(*) AS TotalRecords,
    COUNT(DISTINCT security_id) AS CompaniesCovered
FROM dbo.CompanyFundamentals
GROUP BY metric
ORDER BY TotalRecords DESC, metric;
GO

-- Analyze annual financial coverage

SELECT
    YEAR(fiscal_period_end) AS FiscalPeriodEndYear,
    COUNT(*) AS TotalRecords,
    COUNT(DISTINCT security_id) AS CompaniesCovered,
    COUNT(DISTINCT metric) AS MetricsCovered
FROM dbo.CompanyFundamentals
GROUP BY YEAR(fiscal_period_end)
ORDER BY FiscalPeriodEndYear;
GO

-- Identify historical reporting entities

SELECT
    ticker,
    cik,
    COUNT(*) AS FinancialRecords,
    MIN(fiscal_period_end) AS FirstPeriod,
    MAX(fiscal_period_end) AS LastPeriod
FROM dbo.CompanyFundamentals
WHERE ticker IN ('BLK', 'EA', 'XOM')
GROUP BY ticker, cik
ORDER BY ticker, FirstPeriod;
GO

-- Identify companies with multiple reporting entities

SELECT
    ticker,
    COUNT(DISTINCT cik) AS ReportingEntities
FROM dbo.CompanyFundamentals
GROUP BY ticker
HAVING COUNT(DISTINCT cik) > 1;
GO

-- Identify companies with fewer than six annual periods

SELECT
    ticker,
    COUNT(DISTINCT fiscal_period_end) AS AnnualPeriods
FROM dbo.CompanyFundamentals
GROUP BY ticker
HAVING COUNT(DISTINCT fiscal_period_end) < 6;
GO

-- Preview imported financial records

SELECT TOP 20 *
FROM dbo.CompanyFundamentals
ORDER BY security_id, fiscal_period_end, metric;
GO
