
# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Program 21: Corporate Financial Health Visualizations
# ============================================================

from pathlib import Path
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt

# ------------------------------------------------------------
# SECTION 1: Project directories
# ------------------------------------------------------------

BASE_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = BASE_DIR / "results"
CHARTS_DIR = BASE_DIR / "charts"

CHARTS_DIR.mkdir(exist_ok=True)

plt.style.use("seaborn-v0_8-whitegrid")

# ------------------------------------------------------------
# SECTION 2: Load and validate reports
# ------------------------------------------------------------

files = {
    "corporate": ("corporate_financial_health.csv", 100),
    "summary": ("corporate_financial_health_summary.csv", 1),
    "portfolio": ("portfolio_fundamental_risk_exposure.csv", 5),
    "aggregate": ("aggregate_fundamental_risk_summary.csv", 1),
    "classification": ("portfolio_financial_risk_classification.csv", None)
}

reports = {}

print("=" * 65)
print("CORPORATE FINANCIAL HEALTH REPORT VALIDATION")
print("=" * 65)

for name, (filename, expected) in files.items():

    df = pd.read_csv(
        RESULTS_DIR / filename,
        na_values=["NULL", "null"]
    )

    df.columns = df.columns.str.strip()
    reports[name] = df

    print(f"\nFile: {filename}")
    print(f"Records: {len(df)}")

    if expected is not None:
        assert len(df) == expected, (
            f"{filename}: Expected {expected}, found {len(df)}"
        )
    else:
        assert len(df) > 0

    print("Status: PASS")

corporate = reports["corporate"]
summary = reports["summary"]
portfolio = reports["portfolio"]
aggregate = reports["aggregate"]
classification = reports["classification"]

assert corporate["ticker"].nunique() == 100
assert portfolio["portfolio_name"].nunique() == 5

assert not classification.duplicated(
    ["portfolio_name", "RiskClassification"]
).any()

assert classification["NumberOfHoldings"].sum() == 205

assert np.isclose(
    classification["ExposureMarketValue"].sum(),
    aggregate["TotalEquityMarketValue"].iloc[0],
    atol=0.10,
    rtol=0
)

print("\nAll fundamental risk reports validated.")

# ------------------------------------------------------------
# SECTION 3: Chart 19 - Financial health screening coverage
# ------------------------------------------------------------

labels = [
    "Successfully Scored",
    "Sector-Specific Review",
    "Insufficient Data"
]

values = [
    summary["ScoredCompanies"].iloc[0],
    summary["SectorSpecificReviews"].iloc[0],
    summary["InsufficientDataCompanies"].iloc[0]
]

assert sum(values) == summary["TotalCompanies"].iloc[0]

fig, ax = plt.subplots(figsize=(10, 7))

ax.pie(
    values,
    labels=labels,
    autopct="%1.1f%%",
    startangle=90,
    colors=["#2E8B57", "#E5A823", "#9CA3AF"],
    wedgeprops={"width": 0.42, "edgecolor": "white"}
)

ax.text(
    0, 0,
    f"{sum(values)}\nCompanies",
    ha="center",
    va="center",
    fontsize=17,
    fontweight="bold"
)

ax.set_title(
    "Corporate Financial Health Screening Coverage",
    fontsize=16,
    fontweight="bold",
    pad=20
)

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "19_financial_health_screening_coverage.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 19_financial_health_screening_coverage.png")

# ------------------------------------------------------------
# SECTION 4: Chart 20 - Portfolio financial health scores
# ------------------------------------------------------------

scores = portfolio.sort_values(
    "WeightedFinancialHealthScore"
)

fig, ax = plt.subplots(figsize=(11, 7))

bars = ax.barh(
    scores["portfolio_name"],
    scores["WeightedFinancialHealthScore"],
    color="#245B78"
)

ax.bar_label(bars, fmt="%.2f", padding=5)

ax.set_xlim(0, 110)
ax.set_xlabel("Weighted Financial Health Score (0-100)")

ax.set_title(
    "Portfolio Weighted Financial Health Scores",
    fontsize=16,
    fontweight="bold"
)

fig.text(
    0.5, 0.01,
    "Heuristic scores based on covered equity holdings only.",
    ha="center",
    fontsize=9
)

