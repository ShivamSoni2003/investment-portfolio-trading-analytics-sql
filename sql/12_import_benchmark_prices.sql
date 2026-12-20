
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 12: Import Benchmark Prices Data

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.BenchmarkPrices
    )
    BEGIN

        BULK INSERT dbo.BenchmarkPrices
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\benchmark_prices.csv'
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

        PRINT 'BenchmarkPrices table already contains data.';

    END;

    -- Validate total benchmark records

    IF (
        SELECT COUNT(*)
        FROM dbo.BenchmarkPrices
    ) <> 1508
    BEGIN

        THROW 50009,
            'Benchmark row count validation failed.',
            1;

    END;

    -- Validate benchmark ticker

    IF EXISTS (
        SELECT 1
        FROM dbo.BenchmarkPrices
        WHERE ticker <> 'SPY'
    )
    BEGIN

        THROW 50010,
            'Invalid benchmark ticker detected.',
            1;

    END;

    -- Validate benchmark date coverage

    IF (
        SELECT MIN(trade_date)
        FROM dbo.BenchmarkPrices
    ) <> '20200102'
    OR (
        SELECT MAX(trade_date)
        FROM dbo.BenchmarkPrices
    ) <> '20251231'
    BEGIN

        THROW 50011,
            'Benchmark date coverage validation failed.',
            1;

    END;

    -- Identify equity trading dates without
    -- corresponding benchmark prices

    IF EXISTS (
        SELECT trade_date
        FROM dbo.MarketPrices

        EXCEPT

        SELECT trade_date
        FROM dbo.BenchmarkPrices
    )
    BEGIN

        THROW 50012,
            'Missing benchmark trading dates detected.',
            1;

    END;

    -- Identify benchmark dates without
    -- corresponding equity market prices

    IF EXISTS (
        SELECT trade_date
        FROM dbo.BenchmarkPrices

        EXCEPT

        SELECT trade_date
        FROM dbo.MarketPrices
    )
    BEGIN

        THROW 50013,
            'Unmatched benchmark trading dates detected.',
            1;

    END;

    COMMIT TRANSACTION;

    PRINT 'BenchmarkPrices import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify benchmark summary

SELECT
    COUNT(*) AS TotalBenchmarkPrices,
    COUNT(DISTINCT ticker) AS UniqueBenchmarks,
    COUNT(DISTINCT trade_date) AS TradingDays,
    MIN(trade_date) AS FirstTradingDate,
    MAX(trade_date) AS LastTradingDate
FROM dbo.BenchmarkPrices;
GO

-- Analyze benchmark coverage by year

SELECT
    YEAR(trade_date) AS TradingYear,
    COUNT(*) AS TotalRecords,
    MIN(trade_date) AS FirstTradingDate,
    MAX(trade_date) AS LastTradingDate
FROM dbo.BenchmarkPrices
GROUP BY YEAR(trade_date)
ORDER BY TradingYear;
GO

-- Verify market and benchmark date alignment

SELECT
    COUNT(DISTINCT m.trade_date) AS MarketTradingDays,
    COUNT(DISTINCT b.trade_date) AS MatchedBenchmarkDays
FROM dbo.MarketPrices AS m
LEFT JOIN dbo.BenchmarkPrices AS b
    ON m.trade_date = b.trade_date
    AND b.ticker = 'SPY';
GO

-- Preview benchmark prices

SELECT TOP 10 *
FROM dbo.BenchmarkPrices
ORDER BY trade_date;
GO
