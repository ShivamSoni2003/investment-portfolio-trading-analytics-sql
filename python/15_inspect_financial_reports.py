# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Financial Visualization - Report Inspection

from pathlib import Path
import pandas as pd

PROJECT_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = PROJECT_DIR / "results"
CHARTS_DIR = PROJECT_DIR / "charts"

CHARTS_DIR.mkdir(parents=True, exist_ok=True)

print("=" * 65)
print("FINANCIAL REPORT INSPECTION")
print("=" * 65)

csv_files = sorted(RESULTS_DIR.glob("*.csv"))

print(f"\nTotal CSV files: {len(csv_files)}")

for file in csv_files:
    print("\n" + "-" * 65)
    print("File:", file.name)

    try:
        df = pd.read_csv(file)

        print("Total records:", len(df))
        print("Total columns:", len(df.columns))
        print("Column names:", df.columns.tolist())
        print("Missing values:", df.isna().sum().sum())

    except Exception as error:
        print("Error:", error)

print("\n" + "=" * 65)
print("REPORT INSPECTION COMPLETED")
print("Charts folder:", CHARTS_DIR)
print("=" * 65)
