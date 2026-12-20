# Data Dictionary

**Project:** Investment Portfolio & Trading Analytics  
**Author:** Shivam Soni  
**Database:** InvestmentPortfolioAnalytics  
**Database Management System:** Microsoft SQL Server

## 1. Introduction

This data dictionary documents the relational database tables, column definitions, SQL data types, financial interpretations and key relationships used in the Investment Portfolio & Trading Analytics project.

The database contains seven relational tables, 60 columns and six foreign key constraints.

## 2. Key Designations

| Designation | Meaning |
|---|---|
| PK | Primary key |
| FK | Foreign key |
| PK/FK | Column serves as both a primary key component and a foreign key |
| — | No primary or foreign key designation |

Multiple columns designated as primary keys within a table form a composite primary key.

## 3. Database Table Inventory

| Table | Columns | Records |
|---|---:|---:|
| Securities | 5 | 100 |
| Portfolios | 8 | 5 |
| MarketPrices | 9 | 149,292 |
| BenchmarkPrices | 8 | 1,508 |
| Trades | 13 | 10,000 |
| SECCompanyMapping | 7 | 100 |
| CompanyFundamentals | 10 | 5,858 |
| Total | 60 | 166,863 |

## 4. Securities

**Table:** dbo.Securities

**Purpose:** Central security master containing security identifiers and asset classifications.

**Primary Key:** security_id

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| security_id | INT | PK | Unique internal security identifier |
| ticker | VARCHAR(15) | — | Security trading symbol |
| sector | VARCHAR(50) | — | Economic sector classification |
| asset_type | VARCHAR(20) | — | Financial asset classification |
| currency | CHAR(3) | — | Three-character currency code |

### Data Characteristics

- 100 unique securities
- 11 equity sectors
- United States dollar-denominated securities
- 99 securities with historical market price coverage

The security identifier serves as the primary reference across the relational database.

## 5. Portfolios

**Table:** dbo.Portfolios

**Purpose:** Stores investment portfolio definitions and initial configuration.

**Primary Key:** portfolio_id

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| portfolio_id | INT | PK | Unique investment portfolio identifier |
| portfolio_name | VARCHAR(100) | — | Descriptive portfolio name |
| strategy | VARCHAR(50) | — | Assigned investment strategy |
| risk_profile | VARCHAR(30) | — | Assigned qualitative risk classification |
| initial_capital | DECIMAL(18,2) | — | Initial simulated investment capital |
| inception_date | DATE | — | Portfolio initialization date |
| benchmark_ticker | VARCHAR(15) | — | Assigned investment benchmark symbol |
| base_currency | CHAR(3) | — | Portfolio reporting currency |

### Portfolio Configuration

| Portfolio ID | Portfolio Name | Strategy | Risk Profile |
|---:|---|---|---|
| 1 | Growth Equity | Growth | High |
| 2 | Value Equity | Value | Moderate |
| 3 | Technology Focused | Sector Focused | High |
| 4 | Defensive Equity | Defensive | Low to Moderate |
| 5 | Diversified Equity | Diversified | Moderate |

Each portfolio begins with $1,000,000 in simulated capital on January 2, 2020.

SPY serves as the benchmark, and USD serves as the base currency.

The assigned risk profiles describe portfolio configurations rather than independently validated risk classifications.

## 6. MarketPrices

**Table:** dbo.MarketPrices

**Purpose:** Stores historical daily equity market price observations.

**Composite Primary Key:** security_id, trade_date

**Foreign Key:** security_id references Securities.security_id.

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| security_id | INT | PK/FK | Internal security identifier |
| ticker | VARCHAR(15) | — | Security trading symbol |
| trade_date | DATE | PK | Historical market observation date |
| open_price | DECIMAL(19,8) | — | Opening market price |
| high_price | DECIMAL(19,8) | — | Highest daily market price |
| low_price | DECIMAL(19,8) | — | Lowest daily market price |
| close_price | DECIMAL(19,8) | — | Closing market price |
| adjusted_close | DECIMAL(19,8) | — | Adjusted closing price supplied by the data provider |
| volume | BIGINT | — | Reported daily trading volume |

### Data Characteristics

| Attribute | Value |
|---|---|
| Data source | Yahoo Finance |
| First trading date | 2020-01-02 |
| Last trading date | 2025-12-31 |
| Securities covered | 99 |
| Trading dates | 1,508 |
| Total observations | 149,292 |

