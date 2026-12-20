
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 15: Import Trading Transactions

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Trades
    )
    BEGIN

        BULK INSERT dbo.Trades
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\trades.csv'
        WITH
        (
            FORMAT = 'CSV',
            FIRSTROW = 2,
            FIELDQUOTE = '"',
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            CODEPAGE = '65001',
            CHECK_CONSTRAINTS,
            TABLOCK
        );

    END
    ELSE
    BEGIN

        PRINT 'Trades table already contains data.';

    END;

    -- Validate total transaction count

    IF (
        SELECT COUNT(*)
        FROM dbo.Trades
    ) <> 10000
    BEGIN
        THROW 50026,
            'Trade count validation failed.', 1;
    END;

    -- Validate portfolio coverage

    IF (
        SELECT COUNT(DISTINCT portfolio_id)
        FROM dbo.Trades
    ) <> 5
    BEGIN
        THROW 50027,
            'Trade portfolio coverage failed.', 1;
    END;

    -- Validate security coverage

    IF (
        SELECT COUNT(DISTINCT security_id)
        FROM dbo.Trades
    ) <> 99
    BEGIN
        THROW 50028,
            'Trade security coverage failed.', 1;
    END;

    -- Validate trades per portfolio

    IF EXISTS (
        SELECT portfolio_id
        FROM dbo.Trades
        GROUP BY portfolio_id
        HAVING COUNT(*) <> 2000
    )
    BEGIN
        THROW 50029,
            'Incorrect trades per portfolio.', 1;
    END;

    -- Validate buy transaction count

    IF (
        SELECT COUNT(*)
        FROM dbo.Trades
        WHERE side = 'BUY'
    ) <> 5440
    BEGIN
        THROW 50030,
            'Buy transaction count failed.', 1;
    END;

    -- Validate sell transaction count

    IF (
        SELECT COUNT(*)
        FROM dbo.Trades
        WHERE side = 'SELL'
    ) <> 4560
    BEGIN
        THROW 50031,
            'Sell transaction count failed.', 1;
    END;

    -- Validate gross trading volume

    IF (
        SELECT SUM(gross_amount)
        FROM dbo.Trades
    ) <> 135429499.11
    BEGIN
        THROW 50032,
            'Gross trading volume reconciliation failed.', 1;
    END;

    -- Validate total commissions

    IF (
        SELECT SUM(commission)
        FROM dbo.Trades
    ) <> 10000.00
    BEGIN
        THROW 50033,
            'Commission reconciliation failed.', 1;
    END;

    -- Validate total slippage costs

    IF (
        SELECT SUM(slippage_cost)
        FROM dbo.Trades
    ) <> 74295.03
    BEGIN
        THROW 50034,
            'Slippage reconciliation failed.', 1;
    END;

    -- Validate historical reference prices

    IF EXISTS (
        SELECT 1
        FROM dbo.Trades AS t
        LEFT JOIN dbo.MarketPrices AS m
            ON t.security_id = m.security_id
            AND t.trade_date = m.trade_date
        WHERE m.security_id IS NULL
            OR ABS(
                t.reference_price - m.close_price
            ) > 0.0001
    )
    BEGIN
        THROW 50035,
            'Trade reference price validation failed.', 1;
    END;

    -- Validate aggregate ending cash

    IF (
        (SELECT SUM(initial_capital)
         FROM dbo.Portfolios)
        +
        (SELECT SUM(net_cash_flow)
         FROM dbo.Trades)
    ) <> 3246638.75
    BEGIN
        THROW 50036,
            'Ending cash reconciliation failed.', 1;
    END;

    COMMIT TRANSACTION;

    PRINT 'Trades import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify overall trading summary

SELECT
    COUNT(*) AS TotalTrades,
    COUNT(DISTINCT portfolio_id) AS UniquePortfolios,
    COUNT(DISTINCT security_id) AS UniqueSecurities,
    SUM(CASE WHEN side = 'BUY'
        THEN 1 ELSE 0 END) AS BuyTrades,
    SUM(CASE WHEN side = 'SELL'
        THEN 1 ELSE 0 END) AS SellTrades,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts,
    SUM(commission + slippage_cost)
        AS TotalExecutionCosts
FROM dbo.Trades;
GO

-- Verify trading activity by portfolio

SELECT
    p.portfolio_id,
    p.portfolio_name,
    COUNT(*) AS TotalTrades,
    SUM(CASE WHEN t.side = 'BUY'
        THEN 1 ELSE 0 END) AS BuyTrades,
    SUM(CASE WHEN t.side = 'SELL'
        THEN 1 ELSE 0 END) AS SellTrades,
    SUM(t.gross_amount) AS GrossTradingVolume,
    SUM(t.commission) AS TotalCommissions,
    SUM(t.slippage_cost) AS TotalSlippageCosts
FROM dbo.Trades AS t
INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id
GROUP BY
    p.portfolio_id,
    p.portfolio_name
ORDER BY p.portfolio_id;
GO

-- Reconstruct ending portfolio cash

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital,
    SUM(t.net_cash_flow) AS TotalNetCashFlow,
    p.initial_capital + SUM(t.net_cash_flow)
        AS EndingCash
FROM dbo.Portfolios AS p
INNER JOIN dbo.Trades AS t
    ON p.portfolio_id = t.portfolio_id
GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital
ORDER BY p.portfolio_id;
GO

-- Analyze trading activity by year

SELECT
    YEAR(trade_date) AS TradingYear,
    COUNT(*) AS TotalTrades,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts
FROM dbo.Trades
GROUP BY YEAR(trade_date)
ORDER BY TradingYear;
GO

-- Preview imported transactions

SELECT TOP 20 *
FROM dbo.Trades
ORDER BY trade_id;
GO
