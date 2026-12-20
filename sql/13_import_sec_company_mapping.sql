
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 13: Import SEC Company Mapping

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.SECCompanyMapping
    )
    BEGIN

        BULK INSERT dbo.SECCompanyMapping
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\sec_company_mapping.csv'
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

        PRINT 'SECCompanyMapping table already contains data.';

    END;

    -- Validate total records

    IF (
        SELECT COUNT(*)
        FROM dbo.SECCompanyMapping
    ) <> 100
    BEGIN

        THROW 50014,
            'SEC mapping row count validation failed.',
            1;

    END;

    -- Validate unique securities

    IF (
        SELECT COUNT(DISTINCT security_id)
        FROM dbo.SECCompanyMapping
    ) <> 100
    BEGIN

        THROW 50015,
            'Unique security validation failed.',
            1;

    END;

    -- Validate SEC identifier format

    IF EXISTS (
        SELECT 1
        FROM dbo.SECCompanyMapping
        WHERE cik IS NULL
            OR LEN(cik) <> 10
            OR cik LIKE '%[^0-9]%'
    )
    BEGIN

        THROW 50016,
            'Invalid SEC identifiers detected.',
            1;

    END;

    -- Validate security master consistency

    IF EXISTS (
        SELECT 1
        FROM dbo.SECCompanyMapping AS m
        LEFT JOIN dbo.Securities AS s
            ON m.security_id = s.security_id
        WHERE s.security_id IS NULL
            OR m.ticker <> s.ticker
            OR m.sector <> s.sector
            OR m.asset_type <> s.asset_type
            OR m.currency <> s.currency
    )
    BEGIN

        THROW 50017,
            'SEC mapping consistency validation failed.',
            1;

    END;

    -- Validate corrected historical identifiers

    IF (
        SELECT COUNT(*)
        FROM dbo.SECCompanyMapping
        WHERE
            (ticker = 'EA' AND cik = '0000712515')
            OR
            (ticker = 'XOM' AND cik = '0000034088')
            OR
            (ticker = 'BLK' AND cik = '0002012383')
    ) <> 3
    BEGIN

        THROW 50018,
            'Corrected SEC identifier validation failed.',
            1;

    END;

    COMMIT TRANSACTION;

    PRINT 'SECCompanyMapping import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify SEC mapping summary

SELECT
    COUNT(*) AS TotalMappings,
    COUNT(DISTINCT security_id) AS UniqueSecurities,
    COUNT(DISTINCT cik) AS UniqueCIKs,
    SUM(
        CASE
            WHEN cik IS NULL OR LEN(cik) = 0
            THEN 1
            ELSE 0
        END
    ) AS MissingCIKs
FROM dbo.SECCompanyMapping;
GO

-- Verify corrected company identifiers

SELECT
    security_id,
    ticker,
    cik,
    company_name
FROM dbo.SECCompanyMapping
WHERE ticker IN ('EA', 'XOM', 'BLK')
ORDER BY ticker;
GO

-- Identify securities without SEC mappings

SELECT
    s.security_id,
    s.ticker,
    s.sector
FROM dbo.Securities AS s
LEFT JOIN dbo.SECCompanyMapping AS m
    ON s.security_id = m.security_id
WHERE m.security_id IS NULL;
GO

-- Analyze SEC coverage by sector

SELECT
    sector,
    COUNT(*) AS MappedCompanies,
    COUNT(DISTINCT cik) AS UniqueCIKs
FROM dbo.SECCompanyMapping
GROUP BY sector
ORDER BY MappedCompanies DESC, sector;
GO

-- Preview imported company mappings

SELECT TOP 10 *
FROM dbo.SECCompanyMapping
ORDER BY security_id;
GO