The composite primary key prevents duplicate price observations for the same security and trading date.

Historical closing prices are used for simulated transaction reference prices and portfolio valuation.

Historical prices may incorporate stock split adjustments. The simulation therefore uses synthetic split-adjusted security units rather than reconstructing actual historical share quantities.

## 7. BenchmarkPrices

**Table:** dbo.BenchmarkPrices

**Purpose:** Stores historical benchmark market prices for relative performance analysis.

**Composite Primary Key:** ticker, trade_date

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| ticker | VARCHAR(15) | PK | Benchmark trading symbol |
| trade_date | DATE | PK | Benchmark observation date |
| open_price | DECIMAL(19,8) | — | Opening benchmark price |
| high_price | DECIMAL(19,8) | — | Highest daily benchmark price |
| low_price | DECIMAL(19,8) | — | Lowest daily benchmark price |
| close_price | DECIMAL(19,8) | — | Closing benchmark price |
| adjusted_close | DECIMAL(19,8) | — | Adjusted benchmark closing price |
| volume | BIGINT | — | Reported benchmark trading volume |

### Data Characteristics

- Benchmark: SPDR S&P 500 ETF Trust (SPY)
- Data source: Yahoo Finance
- Observation period: January 2020 through December 2025
- Total observations: 1,508

BenchmarkPrices is a standalone reference table without an enforced foreign key relationship.

Benchmark observations are joined to portfolio valuations using trading dates during financial analysis.

## 8. Trades

**Table:** dbo.Trades

**Purpose:** Stores simulated investment transactions and execution-related financial information.

**Primary Key:** trade_id

**Foreign Keys:**

- portfolio_id references Portfolios.portfolio_id.
- security_id references Securities.security_id.
- security_id and trade_date jointly reference MarketPrices.security_id and MarketPrices.trade_date.

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| trade_id | BIGINT | PK | Unique simulated transaction identifier |
| portfolio_id | INT | FK | Portfolio associated with the transaction |
| security_id | INT | FK | Security associated with the transaction |
| trade_date | DATE | FK | Simulated transaction date |
| side | VARCHAR(4) | — | Transaction direction: BUY or SELL |
| quantity | INT | — | Number of synthetic security units traded |
| reference_price | DECIMAL(19,4) | — | Historical market reference price |
| execution_price | DECIMAL(19,4) | — | Simulated transaction price incorporating slippage |
| gross_amount | DECIMAL(19,2) | — | Transaction value before commission expenses |
| commission | DECIMAL(19,2) | — | Simulated transaction commission |
| slippage_bps | SMALLINT | — | Simulated execution slippage in basis points |
| slippage_cost | DECIMAL(19,2) | — | Monetary cost associated with execution slippage |
| net_cash_flow | DECIMAL(19,2) | — | Signed transaction cash flow after commissions |

### Transaction Direction

| Value | Meaning |
|---|---|
| BUY | Purchase of security units |
| SELL | Sale of security units |

### Cash Flow Convention

Purchase transactions generate negative net cash flows.

Sale transactions generate positive net cash flows after applicable commissions.

Slippage is incorporated into execution prices and is not deducted a second time from portfolio cash balances.

### Transaction Inventory

| Attribute | Value |
|---|---:|
| Total transactions | 10,000 |
| Buy transactions | 5,440 |
| Sell transactions | 4,560 |
| Portfolios | 5 |
| Transactions per portfolio | 2,000 |
| Securities traded | 99 |
| Gross trading volume | $135,429,499.11 |
| Total commissions | $10,000.00 |
| Total slippage costs | $74,295.03 |
| Total execution costs | $84,295.03 |

All transaction records are simulated and do not represent actual brokerage activity.

## 9. SECCompanyMapping

**Table:** dbo.SECCompanyMapping

**Purpose:** Connects internal security identifiers with SEC company identifiers.

**Primary Key:** security_id

**Foreign Key:** security_id references Securities.security_id.

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| security_id | INT | PK/FK | Internal security identifier |
| ticker | VARCHAR(15) | — | Security trading symbol |
| sector | VARCHAR(50) | — | Economic sector classification |
| asset_type | VARCHAR(20) | — | Financial asset classification |
| currency | CHAR(3) | — | Security currency code |
| cik | CHAR(10) | — | Zero-padded SEC Central Index Key |
| company_name | NVARCHAR(255) | — | Company name associated with the SEC identifier |

