
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- SQL Program 09: Import Securities Data

USE InvestmentPortfolioAnalytics;
GO

SET XACT_ABORT ON;

BEGIN TRY

    BEGIN TRANSACTION;

    IF NOT EXISTS (
        SELECT 1
        FROM dbo.Securities
    )
    BEGIN

        BULK INSERT dbo.Securities
        FROM 'C:\Projects\investment-portfolio-trading-analytics-sql\data\securities.csv'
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

        PRINT 'Securities table already contains data.';

    END;

    IF (
        SELECT COUNT(*)
        FROM dbo.Securities
    ) <> 100
    BEGIN

        THROW 50001,
            'Securities row count validation failed.',
            1;

    END;

    COMMIT TRANSACTION;

    PRINT 'Securities import completed successfully.';

END TRY

BEGIN CATCH

    IF @@TRANCOUNT > 0
        ROLLBACK TRANSACTION;

    THROW;

END CATCH;
GO

-- Verify total securities

SELECT
    COUNT(*) AS TotalSecurities,
    COUNT(DISTINCT ticker) AS UniqueTickers,
    COUNT(DISTINCT sector) AS UniqueSectors
FROM dbo.Securities;
GO

-- Verify sector distribution

SELECT
    sector,
    COUNT(*) AS NumberOfSecurities
FROM dbo.Securities
GROUP BY sector
ORDER BY NumberOfSecurities DESC, sector;
GO

-- Preview imported securities

SELECT TOP 10 *
FROM dbo.Securities
ORDER BY security_id;
GO
