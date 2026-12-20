
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 18: Portfolio Cash Balance Reconstruction

USE InvestmentPortfolioAnalytics;
GO

SET NOCOUNT ON;

-- ==========================================
-- SECTION 1: CREATE RUNNING CASH BALANCES
-- ==========================================

DROP TABLE IF EXISTS #CashLedger;

SELECT
    t.trade_id,
    t.portfolio_id,
    p.portfolio_name,
    t.trade_date,
    t.security_id,
    t.side,
    t.quantity,
    t.gross_amount,
    t.commission,
    t.net_cash_flow,
    p.initial_capital,

    CAST(
        SUM(t.net_cash_flow) OVER
        (
            PARTITION BY t.portfolio_id
            ORDER BY t.trade_date, t.trade_id
            ROWS BETWEEN UNBOUNDED PRECEDING
                AND CURRENT ROW
        )
        AS DECIMAL(28,2)
    ) AS CumulativeNetCashFlow,

    CAST(
        p.initial_capital +
        CAST(
            SUM(t.net_cash_flow) OVER
            (
                PARTITION BY t.portfolio_id
                ORDER BY t.trade_date, t.trade_id
                ROWS BETWEEN UNBOUNDED PRECEDING
                    AND CURRENT ROW
            )
            AS DECIMAL(28,2)
        )
        AS DECIMAL(28,2)
    ) AS CashBalance,

    ROW_NUMBER() OVER
    (
        PARTITION BY t.portfolio_id
        ORDER BY t.trade_date DESC, t.trade_id DESC
    ) AS ReverseTradeSequence

INTO #CashLedger

FROM dbo.Trades AS t

INNER JOIN dbo.Portfolios AS p
    ON t.portfolio_id = p.portfolio_id;

-- ==========================================
-- SECTION 2: CASH LEDGER PREVIEW
-- ==========================================

SELECT TOP 30
    trade_id,
    portfolio_id,
    portfolio_name,
    trade_date,
    side,
    gross_amount,
    commission,
    net_cash_flow,
    CumulativeNetCashFlow,
    CashBalance

FROM #CashLedger

ORDER BY portfolio_id, trade_date, trade_id;

-- ==========================================
-- SECTION 3: PORTFOLIO CASH SUMMARY
-- ==========================================

SELECT
    portfolio_id,
    portfolio_name,
    MAX(initial_capital) AS InitialCapital,
    COUNT(*) AS TotalTrades,

    SUM(
        CASE WHEN net_cash_flow > 0
        THEN net_cash_flow ELSE 0 END
    ) AS TotalCashInflows,

    SUM(
        CASE WHEN net_cash_flow < 0
        THEN -net_cash_flow ELSE 0 END
    ) AS TotalCashOutflows,

    SUM(net_cash_flow) AS TotalNetCashFlow,

    MIN(CashBalance) AS MinimumPostTradeCash,

    MAX(CashBalance) AS MaximumPostTradeCash,

    MAX(
        CASE WHEN ReverseTradeSequence = 1
        THEN CashBalance END
    ) AS EndingCash

FROM #CashLedger

GROUP BY portfolio_id, portfolio_name

ORDER BY portfolio_id;

-- ==========================================
-- SECTION 4: NEGATIVE CASH VALIDATION
-- ==========================================

SELECT
    portfolio_id,
    portfolio_name,
    COUNT(*) AS NegativeCashEvents

FROM #CashLedger

WHERE CashBalance < 0

GROUP BY portfolio_id, portfolio_name;

-- ==========================================
-- SECTION 5: ENDING CASH RECONCILIATION
-- ==========================================

DROP TABLE IF EXISTS #ExpectedCash;

CREATE TABLE #ExpectedCash
(
    portfolio_id INT PRIMARY KEY,
    expected_ending_cash DECIMAL(18,2)
);

INSERT INTO #ExpectedCash
VALUES
    (1, 592371.37),
    (2, 906982.13),
    (3, 1205228.57),
    (4, 381703.10),
    (5, 160353.58);

DROP TABLE IF EXISTS #CashReconciliation;

SELECT
    e.portfolio_id,
    c.portfolio_name,
    e.expected_ending_cash AS ExpectedEndingCash,
    c.CashBalance AS ActualEndingCash,

    c.CashBalance - e.expected_ending_cash
        AS CashDifference,

    CASE
        WHEN c.CashBalance = e.expected_ending_cash
        THEN 'PASS'
        ELSE 'FAIL'
    END AS ReconciliationStatus

