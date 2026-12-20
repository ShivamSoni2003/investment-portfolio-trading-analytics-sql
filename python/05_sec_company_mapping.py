
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 05: SEC EDGAR Connectivity

import requests
import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"

headers = {
    "User-Agent": "Shivam Soni contact@example.com",
    "Accept-Encoding": "gzip, deflate"
}

url = "https://www.sec.gov/files/company_tickers.json"

response = requests.get(
    url,
    headers=headers,
    timeout=30
)

print("SEC response status:", response.status_code)

response.raise_for_status()

companies = pd.DataFrame(
    response.json().values()
)

companies = companies.rename(columns={
    "cik_str": "cik",
    "title": "company_name"
})

companies["cik"] = (
    companies["cik"].astype(str).str.zfill(10)
)

securities = pd.read_csv(
    DATA_DIR / "securities.csv"
)

mapping = securities.merge(
    companies[["ticker", "cik", "company_name"]],
    on="ticker",
    how="left",
    validate="one_to_one"
)

mapping.to_csv(
    DATA_DIR / "sec_company_mapping.csv",
    index=False
)

print("\n========== SEC MAPPING SUMMARY ==========")

print("Total securities:", len(mapping))
print("Matched companies:", mapping["cik"].notna().sum())
print("Unmatched companies:", mapping["cik"].isna().sum())

print("\nUnmatched tickers:")
print(
    mapping.loc[
        mapping["cik"].isna(), "ticker"
    ].tolist()
)

print("\nFirst 10 records:")
print(mapping.head(10).to_string(index=False))

print("\nFile saved to:")
print(DATA_DIR / "sec_company_mapping.csv")
