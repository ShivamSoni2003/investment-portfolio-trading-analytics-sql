
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 11: Portfolio Master Creation

import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"

portfolios = [
    {
        "portfolio_id": 1,
        "portfolio_name": "Growth Equity",
        "strategy": "Growth",
        "risk_profile": "High",
        "initial_capital": 1000000,
        "inception_date": "2020-01-02",
        "benchmark_ticker": "SPY",
        "base_currency": "USD"
    },
    {
        "portfolio_id": 2,
        "portfolio_name": "Value Equity",
        "strategy": "Value",
        "risk_profile": "Moderate",
        "initial_capital": 1000000,
        "inception_date": "2020-01-02",
        "benchmark_ticker": "SPY",
        "base_currency": "USD"
    },
    {
        "portfolio_id": 3,
        "portfolio_name": "Technology Focused",
        "strategy": "Sector Focused",
        "risk_profile": "High",
        "initial_capital": 1000000,
        "inception_date": "2020-01-02",
        "benchmark_ticker": "SPY",
        "base_currency": "USD"
    },
    {
        "portfolio_id": 4,
        "portfolio_name": "Defensive Equity",
        "strategy": "Defensive",
        "risk_profile": "Low to Moderate",
        "initial_capital": 1000000,
        "inception_date": "2020-01-02",
        "benchmark_ticker": "SPY",
        "base_currency": "USD"
    },
    {
        "portfolio_id": 5,
        "portfolio_name": "Diversified Equity",
        "strategy": "Diversified",
        "risk_profile": "Moderate",
        "initial_capital": 1000000,
        "inception_date": "2020-01-02",
        "benchmark_ticker": "SPY",
        "base_currency": "USD"
    }
]

portfolio_master = pd.DataFrame(portfolios)

assert len(portfolio_master) == 5
assert portfolio_master["portfolio_id"].is_unique
assert portfolio_master["initial_capital"].sum() == 5000000
assert portfolio_master.isna().sum().sum() == 0

output_file = DATA_DIR / "portfolios.csv"

portfolio_master.to_csv(
    output_file,
    index=False
)

print("========== PORTFOLIO MASTER SUMMARY ==========")

print("Total portfolios:", len(portfolio_master))

print(
    "Total initial capital: $"
    f"{portfolio_master['initial_capital'].sum():,.2f}"
)

print("Unique strategies:",
      portfolio_master["strategy"].nunique())

print("Duplicate portfolio IDs:",
      portfolio_master["portfolio_id"].duplicated().sum())

print("Missing values:",
      portfolio_master.isna().sum().sum())

print("\nPortfolio master records:")
print(portfolio_master.to_string(index=False))

print("\nFile saved to:")
print(output_file)

print("\nPortfolio master created successfully.")
