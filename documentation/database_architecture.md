# Database Architecture

**Project:** Investment Portfolio & Trading Analytics  
**Author:** Shivam Soni  
**Database Management System:** Microsoft SQL Server  
**Database Name:** InvestmentPortfolioAnalytics  
**Development Environment:** SQL Server Management Studio 22

## 1. Architecture Overview

The Investment Portfolio & Trading Analytics database is a relational financial analytics system designed to integrate historical market prices, simulated investment transactions, corporate financial statements and portfolio information.

Microsoft SQL Server serves as the primary data storage, processing and analytical engine. Python supports external data acquisition, data preparation, validation and visualization.

The architecture separates financial data storage from analytical processing and reporting, allowing reusable SQL queries, views and stored procedures to support multiple financial analysis workflows.

## 2. Database Inventory

| Database Component | Quantity |
|---|---:|
| Relational tables | 7 |
| Database columns | 60 |
| Foreign key constraints | 6 |
| SQL views | 8 |
| Stored procedures | 5 |
| Additional reporting indexes | 5 |
| SQL programs | 37 |
| Python programs | 24 |
| CSV reports | 45 |
| Analytical visualizations | 29 |

## 3. System Architecture

The project follows a structured financial data processing pipeline:

1. External financial data acquisition
2. Python-based data preparation
3. CSV data staging
4. SQL Server database ingestion
5. Relational integrity validation
6. Financial transaction processing
7. Portfolio accounting and valuation
8. Investment performance and risk analysis
9. Corporate fundamental analysis
10. SQL reporting and query optimization
11. Python-based financial visualization
12. Documentation and professional presentation

Financial calculations are primarily performed in SQL rather than delegated to Python.

## 4. Entity Relationship Diagram

![Database Entity Relationship Diagram](database_entity_relationship_diagram.png)

The Entity Relationship Diagram was generated programmatically using actual SQL Server system catalog metadata.

The diagram includes:

- Seven relational database tables
- All 60 database columns
- SQL data types
- Primary key definitions
- Foreign key definitions
- Composite key relationships
- Six foreign key constraints

A scalable vector version is also available:

[View SVG Entity Relationship Diagram](database_entity_relationship_diagram.svg)

## 5. Relational Database Tables

### 5.1 Securities

The Securities table serves as the central security master.

| Attribute | Description |
|---|---|
| Primary key | security_id |
| Total columns | 5 |
| Total records | 100 |
| Purpose | Security identification and classification |

The table contains security identifiers, ticker symbols, sector classifications, asset types and currencies.

It provides the reference identifiers used throughout the investment database.

### 5.2 Portfolios

The Portfolios table stores investment portfolio definitions.

| Attribute | Description |
|---|---|
| Primary key | portfolio_id |
| Total columns | 8 |
| Total records | 5 |
| Purpose | Portfolio configuration |

The table contains portfolio names, investment strategies, risk profiles, initial capital, inception dates, benchmark tickers and base currencies.

Each portfolio is initialized with $1 million in simulated capital.

### 5.3 MarketPrices

The MarketPrices table stores historical daily equity market prices.

| Attribute | Description |
|---|---|
| Composite primary key | security_id, trade_date |
| Foreign key | security_id |
| Total columns | 9 |
| Total records | 149,292 |
| Securities covered | 99 |
| Purpose | Historical equity pricing |

The table includes open, high, low, close and adjusted closing prices, together with daily trading volume.

The composite primary key prevents duplicate market price observations for the same security and trading date.

### 5.4 BenchmarkPrices

The BenchmarkPrices table stores historical SPY benchmark prices.

| Attribute | Description |
|---|---|
| Composite primary key | ticker, trade_date |
| Total columns | 8 |
| Total records | 1,508 |
| Purpose | Benchmark-relative performance analysis |

BenchmarkPrices is a standalone reference table without an enforced foreign key relationship to the other database tables.

Benchmark observations are aligned with portfolio valuations through trading dates during analytical processing.

### 5.5 Trades

The Trades table stores simulated investment transactions.

| Attribute | Description |
|---|---|
| Primary key | trade_id |
| Total columns | 13 |
| Total records | 10,000 |
| Purpose | Transaction accounting and execution analytics |

The table includes:

