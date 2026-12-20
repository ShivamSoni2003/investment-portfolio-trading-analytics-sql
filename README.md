# Investment Portfolio & Trading Analytics | SQL Server

**Author:** Shivam Soni  
**Primary Technology:** Microsoft SQL Server (T-SQL)  
**Supporting Technology:** Python  
**Analysis Period:** January 2020 – December 2025

## Executive Summary

An end-to-end SQL-based financial analytics system integrating investment portfolio management, trading execution analytics, FIFO accounting, quantitative risk measurement, corporate fundamental analysis and database performance optimization.

The project processes historical equity market data, SEC financial statements and 10,000 simulated investment transactions across five portfolios with $5 million in initial capital.

Microsoft SQL Server serves as the primary analytical engine, while Python supports data acquisition, validation and visualization.

## Project Highlights

| Metric | Result |
|---|---:|
| Relational database records | 166,863 |
| Historical equity price observations | 149,292 |
| Securities in master database | 100 |
| Equity sectors | 11 |
| Investment portfolios | 5 |
| Simulated trading transactions | 10,000 |
| Initial simulated capital | $5,000,000 |
| Gross simulated trading volume | $135,429,499 |
| Daily portfolio valuations | 7,540 |
| Corporate fundamental observations | 5,858 |
| SQL programs | 37 |
| Python programs | 24 |
| Relational database tables | 7 |
| SQL views | 8 |
| Stored procedures | 5 |
| Additional reporting indexes | 5 |
| Analytical reports generated | 45 |
| Analytical visualizations | 29 |
| Combined benchmark logical read reduction | 98.66% |

## Table of Contents

- Project Objectives
- Technology Stack
- Database Architecture
- Data Sources
- Investment Portfolio Performance
- FIFO Accounting and Portfolio Valuation
- Trading Execution Analytics
- Quantitative Risk Analysis
- Sector Exposure and Diversification
- Corporate Fundamental Analysis
- SQL Engineering and Performance Optimization
- Financial Validation
- Repository Structure
- Documentation
- Reproduction Instructions
- Limitations
- Author

## 1. Project Objectives

The project demonstrates the application of SQL and financial economics to practical investment analytics.

Key objectives include:

- Designing a structured relational financial database.
- Processing historical market and corporate financial data.
- Reconstructing investment transactions, cash balances and holdings.
- Implementing FIFO cost basis accounting.
- Calculating realized and unrealized investment profits.
- Evaluating portfolio performance against a market benchmark.
- Measuring investment risk and risk-adjusted performance.
- Analyzing corporate financial health.
- Developing reusable financial reporting infrastructure.
- Optimizing SQL query performance through database indexing.
- Validating financial calculations through reconciliation procedures.

## 2. Technology Stack

| Technology | Application |
|---|---|
| Microsoft SQL Server | Relational database and financial analytics |
| SQL Server Management Studio | SQL development and execution |
| T-SQL | Financial calculations and database engineering |
| Python | Data acquisition, validation and visualization |
| pandas | Data preparation and manipulation |
| NumPy | Numerical calculations |
| Matplotlib | Financial visualizations |
| Seaborn | Statistical visualizations |
| yfinance | Historical market data acquisition |
| SEC EDGAR API | Corporate financial data acquisition |
| GitHub | Version control and project presentation |

## 3. Database Architecture

The relational database contains seven tables, 60 columns and six foreign key constraints.

![Database Entity Relationship Diagram](documentation/database_entity_relationship_diagram.png)

### Database Inventory

| Table | Records | Purpose |
|---|---:|---|
| Securities | 100 | Security master and sector classification |
| Portfolios | 5 | Investment portfolio configurations |
| MarketPrices | 149,292 | Historical equity market prices |
| BenchmarkPrices | 1,508 | Historical SPY benchmark prices |
| Trades | 10,000 | Simulated investment transactions |
| SECCompanyMapping | 100 | SEC company identifier mapping |
| CompanyFundamentals | 5,858 | Corporate financial statement metrics |
| **Total** | **166,863** | |

The database architecture incorporates primary keys, foreign keys, composite keys and fixed-precision financial data types.

The Entity Relationship Diagram was generated programmatically from actual SQL Server system catalog metadata.

## 4. Data Sources

### Historical Market Data

- Source: Yahoo Finance
- Period: January 2020 – December 2025
- Securities with price coverage: 99
- Trading dates: 1,508
- Benchmark: SPDR S&P 500 ETF Trust (SPY)

### Corporate Financial Data

