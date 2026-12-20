
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 16: Comprehensive Database Audit

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- Create temporary audit results table

DROP TABLE IF EXISTS #DatabaseAudit;

CREATE TABLE #DatabaseAudit
(
    audit_id INT IDENTITY(1,1),
    audit_category VARCHAR(50),
    validation_check VARCHAR(150),
    expected_value BIGINT,
    actual_value BIGINT
);

-- ==========================================
-- SECTION 1: TABLE RECORD COUNTS
-- ==========================================

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'Securities',
       100, COUNT(*)
FROM dbo.Securities;

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'Portfolios',
       5, COUNT(*)
FROM dbo.Portfolios;

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'MarketPrices',
       149292, COUNT(*)
FROM dbo.MarketPrices;

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'BenchmarkPrices',
       1508, COUNT(*)
FROM dbo.BenchmarkPrices;

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'SECCompanyMapping',
       100, COUNT(*)
FROM dbo.SECCompanyMapping;

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'CompanyFundamentals',
       5858, COUNT(*)
FROM dbo.CompanyFundamentals;

INSERT INTO #DatabaseAudit
SELECT 'Record Counts', 'Trades',
       10000, COUNT(*)
FROM dbo.Trades;

-- ==========================================
-- SECTION 2: DUPLICATE RECORD CHECKS
-- ==========================================

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate security IDs',
       0, COUNT(*) - COUNT(DISTINCT security_id)
FROM dbo.Securities;

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate tickers',
       0, COUNT(*) - COUNT(DISTINCT ticker)
FROM dbo.Securities;

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate portfolio IDs',
       0, COUNT(*) - COUNT(DISTINCT portfolio_id)
FROM dbo.Portfolios;

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate trade IDs',
       0, COUNT(*) - COUNT(DISTINCT trade_id)
FROM dbo.Trades;

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate market price keys',
       0, COUNT(*)
FROM
(
    SELECT security_id, trade_date
    FROM dbo.MarketPrices
    GROUP BY security_id, trade_date
    HAVING COUNT(*) > 1
) AS duplicates;

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate benchmark keys',
       0, COUNT(*)
FROM
(
    SELECT ticker, trade_date
    FROM dbo.BenchmarkPrices
    GROUP BY ticker, trade_date
    HAVING COUNT(*) > 1
) AS duplicates;

INSERT INTO #DatabaseAudit
SELECT 'Uniqueness', 'Duplicate fundamental keys',
       0, COUNT(*)
FROM
(
    SELECT security_id, fiscal_period_end, metric
    FROM dbo.CompanyFundamentals
    GROUP BY security_id, fiscal_period_end, metric
    HAVING COUNT(*) > 1
) AS duplicates;

-- ==========================================
-- SECTION 3: REFERENTIAL INTEGRITY
-- ==========================================

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Market prices without securities',
       0, COUNT(*)
FROM dbo.MarketPrices AS m
LEFT JOIN dbo.Securities AS s
    ON m.security_id = s.security_id
WHERE s.security_id IS NULL;

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Trades without securities',
       0, COUNT(*)
FROM dbo.Trades AS t
LEFT JOIN dbo.Securities AS s
    ON t.security_id = s.security_id
WHERE s.security_id IS NULL;

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Trades without portfolios',
       0, COUNT(*)
FROM dbo.Trades AS t
LEFT JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id
WHERE p.portfolio_id IS NULL;

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Trades without market prices',
       0, COUNT(*)
FROM dbo.Trades AS t
LEFT JOIN dbo.MarketPrices AS m
    ON t.security_id = m.security_id
    AND t.trade_date = m.trade_date
WHERE m.security_id IS NULL;

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Fundamentals without securities',
       0, COUNT(*)
FROM dbo.CompanyFundamentals AS f
LEFT JOIN dbo.Securities AS s
    ON f.security_id = s.security_id
WHERE s.security_id IS NULL;

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Securities without SEC mappings',
       0, COUNT(*)
FROM dbo.Securities AS s
LEFT JOIN dbo.SECCompanyMapping AS m
    ON s.security_id = m.security_id
WHERE m.security_id IS NULL;

INSERT INTO #DatabaseAudit
SELECT 'Referential Integrity',
       'Market dates without SPY benchmark',
       0, COUNT(DISTINCT m.trade_date)
FROM dbo.MarketPrices AS m
LEFT JOIN dbo.BenchmarkPrices AS b
    ON m.trade_date = b.trade_date
    AND b.ticker = 'SPY'
WHERE b.trade_date IS NULL;

-- ==========================================
-- SECTION 4: MARKET DATA QUALITY
-- ==========================================

INSERT INTO #DatabaseAudit
SELECT 'Market Data Quality',
       'Nonpositive market prices',
       0, COUNT(*)
FROM dbo.MarketPrices
WHERE open_price <= 0
   OR high_price <= 0
   OR low_price <= 0
   OR close_price <= 0
   OR adjusted_close <= 0;

INSERT INTO #DatabaseAudit
SELECT 'Market Data Quality',
       'Invalid market price ranges',
       0, COUNT(*)
