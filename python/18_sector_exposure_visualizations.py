# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 18: Sector Exposure and Concentration
# ============================================================

from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt
import seaborn as sns

# Project directories

PROJECT_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = PROJECT_DIR / "results"
CHARTS_DIR = PROJECT_DIR / "charts"

CHARTS_DIR.mkdir(parents=True, exist_ok=True)

# Import SQL-generated reports

exposure = pd.read_csv(
    RESULTS_DIR / "portfolio_sector_exposure.csv"
)

holdings = pd.read_csv(
    RESULTS_DIR / "portfolio_holdings.csv"
)

performance = pd.read_csv(
    RESULTS_DIR / "portfolio_performance.csv"
)

# Visualization settings

plt.style.use("seaborn-v0_8-whitegrid")

plt.rcParams.update({
    "figure.figsize": (12, 7),
    "figure.dpi": 120,
    "savefig.dpi": 300,
    "font.size": 11,
    "axes.titlesize": 17,
    "axes.labelsize": 12
})


def save_chart(fig, filename):

    fig.text(
        0.01, 0.01,
        "Source: SQL Server analytics | "
        "Simulated portfolios | Shivam Soni",
        fontsize=9
    )

    fig.tight_layout(rect=[0, 0.04, 1, 1])

    fig.savefig(
        CHARTS_DIR / filename,
        bbox_inches="tight"
    )

    plt.close(fig)

    print("Chart saved:", filename)


# ============================================================
# CHART 9: Aggregate sector exposure
# ============================================================

sector_summary = (
    exposure.groupby("sector", as_index=False)
    ["SectorMarketValue"]
    .sum()
    .sort_values("SectorMarketValue")
)

total_equity = sector_summary["SectorMarketValue"].sum()

sector_summary["ExposurePct"] = (
    sector_summary["SectorMarketValue"]
    / total_equity * 100
)

fig, ax = plt.subplots()

bars = ax.barh(
    sector_summary["sector"],
    sector_summary["ExposurePct"]
)

ax.bar_label(
    bars,
    fmt="%.2f%%",
    padding=5
)

ax.set_title("Aggregate Equity Sector Exposure")
ax.set_xlabel("Percentage of Total Equity Market Value")

ax.set_xlim(
    0,
    sector_summary["ExposurePct"].max() * 1.25
)

save_chart(fig, "09_aggregate_sector_exposure.png")


# ============================================================
# CHART 10: Portfolio sector allocation heatmap
# ============================================================

heatmap_data = exposure.pivot_table(
    index="portfolio_name",
    columns="sector",
    values="NAVExposurePct",
    aggfunc="sum",
    fill_value=0
)

fig, ax = plt.subplots(figsize=(17, 7))

sns.heatmap(
    heatmap_data,
    annot=True,
    fmt=".1f",
    cmap="Blues",
    linewidths=0.5,
    cbar_kws={"label": "Percentage of Portfolio NAV"},
    ax=ax
)

ax.set_title("Portfolio Sector Allocation Heatmap")
ax.set_xlabel("Economic Sector")
ax.set_ylabel("Portfolio")

plt.setp(
    ax.get_xticklabels(),
    rotation=45,
    ha="right"
)

save_chart(fig, "10_sector_allocation_heatmap.png")


# ============================================================
# CHART 11: Portfolio diversification
# ============================================================

df = performance.sort_values("OpenPositions")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["OpenPositions"]
)

ax.bar_label(
    bars,
    fmt="%d",
    padding=5
)

ax.set_title("Number of Open Holdings by Portfolio")
ax.set_xlabel("Number of Securities Held")

ax.set_xlim(
    0,
    df["OpenPositions"].max() * 1.2
)

save_chart(fig, "11_portfolio_diversification.png")


# ============================================================
# CHART 12: Top 10 aggregate equity holdings
# ============================================================

top_holdings = (
    holdings.groupby("ticker", as_index=False)
    ["MarketValue"]
    .sum()
    .nlargest(10, "MarketValue")
    .sort_values("MarketValue")
)

top_holdings["EquityWeightPct"] = (
    top_holdings["MarketValue"]
    / holdings["MarketValue"].sum()
    * 100
)

fig, ax = plt.subplots()

bars = ax.barh(
    top_holdings["ticker"],
    top_holdings["MarketValue"] / 1000
)

ax.bar_label(
    bars,
    labels=[
        f"${value / 1000:,.1f}K ({weight:.2f}%)"
        for value, weight in zip(
            top_holdings["MarketValue"],
            top_holdings["EquityWeightPct"]
        )
    ],
    padding=5
)

ax.set_title("Top 10 Aggregate Equity Holdings")
ax.set_xlabel("Market Value ($ Thousands)")

ax.set_xlim(
    0,
    top_holdings["MarketValue"].max() / 1000 * 1.4
)

save_chart(fig, "12_top_10_equity_holdings.png")


# ============================================================
# Completion report
# ============================================================

print("\n" + "=" * 60)
print("SECTOR AND CONCENTRATION VISUALIZATIONS COMPLETED")
print("=" * 60)

print(f"Total equity market value: ${total_equity:,.2f}")

print(f"Total open positions: {len(holdings):,}")

print(
    f"Unique securities held: "
    f"{holdings['ticker'].nunique()}"
)

print(
    f"Sectors represented: "
    f"{exposure['sector'].nunique()}"
)

print("\n========== AGGREGATE SECTOR EXPOSURE ==========")

print(
    sector_summary.sort_values(
        "SectorMarketValue",
        ascending=False
    ).to_string(index=False)
)

print("\n========== TOP 10 EQUITY HOLDINGS ==========")

print(
    top_holdings.sort_values(
        "MarketValue",
        ascending=False
    ).to_string(index=False)
)

print(
    f"\nTop 10 holdings concentration: "
    f"{top_holdings['EquityWeightPct'].sum():.2f}%"
)

print("\nCharts generated: 4")
print("Output folder:", CHARTS_DIR)
