
-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 36: Financial Reporting and Results Export
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
GO

-- ============================================================
-- REPORT 1: Executive financial summary
-- ============================================================

SELECT
    COUNT(*) AS TotalPortfolios,
    SUM(initial_capital) AS TotalInitialCapital,
    SUM(EndingCash) AS TotalEndingCash,
    SUM(EquityMarketValue) AS TotalEquityMarketValue,
    SUM(NetAssetValue) AS TotalNetAssetValue,
    SUM(NetAssetValue - initial_capital) AS TotalProfit,
    CAST(
        100.0 * SUM(NetAssetValue - initial_capital)
        / NULLIF(SUM(initial_capital), 0)
        AS DECIMAL(12,4)
    ) AS TotalReturnPct,
    SUM(OpenPositions) AS TotalOpenPositions,
    SUM(RemainingUnits) AS TotalRemainingUnits
FROM dbo.vw_PortfolioValuation;
GO

-- ============================================================
-- REPORT 2: Portfolio performance summary
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,
    strategy,
    risk_profile,
    initial_capital AS InitialCapital,
    EndingCash,
    EquityMarketValue,
    NetAssetValue,
    NetAssetValue - initial_capital AS TotalProfit,
    CAST(
        100.0 * (NetAssetValue - initial_capital)
        / NULLIF(initial_capital, 0)
        AS DECIMAL(12,4)
    ) AS TotalReturnPct,
    OpenPositions,
    RemainingUnits
FROM dbo.vw_PortfolioValuation
ORDER BY NetAssetValue DESC;
GO

-- ============================================================
-- REPORT 3: Portfolio asset allocation
-- ============================================================

SELECT
    portfolio_id,
    portfolio_name,
    EndingCash,
    EquityMarketValue,
    NetAssetValue,
    CAST(
        100.0 * EndingCash
        / NULLIF(NetAssetValue, 0)
        AS DECIMAL(12,4)
    ) AS CashAllocationPct,
    CAST(
        100.0 * EquityMarketValue
        / NULLIF(NetAssetValue, 0)
        AS DECIMAL(12,4)
    ) AS EquityAllocationPct
FROM dbo.vw_PortfolioValuation
ORDER BY portfolio_id;
GO

-- ============================================================
-- REPORT 4: Trade execution performance
-- ============================================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    COUNT(*) AS TotalTrades,
    SUM(CASE WHEN t.side = 'BUY' THEN 1 ELSE 0 END)
        AS BuyTrades,
    SUM(CASE WHEN t.side = 'SELL' THEN 1 ELSE 0 END)
        AS SellTrades,
    SUM(t.gross_amount) AS GrossTradingVolume,
    SUM(t.commission) AS TotalCommissions,
    SUM(t.slippage_cost) AS TotalSlippageCosts,
    SUM(t.commission + t.slippage_cost)
        AS TotalExecutionCosts,
    CAST(
        10000.0 * SUM(t.commission + t.slippage_cost)
        / NULLIF(SUM(t.gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps
FROM dbo.Trades AS t
INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id
GROUP BY
    p.portfolio_id,
    p.portfolio_name
ORDER BY ExecutionCostBps;
GO

-- ============================================================
-- REPORT 5: Annual trading activity
-- ============================================================

SELECT
    YEAR(trade_date) AS TradingYear,
    COUNT(*) AS TotalTrades,
    SUM(quantity) AS TotalUnitsTraded,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts,
    SUM(commission + slippage_cost)
        AS TotalExecutionCosts
FROM dbo.Trades
GROUP BY YEAR(trade_date)
ORDER BY TradingYear;
GO

-- ============================================================
-- REPORT 6: Portfolio holdings
-- ============================================================

SELECT *
FROM dbo.vw_PortfolioHoldings;
GO

-- ============================================================
-- REPORT 7: Portfolio sector exposure
-- ============================================================

SELECT *
FROM dbo.vw_PortfolioSectorExposure;
GO

-- ============================================================
-- REPORT 8: Corporate financial statements
-- ============================================================

SELECT *
FROM dbo.vw_CompanyFinancialStatements;
GO

-- ============================================================
-- REPORT 9: Historical benchmark performance
-- Price-only benchmark, excluding dividends
-- ============================================================

WITH BenchmarkHistory AS
(
    SELECT
        ticker,
        trade_date,
        close_price,
        LAG(close_price) OVER
        (
            PARTITION BY ticker
            ORDER BY trade_date
        ) AS PreviousClose,

        FIRST_VALUE(close_price) OVER
        (
            PARTITION BY ticker
            ORDER BY trade_date
        ) AS InitialClose

    FROM dbo.BenchmarkPrices
    WHERE ticker = 'SPY'
)

SELECT
    ticker,
    trade_date,
    close_price,

    CAST(
        close_price / NULLIF(PreviousClose, 0) - 1
        AS DECIMAL(18,10)
    ) AS DailyReturn,

    CAST(
        close_price / NULLIF(InitialClose, 0) - 1
        AS DECIMAL(18,10)
    ) AS CumulativeReturn,

    CAST(
        1000000.0 * close_price
        / NULLIF(InitialClose, 0)
        AS DECIMAL(18,2)
    ) AS BenchmarkInvestmentValue

FROM BenchmarkHistory
ORDER BY trade_date;
GO

-- ============================================================
-- REPORT 10: Database inventory
-- ============================================================

SELECT 'Securities' AS TableName, COUNT(*) AS TotalRecords
FROM dbo.Securities

UNION ALL

SELECT 'Portfolios', COUNT(*)
FROM dbo.Portfolios

UNION ALL

SELECT 'MarketPrices', COUNT(*)
FROM dbo.MarketPrices

UNION ALL

SELECT 'BenchmarkPrices', COUNT(*)
FROM dbo.BenchmarkPrices

UNION ALL

SELECT 'SECCompanyMapping', COUNT(*)
FROM dbo.SECCompanyMapping

UNION ALL

SELECT 'CompanyFundamentals', COUNT(*)
FROM dbo.CompanyFundamentals

UNION ALL

SELECT 'Trades', COUNT(*)
FROM dbo.Trades;
GO

-- ============================================================
-- Completion messages
-- ============================================================

PRINT 'FINANCIAL REPORTING QUERIES COMPLETED.';
PRINT 'TEN FINANCIAL REPORTS GENERATED.';
PRINT 'RESULT SETS READY FOR CSV EXPORT.';
GO