- Source: SEC EDGAR
- Companies represented: 100
- Standardized financial metrics: 12
- Financial observations: 5,858
- Historical reporting entities: 101

### Simulated Investment Transactions

- Total transactions: 10,000
- Buy transactions: 5,440
- Sell transactions: 4,560
- Transactions per portfolio: 2,000
- Initial capital per portfolio: $1,000,000

Historical market and corporate financial data are sourced externally. All investment transactions are simulated.

## 5. Investment Portfolio Performance

Five investment portfolios were constructed to demonstrate different portfolio configurations and financial reporting applications.

### Aggregate Portfolio Results

| Financial Metric | Result |
|---|---:|
| Initial capital | $5,000,000.00 |
| Ending cash | $3,246,638.75 |
| Equity market value | $6,684,500.02 |
| Ending net asset value | $9,931,138.77 |
| Total simulated profit | $4,931,138.77 |
| Cumulative simulated return | 98.62% |
| Open equity positions | 205 |
| Remaining security units | 53,513 |

Valuation date: December 31, 2025.

### Individual Portfolio Performance

| Portfolio | Ending NAV | Cumulative Return |
|---|---:|---:|
| Diversified Equity | $2,406,010.72 | 140.60% |
| Growth Equity | $2,284,972.17 | 128.50% |
| Value Equity | $2,243,920.73 | 124.39% |
| Technology Focused | $1,689,359.39 | 68.94% |
| Defensive Equity | $1,306,875.76 | 30.69% |

*Portfolio Net Asset Value - Visualization reproducible locally using the provided Python programs.*

*Portfolio Cumulative Returns - Visualization reproducible locally using the provided Python programs.*

### Historical Benchmark Comparison

Portfolio performance is evaluated against SPY using aligned historical trading dates.

*Cumulative Returns vs SPY - Visualization reproducible locally using the provided Python programs.*

The Diversified Equity portfolio generated the highest cumulative simulated return, while the Growth Equity portfolio achieved the highest measured Sharpe ratio.

These results describe simulated transaction outcomes rather than validated investment strategy performance.

## 6. FIFO Accounting and Portfolio Valuation

A central component of the project is the implementation of First-In, First-Out (FIFO) investment accounting using SQL.

The accounting framework reconstructs:

- Historical purchase lots.
- Sale-to-purchase lot allocations.
- Allocated transaction commissions.
- Realized investment profits.
- Remaining security quantities.
- Remaining purchase cost basis.
- Unrealized investment profits.
- Portfolio net asset values.

### FIFO Accounting Results

| Metric | Result |
|---|---:|
| FIFO lot matches | 9,168 |
| Matched sale transactions | 4,560 |
| Remaining purchase lots | 604 |
| Remaining FIFO cost basis | $5,927,750.75 |
| Equity market value | $6,684,500.02 |
| Realized profit | $4,174,389.50 |
| Unrealized profit | $756,749.27 |
| Combined profit | $4,931,138.77 |

*Realized and Unrealized Profit - Visualization reproducible locally using the provided Python programs.*

*Portfolio Valuation Waterfall - Visualization reproducible locally using the provided Python programs.*

The final accounting results reconcile realized and unrealized profits with portfolio net asset values at the displayed monetary precision.

## 7. Trading Execution Analytics

The trading analytics framework evaluates transaction activity, simulated execution prices, commissions and execution slippage.

| Execution Metric | Result |
|---|---:|
| Total transactions | 10,000 |
| Buy transactions | 5,440 |
| Sell transactions | 4,560 |
| Gross trading volume | $135,429,499.11 |
| Commission expenses | $10,000.00 |
| Slippage costs | $74,295.03 |
| Total execution costs | $84,295.03 |
| Execution cost | 6.2243 bps |

*Gross Trading Volume - Visualization reproducible locally using the provided Python programs.*

*Execution Cost Breakdown - Visualization reproducible locally using the provided Python programs.*

*Execution Efficiency - Visualization reproducible locally using the provided Python programs.*

The project demonstrates transaction cost measurement and execution reporting using simulated financial transactions.

## 8. Quantitative Risk Analysis

The quantitative risk framework evaluates historical portfolio returns using 1,507 matched daily return observations per portfolio.

### Risk Metrics

- Annualized return
- Annualized volatility
- Sharpe ratio
- Sortino ratio
- Maximum drawdown
- Market beta
- Jensen's alpha
- Market correlation
- Tracking error
- Information ratio
- Historical Value at Risk at 95% and 99% confidence
- Historical Expected Shortfall at 95% and 99% confidence

### Risk-Adjusted Performance

