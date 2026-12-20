
-- ============================================================
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 35: Final Comprehensive Database Audit
-- ============================================================

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;

DROP TABLE IF EXISTS #FinalAudit;

CREATE TABLE #FinalAudit
(
    AuditID INT IDENTITY(1,1) PRIMARY KEY,
    AuditCategory VARCHAR(60),
    ValidationCheck VARCHAR(150),
    ExpectedValue DECIMAL(28,4),
    ActualValue DECIMAL(28,4),
    Tolerance DECIMAL(18,4) DEFAULT 0
);

-- ============================================================
-- SECTION 1: Database record counts
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Database', 'Securities', 100, COUNT(*)
FROM dbo.Securities

UNION ALL

SELECT 'Database', 'Portfolios', 5, COUNT(*)
FROM dbo.Portfolios

UNION ALL

SELECT 'Database', 'Market price records', 149292, COUNT(*)
FROM dbo.MarketPrices

UNION ALL

SELECT 'Database', 'Benchmark price records', 1508, COUNT(*)
FROM dbo.BenchmarkPrices

UNION ALL

SELECT 'Database', 'SEC company mappings', 100, COUNT(*)
FROM dbo.SECCompanyMapping

UNION ALL

SELECT 'Database', 'Company fundamental records', 5858, COUNT(*)
FROM dbo.CompanyFundamentals

UNION ALL

SELECT 'Database', 'Trading transactions', 10000, COUNT(*)
FROM dbo.Trades;

-- ============================================================
-- SECTION 2: Market data integrity
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Market Data', 'Unique priced securities', 99,
       COUNT(DISTINCT security_id)
FROM dbo.MarketPrices

UNION ALL

SELECT 'Market Data', 'Unique trading days', 1508,
       COUNT(DISTINCT trade_date)
FROM dbo.MarketPrices

UNION ALL

SELECT 'Market Data', 'Nonpositive closing prices', 0, COUNT(*)
FROM dbo.MarketPrices
WHERE close_price <= 0 OR close_price IS NULL

UNION ALL

SELECT 'Market Data', 'Negative trading volume', 0, COUNT(*)
FROM dbo.MarketPrices
WHERE volume < 0 OR volume IS NULL

UNION ALL

SELECT 'Market Data', 'Invalid high-low prices', 0, COUNT(*)
FROM dbo.MarketPrices
WHERE high_price < low_price

UNION ALL

SELECT 'Market Data', 'Missing benchmark dates', 0,
       COUNT(DISTINCT m.trade_date)
FROM dbo.MarketPrices AS m
LEFT JOIN dbo.BenchmarkPrices AS b
    ON m.trade_date = b.trade_date
    AND b.ticker = 'SPY'
WHERE b.trade_date IS NULL;

-- ============================================================
-- SECTION 3: Referential integrity
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Referential Integrity', 'Trades without securities',
       0, COUNT(*)
FROM dbo.Trades AS t
LEFT JOIN dbo.Securities AS s
    ON t.security_id = s.security_id
WHERE s.security_id IS NULL

UNION ALL

SELECT 'Referential Integrity', 'Trades without portfolios',
       0, COUNT(*)
FROM dbo.Trades AS t
LEFT JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id
WHERE p.portfolio_id IS NULL

UNION ALL

SELECT 'Referential Integrity', 'Trades without market prices',
       0, COUNT(*)
FROM dbo.Trades AS t
LEFT JOIN dbo.MarketPrices AS m
    ON t.security_id = m.security_id
    AND t.trade_date = m.trade_date
WHERE m.security_id IS NULL

UNION ALL

SELECT 'Referential Integrity', 'Fundamentals without securities',
       0, COUNT(*)
FROM dbo.CompanyFundamentals AS f
LEFT JOIN dbo.Securities AS s
    ON f.security_id = s.security_id
WHERE s.security_id IS NULL;

-- ============================================================
-- SECTION 4: Trading activity reconciliation
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Trading', 'Buy transactions', 5440, COUNT(*)
FROM dbo.Trades
WHERE side = 'BUY'

UNION ALL

SELECT 'Trading', 'Sell transactions', 4560, COUNT(*)
FROM dbo.Trades
WHERE side = 'SELL'

UNION ALL

SELECT 'Trading', 'Invalid trade quantities', 0, COUNT(*)
FROM dbo.Trades
WHERE quantity <= 0 OR quantity IS NULL

UNION ALL

SELECT 'Trading', 'Invalid trade direction', 0, COUNT(*)
FROM dbo.Trades
WHERE side NOT IN ('BUY', 'SELL') OR side IS NULL

