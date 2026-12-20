
# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Program 22: FIFO Profit and Loss Visualizations
# ============================================================

from pathlib import Path
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

# ------------------------------------------------------------
# SECTION 1: Project directories
# ------------------------------------------------------------

BASE_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = BASE_DIR / "results"
CHARTS_DIR = BASE_DIR / "charts"

CHARTS_DIR.mkdir(exist_ok=True)

plt.style.use("seaborn-v0_8-whitegrid")

money_format = FuncFormatter(
    lambda x, pos: f"${x / 1_000_000:.1f}M"
)

# ------------------------------------------------------------
# SECTION 2: Load and validate FIFO reports
# ------------------------------------------------------------

aggregate = pd.read_csv(
    RESULTS_DIR / "aggregate_fifo_profit_loss.csv"
)

portfolio = pd.read_csv(
    RESULTS_DIR / "portfolio_fifo_profit_loss.csv"
)

aggregate.columns = aggregate.columns.str.strip()
portfolio.columns = portfolio.columns.str.strip()

print("=" * 65)
print("FIFO PROFIT AND LOSS REPORT VALIDATION")
print("=" * 65)

print("\nAggregate report records:", len(aggregate))
print("Portfolio report records:", len(portfolio))

print("\nAggregate report columns:")
print(aggregate.columns.tolist())

print("\nPortfolio report columns:")
print(portfolio.columns.tolist())

assert len(aggregate) == 1
assert len(portfolio) == 5
assert portfolio["portfolio_name"].nunique() == 5

a = aggregate.iloc[0]

initial_capital = float(a["TotalInitialCapital"])
ending_cash = float(a["TotalEndingCash"])
equity_value = float(a["TotalEquityMarketValue"])
ending_nav = float(a["TotalNetAssetValue"])
realized_profit = float(a["TotalRealizedPnL"])
unrealized_profit = float(a["TotalUnrealizedPnL"])

combined_profit = realized_profit + unrealized_profit

# ------------------------------------------------------------
# SECTION 3: Financial reconciliation
# ------------------------------------------------------------

def reconcile(name, actual, expected):

    difference = actual - expected

    assert np.isclose(
        actual,
        expected,
        atol=0.05,
        rtol=0
    ), f"{name}: Difference = {difference:.2f}"

    print(f"{name}: PASS")
    print(f"Difference: ${difference:,.2f}")

print("\n========== FINANCIAL RECONCILIATION ==========")

reconcile(
    "Net asset value reconciliation",
    ending_cash + equity_value,
    ending_nav
)

reconcile(
    "Combined profit reconciliation",
    combined_profit,
    ending_nav - initial_capital
)

reconcile(
    "Portfolio initial capital reconciliation",
    portfolio["InitialCapital"].sum(),
    initial_capital
)

reconcile(
    "Portfolio cash reconciliation",
    portfolio["EndingCash"].sum(),
    ending_cash
)

reconcile(
    "Portfolio equity reconciliation",
    portfolio["EquityMarketValue"].sum(),
    equity_value
)

# Derive portfolio-level P&L from accounting identities.

portfolio["CalculatedNAV"] = (
    portfolio["EndingCash"]
    + portfolio["EquityMarketValue"]
)

portfolio["CalculatedUnrealizedPnL"] = (
    portfolio["EquityMarketValue"]
    - portfolio["RemainingCostBasis"]
)

portfolio["CalculatedTotalPnL"] = (
    portfolio["CalculatedNAV"]
    - portfolio["InitialCapital"]
)

portfolio["CalculatedRealizedPnL"] = (
    portfolio["CalculatedTotalPnL"]
    - portfolio["CalculatedUnrealizedPnL"]
)

reconcile(
    "Portfolio realized profit reconciliation",
    portfolio["CalculatedRealizedPnL"].sum(),
    realized_profit
)

reconcile(
    "Portfolio unrealized profit reconciliation",
    portfolio["CalculatedUnrealizedPnL"].sum(),
    unrealized_profit
)

print("\nAll FIFO financial reconciliation checks passed.")

# ------------------------------------------------------------
# SECTION 4: Chart 23 - Realized vs unrealized profit
# ------------------------------------------------------------

fig, ax = plt.subplots(figsize=(10, 7))

values = [realized_profit, unrealized_profit]

ax.pie(
    values,
    labels=["Realized Profit", "Unrealized Profit"],
    autopct="%1.1f%%",
    startangle=90,
    colors=["#245B78", "#2E8B57"],
    wedgeprops={"width": 0.42, "edgecolor": "white"}
)

ax.text(
    0, 0,
    f"${combined_profit / 1_000_000:.2f}M\nTotal Profit",
    ha="center",
    va="center",
    fontsize=17,
    fontweight="bold"
)

ax.set_title(
    "Composition of Aggregate Portfolio Profit",
    fontsize=16,
    fontweight="bold",
    pad=20
)

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "23_realized_vs_unrealized_profit.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 23_realized_vs_unrealized_profit.png")

# ------------------------------------------------------------
# SECTION 5: Chart 24 - Portfolio-level FIFO P&L
# ------------------------------------------------------------

pnl = portfolio.sort_values("CalculatedTotalPnL")

