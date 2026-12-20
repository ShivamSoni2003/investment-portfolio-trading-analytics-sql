-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 32: Financial Reporting Views
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
GO

-- ============================================================
-- VIEW 1: Daily security returns
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_DailySecurityReturns
AS

WITH PreviousPrices AS
(
    SELECT
        m.security_id,
        m.ticker,
        s.sector,
        m.trade_date,
        m.close_price,
        m.adjusted_close,
        m.volume,

        LAG(m.close_price) OVER
        (
            PARTITION BY m.security_id
            ORDER BY m.trade_date
        ) AS PreviousClose,

        LAG(m.adjusted_close) OVER
        (
            PARTITION BY m.security_id
            ORDER BY m.trade_date
        ) AS PreviousAdjustedClose

    FROM dbo.MarketPrices AS m

    INNER JOIN dbo.Securities AS s
        ON m.security_id = s.security_id
)

SELECT
    *,

    CAST(
        CAST(close_price AS FLOAT) /
        NULLIF(PreviousClose, 0) - 1
        AS DECIMAL(19, 10)
    ) AS DailyPriceReturn,

    CAST(
        CAST(adjusted_close AS FLOAT) /
        NULLIF(PreviousAdjustedClose, 0) - 1
        AS DECIMAL(19, 10)
    ) AS DailyAdjustedReturn

FROM PreviousPrices;
GO

-- ============================================================
-- VIEW 2: Trade execution details
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_TradeExecutionDetails
AS

SELECT
    t.trade_id,
    t.portfolio_id,
    p.portfolio_name,
    p.strategy,
    t.security_id,
    s.ticker,
    s.sector,
    t.trade_date,
    t.side,
    t.quantity,
    t.reference_price,
    t.execution_price,
    t.gross_amount,
    t.commission,
    t.slippage_bps,
    t.slippage_cost,
    t.net_cash_flow,

    t.commission + t.slippage_cost
        AS TotalExecutionCost,

    CAST(
        10000.0 *
        (t.commission + t.slippage_cost)
        / NULLIF(t.gross_amount, 0)
        AS DECIMAL(19, 4)
    ) AS ExecutionCostBps

FROM dbo.Trades AS t

INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON t.security_id = s.security_id;
GO

-- ============================================================
-- VIEW 3: Portfolio trading summary
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_PortfolioTradingSummary
AS

SELECT
    portfolio_id,
    portfolio_name,
    strategy,

    COUNT(*) AS TotalTrades,

    SUM(CASE WHEN side = 'BUY'
        THEN 1 ELSE 0 END) AS BuyTrades,

    SUM(CASE WHEN side = 'SELL'
        THEN 1 ELSE 0 END) AS SellTrades,

    SUM(CAST(quantity AS BIGINT))
        AS TotalUnitsTraded,

    SUM(gross_amount)
        AS GrossTradingVolume,

    AVG(gross_amount)
        AS AverageTradeSize,

    SUM(commission)
        AS TotalCommissions,

    SUM(slippage_cost)
        AS TotalSlippageCosts,

    SUM(TotalExecutionCost)
        AS TotalExecutionCosts,

    CAST(
        10000.0 * SUM(TotalExecutionCost)
        / NULLIF(SUM(gross_amount), 0)
        AS DECIMAL(19, 4)
    ) AS ExecutionCostBps

FROM dbo.vw_TradeExecutionDetails

GROUP BY
    portfolio_id,
    portfolio_name,
    strategy;
GO

-- ============================================================
-- VIEW 4: Portfolio cash balances
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_PortfolioCashBalances
AS

SELECT
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital,

    COUNT(t.trade_id) AS TotalTrades,

    COALESCE(
        SUM(
            CASE WHEN t.side = 'SELL'
                 THEN t.net_cash_flow
                 ELSE 0 END
        ), 0
    ) AS TotalCashInflows,

    COALESCE(
        SUM(
            CASE WHEN t.side = 'BUY'
                 THEN -t.net_cash_flow
                 ELSE 0 END
        ), 0
    ) AS TotalCashOutflows,

    COALESCE(SUM(t.net_cash_flow), 0)
        AS TotalNetCashFlow,

    CAST(
        p.initial_capital +
        COALESCE(SUM(t.net_cash_flow), 0)
        AS DECIMAL(19, 2)
    ) AS EndingCash

FROM dbo.Portfolios AS p

LEFT JOIN dbo.Trades AS t
    ON p.portfolio_id = t.portfolio_id

GROUP BY
    p.portfolio_id,
    p.portfolio_name,
    p.initial_capital;
GO

-- ============================================================
-- VIEW 5: Latest portfolio holdings
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_PortfolioHoldings
AS

