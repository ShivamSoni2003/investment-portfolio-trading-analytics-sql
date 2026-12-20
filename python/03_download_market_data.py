
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 03: Historical Market Data Acquisition

import yfinance as yf
import pandas as pd
from pathlib import Path
import time

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"

securities = pd.read_csv(DATA_DIR / "securities.csv")

tickers = securities["ticker"].tolist() + ["SPY"]

START_DATE = "2020-01-01"
END_DATE = "2026-01-01"

all_prices = []
failed_tickers = []

print("Starting historical market data download...")
print("Total tickers:", len(tickers))

for i, ticker in enumerate(tickers, start=1):

    print(f"[{i}/{len(tickers)}] Downloading {ticker}...")

    try:
        df = yf.download(
            ticker,
            start=START_DATE,
            end=END_DATE,
            interval="1d",
            auto_adjust=False,
            progress=False,
            threads=False
        )

        if df.empty:
            failed_tickers.append(ticker)
            continue

        if isinstance(df.columns, pd.MultiIndex):
            df.columns = df.columns.get_level_values(0)

        df = df.reset_index()

        df = df.rename(columns={
            "Date": "trade_date",
            "Open": "open_price",
            "High": "high_price",
            "Low": "low_price",
            "Close": "close_price",
            "Adj Close": "adjusted_close",
            "Volume": "volume"
        })

        df["ticker"] = ticker

        df = df[[
            "ticker",
            "trade_date",
            "open_price",
            "high_price",
            "low_price",
            "close_price",
            "adjusted_close",
            "volume"
        ]]

        all_prices.append(df)

    except Exception as e:
        print(f"Error downloading {ticker}: {e}")
        failed_tickers.append(ticker)

    time.sleep(0.5)

if not all_prices:
    raise RuntimeError("No market data was downloaded.")

prices = pd.concat(all_prices, ignore_index=True)

prices["trade_date"] = pd.to_datetime(
    prices["trade_date"]
).dt.strftime("%Y-%m-%d")

prices = prices.sort_values(
    ["ticker", "trade_date"]
).reset_index(drop=True)

benchmark = prices[prices["ticker"] == "SPY"].copy()

market_prices = prices[prices["ticker"] != "SPY"].copy()

market_prices = market_prices.merge(
    securities[["security_id", "ticker"]],
    on="ticker",
    how="left",
    validate="many_to_one"
)

market_prices = market_prices[[
    "security_id",
    "ticker",
    "trade_date",
    "open_price",
    "high_price",
    "low_price",
    "close_price",
    "adjusted_close",
    "volume"
]]

market_prices.to_csv(
    DATA_DIR / "market_prices.csv",
    index=False
)

benchmark.to_csv(
    DATA_DIR / "benchmark_prices.csv",
    index=False
)

pd.DataFrame({
    "ticker": failed_tickers
}).to_csv(
    DATA_DIR / "failed_tickers.csv",
    index=False
)

print("\n========== DOWNLOAD SUMMARY ==========")
print("Equities downloaded:", market_prices["ticker"].nunique())
print("Market price records:", len(market_prices))
print("Benchmark records:", len(benchmark))
print("Failed tickers:", failed_tickers)

print("\nMissing values:")
print(market_prices.isna().sum())

print("\nDuplicate price records:")
print(
    market_prices.duplicated(
        ["security_id", "trade_date"]
    ).sum()
)

print("\nDate range:")
print("Start:", market_prices["trade_date"].min())
print("End:", market_prices["trade_date"].max())

print("\nFirst 10 records:")
print(market_prices.head(10).to_string(index=False))

print("\nFiles saved in:")
print(DATA_DIR)