fig, ax = plt.subplots(figsize=(12, 7))

y = np.arange(len(pnl))
height = 0.35

ax.barh(
    y - height / 2,
    pnl["CalculatedRealizedPnL"],
    height=height,
    label="Net Realized P&L",
    color="#245B78"
)

ax.barh(
    y + height / 2,
    pnl["CalculatedUnrealizedPnL"],
    height=height,
    label="Unrealized P&L",
    color="#2E8B57"
)

ax.set_yticks(y)
ax.set_yticklabels(pnl["portfolio_name"])

ax.axvline(0, color="black", linewidth=0.8)
ax.xaxis.set_major_formatter(money_format)

ax.set_xlabel("Profit and Loss (USD)")

ax.set_title(
    "FIFO Realized and Unrealized P&L by Portfolio",
    fontsize=16,
    fontweight="bold"
)

ax.legend()

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "24_portfolio_fifo_profit_loss.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 24_portfolio_fifo_profit_loss.png")

# ------------------------------------------------------------
# SECTION 6: Chart 25 - Portfolio valuation waterfall
# ------------------------------------------------------------

labels = [
    "Initial Capital",
    "Realized Profit",
    "Unrealized Profit",
    "Ending NAV"
]

heights = [
    initial_capital,
    realized_profit,
    unrealized_profit,
    ending_nav
]

bottoms = [
    0,
    initial_capital,
    initial_capital + realized_profit,
    0
]

fig, ax = plt.subplots(figsize=(12, 7))

ax.bar(
    labels,
    heights,
    bottom=bottoms,
    color=["#245B78", "#2E8B57", "#72B59B", "#245B78"],
    width=0.6
)

for i, (height, bottom) in enumerate(zip(heights, bottoms)):

    ax.text(
        i,
        bottom + height + ending_nav * 0.015,
        f"${height / 1_000_000:.2f}M",
        ha="center",
        fontweight="bold"
    )

for i in range(3):

    level = bottoms[i] + heights[i]

    ax.plot(
        [i + 0.3, i + 0.7],
        [level, level],
        color="gray",
        linestyle="--"
    )

ax.set_ylim(0, ending_nav * 1.15)
ax.yaxis.set_major_formatter(money_format)

ax.set_ylabel("Portfolio Value (USD)")

ax.set_title(
    "Portfolio Valuation and Profit Reconciliation",
    fontsize=16,
    fontweight="bold"
)

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "25_portfolio_valuation_waterfall.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 25_portfolio_valuation_waterfall.png")

# ------------------------------------------------------------
# SECTION 7: Chart 26 - FIFO cost basis vs market value
# ------------------------------------------------------------

positions = portfolio.sort_values("EquityMarketValue")

fig, ax = plt.subplots(figsize=(12, 7))

y = np.arange(len(positions))
height = 0.35

ax.barh(
    y - height / 2,
    positions["RemainingCostBasis"],
    height=height,
    color="#9CA3AF",
    label="Remaining FIFO Cost Basis"
)

ax.barh(
    y + height / 2,
    positions["EquityMarketValue"],
    height=height,
    color="#245B78",
    label="Equity Market Value"
)

ax.set_yticks(y)
ax.set_yticklabels(positions["portfolio_name"])

ax.xaxis.set_major_formatter(money_format)

ax.set_xlabel("Value of Open Positions (USD)")

ax.set_title(
    "Remaining FIFO Cost Basis vs Equity Market Value",
    fontsize=16,
    fontweight="bold"
)

ax.legend()

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "26_fifo_cost_basis_vs_market_value.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 26_fifo_cost_basis_vs_market_value.png")

# ------------------------------------------------------------
# SECTION 8: Final financial summary
# ------------------------------------------------------------

print("\n" + "=" * 65)
print("FIFO PROFIT AND LOSS VISUALIZATIONS COMPLETED")
print("=" * 65)

print(f"Initial capital: ${initial_capital:,.2f}")
print(f"Ending cash: ${ending_cash:,.2f}")
print(f"Equity market value: ${equity_value:,.2f}")
print(f"Ending NAV: ${ending_nav:,.2f}")
print(f"Net realized profit: ${realized_profit:,.2f}")
print(f"Unrealized profit: ${unrealized_profit:,.2f}")
print(f"Combined profit: ${combined_profit:,.2f}")

print(
    f"Remaining FIFO cost basis: "
    f"${portfolio['RemainingCostBasis'].sum():,.2f}"
)

print(
    f"Total cumulative return: "
    f"{combined_profit / initial_capital * 100:.4f}%"
)

print("\n========== PORTFOLIO FIFO P&L ==========")

print(
    portfolio[
        [
            "portfolio_name",
            "CalculatedRealizedPnL",
            "CalculatedUnrealizedPnL",
            "CalculatedTotalPnL"
        ]
    ].to_string(index=False)
)

print("\nCharts generated: 4")
print(f"Output folder: {CHARTS_DIR}")

print("\nMethodological notes:")
print("- Trades are simulated using historical market prices.")
print("- Cost basis follows FIFO accounting.")
print("- Portfolio returns exclude dividends.")
print("- Results do not represent actual investment performance.")
