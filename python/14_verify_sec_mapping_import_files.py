
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 14: Verify SEC Mapping Import Files

import pandas as pd
from pathlib import Path

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"

print("========== AVAILABLE DATA FILES ==========")

for file in sorted(DATA_DIR.glob("*.csv")):
    print(file.name)

print("\n========== SEC MAPPING FILES ==========")

for file in sorted(DATA_DIR.glob("*.csv")):

    if "mapping" not in file.name.lower():
        continue

    df = pd.read_csv(file, dtype={"cik": str})

    print("\nFile:", file.name)
    print("Total records:", len(df))
    print("Columns:", list(df.columns))

    if "security_id" in df.columns:
        print(
            "Unique securities:",
            df["security_id"].nunique()
        )

    if "cik" in df.columns:
        print("Missing CIKs:", df["cik"].isna().sum())

    if "ticker" in df.columns:
        print("\nHistorical identifier review:")

        print(
            df[df["ticker"].isin(["EA", "XOM", "BLK"])]
            .to_string(index=False)
        )

    raw = file.read_bytes()

    print("\nWindows CRLF endings:", raw.count(b"\r\n"))
    print("Total LF endings:", raw.count(b"\n"))

print("\n========== INSPECTION COMPLETE ==========")
print("No source files were modified.")
