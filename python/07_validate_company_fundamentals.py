
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 07: Fundamentals Data Validation

import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"
RESULTS_DIR = PROJECT_DIR / "results"

RESULTS_DIR.mkdir(parents=True, exist_ok=True)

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

fundamentals["fiscal_period_end"] = pd.to_datetime(
    fundamentals["fiscal_period_end"]
)

fundamentals["filing_date"] = pd.to_datetime(
    fundamentals["filing_date"]
)

fundamentals["fiscal_year"] = (
    fundamentals["fiscal_period_end"].dt.year
)

print("========== FUNDAMENTALS QUALITY REPORT ==========")

print("Total records:", len(fundamentals))

print("Unique companies:",
      fundamentals["ticker"].nunique())

print("Unique metrics:",
      fundamentals["metric"].nunique())

print("\nMissing values by column:")
print(fundamentals.isna().sum())

print("\nDuplicate records:",
      fundamentals.duplicated([
          "security_id",
          "fiscal_period_end",
          "metric"
      ]).sum())

print("Invalid filing dates:",
      (
          fundamentals["filing_date"] <
          fundamentals["fiscal_period_end"]
      ).sum())

print("Unmatched security IDs:",
      (~fundamentals["security_id"].isin(
          securities["security_id"]
      )).sum())

print("\n========== MISSING COMPANIES ==========")

missing_companies = mapping[
    ~mapping["ticker"].isin(
        fundamentals["ticker"]
    )
]

print(missing_companies.to_string(index=False))

print("\n========== COMPANY COVERAGE ==========")

coverage = fundamentals.groupby("ticker").agg(
    total_records=("metric", "size"),
    unique_metrics=("metric", "nunique"),
    years_covered=("fiscal_year", "nunique"),
    first_period=("fiscal_period_end", "min"),
    last_period=("fiscal_period_end", "max")
).reset_index()

coverage = securities.merge(
    coverage,
    on="ticker",
    how="left"
)

count_columns = [
    "total_records",
    "unique_metrics",
    "years_covered"
]

coverage[count_columns] = (
    coverage[count_columns].fillna(0).astype(int)
)

coverage["record_coverage_pct"] = (
    coverage["total_records"] / 72 * 100
).round(2)

print("\n10 companies with lowest record coverage:")

print(
    coverage.sort_values("total_records")
    .head(10)
    .to_string(index=False)
)

print("\nCompanies covering all six years:",
      (coverage["years_covered"] == 6).sum())

print("Companies covering all 12 metrics:",
      (coverage["unique_metrics"] == 12).sum())

print("\n========== FISCAL PERIOD CHECK ==========")

period_counts = (
    fundamentals.groupby([
        "ticker", "fiscal_year"
    ])["fiscal_period_end"]
    .nunique()
    .reset_index(name="period_count")
)

multiple_periods = period_counts[
    period_counts["period_count"] > 1
]

print("Company-years with multiple period ends:",
      len(multiple_periods))

print(multiple_periods.to_string(index=False))

print("\n========== METRIC COVERAGE BY SECTOR ==========")

sector_data = fundamentals.merge(
    securities[["security_id", "sector"]],
    on="security_id",
    how="left"
)

sector_coverage = pd.crosstab(
    sector_data["sector"],
    sector_data["metric"]
)

print(sector_coverage.to_string())

coverage.to_csv(
    RESULTS_DIR / "fundamentals_coverage_report.csv",
    index=False
)

sector_coverage.to_csv(
    RESULTS_DIR / "sector_fundamentals_coverage.csv"
)

missing_companies.to_csv(
    RESULTS_DIR / "missing_fundamentals_companies.csv",
    index=False
)

multiple_periods.to_csv(
    RESULTS_DIR / "multiple_fiscal_periods.csv",
    index=False
)

print("\nValidation reports saved successfully.")
print(RESULTS_DIR)
