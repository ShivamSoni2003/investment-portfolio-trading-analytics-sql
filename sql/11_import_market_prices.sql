
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 11: Import Market Prices Data

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.MarketPrices
    )
    BEGIN

        BULK INSERT dbo.MarketPrices
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\market_prices.csv'
        WITH
        (
            FORMAT = 'CSV',
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            CODEPAGE = '65001',
            CHECK_CONSTRAINTS,
            TABLOCK
        );

    END
    ELSE
    BEGIN

        PRINT 'MarketPrices table already contains data.';

    END;

    -- Validate total record count

    IF (
        SELECT COUNT(*)
        FROM dbo.MarketPrices
    ) <> 149292
    BEGIN

        THROW 50004,
            'Market price row count validation failed.',
            1;

    END;

    -- Validate unique securities

    IF (
        SELECT COUNT(DISTINCT security_id)
        FROM dbo.MarketPrices
    ) <> 99
    BEGIN

        THROW 50005,
            'Unique security count validation failed.',
            1;

    END;

    -- Validate unique trading dates

    IF (
        SELECT COUNT(DISTINCT trade_date)
        FROM dbo.MarketPrices
    ) <> 1508
    BEGIN

        THROW 50006,
            'Trading date count validation failed.',
            1;

    END;

    -- Validate ticker consistency

    IF EXISTS (
        SELECT 1
        FROM dbo.MarketPrices AS m
        INNER JOIN dbo.Securities AS s
            ON m.security_id = s.security_id
        WHERE m.ticker <> s.ticker
    )
    BEGIN

        THROW 50007,
            'Security ticker consistency validation failed.',
            1;

    END;

    -- Validate complete security histories

    IF EXISTS (
        SELECT security_id
        FROM dbo.MarketPrices
        GROUP BY security_id
        HAVING COUNT(*) <> 1508
    )
    BEGIN

        THROW 50008,
            'Incomplete market price history detected.',
            1;

    END;

    COMMIT TRANSACTION;

    PRINT 'MarketPrices import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify market price summary

SELECT
    COUNT(*) AS TotalMarketPrices,
    COUNT(DISTINCT security_id) AS UniqueSecurities,
    COUNT(DISTINCT trade_date) AS TradingDays,
    MIN(trade_date) AS FirstTradingDate,
    MAX(trade_date) AS LastTradingDate
FROM dbo.MarketPrices;
GO

-- Analyze market data coverage by year

SELECT
    YEAR(trade_date) AS TradingYear,
    COUNT(*) AS TotalRecords,
    COUNT(DISTINCT security_id) AS UniqueSecurities,
    COUNT(DISTINCT trade_date) AS TradingDays
FROM dbo.MarketPrices
GROUP BY YEAR(trade_date)
ORDER BY TradingYear;
GO

-- Identify securities without market data

SELECT
    s.security_id,
    s.ticker,
    s.sector
FROM dbo.Securities AS s
LEFT JOIN dbo.MarketPrices AS m
    ON s.security_id = m.security_id
WHERE m.security_id IS NULL;
GO

-- Analyze market price coverage by sector

SELECT
    s.sector,
    COUNT(DISTINCT m.security_id) AS SecuritiesCovered,
    COUNT(*) AS TotalPriceRecords
FROM dbo.MarketPrices AS m
INNER JOIN dbo.Securities AS s
    ON m.security_id = s.security_id
GROUP BY s.sector
ORDER BY TotalPriceRecords DESC, s.sector;
GO

-- Preview imported market prices

SELECT TOP 10 *
FROM dbo.MarketPrices
ORDER BY trade_date, security_id;
GO