WITH EndingPositions AS
(
    SELECT
        portfolio_id,
        security_id,

        SUM(
            CASE WHEN side = 'BUY'
                 THEN CAST(quantity AS BIGINT)
                 ELSE -CAST(quantity AS BIGINT)
            END
        ) AS EndingQuantity

    FROM dbo.Trades

    GROUP BY
        portfolio_id,
        security_id
),

ValuationDate AS
(
    SELECT MAX(trade_date) AS LatestDate
    FROM dbo.MarketPrices
)

SELECT
    e.portfolio_id,
    p.portfolio_name,
    e.security_id,
    s.ticker,
    s.sector,
    e.EndingQuantity,
    d.LatestDate AS ValuationDate,
    m.close_price AS ValuationPrice,

    CAST(
        e.EndingQuantity * m.close_price
        AS DECIMAL(19, 2)
    ) AS MarketValue

FROM EndingPositions AS e

INNER JOIN dbo.Portfolios AS p
    ON e.portfolio_id = p.portfolio_id

INNER JOIN dbo.Securities AS s
    ON e.security_id = s.security_id

CROSS JOIN ValuationDate AS d

LEFT JOIN dbo.MarketPrices AS m
    ON e.security_id = m.security_id
    AND m.trade_date = d.LatestDate

WHERE e.EndingQuantity > 0;
GO

-- ============================================================
-- VIEW 6: Portfolio valuation
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_PortfolioValuation
AS

WITH EquityValues AS
(
    SELECT
        portfolio_id,

        COUNT(*) AS OpenPositions,

        SUM(EndingQuantity) AS RemainingUnits,

        SUM(MarketValue) AS EquityMarketValue,

        SUM(
            CASE WHEN MarketValue IS NULL
                 THEN 1 ELSE 0 END
        ) AS MissingValuationPrices

    FROM dbo.vw_PortfolioHoldings

    GROUP BY portfolio_id
),

PortfolioValues AS
(
    SELECT
        p.portfolio_id,
        p.portfolio_name,
        p.strategy,
        p.risk_profile,
        p.initial_capital,
        c.EndingCash,

        COALESCE(e.OpenPositions, 0)
            AS OpenPositions,

        COALESCE(e.RemainingUnits, 0)
            AS RemainingUnits,

        COALESCE(e.MissingValuationPrices, 0)
            AS MissingValuationPrices,

        CASE
            WHEN e.MissingValuationPrices > 0
                THEN NULL
            ELSE COALESCE(e.EquityMarketValue, 0)
        END AS EquityMarketValue

    FROM dbo.Portfolios AS p

    INNER JOIN dbo.vw_PortfolioCashBalances AS c
        ON p.portfolio_id = c.portfolio_id

    LEFT JOIN EquityValues AS e
        ON p.portfolio_id = e.portfolio_id
)

SELECT
    *,

    EndingCash + EquityMarketValue
        AS NetAssetValue,

    EndingCash + EquityMarketValue
        - initial_capital AS TotalPnL,

    CAST(
        100.0 *
        (EndingCash + EquityMarketValue
         - initial_capital)
        / NULLIF(initial_capital, 0)
        AS DECIMAL(19, 4)
    ) AS TotalReturnPct,

    CAST(
        100.0 * EndingCash /
        NULLIF(EndingCash + EquityMarketValue, 0)
        AS DECIMAL(19, 4)
    ) AS CashAllocationPct

FROM PortfolioValues;
GO

-- ============================================================
-- VIEW 7: Portfolio sector exposure
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_PortfolioSectorExposure
AS

SELECT
    h.portfolio_id,
    h.portfolio_name,
    h.sector,

    COUNT(*) AS NumberOfHoldings,

    CASE
        WHEN COUNT(h.MarketValue) <> COUNT(*)
            THEN NULL
        ELSE SUM(h.MarketValue)
    END AS SectorMarketValue,

    CAST(
        100.0 * SUM(h.MarketValue) /
        NULLIF(v.EquityMarketValue, 0)
        AS DECIMAL(19, 4)
    ) AS EquityExposurePct,

    CAST(
        100.0 * SUM(h.MarketValue) /
        NULLIF(v.NetAssetValue, 0)
        AS DECIMAL(19, 4)
    ) AS NAVExposurePct

FROM dbo.vw_PortfolioHoldings AS h

INNER JOIN dbo.vw_PortfolioValuation AS v
    ON h.portfolio_id = v.portfolio_id

GROUP BY
    h.portfolio_id,
    h.portfolio_name,
    h.sector,
    v.EquityMarketValue,
    v.NetAssetValue;
GO

-- ============================================================
-- VIEW 8: Company financial statements
-- ============================================================

