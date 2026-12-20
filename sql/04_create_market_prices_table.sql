
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 04: Create Market Prices Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.MarketPrices', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.MarketPrices
    (
        security_id INT NOT NULL,
        ticker VARCHAR(15) NOT NULL,
        trade_date DATE NOT NULL,
        open_price DECIMAL(19,8) NOT NULL,
        high_price DECIMAL(19,8) NOT NULL,
        low_price DECIMAL(19,8) NOT NULL,
        close_price DECIMAL(19,8) NOT NULL,
        adjusted_close DECIMAL(19,8) NOT NULL,
        volume BIGINT NOT NULL,

        CONSTRAINT PK_MarketPrices
            PRIMARY KEY (security_id, trade_date),

        CONSTRAINT FK_MarketPrices_Securities
            FOREIGN KEY (security_id)
            REFERENCES dbo.Securities(security_id),

        CONSTRAINT CK_MarketPrices_PositivePrices
            CHECK (
                open_price > 0
                AND high_price > 0
                AND low_price > 0
                AND close_price > 0
                AND adjusted_close > 0
            ),

        CONSTRAINT CK_MarketPrices_HighLow
            CHECK (high_price >= low_price),

        CONSTRAINT CK_MarketPrices_OpenRange
            CHECK (
                open_price BETWEEN low_price
                AND high_price
            ),

        CONSTRAINT CK_MarketPrices_CloseRange
            CHECK (
                close_price BETWEEN low_price
                AND high_price
            ),

        CONSTRAINT CK_MarketPrices_Volume
            CHECK (volume >= 0),

        CONSTRAINT CK_MarketPrices_Date
            CHECK (
                trade_date >= '20200101'
                AND trade_date < '20260101'
            )
    );

    PRINT 'MarketPrices table created successfully.';

END
ELSE
BEGIN

    PRINT 'MarketPrices table already exists.';

END;
GO

-- Verify table structure

EXEC sp_help 'dbo.MarketPrices';
GO

-- Verify primary and foreign key constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'MarketPrices';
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

SELECT COUNT(*) AS TotalMarketPrices
FROM dbo.MarketPrices;
GO
