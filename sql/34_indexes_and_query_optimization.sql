-- =====================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 34: Indexes and Query Performance Optimization
-- =====================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
GO

-- =====================================================
-- SECTION 1: Review existing indexes
-- =====================================================

SELECT
    OBJECT_NAME(i.object_id) AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    i.is_unique AS IsUnique,
    i.is_primary_key AS IsPrimaryKey
FROM sys.indexes AS i
INNER JOIN sys.tables AS t
    ON i.object_id = t.object_id
WHERE t.schema_id = SCHEMA_ID('dbo')
  AND i.index_id > 0
ORDER BY TableName, IndexName;
GO

-- =====================================================
-- SECTION 2: Baseline performance measurement
-- =====================================================

PRINT 'BASELINE PERFORMANCE BEFORE NEW INDEXES';

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT
    portfolio_id,
    COUNT(*) AS TotalTrades,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts
FROM dbo.Trades
WHERE portfolio_id = 1
  AND trade_date BETWEEN '20250101' AND '20251231'
GROUP BY portfolio_id;
GO

SELECT
    security_id,
    trade_date,
    close_price,
    volume
FROM dbo.MarketPrices
WHERE trade_date BETWEEN '20250101' AND '20250131'
ORDER BY trade_date, security_id;
GO

SELECT
    ticker,
    fiscal_period_end,
    metric,
    value_usd
FROM dbo.CompanyFundamentals
WHERE ticker = 'AAPL'
  AND filing_date <= '20251231'
ORDER BY fiscal_period_end DESC, metric;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- =====================================================
-- SECTION 3: Trade reporting index
-- =====================================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.Trades')
      AND name = 'IX_Trades_Portfolio_Date'
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_Trades_Portfolio_Date
    ON dbo.Trades (
        portfolio_id,
        trade_date
    )
    INCLUDE (
        security_id,
        side,
        quantity,
        gross_amount,
        commission,
        slippage_cost,
        net_cash_flow
    );

END;
GO

-- =====================================================
-- SECTION 4: FIFO and holdings reconstruction index
-- =====================================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.Trades')
      AND name = 'IX_Trades_Portfolio_Security_Date'
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_Trades_Portfolio_Security_Date
    ON dbo.Trades (
        portfolio_id,
        security_id,
        trade_date,
        trade_id
    )
    INCLUDE (
        side,
        quantity,
        execution_price,
        gross_amount,
        commission
    );

END;
GO

-- =====================================================
-- SECTION 5: Market price date index
-- =====================================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.MarketPrices')
      AND name = 'IX_MarketPrices_Date_Security'
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_MarketPrices_Date_Security
    ON dbo.MarketPrices (
        trade_date,
        security_id
    )
    INCLUDE (
        close_price,
        adjusted_close,
        volume
    );

END;
GO

-- =====================================================
-- SECTION 6: Company fundamentals reporting index
-- =====================================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.CompanyFundamentals')
      AND name = 'IX_Fundamentals_Ticker_FilingDate'
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_Fundamentals_Ticker_FilingDate
    ON dbo.CompanyFundamentals (
        ticker,
        filing_date
    )
    INCLUDE (
        security_id,
        cik,
        fiscal_period_end,
        metric,
        value_usd
    );

END;
GO

-- =====================================================
-- SECTION 7: Sector reporting index
-- =====================================================

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.Securities')
      AND name = 'IX_Securities_Sector'
)
BEGIN

    CREATE NONCLUSTERED INDEX
        IX_Securities_Sector
    ON dbo.Securities (
        sector,
        security_id
    )
    INCLUDE (
        ticker,
        asset_type
    );

END;
GO

-- =====================================================
-- SECTION 8: Update database statistics
-- =====================================================

UPDATE STATISTICS dbo.Trades;
UPDATE STATISTICS dbo.MarketPrices;
UPDATE STATISTICS dbo.CompanyFundamentals;
UPDATE STATISTICS dbo.Securities;
GO

-- =====================================================
-- SECTION 9: Post-index performance measurement
-- =====================================================

PRINT 'PERFORMANCE AFTER INDEX CREATION';

SET STATISTICS IO ON;
SET STATISTICS TIME ON;
GO

SELECT
    portfolio_id,
    COUNT(*) AS TotalTrades,
    SUM(gross_amount) AS GrossTradingVolume,
    SUM(commission) AS TotalCommissions,
    SUM(slippage_cost) AS TotalSlippageCosts
FROM dbo.Trades
WHERE portfolio_id = 1
  AND trade_date BETWEEN '20250101' AND '20251231'