CREATE OR ALTER VIEW dbo.vw_CompanyFinancialStatements
AS

SELECT
    f.security_id,
    s.ticker,
    s.sector,
    f.cik,
    f.fiscal_period_end,

    YEAR(f.fiscal_period_end) AS FiscalYear,

    MAX(f.filing_date) AS LatestFilingDate,

    COUNT(DISTINCT f.metric) AS AvailableMetrics,

    MAX(CASE WHEN f.metric = 'revenue'
        THEN f.value_usd END) AS Revenue,

    MAX(CASE WHEN f.metric = 'net_income'
        THEN f.value_usd END) AS NetIncome,

    MAX(CASE WHEN f.metric = 'operating_income'
        THEN f.value_usd END) AS OperatingIncome,

    MAX(CASE WHEN f.metric = 'interest_expense'
        THEN f.value_usd END) AS InterestExpense,

    MAX(CASE WHEN f.metric = 'total_assets'
        THEN f.value_usd END) AS TotalAssets,

    MAX(CASE WHEN f.metric = 'total_liabilities'
        THEN f.value_usd END) AS TotalLiabilities,

    MAX(CASE WHEN f.metric = 'stockholders_equity'
        THEN f.value_usd END) AS StockholdersEquity,

    MAX(CASE WHEN f.metric = 'current_assets'
        THEN f.value_usd END) AS CurrentAssets,

    MAX(CASE WHEN f.metric = 'current_liabilities'
        THEN f.value_usd END) AS CurrentLiabilities,

    MAX(CASE WHEN f.metric = 'long_term_debt'
        THEN f.value_usd END) AS LongTermDebt,

    MAX(CASE WHEN f.metric = 'operating_cash_flow'
        THEN f.value_usd END) AS OperatingCashFlow,

    MAX(CASE WHEN f.metric = 'capital_expenditures'
        THEN f.value_usd END) AS CapitalExpenditures

FROM dbo.CompanyFundamentals AS f

INNER JOIN dbo.Securities AS s
    ON f.security_id = s.security_id

GROUP BY
    f.security_id,
    s.ticker,
    s.sector,
    f.cik,
    f.fiscal_period_end;
GO

-- ============================================================
-- SECTION 9: Verify created views
-- ============================================================

SELECT
    SCHEMA_NAME(schema_id) AS SchemaName,
    name AS ViewName,
    create_date,
    modify_date

FROM sys.views

WHERE name IN
(
    'vw_DailySecurityReturns',
    'vw_TradeExecutionDetails',
    'vw_PortfolioTradingSummary',
    'vw_PortfolioCashBalances',
    'vw_PortfolioHoldings',
    'vw_PortfolioValuation',
    'vw_PortfolioSectorExposure',
    'vw_CompanyFinancialStatements'
)

ORDER BY name;
GO

-- ============================================================
-- SECTION 10: Test financial reporting views
-- ============================================================

SELECT *
FROM dbo.vw_PortfolioValuation
ORDER BY NetAssetValue DESC;

SELECT *
FROM dbo.vw_PortfolioTradingSummary
ORDER BY GrossTradingVolume DESC;

SELECT *
FROM dbo.vw_PortfolioSectorExposure
ORDER BY portfolio_id, SectorMarketValue DESC;

SELECT TOP 10 *
FROM dbo.vw_DailySecurityReturns
ORDER BY security_id, trade_date;

SELECT TOP 10 *
FROM dbo.vw_CompanyFinancialStatements
ORDER BY ticker, fiscal_period_end;
GO

-- ============================================================
-- SECTION 11: Validation checks
-- ============================================================

-- Check 1: Eight views created

IF
(
    SELECT COUNT(*)
    FROM sys.views
    WHERE schema_id = SCHEMA_ID('dbo')
      AND name IN
      (
          'vw_DailySecurityReturns',
          'vw_TradeExecutionDetails',
          'vw_PortfolioTradingSummary',
          'vw_PortfolioCashBalances',
          'vw_PortfolioHoldings',
          'vw_PortfolioValuation',
          'vw_PortfolioSectorExposure',
          'vw_CompanyFinancialStatements'
      )
) <> 8
BEGIN
    THROW 50800, 'View creation count failed.', 1;
END;

-- Check 2: Market price records

IF
(
    SELECT COUNT(*)
    FROM dbo.vw_DailySecurityReturns
) <> 149292
BEGIN
    THROW 50801, 'Market data view count failed.', 1;
END;

-- Check 3: Trade records

IF
(
    SELECT COUNT(*)
    FROM dbo.vw_TradeExecutionDetails
) <> 10000
BEGIN
    THROW 50802, 'Trade view count failed.', 1;
