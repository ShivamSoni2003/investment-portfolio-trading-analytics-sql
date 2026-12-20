# Project Limitations and Methodological Assumptions

**Project:** Investment Portfolio & Trading Analytics  
**Author:** Shivam Soni  
**Analysis Period:** January 2020 – December 2025

## 1. Purpose

This document identifies the data limitations, financial assumptions, methodological constraints and technical considerations associated with the Investment Portfolio & Trading Analytics project.

The project is intended to demonstrate financial analysis, investment accounting, quantitative risk measurement and SQL database engineering rather than establish the effectiveness of an investment strategy or production financial system.

## 2. Simulated Trading Transactions

The project contains 10,000 simulated investment transactions distributed across five portfolios.

These transactions do not represent actual brokerage activity, institutional trading operations or historical investment decisions.

Although historical market prices are used as reference values, simulated execution does not fully capture real-world trading conditions, including:

- Bid-ask spreads
- Order-book liquidity
- Partial order execution
- Market impact
- Execution delays
- Trading halts
- Brokerage restrictions
- Transaction settlement requirements

The simulated financial results should not be interpreted as actual investment performance.

## 3. Historical Market Data

Historical equity and benchmark prices are obtained through Yahoo Finance using the yfinance Python package.

Third-party financial data may contain missing observations, historical revisions, corporate action adjustments or other inconsistencies.

The security master contains 100 securities, while historical market price coverage is available for 99 securities.

Electronic Arts (EA) was retained in the security master but excluded from simulated trading because historical market price acquisition was unsuccessful.

Data availability may differ when the acquisition programs are executed at a later date.

## 4. Survivorship Bias

The selected equity universe is not a historically reconstructed, point-in-time investment universe.

Selecting securities based on their availability and classification at the time of project development may introduce survivorship and selection bias.

Companies that ceased operations, were delisted, merged or otherwise became unavailable may be underrepresented.

Consequently, the simulated portfolio results should not be interpreted as unbiased estimates of historical investment strategy performance.

## 5. Look-Ahead Bias and Strategy Validation

The trading simulation is designed primarily to generate transaction records for financial accounting and analytical reporting.

It is not a formally validated, point-in-time investment strategy backtest.

The project does not establish that all security selection information was available to an investor on each historical transaction date.

Reported returns, risk-adjusted performance and benchmark-relative results therefore do not establish predictive investment skill or the profitability of a deployable trading strategy.

## 6. Corporate Actions and Dividends

Historical closing prices may incorporate stock split adjustments supplied by the market data provider.

The project uses synthetic split-adjusted security units rather than reconstructing actual historical share quantities.

The simulation does not independently reconstruct every corporate action, including:

- Stock splits
- Cash dividends
- Special dividends
- Spin-offs
- Mergers and acquisitions
- Rights offerings

Portfolio and benchmark returns exclude dividend income.

Accordingly, reported investment returns represent price-based performance rather than comprehensive total-return investment performance.

## 7. Transaction Cost Assumptions

The simulation incorporates commissions and execution slippage.

Aggregate simulated execution costs total $84,295.03, consisting of $10,000.00 in commissions and $74,295.03 in slippage costs.

These costs are generated under project-defined assumptions.

Actual transaction costs vary according to brokerage arrangements, market conditions, order size, security liquidity and execution methodology.

The simulated execution costs should not be interpreted as empirical estimates of institutional trading costs.

## 8. Portfolio Accounting Assumptions

Each portfolio begins with $1 million in simulated capital.

The accounting framework assumes:

- No additional external capital contributions.
- No external capital withdrawals.
- No short selling.
- No margin borrowing.
- No interest income on uninvested cash.
- No dividend income.
- No investment management fees.
- No income or capital gains taxes.

The project uses FIFO cost basis accounting for realized and unrealized profit calculations.

Alternative cost basis methods, such as specific identification or weighted-average cost, may produce different realized and unrealized profit allocations.

The accounting framework is intended for educational analysis and is not designed for tax reporting or regulatory compliance.

## 9. Portfolio Valuation Limitations

Portfolio valuations are based on historical closing market prices.

Closing prices do not necessarily represent prices at which an entire portfolio could be liquidated.

The valuation framework does not independently model liquidity discounts, liquidation costs or adverse market impact.

Reported net asset values are simulated accounting valuations rather than independently verified fund valuations.

