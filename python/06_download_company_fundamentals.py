
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 06: SEC Fundamentals Acquisition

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

mapping = mapping.dropna(subset=["cik"])

metrics = {
    "revenue": [
        "RevenueFromContractWithCustomerExcludingAssessedTax",
        "Revenues",
        "SalesRevenueNet"
    ],
    "net_income": [
        "NetIncomeLoss",
        "ProfitLoss"
    ],
    "operating_income": [
        "OperatingIncomeLoss"
    ],
    "interest_expense": [
        "InterestExpense",
        "InterestAndDebtExpense",
        "InterestExpenseNonOperating"
    ],
    "total_assets": [
        "Assets"
    ],
    "total_liabilities": [
        "Liabilities"
    ],
    "stockholders_equity": [
        "StockholdersEquity"
    ],
    "current_assets": [
        "AssetsCurrent"
    ],
    "current_liabilities": [
        "LiabilitiesCurrent"
    ],
    "long_term_debt": [
        "LongTermDebtNoncurrent",
        "LongTermDebtAndFinanceLeaseObligationsNoncurrent"
    ],
    "operating_cash_flow": [
        "NetCashProvidedByUsedInOperatingActivities"
    ],
    "capital_expenditures": [
        "PaymentsToAcquirePropertyPlantAndEquipment"
    ]
}

balance_sheet_metrics = {
    "total_assets",
    "total_liabilities",
    "stockholders_equity",
    "current_assets",
    "current_liabilities",
    "long_term_debt"
}

records = []
failed = []

print("Starting SEC fundamentals download...")
print("Total companies:", len(mapping))

for i, row in enumerate(
    mapping.itertuples(index=False), start=1
):

    cik = str(row.cik).zfill(10)
    ticker = row.ticker

    print(f"[{i}/{len(mapping)}] Downloading {ticker}...")

    url = (
        "https://data.sec.gov/api/xbrl/"
        f"companyfacts/CIK{cik}.json"
    )

    try:
        response = requests.get(
            url,
            headers=headers,
            timeout=60
        )

        response.raise_for_status()

        facts = response.json()["facts"].get(
            "us-gaap", {}
        )

        for metric, tags in metrics.items():

            candidates = []

            for priority, tag in enumerate(tags):

                observations = (
                    facts.get(tag, {})
                    .get("units", {})
                    .get("USD", [])
                )

                for item in observations:

                    if item.get("form") not in [
                        "10-K", "10-K/A"
                    ]:
                        continue

                    end = pd.to_datetime(
                        item.get("end"),
                        errors="coerce"
                    )

                    filed = pd.to_datetime(
                        item.get("filed"),
                        errors="coerce"
                    )

                    if pd.isna(end) or pd.isna(filed):
                        continue

                    if not 2020 <= end.year <= 2025:
                        continue

                    if filed < end:
                        continue

                    if metric in balance_sheet_metrics:

                        if item.get("start"):
                            continue

                    else:

                        start = pd.to_datetime(
                            item.get("start"),
                            errors="coerce"
                        )

                        if pd.isna(start):
                            continue

                        duration = (end - start).days

                        if not 330 <= duration <= 400:
                            continue

                    candidates.append({
                        "security_id": row.security_id,
                        "ticker": ticker,
                        "cik": cik,
                        "fiscal_period_end": end,
                        "metric": metric,
                        "value_usd": item["val"],
                        "filing_date": filed,
                        "form": item["form"],
                        "accession_number": item.get("accn"),
                        "xbrl_tag": tag,
                        "tag_priority": priority
                    })

            if candidates:

                df = pd.DataFrame(candidates)

                df = df.sort_values([
                    "fiscal_period_end",
                    "filing_date",
                    "tag_priority",
                    "accession_number"
                ])

                df = df.drop_duplicates(
                    subset=["fiscal_period_end"],
                    keep="first"
                )

                records.extend(
                    df.to_dict("records")
                )

    except Exception as e:

        print(f"Error downloading {ticker}: {e}")

        failed.append({
            "ticker": ticker,
            "error": str(e)
        })

    time.sleep(0.3)

if not records:
    raise RuntimeError(
        "No financial fundamentals downloaded."
    )

fundamentals = pd.DataFrame(records)

fundamentals = fundamentals.drop(
    columns=["tag_priority"]
)

fundamentals = fundamentals.sort_values([
    "security_id",
    "fiscal_period_end",
    "metric"
]).reset_index(drop=True)

fundamentals.to_csv(
    DATA_DIR / "company_fundamentals.csv",
    index=False
)

pd.DataFrame(
    failed,
    columns=["ticker", "error"]
).to_csv(
    DATA_DIR / "failed_fundamentals.csv",
    index=False
)

print("\n========== FUNDAMENTALS SUMMARY ==========")

print("Companies downloaded:",
      fundamentals["ticker"].nunique())

print("Total fundamental records:",
      len(fundamentals))

print("Unique financial metrics:",
      fundamentals["metric"].nunique())

print("Failed companies:", len(failed))

print("\nRecords by financial metric:")
print(fundamentals.groupby("metric").size())

print("\nRecords by fiscal period-end year:")
print(
    fundamentals.groupby(
        fundamentals["fiscal_period_end"].dt.year
    ).size()
)

print("\nDuplicate records:")
print(
    fundamentals.duplicated([
        "security_id",
        "fiscal_period_end",
        "metric"
    ]).sum()
)

print("\nFirst 10 records:")
print(
    fundamentals.head(10).to_string(index=False)
)

print("\nFiles saved in:")
print(DATA_DIR)