GROUP BY portfolio_id;
GO

SELECT
    security_id,
    trade_date,
    close_price,
    volume
FROM dbo.MarketPrices
WHERE trade_date BETWEEN '20250101' AND '20250131'
ORDER BY trade_date, security_id;
GO

SELECT
    ticker,
    fiscal_period_end,
    metric,
    value_usd
FROM dbo.CompanyFundamentals
WHERE ticker = 'AAPL'
  AND filing_date <= '20251231'
ORDER BY fiscal_period_end DESC, metric;
GO

SET STATISTICS IO OFF;
SET STATISTICS TIME OFF;
GO

-- =====================================================
-- SECTION 10: Review newly created indexes
-- =====================================================

SELECT
    OBJECT_NAME(i.object_id) AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    i.is_disabled AS IsDisabled
FROM sys.indexes AS i
WHERE i.name IN (
    'IX_Trades_Portfolio_Date',
    'IX_Trades_Portfolio_Security_Date',
    'IX_MarketPrices_Date_Security',
    'IX_Fundamentals_Ticker_FilingDate',
    'IX_Securities_Sector'
)
ORDER BY TableName, IndexName;
GO

-- =====================================================
-- SECTION 11: Index storage analysis
-- =====================================================

SELECT
    OBJECT_NAME(i.object_id) AS TableName,
    i.name AS IndexName,
    SUM(p.row_count) AS IndexedRows,
    CAST(
        SUM(p.used_page_count) * 8.0 / 1024
        AS DECIMAL(12,4)
    ) AS IndexSizeMB
FROM sys.indexes AS i
INNER JOIN sys.dm_db_partition_stats AS p
    ON i.object_id = p.object_id
   AND i.index_id = p.index_id
WHERE i.name IN (
    'IX_Trades_Portfolio_Date',
    'IX_Trades_Portfolio_Security_Date',
    'IX_MarketPrices_Date_Security',
    'IX_Fundamentals_Ticker_FilingDate',
    'IX_Securities_Sector'
)
GROUP BY
    i.object_id,
    i.name
ORDER BY IndexSizeMB DESC;
GO

-- =====================================================
-- SECTION 12: Validate index creation
-- =====================================================

IF (
    SELECT COUNT(*)
    FROM sys.indexes
    WHERE is_disabled = 0
      AND (
          (object_id = OBJECT_ID('dbo.Trades')
           AND name IN (
               'IX_Trades_Portfolio_Date',
               'IX_Trades_Portfolio_Security_Date'
           ))
          OR
          (object_id = OBJECT_ID('dbo.MarketPrices')
           AND name = 'IX_MarketPrices_Date_Security')
          OR
          (object_id = OBJECT_ID('dbo.CompanyFundamentals')
           AND name = 'IX_Fundamentals_Ticker_FilingDate')
          OR
          (object_id = OBJECT_ID('dbo.Securities')
           AND name = 'IX_Securities_Sector')
      )
) <> 5
BEGIN
    THROW 50110, 'Index creation validation failed.', 1;
END;
GO

-- =====================================================
-- SECTION 13: Verify source data remains unchanged
-- =====================================================

SELECT
    'Trades' AS TableName,
    10000 AS ExpectedRows,
    COUNT(*) AS ActualRows,
    CASE WHEN COUNT(*) = 10000
         THEN 'PASS' ELSE 'FAIL' END AS Status
FROM dbo.Trades

UNION ALL

SELECT
    'MarketPrices',
    149292,
    COUNT(*),
    CASE WHEN COUNT(*) = 149292
         THEN 'PASS' ELSE 'FAIL' END
FROM dbo.MarketPrices

UNION ALL

SELECT
    'CompanyFundamentals',
    5858,
    COUNT(*),
    CASE WHEN COUNT(*) = 5858
         THEN 'PASS' ELSE 'FAIL' END
FROM dbo.CompanyFundamentals

UNION ALL

SELECT
    'Securities',
    100,
    COUNT(*),
    CASE WHEN COUNT(*) = 100
         THEN 'PASS' ELSE 'FAIL' END
FROM dbo.Securities;
GO

-- =====================================================
-- SECTION 14: Completion messages
-- =====================================================

PRINT 'ALL FIVE REPORTING INDEXES CREATED.';
PRINT 'QUERY PERFORMANCE MEASUREMENTS COMPLETED.';
PRINT 'REVIEW LOGICAL READS IN THE MESSAGES TAB.';
GO