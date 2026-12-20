# Financial Methodology

**Project:** Investment Portfolio & Trading Analytics  
**Author:** Shivam Soni  
**Analysis Period:** January 2020 – December 2025

## 1. Introduction

This document describes the financial methodology underlying the Investment Portfolio & Trading Analytics system.

The analytical framework combines investment accounting, trading execution analysis, portfolio valuation, quantitative risk measurement, benchmark analysis and corporate financial health screening.

Financial calculations are primarily implemented using Microsoft SQL Server, with Python supporting validation and visualization.

## 2. Portfolio Initialization

Five simulated investment portfolios are initialized with $1,000,000 each, resulting in aggregate initial capital of $5,000,000.

The simulation contains 10,000 transactions distributed across five portfolios and 99 securities with historical market price coverage.

All portfolios are denominated in United States dollars.

## 3. Trading Execution Methodology

### 3.1 Gross Transaction Value

Gross transaction value represents the monetary value of an executed transaction before commission expenses.

Gross Transaction Value = Quantity × Execution Price

### 3.2 Execution Slippage

Slippage measures the difference between the reference market price and simulated execution price.

For buy transactions:

Slippage Cost = Quantity × (Execution Price − Reference Price)

For sell transactions:

Slippage Cost = Quantity × (Reference Price − Execution Price)

### 3.3 Total Execution Costs

Total Execution Costs = Commissions + Slippage Costs

### 3.4 Execution Cost in Basis Points

Execution Cost (bps) = (Total Execution Costs / Gross Trading Volume) × 10,000

### 3.5 Aggregate Execution Results

| Metric | Result |
|---|---:|
| Total transactions | 10,000 |
| Buy transactions | 5,440 |
| Sell transactions | 4,560 |
| Gross trading volume | $135,429,499.11 |
| Commission expenses | $10,000.00 |
| Slippage costs | $74,295.03 |
| Total execution costs | $84,295.03 |
| Execution cost | 6.2243 bps |

## 4. Portfolio Cash Accounting

Portfolio cash balances are reconstructed using initial capital and cumulative transaction cash flows.

For purchase transactions:

Net Cash Flow = −(Quantity × Execution Price + Commission)

For sale transactions:

Net Cash Flow = Quantity × Execution Price − Commission

Portfolio Cash Balance = Initial Capital + Cumulative Net Cash Flows

Slippage is incorporated into the simulated execution price and is not deducted a second time.

SQL window functions are used to reconstruct cumulative cash balances throughout the simulation period.

## 5. Security Position Accounting

Security positions are calculated using cumulative purchases and sales.

Ending Quantity = Total Purchased Quantity − Total Sold Quantity

Only positions with positive remaining quantities are classified as open equity positions.

The final portfolio holdings contain 205 open positions across the five portfolios.

## 6. FIFO Cost Basis Accounting

The project implements the First-In, First-Out (FIFO) accounting methodology.

Under FIFO, the earliest available purchase lots are matched against subsequent sale transactions.

### 6.1 Purchase Cost Basis

Purchase Lot Cost Basis = Purchase Quantity × Purchase Execution Price + Purchase Commission

### 6.2 FIFO Lot Matching

Each sale is allocated against available purchase lots in chronological order.

A sale may consume multiple purchase lots, while a purchase lot may be partially allocated across multiple sales.

Purchase and sale commissions are allocated proportionally where necessary.

### 6.3 Realized Profit and Loss

Realized P&L = Net Sale Proceeds − Allocated FIFO Purchase Cost Basis

Net Sale Proceeds = Gross Sale Proceeds − Sale Commission

Realized profit represents gains or losses associated with closed portions of investment positions.

### 6.4 Unrealized Profit and Loss

Unrealized P&L = Current Market Value − Remaining FIFO Cost Basis

Unrealized profit represents gains or losses associated with open investment positions.

### 6.5 Combined Profit and Loss

Combined P&L = Realized P&L + Unrealized P&L

### 6.6 FIFO Accounting Results

| Metric | Result |
|---|---:|
| FIFO lot matches | 9,168 |
| Matched sale transactions | 4,560 |
| Remaining purchase lots | 604 |
| Remaining security units | 53,513 |
| Remaining FIFO cost basis | $5,927,750.75 |
| Equity market value | $6,684,500.02 |
| Realized profit | $4,174,389.50 |
| Unrealized profit | $756,749.27 |
| Combined profit | $4,931,138.77 |

