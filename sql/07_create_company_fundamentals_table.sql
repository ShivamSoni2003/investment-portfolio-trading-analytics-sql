
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 07: Create Company Fundamentals Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.CompanyFundamentals', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.CompanyFundamentals
    (
        security_id INT NOT NULL,
        ticker VARCHAR(15) NOT NULL,
        cik CHAR(10) NOT NULL,
        fiscal_period_end DATE NOT NULL,
        metric VARCHAR(50) NOT NULL,
        value_usd DECIMAL(28,2) NOT NULL,
        filing_date DATE NOT NULL,
        form VARCHAR(10) NOT NULL,
        accession_number VARCHAR(25) NOT NULL,
        xbrl_tag VARCHAR(150) NOT NULL,

        CONSTRAINT PK_CompanyFundamentals
            PRIMARY KEY (
                security_id,
                fiscal_period_end,
                metric
            ),

        CONSTRAINT FK_CompanyFundamentals_Securities
            FOREIGN KEY (security_id)
            REFERENCES dbo.Securities(security_id),

        CONSTRAINT CK_CompanyFundamentals_CIK
            CHECK (
                LEN(cik) = 10
                AND cik NOT LIKE '%[^0-9]%'
            ),

        CONSTRAINT CK_CompanyFundamentals_Metric
            CHECK (
                metric IN (
                    'revenue',
                    'net_income',
                    'operating_income',
                    'interest_expense',
                    'total_assets',
                    'total_liabilities',
                    'stockholders_equity',
                    'current_assets',
                    'current_liabilities',
                    'long_term_debt',
                    'operating_cash_flow',
                    'capital_expenditures'
                )
            ),

        CONSTRAINT CK_CompanyFundamentals_Period
            CHECK (
                fiscal_period_end >= '20200101'
                AND fiscal_period_end < '20260101'
            ),

        CONSTRAINT CK_CompanyFundamentals_FilingDate
            CHECK (
                filing_date >= fiscal_period_end
            ),

        CONSTRAINT CK_CompanyFundamentals_Form
            CHECK (
                form IN ('10-K', '10-K/A')
            ),

        CONSTRAINT CK_CompanyFundamentals_Accession
            CHECK (
                LEN(TRIM(accession_number)) > 0
            ),

        CONSTRAINT CK_CompanyFundamentals_XBRL
            CHECK (
                LEN(TRIM(xbrl_tag)) > 0
            )
    );

    PRINT 'CompanyFundamentals table created successfully.';

END
ELSE
BEGIN

    PRINT 'CompanyFundamentals table already exists.';

END;
GO

-- Verify table structure

EXEC sp_help 'dbo.CompanyFundamentals';
GO

-- Verify table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'CompanyFundamentals'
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

SELECT COUNT(*) AS TotalCompanyFundamentals
FROM dbo.CompanyFundamentals;
GO