- Portfolio identifiers
- Security identifiers
- Trading dates
- Transaction direction
- Transaction quantities
- Reference prices
- Execution prices
- Gross transaction amounts
- Commissions
- Slippage
- Net cash flows

The Trades table references Portfolios, Securities and MarketPrices through foreign key constraints.

The composite foreign key referencing MarketPrices ensures that each transaction corresponds to an existing security and historical market price date.

### 5.6 SECCompanyMapping

The SECCompanyMapping table connects security identifiers with SEC company identifiers.

| Attribute | Description |
|---|---|
| Primary key | security_id |
| Foreign key | security_id |
| Total columns | 7 |
| Total records | 100 |
| Purpose | SEC company identification |

The table contains ticker symbols, sector classifications, asset types, currencies, Central Index Keys (CIKs) and company names.

Historical corporate identifier changes are addressed during the external data preparation and reconciliation process.

### 5.7 CompanyFundamentals

The CompanyFundamentals table stores structured financial statement metrics obtained from SEC EDGAR.

| Attribute | Description |
|---|---|
| Composite primary key | security_id, fiscal_period_end, metric |
| Foreign key | security_id |
| Total columns | 10 |
| Total records | 5,858 |
| Companies covered | 100 |
| Financial metrics | 12 |
| Purpose | Corporate fundamental analysis |

Financial statement observations include reporting periods, metric names, monetary values, filing dates, SEC form types, accession numbers and XBRL tags.

The composite primary key identifies individual financial metrics for each security and fiscal reporting period.

## 6. Database Relationships

The database contains six verified foreign key constraints.

| Parent Table | Child Table | Referencing Columns |
|---|---|---|
| Securities | CompanyFundamentals | security_id |
| Securities | MarketPrices | security_id |
| Securities | SECCompanyMapping | security_id |
| Securities | Trades | security_id |
| Portfolios | Trades | portfolio_id |
| MarketPrices | Trades | security_id, trade_date |

### Relationship Characteristics

- Securities to MarketPrices: one-to-many.
- Securities to CompanyFundamentals: one-to-many.
- Securities to Trades: one-to-many.
- Portfolios to Trades: one-to-many.
- MarketPrices to Trades: one-to-many through a composite key.
- Securities to SECCompanyMapping: one-to-zero-or-one, enforced through the mapping table's primary key.

The relational structure supports consistent security identification and transaction integrity.

## 7. Database Record Inventory

| Table | Records |
|---|---:|
| Securities | 100 |
| Portfolios | 5 |
| MarketPrices | 149,292 |
| BenchmarkPrices | 1,508 |
| Trades | 10,000 |
| SECCompanyMapping | 100 |
| CompanyFundamentals | 5,858 |
| Total | 166,863 |

These counts represent the completed project database snapshot.

Additional analytical observations and reporting datasets are generated through SQL queries and exported separately.

## 8. SQL Data Types

The database uses structured SQL data types appropriate for financial and relational information.

| Data Type | Application |
|---|---|
| INT | Security identifiers, portfolio identifiers and quantities |
| BIGINT | Trade identifiers and market trading volume |
| SMALLINT | Execution slippage in basis points |
| DATE | Trading dates, filing dates and fiscal reporting periods |
| DECIMAL | Financial prices, monetary amounts and transaction values |
| VARCHAR | Ticker symbols, classifications and text attributes |
| CHAR | Fixed-length currency and company identifiers |
| NVARCHAR | Company names |

Fixed-precision DECIMAL data types are used for stored financial amounts to reduce floating-point representation issues.

Financial calculations involving statistical functions may use other numeric representations where appropriate.

## 9. SQL Engineering Techniques

### 9.1 Common Table Expressions

Common Table Expressions (CTEs) organize complex financial calculations into logical processing stages.

Applications include:

- Transaction aggregation
- Portfolio valuation
- Financial ratio calculations
- FIFO cost basis analysis
- Benchmark-relative performance
- Risk measurement

### 9.2 Window Functions

SQL window functions support sequential and partitioned financial calculations.

Applications include:

- Running cash balances
- Cumulative security quantities
- Previous-period valuations
- Daily return calculations
- Running portfolio peaks
- Drawdown analysis
- Financial rankings

Window functions allow calculations across related observations while preserving individual records.

### 9.3 Temporary Tables

