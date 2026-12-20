
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 02: Create Securities Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.Securities', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.Securities
    (
        security_id INT NOT NULL,
        ticker VARCHAR(15) NOT NULL,
        sector VARCHAR(50) NOT NULL,
        asset_type VARCHAR(20) NOT NULL,
        currency CHAR(3) NOT NULL,

        CONSTRAINT PK_Securities
            PRIMARY KEY (security_id),

        CONSTRAINT UQ_Securities_Ticker
            UNIQUE (ticker),

        CONSTRAINT CK_Securities_ID
            CHECK (security_id > 0),

        CONSTRAINT CK_Securities_AssetType
            CHECK (asset_type IN ('Equity')),

        CONSTRAINT CK_Securities_Currency
            CHECK (currency = 'USD')
    );

    PRINT 'Securities table created successfully.';

END
ELSE
BEGIN

    PRINT 'Securities table already exists.';

END;
GO

-- Verify the table structure

EXEC sp_help 'dbo.Securities';
GO

-- Verify the table exists

SELECT
    TABLE_SCHEMA,
    TABLE_NAME,
    TABLE_TYPE
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'Securities';
GO

-- Verify initial row count

SELECT COUNT(*) AS TotalSecurities
FROM dbo.Securities;
GO