Rounding differences arising from individual lot allocations are addressed through financial reconciliation procedures.

## 7. Portfolio Valuation

### 7.1 Security Market Value

Security Market Value = Remaining Quantity × Valuation Price

Historical closing prices are used for portfolio valuation.

### 7.2 Equity Market Value

Equity Market Value = Sum of Individual Security Market Values

### 7.3 Net Asset Value

Net Asset Value (NAV) = Cash Balance + Equity Market Value

### 7.4 Total Portfolio Profit

Total Portfolio Profit = Ending NAV − Initial Capital

This calculation assumes no external capital contributions or withdrawals after portfolio initialization.

### 7.5 Aggregate Portfolio Valuation

Valuation date: December 31, 2025.

| Metric | Value |
|---|---:|
| Initial capital | $5,000,000.00 |
| Ending cash | $3,246,638.75 |
| Equity market value | $6,684,500.02 |
| Ending NAV | $9,931,138.77 |
| Total portfolio profit | $4,931,138.77 |

## 8. Investment Return Methodology

### 8.1 Daily Portfolio Return

Daily Return = (Current NAV / Previous NAV) − 1

Daily returns measure changes in portfolio value between consecutive trading dates.

The initial valuation is compared with initial capital where applicable. Benchmark-relative risk calculations exclude the first observation when a corresponding prior-day benchmark return is unavailable.

### 8.2 Cumulative Portfolio Return

Cumulative Return = (Current NAV / Initial Capital) − 1

Aggregate cumulative simulated return:

($9,931,138.77 / $5,000,000) − 1 = 98.6228%

### 8.3 Annual Portfolio Return

Annual Return = (Year-End NAV / Beginning Reference NAV) − 1

The first year's beginning reference is initial portfolio capital. Subsequent years use the previous year-end NAV.

### 8.4 Annualized Return

Geometric annualization converts cumulative investment growth into an equivalent annual growth rate.

Annualized Return = (Ending Value / Beginning Value)^(1 / Years) − 1

The precise observation-period convention used in the reported risk statistics is defined in SQL Program 27.

## 9. Benchmark Analysis

The SPDR S&P 500 ETF Trust (SPY) serves as the investment performance benchmark.

Portfolio and benchmark observations are aligned by trading date.

### 9.1 Benchmark Daily Return

Benchmark Return = (Current Closing Price / Previous Closing Price) − 1

### 9.2 Benchmark Cumulative Return

Benchmark Cumulative Return = (Current Price / Initial Reference Price) − 1

### 9.3 Excess Return

Excess Return = Portfolio Return − Benchmark Return

When annual returns are expressed as percentages, the difference is reported in percentage points.

Portfolio and benchmark returns are evaluated on a price-return basis, excluding dividends.

## 10. Quantitative Risk Methodology

The following formulas describe the standard financial interpretation of the risk measures implemented in the project. Exact annualization conventions, risk-free rate assumptions and SQL calculations are defined in Program 27.

### 10.1 Annualized Volatility

Volatility measures the dispersion of portfolio returns.

Annualized Volatility = Standard Deviation of Daily Returns × Square Root of 252

The annualization convention assumes approximately 252 trading days per year.

### 10.2 Sharpe Ratio

The Sharpe ratio measures excess return relative to total portfolio risk.

Sharpe Ratio = Annualized Excess Return / Annualized Volatility

Higher Sharpe ratios generally indicate greater excess return per unit of measured volatility.

### 10.3 Sortino Ratio

The Sortino ratio evaluates excess return relative to downside risk.

Sortino Ratio = Annualized Excess Return / Annualized Downside Deviation

Unlike the Sharpe ratio, the Sortino ratio focuses on returns below a specified target.

### 10.4 Maximum Drawdown

Drawdown = (Current NAV / Historical Running Peak NAV) − 1

Maximum Drawdown = Minimum Observed Drawdown

Maximum drawdown measures the largest observed peak-to-trough decline during the analysis period.

### 10.5 Market Beta

Beta measures portfolio sensitivity to benchmark movements.

