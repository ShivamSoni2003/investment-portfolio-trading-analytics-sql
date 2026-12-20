
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 02: Security Universe Creation

import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"

DATA_DIR.mkdir(parents=True, exist_ok=True)

sectors = {
    "Information Technology": [
        "AAPL", "MSFT", "NVDA", "AVGO", "AMD",
        "INTC", "ORCL", "CRM", "ADBE", "CSCO",
        "QCOM", "TXN", "IBM", "MU", "AMAT"
    ],
    "Financials": [
        "JPM", "BAC", "WFC", "C", "GS",
        "MS", "BLK", "SCHW", "AXP", "V",
        "MA", "USB", "PNC", "COF", "CME"
    ],
    "Health Care": [
        "UNH", "JNJ", "LLY", "PFE", "MRK",
        "ABBV", "AMGN", "GILD", "ABT", "TMO"
    ],
    "Consumer Discretionary": [
        "AMZN", "TSLA", "HD", "MCD", "NKE",
        "SBUX", "LOW", "TJX", "BKNG", "GM"
    ],
    "Industrials": [
        "CAT", "DE", "GE", "HON", "UPS",
        "FDX", "UNP", "LMT", "BA", "MMM"
    ],
    "Communication Services": [
        "GOOGL", "META", "NFLX", "DIS",
        "CMCSA", "VZ", "T", "EA"
    ],
    "Consumer Staples": [
        "PG", "KO", "PEP", "WMT",
        "COST", "CL", "MDLZ", "KMB"
    ],
    "Energy": [
        "XOM", "CVX", "COP", "SLB", "EOG", "OXY"
    ],
    "Utilities": [
        "NEE", "DUK", "SO", "AEP", "EXC", "XEL"
    ],
    "Real Estate": [
        "PLD", "AMT", "EQIX", "O", "SPG", "PSA"
    ],
    "Materials": [
        "LIN", "APD", "SHW", "FCX", "NUE", "ECL"
    ]
}

records = []

for sector, tickers in sectors.items():
    for ticker in tickers:
        records.append({
            "ticker": ticker,
            "sector": sector,
            "asset_type": "Equity",
            "currency": "USD"
        })

securities = pd.DataFrame(records)

securities = securities.sort_values(
    ["sector", "ticker"]
).reset_index(drop=True)

securities.insert(
    0, "security_id", range(1, len(securities) + 1)
)

assert len(securities) == 100
assert securities["ticker"].is_unique
assert securities["sector"].nunique() == 11

output_file = DATA_DIR / "securities.csv"

securities.to_csv(output_file, index=False)

print("Security universe created successfully.")
print("Total securities:", len(securities))
print("Total sectors:", securities["sector"].nunique())
print("Duplicate tickers:", securities["ticker"].duplicated().sum())

print("\nSector distribution:")
print(securities.groupby("sector").size())

print("\nFirst 10 records:")
print(securities.head(10).to_string(index=False))

print("\nFile saved to:")
print(output_file)
