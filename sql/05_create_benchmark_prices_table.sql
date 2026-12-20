
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 05: Create Benchmark Prices Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.BenchmarkPrices', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.BenchmarkPrices
    (
        ticker VARCHAR(15) NOT NULL,
        trade_date DATE NOT NULL,
        open_price DECIMAL(19,8) NOT NULL,
        high_price DECIMAL(19,8) NOT NULL,
        low_price DECIMAL(19,8) NOT NULL,
        close_price DECIMAL(19,8) NOT NULL,
        adjusted_close DECIMAL(19,8) NOT NULL,
        volume BIGINT NOT NULL,

        CONSTRAINT PK_BenchmarkPrices
            PRIMARY KEY (ticker, trade_date),

        CONSTRAINT CK_BenchmarkPrices_Ticker
            CHECK (ticker = 'SPY'),

        CONSTRAINT CK_BenchmarkPrices_PositivePrices
            CHECK (
                open_price > 0
                AND high_price > 0
                AND low_price > 0
                AND close_price > 0
                AND adjusted_close > 0
            ),

        CONSTRAINT CK_BenchmarkPrices_HighLow
            CHECK (high_price >= low_price),

        CONSTRAINT CK_BenchmarkPrices_OpenRange
            CHECK (
                open_price BETWEEN low_price
                AND high_price
            ),

        CONSTRAINT CK_BenchmarkPrices_CloseRange
            CHECK (
                close_price BETWEEN low_price
                AND high_price
            ),

        CONSTRAINT CK_BenchmarkPrices_Volume
            CHECK (volume >= 0),

        CONSTRAINT CK_BenchmarkPrices_Date
            CHECK (
                trade_date >= '20200101'
                AND trade_date < '20260101'
            )
    );

    PRINT 'BenchmarkPrices table created successfully.';

END
ELSE
BEGIN

    PRINT 'BenchmarkPrices table already exists.';

END;
GO

-- Verify table structure

EXEC sp_help 'dbo.BenchmarkPrices';
GO

-- Verify table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'BenchmarkPrices'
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

SELECT COUNT(*) AS TotalBenchmarkPrices
FROM dbo.BenchmarkPrices;
GO
