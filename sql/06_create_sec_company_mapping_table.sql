
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 06: Create SEC Company Mapping Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.SECCompanyMapping', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.SECCompanyMapping
    (
        security_id INT NOT NULL,
        ticker VARCHAR(15) NOT NULL,
        sector VARCHAR(50) NOT NULL,
        asset_type VARCHAR(20) NOT NULL,
        currency CHAR(3) NOT NULL,
        cik CHAR(10) NOT NULL,
        company_name NVARCHAR(255) NOT NULL,

        CONSTRAINT PK_SECCompanyMapping
            PRIMARY KEY (security_id),

        CONSTRAINT FK_SECCompanyMapping_Securities
            FOREIGN KEY (security_id)
            REFERENCES dbo.Securities(security_id),

        CONSTRAINT UQ_SECCompanyMapping_Ticker
            UNIQUE (ticker),

        CONSTRAINT CK_SECCompanyMapping_CIK
            CHECK (
                LEN(cik) = 10
                AND cik NOT LIKE '%[^0-9]%'
            ),

        CONSTRAINT CK_SECCompanyMapping_CompanyName
            CHECK (
                LEN(TRIM(company_name)) > 0
            ),

        CONSTRAINT CK_SECCompanyMapping_AssetType
            CHECK (asset_type = 'Equity'),

        CONSTRAINT CK_SECCompanyMapping_Currency
            CHECK (currency = 'USD')
    );

    PRINT 'SECCompanyMapping table created successfully.';

END
ELSE
BEGIN

    PRINT 'SECCompanyMapping table already exists.';

END;
GO

-- Verify table structure

EXEC sp_help 'dbo.SECCompanyMapping';
GO

-- Verify table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'SECCompanyMapping'
ORDER BY CONSTRAINT_TYPE, CONSTRAINT_NAME;
GO

-- Verify all created database tables

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
GO

-- Verify initial row count

SELECT COUNT(*) AS TotalSECCompanyMappings
FROM dbo.SECCompanyMapping;
GO