## 10. Benchmark Limitations

The SPDR S&P 500 ETF Trust (SPY) serves as the common benchmark for all five portfolios.

Although SPY provides a broad US equity market reference, it may not be the most appropriate benchmark for every portfolio configuration.

For example, technology-focused and defensive portfolios may have materially different sector exposures, investment objectives and risk characteristics.

Differences in cash allocation also affect benchmark-relative performance.

The use of a common benchmark facilitates comparison but does not establish that SPY is the optimal benchmark for each portfolio.

## 11. Historical Risk Measurement

The project calculates historical investment risk statistics, including:

- Annualized volatility
- Sharpe ratio
- Sortino ratio
- Maximum drawdown
- Market beta
- Jensen's alpha
- Tracking error
- Information ratio
- Historical Value at Risk
- Historical Expected Shortfall

These measures depend on the selected observation period, return calculations and methodological assumptions.

Historical risk estimates may not adequately represent future market conditions.

Changes in volatility, correlations, liquidity and economic conditions can materially alter portfolio risk.

## 12. Tail Risk Limitations

Historical Value at Risk and Expected Shortfall are estimated using observed daily portfolio returns.

Each portfolio contains 1,507 matched daily return observations for benchmark-relative risk analysis.

Estimates at higher confidence levels rely on relatively few extreme observations.

Historical tail risk measures may therefore be sensitive to the sample period and individual market events.

The project does not implement extreme value theory, Monte Carlo stress testing or a comprehensive forward-looking market risk model.

Historical VaR does not represent the maximum possible investment loss.

## 13. Corporate Fundamental Data

Corporate financial statement data is obtained from SEC EDGAR.

The final fundamental dataset contains:

| Metric | Value |
|---|---:|
| Financial observations | 5,858 |
| Securities represented | 100 |
| Standardized financial metrics | 12 |
| Historical reporting entities | 101 |

Financial reporting practices may differ across companies, industries and fiscal reporting periods.

Additional limitations include:

- Differences in XBRL reporting tags.
- Inconsistent availability of financial metrics.
- Corporate identifier changes.
- Financial statement restatements.
- Differences in fiscal year-end dates.
- Industry-specific accounting practices.

The project retains source filing information and XBRL tags to support data traceability.

## 14. Fundamental Reporting Dates

Corporate financial analysis is retrospective rather than strictly point-in-time.

Certain financial statements associated with fiscal year 2025 were filed during 2026.

These statements were not necessarily available on the December 31, 2025 portfolio valuation date.

The fundamental risk analysis should therefore be interpreted as a retrospective assessment of the portfolio's ending holdings, not as information that was necessarily available to an investor at the valuation date.

A future point-in-time implementation would require filtering financial statements according to their original filing availability dates.

## 15. Corporate Financial Health Scoring

The project implements a heuristic corporate financial health screening framework based on selected financial ratios.

The framework evaluates profitability, liquidity, leverage, interest coverage and cash flow generation.

The resulting scores are not:

- Calibrated probabilities of default.
- Validated credit risk models.
- Agency credit ratings.
- Regulatory capital estimates.
- Investment recommendations.

The scoring thresholds are project-defined and have not been independently calibrated against historical corporate default outcomes.

The framework demonstrates financial ratio analysis and SQL-based risk classification rather than validated credit prediction.

## 16. Fundamental Scoring Coverage

Not every company contains sufficient or comparable financial information for general financial health screening.

| Classification | Companies |
|---|---:|
| Companies analyzed | 100 |
| Companies scored | 45 |
| Sector-specific reviews | 15 |
| Insufficient financial data | 40 |

The project excludes certain companies from general scoring when sector-specific analysis is more appropriate.

Financial institutions, for example, may require specialized liquidity, capital adequacy and balance sheet measures.

Aggregate scored equity market value equals $3,120,479.88, representing 46.68% of total equity market value.

Portfolio-weighted financial health scores describe only the scored portion of each portfolio.

They should not be interpreted as comprehensive assessments of the entire portfolio's financial or credit risk.

## 17. Missing Data Treatment

Missing financial observations are distinguished from genuine zero-valued observations.

Unavailable financial metrics may prevent the calculation of certain ratios and financial health scores.

The project does not automatically replace missing financial values with zero or generate artificial financial statement observations.

