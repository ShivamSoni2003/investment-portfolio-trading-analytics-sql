
-- Project: Investment Portfolio & Trading Analytics
-- Author: Shivam Soni
-- Program 01: Database Creation

USE master;
GO

IF DB_ID('InvestmentPortfolioAnalytics') IS NULL
BEGIN
    CREATE DATABASE InvestmentPortfolioAnalytics;
END;
GO

USE InvestmentPortfolioAnalytics;
GO

SELECT
    DB_NAME() AS DatabaseName,
    GETDATE() AS VerificationTime;
GO
