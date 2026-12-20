
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 08: Create Trades Table

USE InvestmentPortfolioAnalytics;
GO

IF OBJECT_ID('dbo.Trades', 'U') IS NULL
BEGIN

    CREATE TABLE dbo.Trades
    (
        trade_id BIGINT NOT NULL,
        portfolio_id INT NOT NULL,
        security_id INT NOT NULL,
        trade_date DATE NOT NULL,
        side VARCHAR(4) NOT NULL,
        quantity INT NOT NULL,
        reference_price DECIMAL(19,4) NOT NULL,
        execution_price DECIMAL(19,4) NOT NULL,
        gross_amount DECIMAL(19,2) NOT NULL,
        commission DECIMAL(19,2) NOT NULL,
        slippage_bps SMALLINT NOT NULL,
        slippage_cost DECIMAL(19,2) NOT NULL,
        net_cash_flow DECIMAL(19,2) NOT NULL,

        CONSTRAINT PK_Trades
            PRIMARY KEY (trade_id),

        CONSTRAINT FK_Trades_Portfolios
            FOREIGN KEY (portfolio_id)
            REFERENCES dbo.Portfolios(portfolio_id),

        CONSTRAINT FK_Trades_Securities
            FOREIGN KEY (security_id)
            REFERENCES dbo.Securities(security_id),

        CONSTRAINT FK_Trades_MarketPrices
            FOREIGN KEY (security_id, trade_date)
            REFERENCES dbo.MarketPrices(
                security_id,
                trade_date
            ),

        CONSTRAINT CK_Trades_ID
            CHECK (trade_id > 0),

        CONSTRAINT CK_Trades_Side
            CHECK (side IN ('BUY', 'SELL')),

        CONSTRAINT CK_Trades_Quantity
            CHECK (quantity > 0),

        CONSTRAINT CK_Trades_Prices
            CHECK (
                reference_price > 0
                AND execution_price > 0
            ),

        CONSTRAINT CK_Trades_GrossAmount
            CHECK (gross_amount > 0),

        CONSTRAINT CK_Trades_Commission
            CHECK (commission = 1.00),

        CONSTRAINT CK_Trades_SlippageBPS
            CHECK (
                slippage_bps BETWEEN 1 AND 10
            ),

        CONSTRAINT CK_Trades_SlippageCost
            CHECK (slippage_cost >= 0),

        CONSTRAINT CK_Trades_SlippageDirection
            CHECK (
                (
                    side = 'BUY'
                    AND execution_price >= reference_price
                )
                OR
                (
                    side = 'SELL'
                    AND execution_price <= reference_price
                )
            ),

        CONSTRAINT CK_Trades_GrossCalculation
            CHECK (
                ABS(
                    gross_amount -
                    ROUND(quantity * execution_price, 2)
                ) <= 0.01
            ),

        CONSTRAINT CK_Trades_SlippageCalculation
            CHECK (
                ABS(
                    slippage_cost -
                    ROUND(
                        ABS(
                            execution_price -
                            reference_price
                        ) * quantity,
                        2
                    )
                ) <= 0.01
            ),

        CONSTRAINT CK_Trades_NetCashFlow
            CHECK (
                (
                    side = 'BUY'
                    AND net_cash_flow =
                        -(gross_amount + commission)
                )
                OR
                (
                    side = 'SELL'
                    AND net_cash_flow =
                        gross_amount - commission
                )
            ),

        CONSTRAINT CK_Trades_Date
            CHECK (
                trade_date >= '20200101'
                AND trade_date < '20260101'
            )
    );

    PRINT 'Trades table created successfully.';

END
ELSE
BEGIN

    PRINT 'Trades table already exists.';

END;
GO

-- Verify table structure

EXEC sp_help 'dbo.Trades';
GO

-- Verify table constraints

SELECT
    CONSTRAINT_NAME,
    CONSTRAINT_TYPE
FROM INFORMATION_SCHEMA.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_NAME = 'Trades'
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

-- Verify total number of core tables

SELECT COUNT(*) AS TotalCoreTables
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_SCHEMA = 'dbo'
    AND TABLE_TYPE = 'BASE TABLE'
    AND TABLE_NAME IN (
        'Securities',
        'Portfolios',
        'MarketPrices',
        'BenchmarkPrices',
        'SECCompanyMapping',
        'CompanyFundamentals',
        'Trades'
    );
GO

-- Verify initial row count

SELECT COUNT(*) AS TotalTrades
FROM dbo.Trades;
GO
