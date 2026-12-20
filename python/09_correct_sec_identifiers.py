
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 09: Historical SEC Entity Corrections

import requests
import pandas as pd
import time
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"
RESULTS_DIR = PROJECT_DIR / "results"

headers = {
    "User-Agent": "Shivam Soni contact@example.com",
    "Accept-Encoding": "gzip, deflate"
}

mapping = pd.read_csv(
    DATA_DIR / "sec_company_mapping.csv",
    dtype={"cik": str}
)

existing = pd.read_csv(
    DATA_DIR / "company_fundamentals.csv",
    dtype={"cik": str}
)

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

corrections = [
    ("XOM", "0000034088", "Exxon Mobil Corporation"),
    ("BLK", "0001364742", "BlackRock Finance Inc."),
    ("EA", "0000712515", "Electronic Arts Inc.")
]

records = []
audit = []

print("========== HISTORICAL SEC CORRECTIONS ==========")

for ticker, cik, company_name in corrections:

    security_id = int(
        mapping.loc[
            mapping["ticker"] == ticker,
            "security_id"
        ].iloc[0]
    )

    print(f"\nDownloading {ticker}, CIK {cik}")

    url = (
        "https://data.sec.gov/api/xbrl/"
        f"companyfacts/CIK{cik}.json"
    )

    response = requests.get(
        url,
        headers=headers,
        timeout=60
    )

    response.raise_for_status()

    data = response.json()

    print("SEC entity:", data.get("entityName"))

    facts = data.get("facts", {}).get(
        "us-gaap", {}
    )

    company_records = []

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

                    if not 330 <= (end - start).days <= 400:
                        continue

                candidates.append({
                    "security_id": security_id,
                    "ticker": ticker,
                    "cik": cik,
                    "fiscal_period_end": end.strftime("%Y-%m-%d"),
                    "metric": metric,
                    "value_usd": item["val"],
                    "filing_date": filed.strftime("%Y-%m-%d"),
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

            df = df.drop(columns=["tag_priority"])

            company_records.extend(
                df.to_dict("records")
            )

    if not company_records:
        raise RuntimeError(
            f"No usable financial records for {ticker}"
        )

    records.extend(company_records)

    audit.append({
        "security_id": security_id,
        "ticker": ticker,
        "historical_cik": cik,
        "entity_name": data.get("entityName"),
        "records_downloaded": len(company_records)
    })

    print("Records retrieved:", len(company_records))

    time.sleep(0.5)

supplement = pd.DataFrame(records)

combined = pd.concat(
    [existing, supplement],
    ignore_index=True
)

keys = [
    "security_id",
    "fiscal_period_end",
    "metric"
]

overlaps = combined[
    combined.duplicated(keys, keep=False)
].copy()

combined = combined.sort_values([
    "security_id",
    "fiscal_period_end",
    "metric",
    "filing_date",
    "cik",
    "accession_number"
])

combined = combined.drop_duplicates(
    subset=keys,
    keep="first"
).reset_index(drop=True)

# Correct the primary historical mappings.
# BlackRock retains its current CIK in the master.
# Historical BlackRock records retain their own CIK.

for ticker, cik, company_name in corrections:

    if ticker in ["XOM", "EA"]:

        mapping.loc[
            mapping["ticker"] == ticker,
            "cik"
        ] = cik

        mapping.loc[
            mapping["ticker"] == ticker,
            "company_name"
        ] = company_name

assert combined.duplicated(keys).sum() == 0
assert combined["ticker"].nunique() == 100
assert combined["metric"].nunique() == 12

# Preserve original datasets before replacing them.

backup_fundamentals = (
    DATA_DIR / "company_fundamentals_original.csv"
)

backup_mapping = (
    DATA_DIR / "sec_company_mapping_original.csv"
)

if not backup_fundamentals.exists():
    existing.to_csv(backup_fundamentals, index=False)

if not backup_mapping.exists():
    pd.read_csv(
        DATA_DIR / "sec_company_mapping.csv",
        dtype={"cik": str}
    ).to_csv(backup_mapping, index=False)

combined.to_csv(
    DATA_DIR / "company_fundamentals.csv",
    index=False
)

mapping.to_csv(
    DATA_DIR / "sec_company_mapping.csv",
    index=False
)

pd.DataFrame(audit).to_csv(
    RESULTS_DIR / "sec_identifier_corrections.csv",
    index=False
)

overlaps.to_csv(
    RESULTS_DIR / "sec_overlapping_records.csv",
    index=False
)

print("\n========== CORRECTION SUMMARY ==========")

print("Previous records:", len(existing))
print("Supplemental records:", len(supplement))
print("Final records:", len(combined))
print("Net records added:", len(combined) - len(existing))

print("Companies covered:",
      combined["ticker"].nunique())

print("Duplicate records:",
      combined.duplicated(keys).sum())

print("Overlapping source rows:", len(overlaps))

print("\nCorrected company coverage:")

selected = combined[
    combined["ticker"].isin(["XOM", "BLK", "EA"])
].copy()

selected["period_end_year"] = pd.to_datetime(
    selected["fiscal_period_end"]
).dt.year

print(
    selected.groupby("ticker").agg(
        records=("metric", "size"),
        years=("period_end_year", "nunique"),
        metrics=("metric", "nunique"),
        reporting_entities=("cik", "nunique")
    ).to_string()
)

print("\nCorrections completed successfully.")
print("Original datasets preserved.")