INTO #CashReconciliation

FROM #ExpectedCash AS e

LEFT JOIN #CashLedger AS c
    ON e.portfolio_id = c.portfolio_id
    AND c.ReverseTradeSequence = 1;

SELECT *
FROM #CashReconciliation
ORDER BY portfolio_id;

-- ==========================================
-- SECTION 6: DAILY END-OF-DAY CASH
-- ==========================================

WITH TradingCalendar AS
(
    SELECT
        p.portfolio_id,
        p.portfolio_name,
        p.initial_capital,
        b.trade_date

    FROM dbo.Portfolios AS p

    INNER JOIN dbo.BenchmarkPrices AS b
        ON b.ticker = p.benchmark_ticker
        AND b.trade_date >= p.inception_date
),
DailyCashFlows AS
(
    SELECT
        portfolio_id,
        trade_date,
        SUM(net_cash_flow) AS DailyNetCashFlow,
        COUNT(*) AS DailyTrades

    FROM dbo.Trades

    GROUP BY portfolio_id, trade_date
),
DailyCash AS
(
    SELECT
        c.portfolio_id,
        c.portfolio_name,
        c.trade_date,
        c.initial_capital,

        COALESCE(f.DailyTrades, 0)
            AS DailyTrades,

        COALESCE(f.DailyNetCashFlow, 0)
            AS DailyNetCashFlow

    FROM TradingCalendar AS c

    LEFT JOIN DailyCashFlows AS f
        ON c.portfolio_id = f.portfolio_id
        AND c.trade_date = f.trade_date
)

SELECT
    portfolio_id,
    portfolio_name,
    trade_date,
    DailyTrades,
    DailyNetCashFlow,

    CAST(
        initial_capital +
        CAST(
            SUM(DailyNetCashFlow) OVER
            (
                PARTITION BY portfolio_id
                ORDER BY trade_date
                ROWS BETWEEN UNBOUNDED PRECEDING
                    AND CURRENT ROW
            )
            AS DECIMAL(28,2)
        )
        AS DECIMAL(28,2)
    ) AS EndOfDayCash

FROM DailyCash

ORDER BY portfolio_id, trade_date;

-- ==========================================
-- SECTION 7: FINAL VALIDATION SUMMARY
-- ==========================================

SELECT
    COUNT(*) AS TotalLedgerRecords,
    COUNT(DISTINCT portfolio_id) AS TotalPortfolios,

    SUM(
        CASE WHEN CashBalance < 0
        THEN 1 ELSE 0 END
    ) AS NegativeCashEvents,

    SUM(
        CASE WHEN ReverseTradeSequence = 1
        THEN CashBalance ELSE 0 END
    ) AS TotalEndingCash

FROM #CashLedger;

SELECT
    COUNT(*) AS PortfoliosReconciled,

    SUM(
        CASE WHEN ReconciliationStatus = 'PASS'
        THEN 1 ELSE 0 END
    ) AS PassedReconciliations,

    SUM(
        CASE WHEN ReconciliationStatus = 'FAIL'
        THEN 1 ELSE 0 END
    ) AS FailedReconciliations

FROM #CashReconciliation;

-- ==========================================
-- SECTION 8: ENFORCE VALIDATION
-- ==========================================

IF (SELECT COUNT(*) FROM #CashLedger) <> 10000
BEGIN
    THROW 50038, 'Cash ledger record count failed.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #CashLedger
    WHERE CashBalance < 0
)
BEGIN
    THROW 50039, 'Negative cash balances detected.', 1;
END;

IF EXISTS
(
    SELECT 1
    FROM #CashReconciliation
    WHERE ReconciliationStatus = 'FAIL'
)
BEGIN
    THROW 50040, 'Cash reconciliation failed.', 1;
END;

IF
(
    SELECT SUM(CashBalance)
    FROM #CashLedger
    WHERE ReverseTradeSequence = 1
) <> 3246638.75
BEGIN
    THROW 50041, 'Aggregate ending cash failed.', 1;
END;

PRINT 'PORTFOLIO CASH RECONSTRUCTION COMPLETED.';
PRINT 'ALL CASH RECONCILIATION CHECKS PASSED.';
GO