### Central Index Key

A Central Index Key (CIK) is an identifier assigned by the United States Securities and Exchange Commission to entities that submit regulatory filings.

CIKs are stored as character values to preserve leading zeros.

### Data Characteristics

- 100 mapped securities
- 100 mapped CIK identifiers
- SEC EDGAR company identification data
- Historical corporate identifier corrections documented in reconciliation reports

The mapping table represents the selected security-to-company mapping. Historical fundamental records may include predecessor reporting entities where appropriate.

## 10. CompanyFundamentals

**Table:** dbo.CompanyFundamentals

**Purpose:** Stores structured annual corporate financial statement observations obtained from SEC EDGAR.

**Composite Primary Key:** security_id, fiscal_period_end, metric

**Foreign Key:** security_id references Securities.security_id.

| Column | SQL Data Type | Key | Description |
|---|---|---|---|
| security_id | INT | PK/FK | Internal security identifier |
| ticker | VARCHAR(15) | — | Security trading symbol |
| cik | CHAR(10) | — | SEC identifier of the reporting entity |
| fiscal_period_end | DATE | PK | End date of the financial reporting period |
| metric | VARCHAR(50) | PK | Standardized financial statement metric name |
| value_usd | DECIMAL(28,2) | — | Reported financial metric value in US dollars |
| filing_date | DATE | — | Date associated with the SEC filing |
| form | VARCHAR(10) | — | SEC regulatory filing form type |
| accession_number | VARCHAR(25) | — | Unique SEC filing accession identifier |
| xbrl_tag | VARCHAR(150) | — | Source XBRL financial reporting tag |

### Data Characteristics

| Attribute | Value |
|---|---:|
| Financial observations | 5,858 |
| Companies covered | 100 |
| Financial metrics | 12 |
| Reporting entities represented | 101 |

The presence of 101 reporting entities across 100 securities reflects historical reporting entity changes incorporated during data preparation.

## 11. Corporate Financial Metric Dictionary

The fundamental dataset uses 12 standardized financial metrics.

| Financial Metric | Definition |
|---|---|
| Revenue | Income generated from business operations before applicable expenses |
| Net Income | Reported net earnings or losses |
| Operating Income | Earnings or losses from operating activities |
| Interest Expense | Reported interest-related financing expenses |
| Total Assets | Total reported economic resources |
| Total Liabilities | Total reported financial obligations |
| Stockholders' Equity | Reported residual ownership interest |
| Current Assets | Assets generally expected to be realized within the operating cycle or one year |
| Current Liabilities | Obligations generally due within the operating cycle or one year |
| Long-Term Debt | Reported longer-term debt obligations |
| Operating Cash Flow | Net cash generated or consumed by operating activities |
| Capital Expenditures | Reported expenditures associated with long-term productive assets |

Financial metric names are standardized during Python data preparation. Original SEC XBRL tags are retained for source traceability.

The exact stored metric identifiers are defined in the fundamental acquisition scripts and exported datasets.

Missing financial observations are not automatically replaced with zero.

## 12. Foreign Key Dictionary

| Constraint Name | Referencing Table | Referenced Table | Columns |
|---|---|---|---|
| FK_CompanyFundamentals_Securities | CompanyFundamentals | Securities | security_id |
| FK_MarketPrices_Securities | MarketPrices | Securities | security_id |
| FK_SECCompanyMapping_Securities | SECCompanyMapping | Securities | security_id |
| FK_Trades_MarketPrices | Trades | MarketPrices | security_id, trade_date |
| FK_Trades_Portfolios | Trades | Portfolios | portfolio_id |
| FK_Trades_Securities | Trades | Securities | security_id |

The database contains six foreign key constraints and seven foreign key column mappings because the Trades-to-MarketPrices relationship uses a composite foreign key.

## 13. Financial Units and Conventions

| Data Category | Unit or Convention |
|---|---|
| Monetary amounts | US dollars |
| Market prices | US dollars per synthetic security unit |
| Transaction quantities | Whole synthetic security units |
| Trading volume | Reported security units |
| Slippage | Basis points |
| Raw daily returns | Decimal fractions where specified |
| Percentage report columns | Percentage units |
| Excess annual returns | Percentage points |
| Financial health scores | Heuristic scoring units |
| Sharpe and Sortino ratios | Unitless ratios |
| Beta and correlation | Unitless statistical measures |
| Dates | YYYY-MM-DD |
| Currency codes | Three-character currency identifiers |
| SEC identifiers | Zero-padded character values |