END;

-- Check 4: Portfolio count

IF
(
    SELECT COUNT(*)
    FROM dbo.vw_PortfolioValuation
) <> 5
BEGIN
    THROW 50803, 'Portfolio view count failed.', 1;
END;

-- Check 5: Open positions

IF
(
    SELECT COUNT(*)
    FROM dbo.vw_PortfolioHoldings
) <> 205
BEGIN
    THROW 50804, 'Holdings view count failed.', 1;
END;

-- Check 6: Remaining units

IF
(
    SELECT SUM(EndingQuantity)
    FROM dbo.vw_PortfolioHoldings
) <> 53513
BEGIN
    THROW 50805, 'Remaining units failed.', 1;
END;

-- Check 7: Cash reconciliation

IF ABS(
    (SELECT SUM(EndingCash)
     FROM dbo.vw_PortfolioCashBalances)
    - 3246638.75
) > 0.01
BEGIN
    THROW 50806, 'Cash reconciliation failed.', 1;
END;

-- Check 8: Market valuation coverage

IF EXISTS
(
    SELECT 1
    FROM dbo.vw_PortfolioHoldings
    WHERE ValuationPrice IS NULL
       OR ValuationPrice <= 0
)
BEGIN
    THROW 50807, 'Missing valuation price.', 1;
END;

-- Check 9: NAV reconciliation

IF ABS(
    (SELECT SUM(NetAssetValue)
     FROM dbo.vw_PortfolioValuation)
    - 9931138.77
) > 5.00
BEGIN
    THROW 50808, 'NAV reconciliation failed.', 1;
END;

-- Check 10: Trading volume

IF ABS(
    (SELECT SUM(GrossTradingVolume)
     FROM dbo.vw_PortfolioTradingSummary)
    - 135429499.11
) > 0.01
BEGIN
    THROW 50809, 'Trading volume failed.', 1;
END;

-- Check 11: Execution costs

IF ABS(
    (SELECT SUM(TotalExecutionCosts)
     FROM dbo.vw_PortfolioTradingSummary)
    - 84295.03
) > 0.01
BEGIN
    THROW 50810, 'Execution costs failed.', 1;
END;

-- Check 12: Fundamental records

IF
(
    SELECT SUM(AvailableMetrics)
    FROM dbo.vw_CompanyFinancialStatements
) <> 5858
BEGIN
    THROW 50811, 'Fundamental records failed.', 1;
END;

-- Check 13: Sector exposure reconciliation

IF EXISTS
(
    SELECT 1

    FROM dbo.vw_PortfolioValuation AS v

    LEFT JOIN
    (
        SELECT
            portfolio_id,
            SUM(SectorMarketValue) AS TotalSectorValue

        FROM dbo.vw_PortfolioSectorExposure

        GROUP BY portfolio_id

    ) AS s
        ON v.portfolio_id = s.portfolio_id

    WHERE ABS(
        v.EquityMarketValue -
        COALESCE(s.TotalSectorValue, 0)
    ) > 0.01
)
BEGIN
    THROW 50812, 'Sector exposure failed.', 1;
END;

-- Check 14: Trade and valuation date alignment

IF EXISTS
(
    SELECT 1
    FROM dbo.Trades
    WHERE trade_date >
    (
        SELECT MAX(trade_date)
        FROM dbo.MarketPrices
    )
)
BEGIN
    THROW 50813, 'Trades exceed valuation date.', 1;
END;

-- ============================================================
-- SECTION 12: Final validation report
-- ============================================================

SELECT
    'Views created' AS ValidationCheck,
    'PASS' AS Status

UNION ALL
SELECT 'Market price records', 'PASS'

UNION ALL
SELECT 'Trade records', 'PASS'

UNION ALL
SELECT 'Portfolio count', 'PASS'

UNION ALL
SELECT 'Open positions', 'PASS'

UNION ALL
SELECT 'Remaining units', 'PASS'

UNION ALL
SELECT 'Cash reconciliation', 'PASS'

UNION ALL
SELECT 'Valuation price coverage', 'PASS'

UNION ALL
SELECT 'NAV reconciliation', 'PASS'

UNION ALL
SELECT 'Trading volume', 'PASS'

UNION ALL
SELECT 'Execution costs', 'PASS'

UNION ALL
SELECT 'Fundamental records', 'PASS'

UNION ALL
SELECT 'Sector exposure reconciliation', 'PASS'

UNION ALL
SELECT 'Trade and valuation date alignment', 'PASS';

PRINT 'ALL EIGHT FINANCIAL REPORTING VIEWS CREATED.';
PRINT 'ALL 14 VIEW VALIDATION CHECKS PASSED.';

GO