Beta = Covariance(Portfolio Returns, Benchmark Returns) / Variance(Benchmark Returns)

A beta below one indicates lower estimated sensitivity to benchmark movements during the measured period.

### 10.6 Jensen's Alpha

Jensen's alpha measures portfolio performance relative to the return implied by the Capital Asset Pricing Model.

Alpha = Portfolio Return − [Risk-Free Return + Beta × (Benchmark Return − Risk-Free Return)]

Positive alpha indicates performance above the specified model-implied return over the measurement period.

### 10.7 Tracking Error

Active Return = Portfolio Return − Benchmark Return

Annualized Tracking Error = Standard Deviation of Daily Active Returns × Square Root of 252

Tracking error measures the variability of portfolio performance relative to its benchmark.

### 10.8 Information Ratio

Information Ratio = Annualized Active Return / Annualized Tracking Error

The information ratio measures benchmark-relative return per unit of active risk.

### 10.9 Market Correlation

Correlation measures the strength and direction of the linear relationship between portfolio returns and benchmark returns.

Correlation ranges from −1 to +1.

## 11. Historical Tail Risk

### 11.1 Value at Risk

Historical Value at Risk (VaR) estimates a return threshold associated with a specified confidence level.

The project evaluates daily historical VaR at:

- 95% confidence
- 99% confidence

The corresponding lower-tail return thresholds are the fifth and first percentiles of the historical daily return distribution.

### 11.2 Expected Shortfall

Expected Shortfall measures the average return within the tail of the historical return distribution beyond the specified VaR threshold.

Expected Shortfall provides additional information about the severity of extreme historical losses.

Historical VaR and Expected Shortfall are sample-dependent estimates and do not establish maximum possible future losses.

## 12. Portfolio Risk Results

| Portfolio | Annualized Return | Volatility | Sharpe Ratio | Maximum Drawdown | Beta |
|---|---:|---:|---:|---:|---:|
| Growth Equity | 14.86% | 14.39% | 0.8951 | −21.54% | 0.6076 |
| Diversified Equity | 15.96% | 15.99% | 0.8745 | −22.70% | 0.6634 |
| Value Equity | 14.97% | 17.05% | 0.7618 | −18.48% | 0.6068 |
| Technology Focused | 9.35% | 10.76% | 0.6846 | −19.32% | 0.4372 |
| Defensive Equity | 4.90% | 9.21% | 0.3169 | −10.39% | 0.2597 |

Each portfolio contains 1,507 matched daily return observations for the benchmark-relative risk analysis.

These results describe simulated portfolio outcomes and should not be interpreted as evidence of persistent investment skill.

## 13. Asset Allocation and Concentration

### 13.1 Cash Allocation

Cash Allocation = Cash Balance / Portfolio NAV

### 13.2 Equity Allocation

Equity Allocation = Equity Market Value / Portfolio NAV

### 13.3 Security Weight

Security Weight = Individual Security Market Value / Selected Portfolio Value

The denominator may be total equity market value or total NAV, depending on the exposure measure.

### 13.4 Sector Exposure

Sector Equity Exposure = Sector Market Value / Total Equity Market Value

Sector NAV Exposure = Sector Market Value / Total Portfolio NAV

These calculations identify sector concentration and portfolio diversification.

## 14. Corporate Fundamental Analysis

Corporate financial statements are obtained from SEC EDGAR and transformed into structured financial metrics.

The fundamental analysis evaluates profitability, liquidity, leverage, interest coverage and cash flow.

### 14.1 Net Profit Margin

Net Profit Margin = Net Income / Revenue

### 14.2 Operating Margin

Operating Margin = Operating Income / Revenue

### 14.3 Return on Assets

Return on Assets = Net Income / Total Assets

### 14.4 Return on Equity

Return on Equity = Net Income / Stockholders' Equity

### 14.5 Current Ratio

Current Ratio = Current Assets / Current Liabilities

### 14.6 Liabilities-to-Assets Ratio

Liabilities-to-Assets Ratio = Total Liabilities / Total Assets

### 14.7 Interest Coverage Ratio

Interest Coverage Ratio = Operating Income / Interest Expense

### 14.8 Free Cash Flow

