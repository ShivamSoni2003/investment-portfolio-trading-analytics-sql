
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 04: Market Data Quality Validation

import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"
RESULTS_DIR = PROJECT_DIR / "results"

RESULTS_DIR.mkdir(parents=True, exist_ok=True)

securities = pd.read_csv(DATA_DIR / "securities.csv")
prices = pd.read_csv(DATA_DIR / "market_prices.csv")
benchmark = pd.read_csv(DATA_DIR / "benchmark_prices.csv")

prices["trade_date"] = pd.to_datetime(prices["trade_date"])
benchmark["trade_date"] = pd.to_datetime(benchmark["trade_date"])

price_columns = [
    "open_price",
    "high_price",
    "low_price",
    "close_price",
    "adjusted_close"
]

print("========== DATA QUALITY REPORT ==========")

for name, df, keys in [
    ("Equities", prices, ["security_id", "trade_date"]),
    ("Benchmark", benchmark, ["ticker", "trade_date"])
]:
    print(f"\n{name}:")

    print("Total records:", len(df))
    print("Missing values:", df.isna().sum().sum())
    print("Duplicate records:", df.duplicated(keys).sum())

    print(
        "Non-positive prices:",
        (df[price_columns] <= 0).any(axis=1).sum()
    )

    print(
        "Negative trading volume:",
        (df["volume"] < 0).sum()
    )

    print(
        "High below low:",
        (df["high_price"] < df["low_price"]).sum()
    )

    print(
        "Invalid open prices:",
        (
            (df["open_price"] > df["high_price"] + 0.0001) |
            (df["open_price"] < df["low_price"] - 0.0001)
        ).sum()
    )

    print(
        "Invalid close prices:",
        (
            (df["close_price"] > df["high_price"] + 0.0001) |
            (df["close_price"] < df["low_price"] - 0.0001)
        ).sum()
    )

print("\n========== SECURITY COVERAGE ==========")

coverage = prices.groupby("ticker").agg(
    first_date=("trade_date", "min"),
    last_date=("trade_date", "max"),
    trading_days=("trade_date", "nunique")
).reset_index()

coverage = securities.merge(
    coverage,
    on="ticker",
    how="left"
)

coverage["trading_days"] = (
    coverage["trading_days"].fillna(0).astype(int)
)

benchmark_days = benchmark["trade_date"].nunique()
benchmark_dates = set(benchmark["trade_date"])

date_sets = prices.groupby("ticker")["trade_date"].agg(set)

coverage["missing_trading_days"] = coverage["ticker"].map(
    lambda ticker: len(
        benchmark_dates - date_sets.get(ticker, set())
    )
)

coverage["coverage_pct"] = (
    100 * (benchmark_days - coverage["missing_trading_days"])
    / benchmark_days
).round(2)

print("Expected trading days:", benchmark_days)

print("\nIncomplete security histories:")

incomplete = coverage[
    coverage["missing_trading_days"] > 0
]

print(incomplete.to_string(index=False))

print("\nSecurities with complete history:",
      (coverage["missing_trading_days"] == 0).sum())

print("Securities with incomplete history:",
      (coverage["missing_trading_days"] > 0).sum())

print("\nUnmatched security IDs:",
      (~prices["security_id"].isin(
          securities["security_id"]
      )).sum())

coverage.to_csv(
    RESULTS_DIR / "security_coverage_report.csv",
    index=False
)

print("\nCoverage report saved successfully.")
print(RESULTS_DIR / "security_coverage_report.csv")