| Portfolio | Annualized Return | Volatility | Sharpe Ratio | Max Drawdown | Beta |
|---|---:|---:|---:|---:|---:|
| Growth Equity | 14.86% | 14.39% | 0.8951 | -21.54% | 0.6076 |
| Diversified Equity | 15.96% | 15.99% | 0.8745 | -22.70% | 0.6634 |
| Value Equity | 14.97% | 17.05% | 0.7618 | -18.48% | 0.6068 |
| Technology Focused | 9.35% | 10.76% | 0.6846 | -19.32% | 0.4372 |
| Defensive Equity | 4.90% | 9.21% | 0.3169 | -10.39% | 0.2597 |

*Risk and Return Comparison - Visualization reproducible locally using the provided Python programs.*

*Sharpe Ratio Comparison - Visualization reproducible locally using the provided Python programs.*

*Maximum Drawdown - Visualization reproducible locally using the provided Python programs.*

### Key Observations

- Growth Equity achieved the highest measured Sharpe ratio.
- Diversified Equity achieved the highest annualized and cumulative simulated returns.
- Defensive Equity exhibited the lowest annualized volatility and smallest maximum drawdown.
- All five portfolios exhibited estimated market betas below one during the measured period.

## 9. Sector Exposure and Diversification

The portfolio exposure framework evaluates equity allocation, sector concentration, cash allocation and individual security concentration.

### Aggregate Equity Exposure

| Metric | Result |
|---|---:|
| Total equity market value | $6,684,500.02 |
| Open equity positions | 205 |
| Unique securities held | 97 |
| Equity sectors represented | 11 |
| Largest sector exposure | Information Technology |
| Largest sector weight | 27.44% |
| Combined top three sector exposure | 57.87% |
| Combined top ten security exposure | 28.49% |

*Aggregate Sector Exposure - Visualization reproducible locally using the provided Python programs.*

*Portfolio Sector Allocation Heatmap - Visualization reproducible locally using the provided Python programs.*

*Portfolio Asset Allocation - Visualization reproducible locally using the provided Python programs.*

Sector and security exposures are evaluated using market-value-based portfolio weights.

## 10. Corporate Fundamental Analysis

Corporate financial statement information obtained from SEC EDGAR is used to calculate financial ratios and evaluate corporate financial health.

### Financial Analysis Categories

- Profitability
- Operating efficiency
- Liquidity
- Financial leverage
- Interest coverage
- Free cash flow generation

### Corporate Financial Health Screening

| Classification | Companies |
|---|---:|
| Total companies analyzed | 100 |
| Companies scored | 45 |
| Sector-specific reviews | 15 |
| Insufficient financial data | 40 |
| Average financial health score | 63.78 |

*Financial Health Screening Coverage - Visualization reproducible locally using the provided Python programs.*

### Portfolio Fundamental Risk Exposure

| Metric | Result |
|---|---:|
| Total equity market value | $6,684,500.02 |
| Scored equity market value | $3,120,479.88 |
| Fundamental scoring coverage | 46.68% |
| Weighted financial health score | 67.35 |

*Portfolio Financial Health Scores - Visualization reproducible locally using the provided Python programs.*

*Portfolio Fundamental Scoring Coverage - Visualization reproducible locally using the provided Python programs.*

Financial health scores are heuristic screening measures rather than calibrated probabilities of default or agency credit ratings.

Fundamental analysis is retrospective and includes certain fiscal 2025 financial statements filed during 2026.

## 11. SQL Engineering and Performance Optimization

### SQL Technical Capabilities

The project demonstrates practical implementation of:

- Relational database design
- Data Definition Language (DDL)
- Data Manipulation Language (DML)
- Primary and foreign key constraints
- Composite primary and foreign keys
- Bulk data ingestion
- Complex relational joins
- Common table expressions
- SQL window functions
- Temporary tables
- Conditional logic
- Financial aggregation
- Statistical calculations
- FIFO transaction matching
- Views and stored procedures
- Nonclustered indexing
- Query performance benchmarking
- Database metadata extraction
- Financial data validation

### Reusable SQL Views

Eight reusable views were developed:

| View | Function |
|---|---|
| vw_CompanyFinancialStatements | Corporate financial reporting |
| vw_DailySecurityReturns | Historical security returns |
| vw_PortfolioCashBalances | Portfolio cash accounting |
| vw_PortfolioHoldings | Security position reporting |
| vw_PortfolioSectorExposure | Sector allocation analysis |
| vw_PortfolioTradingSummary | Trading activity reporting |
| vw_PortfolioValuation | Portfolio valuation |
| vw_TradeExecutionDetails | Execution analytics |

