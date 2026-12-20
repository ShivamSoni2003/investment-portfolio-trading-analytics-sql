
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 10: Import Portfolios Data

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Portfolios
    )
    BEGIN

        BULK INSERT dbo.Portfolios
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\portfolios.csv'
        WITH
        (
            FORMAT = 'CSV',
            FIRSTROW = 2,
            FIELDTERMINATOR = ',',
            ROWTERMINATOR = '0x0d0a',
            CODEPAGE = '65001',
            CHECK_CONSTRAINTS,
            TABLOCK
        );

    END
    ELSE
    BEGIN

        PRINT 'Portfolios table already contains data.';

    END;

    -- Validate portfolio count

    IF (
        SELECT COUNT(*)
        FROM dbo.Portfolios
    ) <> 5
    BEGIN

        THROW 50002,
            'Portfolio row count validation failed.',
            1;

    END;

    -- Validate total initial capital

    IF (
        SELECT SUM(initial_capital)
        FROM dbo.Portfolios
    ) <> 5000000.00
    BEGIN

        THROW 50003,
            'Initial capital validation failed.',
            1;

    END;

    COMMIT TRANSACTION;

    PRINT 'Portfolios import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify portfolio summary

SELECT
    COUNT(*) AS TotalPortfolios,
    COUNT(DISTINCT strategy) AS UniqueStrategies,
    SUM(initial_capital) AS TotalInitialCapital,
    AVG(initial_capital) AS AverageInitialCapital
FROM dbo.Portfolios;
GO

-- Display all investment portfolios

SELECT *
FROM dbo.Portfolios
ORDER BY portfolio_id;
GO

-- Analyze capital allocation by risk profile

SELECT
    risk_profile,
    COUNT(*) AS NumberOfPortfolios,
    SUM(initial_capital) AS TotalCapital,
    ROUND(
        100.0 * SUM(initial_capital) /
        NULLIF(
            (SELECT SUM(initial_capital)
             FROM dbo.Portfolios), 0
        ),
        2
    ) AS CapitalAllocationPct
FROM dbo.Portfolios
GROUP BY risk_profile
ORDER BY TotalCapital DESC, risk_profile;
GO
