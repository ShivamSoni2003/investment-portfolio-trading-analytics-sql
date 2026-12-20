
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 03: Create Portfolios Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.Portfolios', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.Portfolios
    (
        portfolio_id INT NOT NULL,
        portfolio_name VARCHAR(100) NOT NULL,
        strategy VARCHAR(50) NOT NULL,
        risk_profile VARCHAR(30) NOT NULL,
        initial_capital DECIMAL(18,2) NOT NULL,
        inception_date DATE NOT NULL,
        benchmark_ticker VARCHAR(15) NOT NULL,
        base_currency CHAR(3) NOT NULL,

        CONSTRAINT PK_Portfolios
            PRIMARY KEY (portfolio_id),

        CONSTRAINT UQ_Portfolios_Name
            UNIQUE (portfolio_name),

        CONSTRAINT CK_Portfolios_ID
            CHECK (portfolio_id > 0),

        CONSTRAINT CK_Portfolios_Capital
            CHECK (initial_capital > 0),

        CONSTRAINT CK_Portfolios_RiskProfile
            CHECK (
                risk_profile IN (
                    'High',
                    'Moderate',
                    'Low to Moderate'
                )
            ),

        CONSTRAINT CK_Portfolios_Currency
            CHECK (base_currency = 'USD')
    );

    PRINT 'Portfolios table created successfully.';

END
ELSE
BEGIN

    PRINT 'Portfolios table already exists.';

END;
GO

-- Verify table structure

EXEC sp_help 'dbo.Portfolios';
GO

-- Verify created database tables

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

SELECT COUNT(*) AS TotalPortfolios
FROM dbo.Portfolios;
GO