### Stored Procedures

Five reusable stored procedures were implemented:

- usp_CompanyFundamentals
- usp_PortfolioHoldings
- usp_PortfolioSectorExposure
- usp_PortfolioValuation
- usp_TradeExecutionReport

### Query Performance Optimization

Five additional reporting indexes were implemented to improve selected financial queries.

| Benchmark Query | Logical Reads Before | Logical Reads After | Reduction |
|---|---:|---:|---:|
| Trades | 123 | 6 | 95.12% |
| MarketPrices | 1,432 | 14 | 99.02% |
| CompanyFundamentals | 88 | 2 | 97.73% |
| **Combined** | **1,643** | **22** | **98.66%** |

![SQL Logical Reads Comparison](charts/27_sql_logical_reads_comparison.png)

![SQL Logical Read Reduction](charts/28_sql_logical_read_reduction.png)

The optimization experiment demonstrated a 98.66% combined reduction in logical reads across three selected benchmark queries.

The measurements originate from the original SQL Server optimization experiment and were subsequently transcribed into a reporting dataset.

Results apply to the selected queries rather than the entire database workload.

## 12. Financial Validation and Reconciliation

The project incorporates structural database validation and financial reconciliation procedures.

### Database Validation

- Primary key integrity
- Foreign key integrity
- Duplicate record identification
- Security identifier validation
- Historical price coverage
- Benchmark date alignment
- Transaction record validation

### Financial Validation

- Cash balance reconstruction
- Security quantity reconstruction
- FIFO sale allocation
- Remaining purchase lot reconciliation
- Realized profit reconciliation
- Unrealized profit reconciliation
- Portfolio valuation reconciliation
- Aggregate financial reconciliation

### Core Reconciliation Results

| Financial Identity | Result |
|---|---|
| Ending cash + Equity market value = Ending NAV | Passed |
| Realized profit + Unrealized profit = Combined profit | Passed |
| Ending NAV − Initial capital = Combined profit | Passed |
| Remaining FIFO cost basis + Unrealized profit = Equity market value | Passed |

The final reported financial reconciliation checks passed at the displayed monetary precision.

## 13. Project Workflow

The project follows a structured end-to-end financial analytics workflow:

    Historical Market Data + SEC Financial Statements
                          |
                          v
                Python Data Preparation
                          |
                          v
                  Trading Simulation
                          |
                          v
                SQL Server Data Ingestion
                          |
                          v
             Relational Database Validation
                          |
                          v
           Transaction and Portfolio Accounting
                          |
                          v
              FIFO Cost Basis and Valuation
                          |
                          v
           Performance and Quantitative Risk
                          |
                          v
               Corporate Fundamental Analysis
                          |
                          v
             SQL Views and Stored Procedures
                          |
                          v
               Database Query Optimization
                          |
                          v
             Financial Reports and Validation
                          |
                          v
               Python Data Visualizations

## 14. Repository Structure

The complete local development project follows this directory structure:

    investment-portfolio-trading-analytics-sql/
    |
    |-- sql/
    |   |-- 37 SQL programs
    |
    |-- python/
    |   |-- 24 Python programs
    |
    |-- data/
    |   |-- Local source and prepared datasets
    |
    |-- results/
    |   |-- Exported analytical reports
    |
    |-- charts/
    |   |-- 29 analytical visualizations
    |
    |-- documentation/
    |   |-- project_overview.md
    |   |-- financial_methodology.md
    |   |-- database_architecture.md
    |   |-- data_dictionary.md
    |   |-- limitations.md
    |   |-- database_entity_relationship_diagram.png
    |   |-- database_entity_relationship_diagram.svg
    |
    |-- README.md

Public repository contents may exclude certain source datasets and derived reports due to data redistribution restrictions.

## 15. Documentation

Detailed project documentation is available below.

| Document | Description |
|---|---|
| [Project Overview](documentation/project_overview.md) | Project objectives, scope and major findings |
| [Financial Methodology](documentation/financial_methodology.md) | Financial formulas, FIFO accounting and risk methodology |
| [Database Architecture](documentation/database_architecture.md) | Relational database design, SQL objects and optimization |
| [Data Dictionary](documentation/data_dictionary.md) | Database columns, data types and financial definitions |
| [Project Limitations](documentation/limitations.md) | Methodological assumptions and limitations |
| [Data Availability](documentation/data_availability.md) | Data sources, redistribution restrictions and SQL import configuration |
| [Entity Relationship Diagram](documentation/database_entity_relationship_diagram.svg) | Scalable relational database schema |

