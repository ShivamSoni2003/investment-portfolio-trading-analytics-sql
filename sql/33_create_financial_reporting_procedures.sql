-- =====================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 33: Stored Procedures and Financial Reporting
-- =====================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
GO

-- =====================================================
-- PROCEDURE 1: Portfolio valuation report
-- =====================================================

CREATE OR ALTER PROCEDURE dbo.usp_PortfolioValuation
    @PortfolioID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @PortfolioID IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM dbo.Portfolios
           WHERE portfolio_id = @PortfolioID
       )
    BEGIN
        THROW 50100, 'Invalid portfolio ID.', 1;
    END;

    SELECT *
    FROM dbo.vw_PortfolioValuation
    WHERE @PortfolioID IS NULL
       OR portfolio_id = @PortfolioID
    ORDER BY NetAssetValue DESC;
END;
GO

-- =====================================================
-- PROCEDURE 2: Trade execution report
-- =====================================================

CREATE OR ALTER PROCEDURE dbo.usp_TradeExecutionReport
    @PortfolioID INT = NULL,
    @StartDate DATE = '20200101',
    @EndDate DATE = '20251231'
AS
BEGIN
    SET NOCOUNT ON;

    IF @StartDate IS NULL OR @EndDate IS NULL
       OR @StartDate > @EndDate
    BEGIN
        THROW 50101, 'Invalid date range.', 1;
    END;

    IF @PortfolioID IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM dbo.Portfolios
           WHERE portfolio_id = @PortfolioID
       )
    BEGIN
        THROW 50102, 'Invalid portfolio ID.', 1;
    END;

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
        SUM(t.slippage_cost) AS TotalSlippageCosts,
        SUM(t.commission + t.slippage_cost)
            AS TotalExecutionCosts,
        CAST(
            10000.0 *
            SUM(t.commission + t.slippage_cost)
            / NULLIF(SUM(t.gross_amount), 0)
            AS DECIMAL(12,4)
        ) AS ExecutionCostBps
    FROM dbo.Trades AS t
    INNER JOIN dbo.Portfolios AS p
        ON t.portfolio_id = p.portfolio_id
    WHERE t.trade_date BETWEEN @StartDate AND @EndDate
      AND (@PortfolioID IS NULL
           OR t.portfolio_id = @PortfolioID)
    GROUP BY
        p.portfolio_id,
        p.portfolio_name
    ORDER BY GrossTradingVolume DESC;
END;
GO

-- =====================================================
-- PROCEDURE 3: Portfolio holdings report
-- =====================================================

CREATE OR ALTER PROCEDURE dbo.usp_PortfolioHoldings
    @PortfolioID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @PortfolioID IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM dbo.Portfolios
           WHERE portfolio_id = @PortfolioID
       )
    BEGIN
        THROW 50103, 'Invalid portfolio ID.', 1;
    END;

    SELECT *
    FROM dbo.vw_PortfolioHoldings
    WHERE @PortfolioID IS NULL
       OR portfolio_id = @PortfolioID;
END;
GO

-- =====================================================
-- PROCEDURE 4: Company fundamentals report
-- =====================================================

CREATE OR ALTER PROCEDURE dbo.usp_CompanyFundamentals
    @Ticker VARCHAR(15),
    @AsOfDate DATE = '20251231'
AS
BEGIN
    SET NOCOUNT ON;

    IF @AsOfDate IS NULL
    BEGIN
        THROW 50104, 'Invalid reporting date.', 1;
    END;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Securities
        WHERE ticker = @Ticker
    )
    BEGIN
        THROW 50105, 'Invalid ticker.', 1;
    END;

    SELECT
        ticker,
        cik,
        fiscal_period_end,
        metric,
        value_usd,
        filing_date,
        form
    FROM dbo.CompanyFundamentals
    WHERE ticker = @Ticker
      AND fiscal_period_end <= @AsOfDate
      AND filing_date <= @AsOfDate
    ORDER BY fiscal_period_end DESC, metric;
END;
GO

-- =====================================================
-- PROCEDURE 5: Portfolio sector exposure
-- =====================================================

CREATE OR ALTER PROCEDURE dbo.usp_PortfolioSectorExposure
    @PortfolioID INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @PortfolioID IS NOT NULL
       AND NOT EXISTS (
           SELECT 1
           FROM dbo.Portfolios
           WHERE portfolio_id = @PortfolioID
       )
    BEGIN
        THROW 50106, 'Invalid portfolio ID.', 1;
    END;

    SELECT *
    FROM dbo.vw_PortfolioSectorExposure
    WHERE @PortfolioID IS NULL
       OR portfolio_id = @PortfolioID;
END;
GO

-- =====================================================
-- SECTION 6: Verify stored procedures
-- =====================================================

SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS ProcedureName,
    create_date,
    modify_date
FROM sys.procedures
WHERE name IN (
    'usp_PortfolioValuation',
    'usp_TradeExecutionReport',
    'usp_PortfolioHoldings',
    'usp_CompanyFundamentals',
    'usp_PortfolioSectorExposure'
)
ORDER BY name;
GO

-- =====================================================
-- SECTION 7: Test portfolio valuation
-- =====================================================

EXEC dbo.usp_PortfolioValuation;
GO

EXEC dbo.usp_PortfolioValuation
    @PortfolioID = 1;
GO

-- =====================================================
-- SECTION 8: Test trade execution reports
-- =====================================================

EXEC dbo.usp_TradeExecutionReport;
GO

EXEC dbo.usp_TradeExecutionReport
    @PortfolioID = 1,
    @StartDate = '20250101',
    @EndDate = '20251231';
GO

-- =====================================================
-- SECTION 9: Test portfolio holdings
-- =====================================================

EXEC dbo.usp_PortfolioHoldings
    @PortfolioID = 1;
GO

-- =====================================================
-- SECTION 10: Test company fundamentals
-- =====================================================

EXEC dbo.usp_CompanyFundamentals
    @Ticker = 'AAPL',
    @AsOfDate = '20251231';
GO

-- =====================================================
-- SECTION 11: Test sector exposure
-- =====================================================

EXEC dbo.usp_PortfolioSectorExposure
    @PortfolioID = 1;
GO

-- =====================================================
-- SECTION 12: Validate procedure creation
-- =====================================================

IF (
    SELECT COUNT(*)
    FROM sys.procedures
    WHERE schema_id = SCHEMA_ID('dbo')
      AND name IN (
        'usp_PortfolioValuation',
        'usp_TradeExecutionReport',
        'usp_PortfolioHoldings',
        'usp_CompanyFundamentals',
        'usp_PortfolioSectorExposure'
      )
) <> 5
BEGIN
    THROW 50107, 'Stored procedure count failed.', 1;
END;

SELECT
    'Stored procedure creation' AS ValidationCheck,
    5 AS ExpectedProcedures,
    5 AS ActualProcedures,
    'PASS' AS ValidationStatus;

PRINT 'ALL FIVE STORED PROCEDURES CREATED.';
GO