UNION ALL

SELECT 'Trading', 'Portfolios with incorrect trade counts',
       0, COUNT(*)
FROM
(
    SELECT p.portfolio_id
    FROM dbo.Portfolios AS p
    LEFT JOIN dbo.Trades AS t
        ON p.portfolio_id = t.portfolio_id
    GROUP BY p.portfolio_id
    HAVING COUNT(t.trade_id) <> 2000
) AS InvalidTradeCounts;

-- ============================================================
-- SECTION 5: Trading cost reconciliation
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck,
     ExpectedValue, ActualValue, Tolerance)
SELECT 'Trading Costs', 'Gross trading volume',
       135429499.11, SUM(gross_amount), 0.01
FROM dbo.Trades

UNION ALL

SELECT 'Trading Costs', 'Total commissions',
       10000.00, SUM(commission), 0.01
FROM dbo.Trades

UNION ALL

SELECT 'Trading Costs', 'Total slippage costs',
       74295.03, SUM(slippage_cost), 0.01
FROM dbo.Trades

UNION ALL

SELECT 'Trading Costs', 'Total execution costs',
       84295.03,
       SUM(commission) + SUM(slippage_cost), 0.01
FROM dbo.Trades;

-- ============================================================
-- SECTION 6: Independent cash reconstruction
-- ============================================================

DROP TABLE IF EXISTS #AuditCash;

SELECT
    t.trade_id,
    t.portfolio_id,
    t.trade_date,
    p.initial_capital +
    SUM(
        CASE
            WHEN t.side = 'BUY'
                THEN -t.gross_amount - t.commission
            WHEN t.side = 'SELL'
                THEN t.gross_amount - t.commission
        END
    ) OVER
    (
        PARTITION BY t.portfolio_id
        ORDER BY t.trade_date, t.trade_id
        ROWS UNBOUNDED PRECEDING
    ) AS CashBalance,

    ROW_NUMBER() OVER
    (
        PARTITION BY t.portfolio_id
        ORDER BY t.trade_date DESC, t.trade_id DESC
    ) AS ReverseSequence

INTO #AuditCash

FROM dbo.Trades AS t
INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id;

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck,
     ExpectedValue, ActualValue, Tolerance)
SELECT 'Cash Accounting', 'Total initial capital',
       5000000.00, SUM(initial_capital), 0.01
FROM dbo.Portfolios

UNION ALL

SELECT 'Cash Accounting', 'Aggregate ending cash',
       3246638.75, SUM(CashBalance), 0.01
FROM #AuditCash
WHERE ReverseSequence = 1

UNION ALL

SELECT 'Cash Accounting', 'Negative cash balances',
       0, COUNT(*), 0
FROM #AuditCash
WHERE CashBalance < 0;

-- ============================================================
-- SECTION 7: Independent position reconstruction
-- ============================================================

DROP TABLE IF EXISTS #AuditPositions;

SELECT
    portfolio_id,
    security_id,
    SUM(
        CASE
            WHEN side = 'BUY' THEN quantity
            WHEN side = 'SELL' THEN -quantity
        END
    ) AS EndingQuantity

INTO #AuditPositions

FROM dbo.Trades
GROUP BY portfolio_id, security_id;

DROP TABLE IF EXISTS #AuditRunningPositions;

SELECT
    trade_id,
    portfolio_id,
    security_id,
    SUM(
        CASE
            WHEN side = 'BUY' THEN quantity
            WHEN side = 'SELL' THEN -quantity
        END
    ) OVER
    (
        PARTITION BY portfolio_id, security_id
        ORDER BY trade_date, trade_id
        ROWS UNBOUNDED PRECEDING
    ) AS RunningQuantity

INTO #AuditRunningPositions

FROM dbo.Trades;

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Position Accounting', 'Total open positions',
       205, COUNT(*)
FROM #AuditPositions
WHERE EndingQuantity > 0

UNION ALL

SELECT 'Position Accounting', 'Remaining investment units',
       53513, SUM(EndingQuantity)
FROM #AuditPositions

UNION ALL

SELECT 'Position Accounting', 'Negative ending positions',
       0, COUNT(*)
FROM #AuditPositions
WHERE EndingQuantity < 0

UNION ALL

SELECT 'Position Accounting', 'Historical short positions',
       0, COUNT(*)
FROM #AuditRunningPositions
WHERE RunningQuantity < 0;

-- ============================================================
-- SECTION 8: Portfolio valuation reconciliation
-- ============================================================

DECLARE @ValuationDate DATE = '2025-12-31';

DROP TABLE IF EXISTS #AuditValuation;

