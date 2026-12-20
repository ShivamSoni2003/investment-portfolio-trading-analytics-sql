from pathlib import Path
import pandas as pd

PROJECT_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = PROJECT_DIR / "results"

reports = {
    "daily_portfolio_valuation.csv": 7540,
    "portfolio_benchmark_comparison.csv": 7540,
    "annual_portfolio_performance.csv": 30,
    "daily_portfolio_risk.csv": 7535,
    "portfolio_maximum_drawdown.csv": 5,
    "annual_portfolio_risk.csv": 30,
    "portfolio_risk_summary.csv": 5,
    "portfolio_tail_risk.csv": 5
}

print("=" * 65)
print("HISTORICAL REPORT VALIDATION")
print("=" * 65)

for filename, expected in reports.items():

    print("\n" + "-" * 65)
    print("File:", filename)

    try:
        df = pd.read_csv(RESULTS_DIR / filename)

        print("Expected records:", expected)
        print("Actual records:", len(df))
        print("Columns:", df.columns.tolist())

        if len(df) == expected:
            print("Status: PASS")
        else:
            print("Status: FAIL")

        if "portfolio_name" in df.columns:
            print("\nRecords by portfolio:")
            print(df["portfolio_name"].value_counts())

        if "trade_date" in df.columns:
            dates = pd.to_datetime(df["trade_date"])
            print("First date:", dates.min())
            print("Last date:", dates.max())
            print("Unique trading dates:", dates.nunique())

    except Exception as error:
        print("Error:", error)

print("\n" + "=" * 65)
print("VALIDATION COMPLETED")
print("=" * 65)