Temporary tables support intermediate analytical processing.

They are used to organize complex calculations, store intermediate results and separate financial processing stages.

### 9.4 Aggregate Functions

SQL aggregate functions support financial reporting and statistical calculations.

Examples include:

- SUM
- COUNT
- AVG
- MIN
- MAX
- STDEV

### 9.5 Conditional Logic

CASE expressions support financial classifications and conditional calculations.

Applications include:

- Buy and sell transaction treatment
- Financial health classification
- Risk exposure categorization
- Missing data handling
- Financial reconciliation checks

### 9.6 Relational Joins

Relational joins integrate market prices, security classifications, portfolio information, transactions and corporate fundamentals.

Join conditions are structured around security identifiers, portfolio identifiers and relevant observation dates.

## 10. SQL Views

Eight reusable SQL views provide structured access to frequently requested financial information.

| View | Purpose |
|---|---|
| vw_CompanyFinancialStatements | Structured corporate financial statements |
| vw_DailySecurityReturns | Daily historical security returns |
| vw_PortfolioCashBalances | Portfolio cash balance calculations |
| vw_PortfolioHoldings | Investment position information |
| vw_PortfolioSectorExposure | Portfolio sector allocation |
| vw_PortfolioTradingSummary | Aggregated portfolio trading activity |
| vw_PortfolioValuation | Portfolio net asset value |
| vw_TradeExecutionDetails | Detailed transaction execution information |

Views simplify reporting by encapsulating reusable query logic.

They provide a consistent interface for financial analysis without requiring users to reconstruct complex SQL queries for every report.

## 11. Stored Procedures

Five stored procedures support reusable financial reporting workflows.

| Stored Procedure | Purpose |
|---|---|
| usp_CompanyFundamentals | Corporate fundamental reporting |
| usp_PortfolioHoldings | Portfolio position reporting |
| usp_PortfolioSectorExposure | Sector exposure reporting |
| usp_PortfolioValuation | Portfolio valuation reporting |
| usp_TradeExecutionReport | Transaction execution reporting |

Stored procedures demonstrate the organization of analytical logic into reusable database objects.

The exact parameters and execution requirements are defined in SQL Program 33.

## 12. Database Indexing

Five additional reporting indexes were implemented to support frequently executed financial queries.

Indexing focuses on improving access to relevant transaction, market price and corporate financial statement records.

The optimization process evaluates the number of logical reads required by selected SQL Server queries.

### 12.1 Logical Reads

Logical reads measure the number of database page accesses through SQL Server's buffer cache.

Reducing logical reads can improve query efficiency by reducing the amount of data accessed during execution.

Logical reads should be distinguished from physical disk reads and elapsed execution time.

### 12.2 Query Optimization Results

| Benchmark Table | Before Indexing | After Indexing | Logical Read Reduction |
|---|---:|---:|---:|
| Trades | 123 | 6 | 95.12% |
| MarketPrices | 1,432 | 14 | 99.02% |
| CompanyFundamentals | 88 | 2 | 97.73% |
| Combined | 1,643 | 22 | 98.66% |

![SQL Logical Reads Comparison](../charts/27_sql_logical_reads_comparison.png)

![SQL Index Optimization Efficiency](../charts/28_sql_logical_read_reduction.png)

### 12.3 Observed Execution Times

| Benchmark Table | Before Indexing | After Indexing |
|---|---:|---:|
| Trades | 6 ms | 0 ms |
| MarketPrices | 278 ms | 56 ms |
| CompanyFundamentals | 3 ms | 1 ms |

![SQL Query Execution Time](../charts/29_sql_query_execution_time.png)

### 12.4 Benchmark Limitations

The reported measurements originate from the original SQL Program 34 optimization experiment.

The values were manually transcribed into a CSV reporting dataset for visualization.

The measurements apply only to the three selected benchmark queries. They do not establish database-wide performance improvements.

Elapsed execution times are single-run observations and may be influenced by caching, system load and measurement precision.

A reported execution time of zero milliseconds does not imply instantaneous execution.

Existing indexes should be accounted for before attempting to reproduce the original baseline measurements.

## 13. Data Integrity and Validation

The project incorporates multiple levels of database and financial validation.

### 13.1 Structural Integrity