SELECT
    p.portfolio_id,
    p.security_id,
    p.EndingQuantity,
    m.close_price,
    CAST(
        ROUND(p.EndingQuantity * m.close_price, 2)
        AS DECIMAL(28,2)
    ) AS MarketValue

INTO #AuditValuation

FROM #AuditPositions AS p
LEFT JOIN dbo.MarketPrices AS m
    ON p.security_id = m.security_id
    AND m.trade_date = @ValuationDate
WHERE p.EndingQuantity > 0;

DECLARE @EndingCash DECIMAL(28,2);
DECLARE @EquityMarketValue DECIMAL(28,2);
DECLARE @TotalNAV DECIMAL(28,2);
DECLARE @InitialCapital DECIMAL(28,2);

SELECT @EndingCash = SUM(CashBalance)
FROM #AuditCash
WHERE ReverseSequence = 1;

SELECT @EquityMarketValue = SUM(MarketValue)
FROM #AuditValuation;

SELECT @InitialCapital = SUM(initial_capital)
FROM dbo.Portfolios;

SET @TotalNAV = @EndingCash + @EquityMarketValue;

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck,
     ExpectedValue, ActualValue, Tolerance)
SELECT 'Valuation', 'Missing valuation prices',
       0, COUNT(*), 0
FROM #AuditValuation
WHERE close_price IS NULL

UNION ALL

SELECT 'Valuation', 'Total equity market value',
       6684500.02, @EquityMarketValue, 0.01

UNION ALL

SELECT 'Valuation', 'Total net asset value',
       9931138.77, @TotalNAV, 0.01

UNION ALL

SELECT 'Valuation', 'Combined investment profit',
       4931138.77, @TotalNAV - @InitialCapital, 0.01

UNION ALL

SELECT 'Valuation', 'Total cumulative return percentage',
       98.6228,
       100.0 * (@TotalNAV - @InitialCapital)
       / NULLIF(@InitialCapital, 0),
       0.0001;

-- ============================================================
-- SECTION 9: Corporate fundamental data integrity
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Fundamentals', 'Companies with financial records',
       100, COUNT(DISTINCT security_id)
FROM dbo.CompanyFundamentals

UNION ALL

SELECT 'Fundamentals', 'Unique financial metrics',
       12, COUNT(DISTINCT metric)
FROM dbo.CompanyFundamentals

UNION ALL

SELECT 'Fundamentals', 'Historical reporting entities',
       101, COUNT(DISTINCT cik)
FROM dbo.CompanyFundamentals

UNION ALL

SELECT 'Fundamentals', 'Invalid filing dates',
       0, COUNT(*)
FROM dbo.CompanyFundamentals
WHERE filing_date < fiscal_period_end
   OR filing_date IS NULL

UNION ALL

SELECT 'Fundamentals', 'Missing SEC mapping identifiers',
       0, COUNT(*)
FROM dbo.SECCompanyMapping
WHERE cik IS NULL OR LTRIM(RTRIM(cik)) = '';

-- ============================================================
-- SECTION 10: Reporting infrastructure
-- ============================================================

INSERT INTO #FinalAudit
    (AuditCategory, ValidationCheck, ExpectedValue, ActualValue)
SELECT 'Infrastructure', 'Financial reporting views',
       8, COUNT(*)
FROM sys.views
WHERE schema_id = SCHEMA_ID('dbo')
AND name IN
(
    'vw_CompanyFinancialStatements',
    'vw_DailySecurityReturns',
    'vw_PortfolioCashBalances',
    'vw_PortfolioHoldings',
    'vw_PortfolioSectorExposure',
    'vw_PortfolioTradingSummary',
    'vw_PortfolioValuation',
    'vw_TradeExecutionDetails'
)

UNION ALL

SELECT 'Infrastructure', 'Financial reporting procedures',
       5, COUNT(*)
FROM sys.procedures
WHERE schema_id = SCHEMA_ID('dbo')
AND name IN
(
    'usp_CompanyFundamentals',
    'usp_PortfolioHoldings',
    'usp_PortfolioSectorExposure',
    'usp_PortfolioValuation',
    'usp_TradeExecutionReport'
);

-- Display all enabled indexes on project tables

SELECT
    OBJECT_NAME(i.object_id) AS TableName,
    i.name AS IndexName,
    i.type_desc AS IndexType,
    i.is_unique AS IsUnique,
    i.is_primary_key AS IsPrimaryKey