FROM dbo.MarketPrices
WHERE high_price < low_price
   OR open_price NOT BETWEEN low_price AND high_price
   OR close_price NOT BETWEEN low_price AND high_price;

INSERT INTO #DatabaseAudit
SELECT 'Market Data Quality',
       'Negative market volume',
       0, COUNT(*)
FROM dbo.MarketPrices
WHERE volume < 0;

INSERT INTO #DatabaseAudit
SELECT 'Market Data Quality',
       'Securities with market price coverage',
       99, COUNT(DISTINCT security_id)
FROM dbo.MarketPrices;

INSERT INTO #DatabaseAudit
SELECT 'Market Data Quality',
       'Unique market trading dates',
       1508, COUNT(DISTINCT trade_date)
FROM dbo.MarketPrices;

-- ==========================================
-- SECTION 5: FUNDAMENTALS QUALITY
-- ==========================================

INSERT INTO #DatabaseAudit
SELECT 'Fundamentals Quality',
       'Invalid filing dates',
       0, COUNT(*)
FROM dbo.CompanyFundamentals
WHERE filing_date < fiscal_period_end;

INSERT INTO #DatabaseAudit
SELECT 'Fundamentals Quality',
       'Companies with financial records',
       100, COUNT(DISTINCT security_id)
FROM dbo.CompanyFundamentals;

INSERT INTO #DatabaseAudit
SELECT 'Fundamentals Quality',
       'Unique financial metrics',
       12, COUNT(DISTINCT metric)
FROM dbo.CompanyFundamentals;

INSERT INTO #DatabaseAudit
SELECT 'Fundamentals Quality',
       'Historical SEC reporting entities',
       101, COUNT(DISTINCT cik)
FROM dbo.CompanyFundamentals;

-- ==========================================
-- SECTION 6: TRANSACTION QUALITY
-- ==========================================

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Invalid trade sides',
       0, COUNT(*)
FROM dbo.Trades
WHERE side NOT IN ('BUY', 'SELL');

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Invalid trade quantities',
       0, COUNT(*)
FROM dbo.Trades
WHERE quantity <= 0;

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Invalid execution prices',
       0, COUNT(*)
FROM dbo.Trades
WHERE execution_price <= 0
   OR reference_price <= 0;

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Negative execution costs',
       0, COUNT(*)
FROM dbo.Trades
WHERE commission < 0
   OR slippage_cost < 0;

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Incorrect cash flow amounts',
       0, COUNT(*)
FROM dbo.Trades
WHERE net_cash_flow <>
    CASE
        WHEN side = 'BUY'
            THEN -(gross_amount + commission)
        WHEN side = 'SELL'
            THEN gross_amount - commission
    END;

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Incorrect slippage direction',
       0, COUNT(*)
FROM dbo.Trades
WHERE (side = 'BUY'
       AND execution_price < reference_price)
   OR (side = 'SELL'
       AND execution_price > reference_price);

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Buy transaction count',
       5440, COUNT(*)
FROM dbo.Trades
WHERE side = 'BUY';

INSERT INTO #DatabaseAudit
SELECT 'Transaction Quality',
       'Sell transaction count',
       4560, COUNT(*)
FROM dbo.Trades
WHERE side = 'SELL';

-- ==========================================
-- SECTION 7: FINAL AUDIT REPORT
-- ==========================================

SELECT
    audit_id,
    audit_category,
    validation_check,
    expected_value,
    actual_value,
    CASE
        WHEN expected_value = actual_value
            THEN 'PASS'
        ELSE 'FAIL'
    END AS audit_status
FROM #DatabaseAudit
ORDER BY audit_id;

-- Summary by audit category

SELECT
    audit_category,
    COUNT(*) AS TotalChecks,
    SUM(
        CASE WHEN expected_value = actual_value
        THEN 1 ELSE 0 END
    ) AS PassedChecks,
    SUM(
        CASE WHEN expected_value <> actual_value
        THEN 1 ELSE 0 END
    ) AS FailedChecks
FROM #DatabaseAudit
GROUP BY audit_category
ORDER BY audit_category;

-- Overall audit summary

SELECT
    COUNT(*) AS TotalAuditChecks,
    SUM(
        CASE WHEN expected_value = actual_value
        THEN 1 ELSE 0 END
    ) AS PassedChecks,
    SUM(
        CASE WHEN expected_value <> actual_value
        THEN 1 ELSE 0 END
    ) AS FailedChecks,
    CAST(
        100.0 * SUM(
            CASE WHEN expected_value = actual_value
            THEN 1 ELSE 0 END
        ) / NULLIF(COUNT(*), 0)
        AS DECIMAL(5,2)
    ) AS PassRatePct
FROM #DatabaseAudit;

-- Display failed checks only

SELECT *
FROM #DatabaseAudit
WHERE expected_value <> actual_value;

IF EXISTS (
    SELECT 1
    FROM #DatabaseAudit
    WHERE expected_value <> actual_value
)
BEGIN
    THROW 50037, 'Database audit failed.', 1;
END;

PRINT 'ALL DATABASE AUDIT CHECKS PASSED.';
GO
