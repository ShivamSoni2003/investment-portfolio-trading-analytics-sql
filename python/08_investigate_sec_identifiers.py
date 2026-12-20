
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 08: SEC Identifier Investigation

import requests
import pandas as pd
import time
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"

headers = {
    "User-Agent": "Shivam Soni contact@example.com",
    "Accept-Encoding": "gzip, deflate"
}

mapping = pd.read_csv(
    DATA_DIR / "sec_company_mapping.csv",
    dtype={"cik": str}
)

fundamentals = pd.read_csv(
    DATA_DIR / "company_fundamentals.csv",
    dtype={"cik": str}
)

print("========== CURRENT COMPANY MAPPINGS ==========")

print(
    mapping[
        mapping["ticker"].isin(
            ["XOM", "BLK", "JNJ", "EA"]
        )
    ].to_string(index=False)
)

candidates = [
    ("XOM", "0002115436"),
    ("XOM", "0000034088"),
    ("BLK", "0001364742"),
    ("EA", "0000712515")
]

print("\n========== SEC ENTITY VERIFICATION ==========")

for ticker, cik in candidates:

    url = (
        "https://data.sec.gov/api/xbrl/"
        f"companyfacts/CIK{cik}.json"
    )

    print("\nTicker:", ticker)
    print("CIK:", cik)

    try:
        response = requests.get(
            url,
            headers=headers,
            timeout=60
        )

        print("Response status:", response.status_code)

        response.raise_for_status()

        data = response.json()

        print("Entity name:", data.get("entityName"))

        facts = data.get("facts", {}).get(
            "us-gaap", {}
        )

        assets = (
            facts.get("Assets", {})
            .get("units", {})
            .get("USD", [])
        )

        years = set()

        for item in assets:

            if item.get("form") not in [
                "10-K", "10-K/A"
            ]:
                continue

            end = item.get("end", "")

            if len(end) >= 4:

                year = int(end[:4])

                if 2020 <= year <= 2025:
                    years.add(year)

        print("Annual asset reporting years:",
              sorted(years))

        print("Available US GAAP tags:",
              len(facts))

    except Exception as e:

        print("Error:", e)

    time.sleep(0.5)

print("\n========== JNJ FISCAL PERIOD INVESTIGATION ==========")

jnj = fundamentals[
    (fundamentals["ticker"] == "JNJ") &
    (
        fundamentals["fiscal_period_end"]
        .str.startswith("2023")
    )
]

print(
    jnj.groupby("fiscal_period_end")
    .agg(
        records=("metric", "size"),
        first_filing=("filing_date", "min"),
        last_filing=("filing_date", "max")
    )
    .to_string()
)

print("\nDetailed JNJ records:")

print(
    jnj[[
        "fiscal_period_end",
        "metric",
        "value_usd",
        "filing_date",
        "xbrl_tag"
    ]].to_string(index=False)
)

print("\nInvestigation completed.")
print("No existing datasets were modified.")