Although this approach avoids unsupported assumptions, incomplete coverage may introduce selection effects into the reported fundamental analysis.

## 18. SQL Performance Benchmark Limitations

Five additional reporting indexes were implemented to improve selected financial reporting queries.

The original optimization experiment produced the following logical read measurements:

| Database Table | Before Indexing | After Indexing | Reduction |
|---|---:|---:|---:|
| Trades | 123 | 6 | 95.12% |
| MarketPrices | 1,432 | 14 | 99.02% |
| CompanyFundamentals | 88 | 2 | 97.73% |
| Combined | 1,643 | 22 | 98.66% |

These results apply to three specific benchmark queries.

The measurements were manually transcribed from the original SQL Server optimization experiment into a reporting dataset.

The reported reductions do not establish equivalent improvements across all database queries or workloads.

Elapsed execution times are single-run observations and may be influenced by:

- SQL Server buffer caching.
- Execution plan selection.
- Available system resources.
- Concurrent workloads.
- Hardware configuration.
- Measurement precision.

A reported execution time of zero milliseconds does not imply instantaneous execution.

The project does not conduct comprehensive production workload benchmarking or quantify all index maintenance and storage costs.

## 19. Database Scalability

The completed relational database contains 166,863 records across seven underlying tables.

Although the project demonstrates relational database engineering and query optimization, it has not been stress-tested against institutional-scale transaction volumes.

The system does not establish performance characteristics for millions of daily transactions, high-frequency trading workloads or concurrent enterprise users.

Additional testing would be required to evaluate scalability under larger and more complex workloads.

## 20. Production Deployment Limitations

The project was developed in a local Microsoft SQL Server Express environment.

It does not implement production-grade capabilities such as:

- Real-time market data ingestion.
- Live order management.
- Brokerage integration.
- Automated trade settlement.
- Enterprise access controls.
- Disaster recovery infrastructure.
- Distributed processing.
- Continuous monitoring.
- Regulatory reporting.
- Automated production deployment.

The project is an educational financial analytics system rather than a production-ready investment management platform.

## 21. Reproducibility

The project includes SQL source programs, Python programs, exported analytical reports, visualizations and database documentation.

Reproducing the original results may require:

- Compatible software versions.
- Appropriate database permissions.
- Configured local file paths.
- Access to external financial data providers.
- Consistent simulation parameters.
- Execution of programs in the required sequence.

External financial data may change over time.

The original project was developed and validated locally. Independent end-to-end reproduction in a separate environment has not been established.

## 22. Data Redistribution and Privacy

External financial data remains subject to the applicable terms and conditions of its original providers.

Public repository contents may exclude source datasets where redistribution rights have not been established.

The availability of financial data through an external service does not automatically establish permission to redistribute that data publicly.

Local file paths, personal contact information, credentials and other unnecessary private configuration details should be removed or generalized before public distribution.

## 23. Financial Interpretation

The five simulated portfolios generated an aggregate ending net asset value of $9,931,138.77 from initial capital of $5,000,000.

The resulting cumulative simulated return was 98.6228%.

These results demonstrate the implementation of portfolio accounting, financial reconciliation and analytical reporting.

They do not demonstrate actual investment returns, predictive trading ability or a guaranteed investment outcome.

## 24. Potential Future Enhancements

Future extensions could include:

- Point-in-time security universe reconstruction.
- Point-in-time corporate fundamental data.
- Dividend and corporate action accounting.
- More realistic execution and liquidity modeling.
- Factor-based investment risk analysis.
- Portfolio optimization.
- Scenario analysis and stress testing.
- Validated corporate default prediction.
- Automated data ingestion pipelines.
- Automated SQL testing.
- Larger-scale database performance testing.
- Interactive business intelligence dashboards.
- Reproducible deployment environments.

These enhancements represent potential future development rather than completed project functionality.

## 25. Conclusion

The Investment Portfolio & Trading Analytics project demonstrates the integration of SQL database engineering, investment accounting, financial reporting and quantitative risk analysis.

Its limitations reflect the educational scope of the project, the simulated nature of its transactions, external financial data constraints and the absence of production deployment.

Recognizing these limitations supports responsible interpretation of the results and provides a foundation for future analytical and technical improvements.

This project is intended for educational and professional portfolio demonstration purposes and does not constitute investment advice.