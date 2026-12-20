# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 17: Trade Execution Visualizations
# ============================================================

from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt

# Project directories

PROJECT_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = PROJECT_DIR / "results"
CHARTS_DIR = PROJECT_DIR / "charts"

CHARTS_DIR.mkdir(parents=True, exist_ok=True)

# Import SQL-generated reports

execution = pd.read_csv(
    RESULTS_DIR / "trade_execution_summary.csv"
)

annual = pd.read_csv(
    RESULTS_DIR / "annual_trading_activity.csv"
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
        "Simulated trades | Shivam Soni",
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
# CHART 5: Gross trading volume
# ============================================================

df = execution.sort_values("GrossTradingVolume")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["GrossTradingVolume"] / 1_000_000
)

ax.bar_label(
    bars,
    fmt="$%.2fM",
    padding=5
)

ax.set_title("Gross Trading Volume by Portfolio")
ax.set_xlabel("Gross Trading Volume ($ Millions)")

ax.set_xlim(
    0,
    df["GrossTradingVolume"].max() / 1_000_000 * 1.2
)

save_chart(fig, "05_gross_trading_volume.png")


# ============================================================
# CHART 6: Execution cost breakdown
# ============================================================

df = execution.sort_values("TotalExecutionCosts")

fig, ax = plt.subplots()

ax.barh(
    df["portfolio_name"],
    df["TotalSlippageCosts"],
    label="Slippage"
)

ax.barh(
    df["portfolio_name"],
    df["TotalCommissions"],
    left=df["TotalSlippageCosts"],
    label="Commissions"
)

for i, total in enumerate(df["TotalExecutionCosts"]):

    ax.text(
        total + 200,
        i,
        f"${total:,.2f}",
        va="center"
    )

ax.set_title("Trade Execution Cost Breakdown")
ax.set_xlabel("Total Execution Costs ($)")
ax.set_xlim(0, df["TotalExecutionCosts"].max() * 1.25)
ax.legend()

save_chart(fig, "06_execution_cost_breakdown.png")


# ============================================================
# CHART 7: Execution efficiency
# ============================================================

df = execution.sort_values(
    "ExecutionCostBps",
    ascending=False
)

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["ExecutionCostBps"]
)

ax.bar_label(
    bars,
    fmt="%.4f bps",
    padding=5
)

overall_bps = (
    execution["TotalExecutionCosts"].sum()
    / execution["GrossTradingVolume"].sum()
    * 10000
)

ax.axvline(
    overall_bps,
    linestyle="--",
    label=f"Overall cost: {overall_bps:.4f} bps"
)

ax.set_title("Portfolio Trade Execution Efficiency")
ax.set_xlabel("Execution Cost (Basis Points)")
ax.set_xlim(0, df["ExecutionCostBps"].max() * 1.25)
ax.legend()

save_chart(fig, "07_execution_efficiency.png")


# ============================================================
# CHART 8: Annual trading activity
# ============================================================

df = annual.sort_values("TradingYear")

fig, ax = plt.subplots()

bars = ax.bar(
    df["TradingYear"].astype(str),
    df["TotalTrades"]
)

ax.bar_label(
    bars,
    fmt="%d",
    padding=5
)

ax.set_title("Annual Trading Activity: 2020-2025")
ax.set_xlabel("Trading Year")
ax.set_ylabel("Number of Transactions")
ax.set_ylim(0, df["TotalTrades"].max() * 1.2)

save_chart(fig, "08_annual_trading_activity.png")


# ============================================================
# Completion report
# ============================================================

print("\n" + "=" * 60)
print("TRADE EXECUTION VISUALIZATIONS COMPLETED")
print("=" * 60)

print(
    f"Total trades: "
    f"{execution['TotalTrades'].sum():,}"
)

print(
    f"Gross trading volume: "
    f"${execution['GrossTradingVolume'].sum():,.2f}"
)

print(
    f"Total commissions: "
    f"${execution['TotalCommissions'].sum():,.2f}"
)

print(
    f"Total slippage costs: "
    f"${execution['TotalSlippageCosts'].sum():,.2f}"
)

print(
    f"Total execution costs: "
    f"${execution['TotalExecutionCosts'].sum():,.2f}"
)

print(f"Overall execution cost: {overall_bps:.4f} bps")

print("\nCharts generated: 4")
print("Output folder:", CHARTS_DIR)