- Primary key constraints
- Composite primary keys
- Foreign key constraints
- Structured SQL data types
- Duplicate record checks
- Database metadata validation

### 13.2 Market Data Validation

- Security identifier consistency
- Historical price coverage
- Trading date alignment
- Benchmark observation coverage
- Missing market price identification

### 13.3 Transaction Validation

- Portfolio identifier consistency
- Security identifier consistency
- Historical market price availability
- Transaction quantity validation
- Cash balance reconstruction
- Security position reconstruction

### 13.4 Financial Reconciliation

- FIFO purchase and sale matching
- Remaining purchase lot validation
- Realized and unrealized profit reconciliation
- Portfolio cash reconciliation
- Net asset value reconciliation
- Aggregate portfolio reconciliation

The final reported financial reconciliation checks passed at the displayed monetary precision.

## 14. Database Metadata Extraction

SQL Program 37 retrieves the database structure directly from SQL Server system catalog views.

The metadata extraction process uses:

- sys.tables
- sys.schemas
- sys.columns
- sys.types
- sys.indexes
- sys.index_columns
- sys.foreign_keys
- sys.foreign_key_columns
- sys.views
- sys.procedures

The resulting metadata is exported into four documentation datasets:

- database_table_schema.csv
- database_column_schema.csv
- database_foreign_keys.csv
- database_object_summary.csv

Python Program 24 reads these datasets, validates the database structure and generates the Entity Relationship Diagram.

This approach ensures that the diagram is based on actual database metadata rather than manually assumed relationships.

## 15. SQL Program Organization

| Program Range | Primary Function |
|---|---|
| 01–08 | Database initialization and table development |
| 09–15 | Financial data ingestion |
| 16 | Database validation |
| 17–19 | Trading analytics, cash accounting and holdings |
| 20–24 | FIFO accounting and financial reconciliation |
| 25–28 | Historical valuation, performance and portfolio risk |
| 29–31 | Corporate fundamentals and financial health |
| 32 | Reusable SQL views |
| 33 | Stored procedures |
| 34 | Indexing and query optimization |
| 35 | Final database audit |
| 36 | Financial reporting |
| 37 | Database schema documentation |

The SQL programs are organized into a sequential analytical workflow.

Some programs depend on database objects or datasets established during earlier processing stages.

## 16. Project Directory Architecture

    investment-portfolio-trading-analytics-sql/
    |
    |-- sql/
    |-- python/
    |-- data/
    |-- results/
    |-- charts/
    |-- documentation/
    |-- README.md

### Directory Responsibilities

| Directory | Purpose |
|---|---|
| sql | SQL database development and financial analytics |
| python | Data acquisition, preparation, validation and visualization |
| data | Local financial source and prepared datasets |
| results | Exported financial and technical reports |
| charts | Financial and technical visualizations |
| documentation | Project methodology and database documentation |
| README.md | Main project presentation |

The local project structure includes source datasets. Public repository contents may differ according to data licensing, redistribution restrictions and privacy requirements.

## 17. Reproducibility and Deployment Considerations

The project was developed using a local Microsoft SQL Server Express environment.

Reproducing the database requires:

- A compatible Microsoft SQL Server installation
- SQL Server Management Studio or another compatible SQL client
- Python and the required supporting packages
- Access to the necessary external financial data sources
- Appropriate local file paths and database permissions

Local SQL Server instance names and file paths may require configuration before execution on another computer.

External data availability and revisions may cause independently acquired datasets to differ from the original project snapshot.

The project is a locally developed educational analytics system rather than a production-deployed financial platform.

## 18. Architectural Limitations

The database is designed for historical financial analytics and professional portfolio demonstration.

It does not implement:

- Live market data streaming
- Real-time order execution
- Brokerage connectivity
- Distributed database processing
- Production-grade access management
- Automated regulatory reporting
- Enterprise disaster recovery infrastructure
- Continuous production monitoring

These capabilities represent potential future extensions rather than completed project features.

## 19. Conclusion

The database architecture demonstrates the integration of relational database engineering with investment accounting, financial analytics and quantitative risk measurement.

The implementation combines structured financial data storage, referential integrity, complex SQL calculations, reusable database objects, query optimization and programmatically generated documentation.

The resulting system provides a comprehensive demonstration of SQL-based financial analytics and database development.