## 16. SQL Program Organization

| Program Range | Analytical Function |
|---|---|
| 01–08 | Database initialization and table creation |
| 09–15 | Financial data ingestion |
| 16 | Database validation |
| 17–19 | Trading execution, cash accounting and holdings |
| 20–24 | FIFO accounting and financial reconciliation |
| 25–28 | Historical valuation, investment performance and risk |
| 29–31 | Corporate fundamentals and financial health |
| 32 | SQL views |
| 33 | Stored procedures |
| 34 | Indexing and query optimization |
| 35 | Final database audit |
| 36 | Financial reporting |
| 37 | Database schema documentation |

## 17. Reproduction Instructions

### Software Requirements

- Microsoft SQL Server or SQL Server Express
- SQL Server Management Studio
- Python 3
- pandas
- NumPy
- Matplotlib
- Seaborn
- yfinance
- requests
- lxml
### Data Availability and Configuration

Raw financial datasets and exported CSV reports are excluded from public version control as a conservative data redistribution measure.

Users must create the local data and results directories and acquire the required datasets independently.

SQL Programs 09–15 contain an example data directory that must be updated to match the user's local environment.

For additional information, see [Data Availability](documentation/data_availability.md).
### Python Dependencies

Install the supporting Python packages:

    python -m pip install pandas numpy matplotlib seaborn yfinance requests lxml

### General Execution Workflow

1. Download or clone the project repository.
2. Configure local project directories and SQL Server connection settings.
3. Configure the required SEC EDGAR request identification information.
4. Execute the Python data acquisition and preparation programs.
5. Generate the simulated trading dataset.
6. Execute the SQL database initialization and table creation programs.
7. Import the prepared financial datasets.
8. Execute the SQL analytical programs in numerical order, following their dependencies.
9. Export the required financial reporting datasets.
10. Execute the Python visualization and database documentation programs.
11. Review financial reconciliation results and generated reports.

Some intermediate programs were developed for data correction, diagnostics and validation. Their execution requirements should be reviewed before reproducing the workflow.

SQL bulk import paths must be accessible to the SQL Server service account.

The original project was developed and validated locally. Independent end-to-end reproduction in a separate environment has not been established.

External financial data availability and historical revisions may affect reproduced results.

## 18. Project Limitations

- All investment transactions are simulated.
- Historical market data may contain revisions or missing observations.
- The selected equity universe may introduce survivorship bias.
- The simulation is not a validated point-in-time investment strategy backtest.
- Portfolio and benchmark returns exclude dividends.
- Historical split-adjusted prices are used with synthetic security units.
- Simulated transaction costs do not fully represent real-world market execution.
- Corporate financial health scores are heuristic screening measures.
- Fundamental scoring coverage is incomplete.
- Certain fiscal 2025 financial statements were filed during 2026.
- SQL optimization results apply to selected benchmark queries.
- The system has not been deployed or validated as a production financial platform.

For a comprehensive discussion, see the [Project Limitations](documentation/limitations.md) document.

## 19. Professional Applications

This project demonstrates analytical and technical capabilities relevant to:

- Financial Analyst
- Investment Analyst
- Portfolio Analyst
- Market Risk Analyst
- Credit Risk Analyst
- Trading Analyst
- Junior Trader
- Investment Operations Analyst
- Financial Data Analyst
- SQL Data Analyst

The project emphasizes the integration of financial knowledge, quantitative analysis, investment accounting and SQL database engineering.

## 20. Future Enhancements

Potential extensions include:

- Point-in-time fundamental data processing.
- Dividend and corporate action accounting.
- Portfolio optimization.
- Factor-based risk modeling.
- Scenario analysis and stress testing.
- Advanced transaction cost modeling.
- Automated financial data pipelines.
- Interactive business intelligence dashboards.
- Larger-scale database performance testing.
- Automated financial reconciliation testing.

## 21. Author

**Shivam Soni**

Economics | Mathematics | Financial Analytics | Quantitative Risk | SQL | Python | R | SAS

Academic background: Economics major and Mathematics minor, DePaul University.

Areas of interest include investment management, financial markets, quantitative finance, portfolio analytics, trading and financial risk management.

**GitHub:** [ShivamSoni2003](https://github.com/ShivamSoni2003)

## Disclaimer

This project is intended for educational and professional portfolio demonstration purposes.

All investment transactions are simulated. Reported financial results do not represent actual investment performance, validated trading strategies or guaranteed future outcomes.

External financial data remains subject to the applicable terms and conditions of its original providers.

This project does not constitute investment advice.