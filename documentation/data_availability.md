# Data Availability

## Historical Market Data

Historical equity and benchmark prices were acquired from Yahoo Finance using the yfinance Python package.

Source: https://finance.yahoo.com/

Raw historical market price datasets are not distributed with this public repository.

Users can obtain the required market data independently using the provided acquisition programs, subject to the applicable data provider terms and conditions.

## Corporate Financial Data

Corporate financial statements and company identifiers were acquired from SEC EDGAR.

Sources:

- https://www.sec.gov/edgar
- https://data.sec.gov/

The acquisition programs retain financial reporting dates, SEC identifiers, accession numbers and XBRL tags to support data traceability.

Users must configure valid SEC request identification information before executing the acquisition programs.

## Simulated Trading Data

All investment transactions were generated for educational and analytical purposes.

The simulated transactions do not represent actual brokerage activity or historical investment decisions.

The trading dataset can be regenerated using the provided Python simulation programs and the required historical market data.

## Local Data and Results Directories

The data and results directories are excluded from public version control as a conservative data redistribution measure.

These directories must be created locally when reproducing the project.

## SQL Import Configuration

SQL Programs 09–15 use the following example data directory:

    C:\Projects\investment-portfolio-trading-analytics-sql\data

Users must update these paths to match their local dataset locations.

The SQL Server service account must have permission to access the specified files.

## Reproducibility

External data availability, historical revisions, software versions and local configurations may affect independently reproduced results.

The original project was developed and validated locally. Independent end-to-end reproduction has not been established.

## Disclaimer

The repository is intended for educational and professional portfolio demonstration purposes.

External financial data remains subject to the applicable terms and conditions of its original providers.