Free Cash Flow = Operating Cash Flow − Capital Expenditures

### 14.9 Free Cash Flow Margin

Free Cash Flow Margin = Free Cash Flow / Revenue

Missing financial statement values are not automatically treated as zero. Ratios with unavailable or invalid denominators are handled through the SQL data validation and screening logic.

## 15. Corporate Financial Health Screening

The project implements a heuristic financial health scoring framework using selected financial ratios.

The scoring framework evaluates:

- Profitability
- Liquidity
- Financial leverage
- Interest coverage
- Free cash flow generation

Companies with insufficient financial information are identified separately. Companies requiring sector-specific financial analysis are also excluded from the general scoring framework.

### Screening Results

| Classification | Companies |
|---|---:|
| Total companies analyzed | 100 |
| Companies scored | 45 |
| Sector-specific reviews | 15 |
| Insufficient financial data | 40 |
| Average financial health score | 63.78 |
| Minimum score | 20 |
| Maximum score | 100 |

The precise scoring thresholds and classification rules are implemented in SQL Program 30.

Financial health scores are educational screening measures. They are not calibrated default probabilities, agency credit ratings or validated regulatory credit risk models.

## 16. Portfolio Fundamental Risk Exposure

Portfolio-level financial health scores are weighted by the market value of eligible scored holdings.

Weighted Financial Health Score = Sum of (Holding Market Value × Financial Health Score) / Total Scored Market Value

Scoring Coverage = Scored Market Value / Total Equity Market Value

### Aggregate Results

| Metric | Result |
|---|---:|
| Total equity market value | $6,684,500.02 |
| Scored equity market value | $3,120,479.88 |
| Overall scoring coverage | 46.68% |
| Weighted financial health score | 67.35 |

Unscored holdings are excluded from weighted financial health calculations. Therefore, weighted scores describe only the covered portion of each portfolio.

## 17. Financial Reconciliation

The project incorporates financial validation procedures to confirm consistency across transaction accounting, FIFO cost basis, portfolio holdings and valuation.

Core reconciliation identities include:

- Ending NAV = Ending Cash + Equity Market Value
- Combined P&L = Realized P&L + Unrealized P&L
- Combined P&L = Ending NAV − Initial Capital
- Equity Market Value = Remaining FIFO Cost Basis + Unrealized P&L
- Aggregate Financial Values = Sum of Individual Portfolio Values

Final reported financial reconciliation checks passed at the displayed monetary precision.

## 18. Methodological Limitations

- Trading transactions are simulated rather than actual market executions.
- Historical closing prices are used as market reference values.
- Portfolio and benchmark returns exclude dividends.
- Historical split-adjusted prices are used with synthetic security units.
- The selected security universe may introduce survivorship bias.
- Trading simulations do not fully reproduce market liquidity, order-book dynamics or market impact.
- Risk statistics are historical estimates and may not represent future conditions.
- Corporate financial health scores are heuristic screening measures.
- Fundamental analysis is retrospective.
- Certain fiscal 2025 financial statements were filed in 2026.
- Fundamental scoring coverage is incomplete.
- The project does not establish the profitability of an investable trading strategy.

## 19. SQL Implementation References

| SQL Program | Analytical Function |
|---|---|
| 17 | Trading execution analytics |
| 18 | Portfolio cash reconstruction |
| 19 | Security holdings |
| 20 | FIFO transaction matching |
| 21 | Realized profit and loss |
| 22 | Unrealized profit and loss |
| 23 | Combined portfolio valuation |
| 24 | FIFO cost basis reconciliation |
| 25 | Daily portfolio valuation |
| 26 | Benchmark performance analysis |
| 27 | Quantitative portfolio risk analysis |
| 28 | Sector exposure and concentration |
| 29 | Corporate financial ratios |
| 30 | Corporate financial health screening |
| 31 | Portfolio fundamental risk exposure |

The SQL source programs provide the authoritative implementation of the calculations described in this document.

## 20. Conclusion

The financial methodology integrates transaction accounting, investment valuation, FIFO cost basis analysis, benchmark-relative performance measurement, quantitative risk analysis and corporate financial screening.

The framework demonstrates how SQL can transform historical financial data and simulated transactions into structured, reconciled and interpretable financial information.