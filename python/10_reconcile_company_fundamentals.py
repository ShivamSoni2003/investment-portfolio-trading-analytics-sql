
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 10: Final Fundamentals Reconciliation

import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"
RESULTS_DIR = PROJECT_DIR / "results"

securities = pd.read_csv(
    DATA_DIR / "securities.csv"
)

mapping = pd.read_csv(
    DATA_DIR / "sec_company_mapping.csv",
    dtype={"cik": str}
)

fundamentals = pd.read_csv(
    DATA_DIR / "company_fundamentals.csv",
    dtype={"cik": str}
)

overlaps = pd.read_csv(
    RESULTS_DIR / "sec_overlapping_records.csv",
    dtype={"cik": str}
)

keys = [
    "security_id",
    "fiscal_period_end",
    "metric"
]

print("========== FINAL FUNDAMENTALS VALIDATION ==========")

print("Total records:", len(fundamentals))

print("Companies covered:",
      fundamentals["ticker"].nunique())

print("Financial metrics:",
      fundamentals["metric"].nunique())

print("Missing values:",
      fundamentals.isna().sum().sum())

print("Duplicate records:",
      fundamentals.duplicated(keys).sum())

print("Missing SEC identifiers:",
      mapping["cik"].isna().sum())

print("Invalid filing dates:",
      (
          pd.to_datetime(fundamentals["filing_date"]) <
          pd.to_datetime(fundamentals["fiscal_period_end"])
      ).sum())

identity_check = fundamentals.merge(
    securities[["security_id", "ticker"]],
    on=["security_id", "ticker"],
    how="left",
    indicator=True,
    validate="many_to_one"
)

print("Invalid security-ticker combinations:",
      (identity_check["_merge"] != "both").sum())

print("\n========== OVERLAPPING SOURCE RECORDS ==========")

comparison = overlaps.groupby(keys).agg(
    source_rows=("value_usd", "size"),
    distinct_values=("value_usd", "nunique"),
    minimum_value=("value_usd", "min"),
    maximum_value=("value_usd", "max"),
    reporting_entities=("cik", "nunique")
).reset_index()

comparison["value_difference"] = (
    comparison["maximum_value"] -
    comparison["minimum_value"]
)

conflicts = comparison[
    comparison["distinct_values"] > 1
]

print("Overlapping financial observations:",
      len(comparison))

print("Matching financial values:",
      (comparison["distinct_values"] == 1).sum())

print("Conflicting financial values:",
      len(conflicts))

print("\nConflicting records:")
print(conflicts.to_string(index=False))

comparison.to_csv(
    RESULTS_DIR / "sec_overlap_reconciliation.csv",
    index=False
)

conflicts.to_csv(
    RESULTS_DIR / "sec_value_conflicts.csv",
    index=False
)

print("\n========== FINAL COMPANY COVERAGE ==========")

fundamentals["fiscal_period_end"] = pd.to_datetime(
    fundamentals["fiscal_period_end"]
)

fundamentals["period_end_year"] = (
    fundamentals["fiscal_period_end"].dt.year
)

coverage = fundamentals.groupby("ticker").agg(
    total_records=("metric", "size"),
    unique_metrics=("metric", "nunique"),
    years_covered=("period_end_year", "nunique"),
    annual_periods=("fiscal_period_end", "nunique"),
    first_period=("fiscal_period_end", "min"),
    last_period=("fiscal_period_end", "max")
).reset_index()

coverage = securities.merge(
    coverage,
    on="ticker",
    how="left"
)

print("Companies with six calendar years covered:",
      (coverage["years_covered"] == 6).sum())

print("Companies with at least six annual periods:",
      (coverage["annual_periods"] >= 6).sum())

print("Companies with all 12 metrics:",
      (coverage["unique_metrics"] == 12).sum())

print("\nCompanies with fewer than six annual periods:")

print(
    coverage[
        coverage["annual_periods"] < 6
    ].to_string(index=False)
)

print("\nRecords by financial metric:")
print(fundamentals.groupby("metric").size())

coverage.to_csv(
    RESULTS_DIR / "final_fundamentals_coverage.csv",
    index=False
)

sector_data = fundamentals.merge(
    securities[["security_id", "sector"]],
    on="security_id",
    how="left"
)

sector_coverage = pd.crosstab(
    sector_data["sector"],
    sector_data["metric"]
)

sector_coverage.to_csv(
    RESULTS_DIR / "final_sector_fundamentals_coverage.csv"
)

print("\n========== RECONCILIATION COMPLETE ==========")

print("Final validation reports saved in:")
print(RESULTS_DIR)

print("Source financial datasets were not modified.")
