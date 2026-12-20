
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 17: Trade Execution Analytics

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- ==========================================
-- SECTION 1: OVERALL EXECUTION SUMMARY
-- ==========================================

SELECT
    COUNT(*) AS TotalTrades,
    SUM(quantity) AS TotalUnitsTraded,
    SUM(gross_amount) AS GrossTradingVolume,
    AVG(gross_amount) AS AverageTradeSize,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts,
    SUM(commission + slippage_cost)
        AS TotalExecutionCosts,

    CAST(
        10000.0 * SUM(commission + slippage_cost)
        / NULLIF(SUM(gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps

FROM dbo.Trades;
GO

-- ==========================================
-- SECTION 2: PORTFOLIO EXECUTION ANALYSIS
-- ==========================================

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.strategy,
    COUNT(*) AS TotalTrades,
    SUM(t.gross_amount) AS GrossTradingVolume,
    AVG(t.gross_amount) AS AverageTradeSize,
    SUM(t.commission) AS TotalCommissions,
    SUM(t.slippage_cost) AS TotalSlippageCosts,
    SUM(t.commission + t.slippage_cost)
        AS TotalExecutionCosts,

    CAST(
        10000.0 * SUM(t.commission + t.slippage_cost)
        / NULLIF(SUM(t.gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps,

    CAST(
        AVG(CAST(t.slippage_bps AS DECIMAL(12,4)))
        AS DECIMAL(12,4)
    ) AS AverageSlippageBps

FROM dbo.Trades AS t

INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.strategy

ORDER BY ExecutionCostBps;
GO

-- ==========================================
-- SECTION 3: BUY VS SELL EXECUTION
-- ==========================================

SELECT
    side,
    COUNT(*) AS TotalTrades,
    SUM(quantity) AS TotalUnits,
    SUM(gross_amount) AS GrossTradingVolume,
    AVG(gross_amount) AS AverageTradeSize,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts,

    CAST(
        10000.0 * SUM(commission + slippage_cost)
        / NULLIF(SUM(gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps

FROM dbo.Trades

GROUP BY side

ORDER BY side;
GO

-- ==========================================
-- SECTION 4: SECTOR TRADING ANALYSIS
-- ==========================================

SELECT
    s.sector,
    COUNT(*) AS TotalTrades,
    COUNT(DISTINCT t.security_id)
        AS SecuritiesTraded,

    SUM(t.gross_amount) AS GrossTradingVolume,

    SUM(
        CASE WHEN t.side = 'BUY'
        THEN t.gross_amount ELSE 0 END
    ) AS BuyVolume,

    SUM(
        CASE WHEN t.side = 'SELL'
        THEN t.gross_amount ELSE 0 END
    ) AS SellVolume,

    SUM(
        CASE WHEN t.side = 'BUY'
        THEN t.gross_amount
        ELSE -t.gross_amount END
    ) AS NetPurchaseVolume,

    SUM(t.commission + t.slippage_cost)
        AS TotalExecutionCosts,

    CAST(
        10000.0 * SUM(t.commission + t.slippage_cost)
        / NULLIF(SUM(t.gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps

FROM dbo.Trades AS t

INNER JOIN dbo.Securities AS s
    ON t.security_id = s.security_id

GROUP BY s.sector

ORDER BY GrossTradingVolume DESC;
GO

-- ==========================================
-- SECTION 5: TOP 15 MOST TRADED SECURITIES
-- ==========================================

SELECT TOP 15
    s.ticker,
    s.sector,
    COUNT(*) AS TotalTrades,
    SUM(t.quantity) AS TotalUnitsTraded,
    SUM(t.gross_amount) AS GrossTradingVolume,
    SUM(t.commission + t.slippage_cost)
        AS TotalExecutionCosts

FROM dbo.Trades AS t

INNER JOIN dbo.Securities AS s
    ON t.security_id = s.security_id

GROUP BY
    s.ticker,
    s.sector

ORDER BY GrossTradingVolume DESC, s.ticker;
GO

-- ==========================================
-- SECTION 6: ANNUAL EXECUTION TRENDS
-- ==========================================

SELECT
    YEAR(trade_date) AS TradingYear,
    COUNT(*) AS TotalTrades,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts,
    SUM(commission + slippage_cost)
        AS TotalExecutionCosts,

    CAST(
        10000.0 * SUM(commission + slippage_cost)
        / NULLIF(SUM(gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps

FROM dbo.Trades

GROUP BY YEAR(trade_date)

ORDER BY TradingYear;
GO

-- ==========================================
-- SECTION 7: MONTHLY EXECUTION TRENDS
-- ==========================================

SELECT
    DATEFROMPARTS(
        YEAR(trade_date),
        MONTH(trade_date),
        1
    ) AS TradingMonth,

    COUNT(*) AS TotalTrades,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission + slippage_cost)
        AS TotalExecutionCosts,

    CAST(
        10000.0 * SUM(commission + slippage_cost)
        / NULLIF(SUM(gross_amount), 0)
        AS DECIMAL(12,4)
    ) AS ExecutionCostBps

FROM dbo.Trades

GROUP BY
    YEAR(trade_date),
    MONTH(trade_date)

ORDER BY TradingMonth;
GO

-- ==========================================
-- SECTION 8: PORTFOLIO EXECUTION RANKINGS
-- ==========================================

WITH PortfolioExecution AS
(
    SELECT
        p.portfolio_id,
        p.portfolio_name,
        COUNT(*) AS TotalTrades,
        SUM(t.gross_amount) AS GrossTradingVolume,

        SUM(t.commission + t.slippage_cost)
            AS TotalExecutionCosts,

        CAST(
            10000.0 *
            SUM(t.commission + t.slippage_cost)
            / NULLIF(SUM(t.gross_amount), 0)
            AS DECIMAL(18,8)
        ) AS ExecutionCostBps

    FROM dbo.Trades AS t

    INNER JOIN dbo.Portfolios AS p
        ON t.portfolio_id = p.portfolio_id

    GROUP BY
        p.portfolio_id,
        p.portfolio_name
)

SELECT
    DENSE_RANK() OVER (
        ORDER BY ExecutionCostBps ASC
    ) AS ExecutionEfficiencyRank,

    portfolio_name,
    TotalTrades,
    GrossTradingVolume,
    TotalExecutionCosts,

    CAST(
        ExecutionCostBps AS DECIMAL(12,4)
    ) AS ExecutionCostBps,

    DENSE_RANK() OVER (
        ORDER BY GrossTradingVolume DESC
    ) AS TradingVolumeRank

FROM PortfolioExecution

ORDER BY ExecutionEfficiencyRank, portfolio_id;
GO

PRINT 'TRADE EXECUTION ANALYTICS COMPLETED.';
GO
