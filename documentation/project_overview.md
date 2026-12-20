# Investment Portfolio & Trading Analytics

**Author:** Shivam Soni  
**Primary Technology:** Microsoft SQL Server  
**Supporting Technology:** Python  
**Analysis Period:** January 2020 – December 2025

## 1. Project Overview

This project develops a relational database and financial analytics system designed to simulate investment portfolio management, trading operations, financial risk analysis and investment performance reporting.

The project combines historical equity market data, SEC corporate financial statements and simulated trading transactions within a structured SQL Server database.

SQL serves as the primary analytical engine, while Python supports data acquisition, validation and financial visualization.

## 2. Project Objectives

- Design and implement a relational financial database.
- Process and analyze historical equity market data.
- Simulate investment transactions across multiple portfolio strategies.
- Reconstruct portfolio cash balances and security holdings.
- Calculate realized and unrealized profit using FIFO accounting.
- Evaluate investment performance against the SPY benchmark.
- Measure portfolio volatility, drawdown and risk-adjusted returns.
- Analyze corporate financial health and fundamental risk exposure.
- Develop reusable SQL views and stored procedures.
- Optimize financial reporting queries through database indexing.
- Validate financial calculations and database integrity.

## 3. Project Scope

| Component | Scale |
|---|---:|
| Investment portfolios | 5 |
| Initial simulated capital | $5,000,000 |
| Securities in master database | 100 |
| Securities with market price coverage | 99 |
| Equity sectors | 11 |
| Historical equity price records | 149,292 |
| Benchmark price records | 1,508 |
| Corporate fundamental records | 5,858 |
| Simulated trading transactions | 10,000 |
| Daily portfolio valuation records | 7,540 |
| Relational database tables | 7 |
| Database columns | 60 |
| Foreign key constraints | 6 |
| SQL programs | 37 |
| Python programs | 24 |
| SQL views | 8 |
| Stored procedures | 5 |
| CSV reports | 45 |
| Analytical visualizations | 29 |

## 4. Investment Portfolio Strategies

The project analyzes five simulated investment portfolios, each initialized with $1 million in capital.

| Portfolio | Strategy |
|---|---|
| Growth Equity | Growth-oriented equity exposure |
| Value Equity | Value-oriented equity exposure |
| Technology Focused | Technology-focused equity exposure |
| Defensive Equity | Defensive sector exposure |
| Diversified Equity | Broad equity diversification |

## 5. Analytical Framework

### Trading and Execution Analytics

- Buy and sell transaction analysis
- Gross trading volume
- Commission expenses
- Execution slippage
- Execution cost measurement in basis points

### Portfolio Accounting

- Cash balance reconstruction
- Security position tracking
- FIFO cost basis allocation
- Realized and unrealized profit and loss
- Net asset value calculation
- Financial reconciliation

### Investment Performance and Risk

- Daily and cumulative portfolio returns
- Annualized returns and volatility
- Benchmark-relative performance
- Sharpe ratio
- Sortino ratio
- Maximum drawdown
- Market beta
- Jensen's alpha
- Tracking error
- Information ratio
- Historical Value at Risk
- Historical Expected Shortfall

### Corporate Fundamental Analysis

- Profitability ratios
- Liquidity ratios
- Leverage ratios
- Interest coverage
- Cash flow analysis
- Heuristic financial health screening
- Portfolio-weighted financial health exposure

### Database Engineering

- Relational database design
- Primary and foreign key constraints
- Composite keys
- Common table expressions
- SQL window functions
- Temporary tables
- Aggregate functions
- Views and stored procedures
- Nonclustered indexes
- Query performance optimization
- Database metadata extraction

## 6. Key Financial Findings

As of December 31, 2025, the simulated portfolios produced the following aggregate results:

| Financial Metric | Result |
|---|---:|
| Initial capital | $5,000,000.00 |
| Ending cash | $3,246,638.75 |
| Equity market value | $6,684,500.02 |
| Ending net asset value | $9,931,138.77 |
| Realized profit | $4,174,389.50 |
| Unrealized profit | $756,749.27 |
| Combined profit | $4,931,138.77 |
| Cumulative simulated return | 98.6228% |
| Gross trading volume | $135,429,499.11 |
| Total execution costs | $84,295.03 |
| Open equity positions | 205 |

The Diversified Equity portfolio generated the highest cumulative simulated return, while the Growth Equity portfolio achieved the highest Sharpe ratio among the five portfolios.

## 7. Technical Performance Findings

Database indexing reduced combined logical reads across three specific benchmark queries from 1,643 to 22, representing an observed reduction of 98.66%.

| Database Table | Before Indexing | After Indexing | Reduction |
|---|---:|---:|---:|
| Trades | 123 | 6 | 95.12% |
| MarketPrices | 1,432 | 14 | 99.02% |
| CompanyFundamentals | 88 | 2 | 97.73% |

These measurements were recorded during SQL Server query optimization and subsequently transcribed into a reporting dataset. They apply to the selected benchmark queries and do not establish database-wide performance improvements.

## 8. Data Sources

- Yahoo Finance: Historical equity and SPY benchmark market prices.
- SEC EDGAR: Corporate financial statements and company identifiers.
- Simulated trading dataset: Artificial investment transactions generated using historical market prices.

## 9. Technology Stack

| Technology | Application |
|---|---|
| Microsoft SQL Server | Database management and financial analytics |
| SQL Server Management Studio | SQL development and query execution |
| T-SQL | Financial calculations and database engineering |
| Python | Data acquisition, preparation and visualization |
| pandas | Data processing and validation |
| NumPy | Numerical calculations |
| Matplotlib | Financial visualizations |
| Seaborn | Statistical visualizations |
| yfinance | Historical market data acquisition |
| SEC EDGAR API | Corporate fundamental data acquisition |
| GitHub | Project documentation and portfolio presentation |

## 10. Professional Applications

This project demonstrates technical and analytical capabilities relevant to:

- Financial analysis
- Investment analysis
- Portfolio analysis
- Market risk analysis
- Credit risk analysis
- Trading analytics
- Investment operations
- Financial data analytics
- SQL database development

## 11. Methodological Disclaimer

This project is intended for educational and professional portfolio demonstration purposes.

All trading transactions are simulated. Historical market prices are used as reference data, and portfolio returns exclude dividends. Results do not represent actual investment performance or establish the effectiveness of an investable trading strategy.

The selected security universe may introduce survivorship bias. Corporate financial health scores are heuristic screening measures rather than calibrated probabilities of default. Fundamental analysis is retrospective and includes certain financial statements filed after the portfolio valuation date.

## 12. Conclusion

This project demonstrates the integration of financial economics, investment accounting, quantitative risk analysis and relational database engineering within a comprehensive SQL-based financial analytics system.

The completed system transforms historical financial data and simulated transactions into structured financial reports, validated portfolio calculations, risk assessments and professional analytical visualizations.