fig.tight_layout(rect=[0, 0.04, 1, 1])

fig.savefig(
    CHARTS_DIR / "20_portfolio_financial_health_scores.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 20_portfolio_financial_health_scores.png")

# ------------------------------------------------------------
# SECTION 5: Chart 21 - Portfolio scoring coverage
# ------------------------------------------------------------

coverage = portfolio.copy()

coverage["CoveragePct"] = (
    coverage["ScoredMarketValue"]
    / coverage["EquityMarketValue"]
    * 100
)

coverage = coverage.sort_values("CoveragePct")

fig, ax = plt.subplots(figsize=(11, 7))

ax.barh(
    coverage["portfolio_name"],
    coverage["CoveragePct"],
    label="Scored Equity",
    color="#2E8B57"
)

ax.barh(
    coverage["portfolio_name"],
    100 - coverage["CoveragePct"],
    left=coverage["CoveragePct"],
    label="Unscored Equity",
    color="#D1D5DB"
)

for i, value in enumerate(coverage["CoveragePct"]):

    ax.text(
        value / 2,
        i,
        f"{value:.1f}%",
        ha="center",
        va="center",
        color="white",
        fontweight="bold"
    )

ax.set_xlim(0, 100)
ax.set_xlabel("Percentage of Equity Market Value")

ax.set_title(
    "Portfolio Fundamental Scoring Coverage",
    fontsize=16,
    fontweight="bold"
)

ax.legend(loc="upper center", bbox_to_anchor=(0.5, -0.12), ncol=2)

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "21_portfolio_fundamental_scoring_coverage.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 21_portfolio_fundamental_scoring_coverage.png")

# ------------------------------------------------------------
# SECTION 6: Chart 22 - Financial risk classification exposure
# ------------------------------------------------------------

risk_exposure = classification.pivot_table(
    index="portfolio_name",
    columns="RiskClassification",
    values="EquityExposurePct",
    aggfunc="sum",
    fill_value=0
)

assert np.allclose(
    risk_exposure.sum(axis=1),
    100,
    atol=0.05
)

fig, ax = plt.subplots(figsize=(13, 8))

risk_exposure.plot(
    kind="barh",
    stacked=True,
    ax=ax,
    colormap="tab20c",
    width=0.65
)

ax.set_xlim(0, 100)
ax.set_xlabel("Percentage of Equity Market Value")
ax.set_ylabel("")

ax.set_title(
    "Portfolio Exposure by Financial Risk Classification",
    fontsize=16,
    fontweight="bold"
)

ax.legend(
    title="Risk Classification",
    bbox_to_anchor=(1.02, 1),
    loc="upper left"
)

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "22_portfolio_financial_risk_classification.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 22_portfolio_financial_risk_classification.png")

# ------------------------------------------------------------
# SECTION 7: Final financial summary
# ------------------------------------------------------------

print("\n" + "=" * 65)
print("CORPORATE FINANCIAL HEALTH VISUALIZATIONS COMPLETED")
print("=" * 65)

print(f"Companies analyzed: {len(corporate)}")
print(f"Companies scored: {values[0]}")
print(f"Sector-specific reviews: {values[1]}")
print(f"Insufficient data: {values[2]}")

print(
    f"Average financial health score: "
    f"{summary['AverageFinancialHealthScore'].iloc[0]:.2f}"
)

print(
    f"Total scored market value: "
    f"${aggregate['TotalScoredMarketValue'].iloc[0]:,.2f}"
)

print(
    f"Overall scoring coverage: "
    f"{aggregate['OverallScoredCoveragePct'].iloc[0]:.2f}%"
)

print("\n========== PORTFOLIO FINANCIAL HEALTH ==========")

print(
    portfolio[
        [
            "portfolio_name",
            "EquityMarketValue",
            "ScoredMarketValue",
            "WeightedFinancialHealthScore"
        ]
    ].to_string(index=False)
)

print("\nCharts generated: 4")
print(f"Output folder: {CHARTS_DIR}")

print("\nMethodological limitations:")
print("- Financial health scores are heuristic screening measures.")
print("- Scores are not calibrated default probabilities.")
print("- Unscored holdings are excluded from weighted health scores.")
print("- Financial statement analysis is retrospective.")
print("- Some fiscal 2025 statements were filed in 2026.")
