# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 16: Portfolio Performance Visualizations
# ============================================================

from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

# Project directories

PROJECT_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = PROJECT_DIR / "results"
CHARTS_DIR = PROJECT_DIR / "charts"

CHARTS_DIR.mkdir(parents=True, exist_ok=True)

# Import SQL-generated reports

performance = pd.read_csv(
    RESULTS_DIR / "portfolio_performance.csv"
)

allocation = pd.read_csv(
    RESULTS_DIR / "portfolio_asset_allocation.csv"
)

summary = pd.read_csv(
    RESULTS_DIR / "executive_summary.csv"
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
# CHART 1: Final portfolio net asset value
# ============================================================

df = performance.sort_values("NetAssetValue")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["NetAssetValue"] / 1_000_000
)

ax.bar_label(
    bars,
    fmt="$%.2fM",
    padding=5
)

ax.axvline(
    1,
    linestyle="--",
    label="Initial capital"
)

ax.set_title("Final Portfolio Net Asset Value")
ax.set_xlabel("Net Asset Value ($ Millions)")
ax.set_xlim(0, df["NetAssetValue"].max() / 1_000_000 * 1.2)
ax.legend()

save_chart(fig, "01_portfolio_net_asset_value.png")


# ============================================================
# CHART 2: Cumulative portfolio returns
# ============================================================

df = performance.sort_values("TotalReturnPct")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["TotalReturnPct"]
)

ax.bar_label(
    bars,
    fmt="%.2f%%",
    padding=5
)

ax.set_title("Cumulative Portfolio Returns: 2020-2025")
ax.set_xlabel("Cumulative Return (%)")

ax.set_xlim(
    min(0, df["TotalReturnPct"].min() * 1.2),
    df["TotalReturnPct"].max() * 1.2
)

save_chart(fig, "02_portfolio_cumulative_returns.png")


# ============================================================
# CHART 3: Portfolio asset allocation
# ============================================================

df = allocation.sort_values("EquityAllocationPct")

fig, ax = plt.subplots()

ax.barh(
    df["portfolio_name"],
    df["EquityAllocationPct"],
    label="Equity"
)

ax.barh(
    df["portfolio_name"],
    df["CashAllocationPct"],
    left=df["EquityAllocationPct"],
    label="Cash"
)

ax.set_title("Portfolio Asset Allocation")
ax.set_xlabel("Percentage of Net Asset Value")
ax.set_xlim(0, 100)

ax.xaxis.set_major_formatter(
    FuncFormatter(lambda x, _: f"{x:.0f}%")
)

ax.legend(loc="lower right")

save_chart(fig, "03_portfolio_asset_allocation.png")


# ============================================================
# CHART 4: Aggregate portfolio capital and profit
# ============================================================

initial_capital = summary.loc[0, "TotalInitialCapital"]
final_nav = summary.loc[0, "TotalNetAssetValue"]
total_profit = summary.loc[0, "TotalProfit"]

fig, ax = plt.subplots()

labels = [
    "Initial Capital",
    "Final Portfolio Value",
    "Net Profit"
]

values = [
    initial_capital / 1_000_000,
    final_nav / 1_000_000,
    total_profit / 1_000_000
]

bars = ax.bar(labels, values)

ax.bar_label(
    bars,
    fmt="$%.2fM",
    padding=5
)

ax.set_title("Aggregate Portfolio Capital and Profit")
ax.set_ylabel("Value ($ Millions)")
ax.set_ylim(0, max(values) * 1.2)

save_chart(fig, "04_aggregate_portfolio_profit.png")


# ============================================================
# Completion report
# ============================================================

print("\n" + "=" * 60)
print("PORTFOLIO VISUALIZATIONS COMPLETED")
print("=" * 60)

print(f"Initial capital: ${initial_capital:,.2f}")
print(f"Final NAV: ${final_nav:,.2f}")
print(f"Total profit: ${total_profit:,.2f}")

print("\nCharts generated: 4")
print("Output folder:", CHARTS_DIR)