FROM sys.indexes AS i
WHERE OBJECT_NAME(i.object_id) IN
(
    'Securities',
    'Portfolios',
    'MarketPrices',
    'BenchmarkPrices',
    'SECCompanyMapping',
    'CompanyFundamentals',
    'Trades'
)
AND i.index_id > 0
AND i.is_disabled = 0
ORDER BY TableName, IndexName;

-- ============================================================
-- SECTION 11: Final detailed audit results
-- ============================================================

SELECT
    AuditID,
    AuditCategory,
    ValidationCheck,
    ExpectedValue,
    ActualValue,
    ActualValue - ExpectedValue AS Difference,
    Tolerance,

    CASE
        WHEN ActualValue IS NOT NULL
         AND ABS(ActualValue - ExpectedValue) <= Tolerance
        THEN 'PASS'
        ELSE 'FAIL'
    END AS AuditStatus

FROM #FinalAudit
ORDER BY AuditID;

-- ============================================================
-- SECTION 12: Audit summary by category
-- ============================================================

SELECT
    AuditCategory,
    COUNT(*) AS TotalChecks,

    SUM(
        CASE
            WHEN ActualValue IS NOT NULL
             AND ABS(ActualValue - ExpectedValue) <= Tolerance
            THEN 1 ELSE 0
        END
    ) AS PassedChecks,

    SUM(
        CASE
            WHEN ActualValue IS NULL
              OR ABS(ActualValue - ExpectedValue) > Tolerance
            THEN 1 ELSE 0
        END
    ) AS FailedChecks

FROM #FinalAudit
GROUP BY AuditCategory
ORDER BY AuditCategory;

-- ============================================================
-- SECTION 13: Overall audit score
-- ============================================================

SELECT
    COUNT(*) AS TotalAuditChecks,

    SUM(
        CASE
            WHEN ActualValue IS NOT NULL
             AND ABS(ActualValue - ExpectedValue) <= Tolerance
            THEN 1 ELSE 0
        END
    ) AS PassedChecks,

    SUM(
        CASE
            WHEN ActualValue IS NULL
              OR ABS(ActualValue - ExpectedValue) > Tolerance
            THEN 1 ELSE 0
        END
    ) AS FailedChecks,

    CAST(
        100.0 * SUM(
            CASE
                WHEN ActualValue IS NOT NULL
                 AND ABS(ActualValue - ExpectedValue) <= Tolerance
                THEN 1 ELSE 0
            END
        ) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10,2)
    ) AS AuditPassRatePct

FROM #FinalAudit;

-- ============================================================
-- SECTION 14: Final project financial summary
-- ============================================================

SELECT
    @ValuationDate AS ValuationDate,
    @InitialCapital AS TotalInitialCapital,
    @EndingCash AS TotalEndingCash,
    @EquityMarketValue AS TotalEquityMarketValue,
    @TotalNAV AS TotalNetAssetValue,
    @TotalNAV - @InitialCapital AS TotalInvestmentProfit,

    CAST(
        100.0 * (@TotalNAV - @InitialCapital)
        / NULLIF(@InitialCapital, 0)
        AS DECIMAL(12,4)
    ) AS TotalReturnPct,

    (
        SELECT COUNT(*) FROM dbo.Securities
    ) +
    (
        SELECT COUNT(*) FROM dbo.Portfolios
    ) +
    (
        SELECT COUNT(*) FROM dbo.MarketPrices
    ) +
    (
        SELECT COUNT(*) FROM dbo.BenchmarkPrices
    ) +
    (
        SELECT COUNT(*) FROM dbo.SECCompanyMapping
    ) +
    (
        SELECT COUNT(*) FROM dbo.CompanyFundamentals
    ) +
    (
        SELECT COUNT(*) FROM dbo.Trades
    ) AS TotalDatabaseRecords;

-- ============================================================
-- SECTION 15: Failed audit checks
-- ============================================================

SELECT *
FROM #FinalAudit
WHERE ActualValue IS NULL
   OR ABS(ActualValue - ExpectedValue) > Tolerance;

IF EXISTS
(
    SELECT 1
    FROM #FinalAudit
    WHERE ActualValue IS NULL
       OR ABS(ActualValue - ExpectedValue) > Tolerance
)
BEGIN
    THROW 50080, 'Final database audit failed. Review failed checks.', 1;
END;

-- ============================================================
-- SECTION 16: Completion messages
-- ============================================================

PRINT 'FINAL COMPREHENSIVE DATABASE AUDIT COMPLETED.';
PRINT 'ALL DATABASE AND FINANCIAL RECONCILIATION CHECKS PASSED.';
PRINT 'DATABASE READY FOR FINAL REPORTING AND EXPORT.';

GO