One basis point equals 0.01 percentage points.

## 14. Derived Financial Reporting Dictionary

The following metrics are generated through SQL analytical queries and exported reporting datasets.

They are not additional columns in the seven underlying relational tables.

| Derived Metric | Definition |
|---|---|
| EndingCash | Reconstructed portfolio cash balance |
| EndingQuantity | Remaining security units after purchases and sales |
| EquityMarketValue | Market value of open equity positions |
| NetAssetValue | Cash balance plus equity market value |
| RemainingCostBasis | Unallocated FIFO purchase cost basis |
| RealizedPnL | Net sale proceeds minus allocated FIFO purchase cost |
| UnrealizedPnL | Equity market value minus remaining FIFO cost basis |
| TotalPnL | Combined realized and unrealized profit or loss |
| DailyReturn | Change in portfolio value relative to the previous reference valuation |
| CumulativeReturn | Investment growth relative to initial capital |
| AnnualizedReturnPct | Annualized investment return expressed as a percentage |
| AnnualizedVolatilityPct | Annualized standard deviation of daily returns |
| SharpeRatio | Excess return relative to total measured risk |
| SortinoRatio | Excess return relative to downside risk |
| MaximumDrawdownPct | Largest observed peak-to-trough portfolio decline |
| Beta | Estimated sensitivity to benchmark returns |
| JensenAlphaPct | Estimated performance relative to CAPM-implied return |
| MarketCorrelation | Linear association between portfolio and benchmark returns |
| TrackingErrorPct | Annualized variability of benchmark-relative returns |
| InformationRatio | Active return relative to tracking error |
| ExecutionCostBps | Total execution costs relative to gross trading volume |
| SectorMarketValue | Market value of holdings within a sector |
| EquityExposurePct | Exposure relative to total equity market value |
| NAVExposurePct | Exposure relative to total net asset value |
| FinancialHealthScore | Heuristic corporate financial screening score |
| WeightedFinancialHealthScore | Market-value-weighted score of eligible holdings |
| ScoredMarketValue | Market value of holdings with available financial health scores |
| ScoredEquityCoveragePct | Scored market value relative to total equity market value |

Exact financial calculations are documented in the financial methodology and corresponding SQL programs.

## 15. Missing Data Treatment

The project distinguishes unavailable financial information from genuine zero-valued observations.

Missing market prices, incomplete financial statements and unavailable financial ratios are identified during data validation.

Companies with insufficient financial data are excluded from applicable financial health scoring calculations.

Companies requiring sector-specific financial analysis are identified separately.

Unscored holdings remain part of portfolio market value but are excluded from weighted financial health score calculations.

## 16. Data Lineage

| Dataset | Original Source | Processing Method |
|---|---|---|
| Securities | Selected equity universe | Python preparation |
| Portfolios | Project-defined configurations | Python preparation |
| MarketPrices | Yahoo Finance | Python acquisition and SQL ingestion |
| BenchmarkPrices | Yahoo Finance | Python acquisition and SQL ingestion |
| Trades | Simulated transactions | Python simulation and SQL ingestion |
| SECCompanyMapping | SEC EDGAR | Python identifier mapping |
| CompanyFundamentals | SEC EDGAR | Python acquisition and reconciliation |

SQL Server performs the primary financial analysis after the prepared datasets are imported.

## 17. Schema Metadata References

The authoritative database metadata is available in the following exported files:

- database_table_schema.csv
- database_column_schema.csv
- database_foreign_keys.csv
- database_object_summary.csv

These files contain the database structure extracted directly from SQL Server system catalog views.

The column schema report provides additional technical information, including:

- Column position
- Maximum storage length in bytes
- Numeric precision
- Numeric scale
- Nullability
- Primary key membership

For exact database constraints and column-level nullability, refer to the original SQL table creation programs and exported schema metadata.

## 18. Entity Relationship Diagram

![Database Entity Relationship Diagram](database_entity_relationship_diagram.png)

[View scalable SVG diagram](database_entity_relationship_diagram.svg)

## 19. Conclusion

The data dictionary provides a structured reference for the database tables, financial variables, SQL data types and relational constraints used throughout the project.

Together with the database architecture documentation, financial methodology and original SQL source programs, it supports interpretation, maintenance and reproduction of the financial analytics workflow.