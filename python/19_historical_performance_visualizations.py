# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 19: Historical Performance and Risk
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

daily = pd.read_csv(
    RESULTS_DIR / "portfolio_benchmark_comparison.csv",
    parse_dates=["trade_date"]
)

annual = pd.read_csv(
    RESULTS_DIR / "annual_portfolio_performance.csv"
)

risk = pd.read_csv(
    RESULTS_DIR / "portfolio_risk_summary.csv"
)

drawdown = pd.read_csv(
    RESULTS_DIR / "portfolio_maximum_drawdown.csv"
)

# Validate report sizes

assert len(daily) == 7540, "Unexpected daily record count"
assert len(annual) == 30, "Unexpected annual record count"
assert len(risk) == 5, "Unexpected risk record count"
assert len(drawdown) == 5, "Unexpected drawdown record count"

print("Historical performance reports validated.")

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
        "Simulated portfolios | Price-only returns | Shivam Soni",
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
# CHART 13: Cumulative returns versus SPY
# ============================================================

fig, ax = plt.subplots(figsize=(14, 8))

for name, group in daily.groupby("portfolio_name"):

    group = group.sort_values("trade_date")

    ax.plot(
        group["trade_date"],
        group["PortfolioCumulativeReturn"] * 100,
        label=name,
        linewidth=1.8
    )

benchmark = (
    daily.sort_values("trade_date")
    .drop_duplicates("trade_date")
)

ax.plot(
    benchmark["trade_date"],
    benchmark["BenchmarkCumulativeReturn"] * 100,
    linestyle="--",
    linewidth=2.5,
    label="SPY Benchmark"
)

ax.axhline(0, linewidth=0.8)

ax.set_title("Cumulative Portfolio Returns vs. SPY")
ax.set_xlabel("Trading Date")
ax.set_ylabel("Cumulative Return (%)")
ax.legend()

save_chart(fig, "13_cumulative_returns_vs_spy.png")


# ============================================================
# CHART 14: Annual portfolio returns versus SPY
# ============================================================

annual_pivot = annual.pivot(
    index="TradingYear",
    columns="portfolio_name",
    values="PortfolioReturnPct"
)

annual_pivot["SPY Benchmark"] = (
    annual.groupby("TradingYear")["BenchmarkReturnPct"]
    .first()
)

fig, ax = plt.subplots(figsize=(16, 8))

annual_pivot.plot(
    kind="bar",
    ax=ax,
    width=0.85
)

ax.axhline(0, linewidth=0.8)

ax.set_title("Annual Portfolio Returns vs. SPY")
ax.set_xlabel("Trading Year")
ax.set_ylabel("Annual Return (%)")

plt.setp(ax.get_xticklabels(), rotation=0)

ax.legend(
    loc="upper center",
    bbox_to_anchor=(0.5, -0.12),
    ncol=3
)

save_chart(fig, "14_annual_returns_vs_spy.png")


# ============================================================
# CHART 15: Risk-return comparison
# ============================================================

fig, ax = plt.subplots(figsize=(12, 8))

sns.scatterplot(
    data=risk,
    x="AnnualizedVolatilityPct",
    y="AnnualizedReturnPct",
    hue="portfolio_name",
    s=200,
    legend=False,
    ax=ax
)

for _, row in risk.iterrows():

    ax.annotate(
        row["portfolio_name"],
        (
            row["AnnualizedVolatilityPct"],
            row["AnnualizedReturnPct"]
        ),
        xytext=(8, 8),
        textcoords="offset points"
    )

ax.set_title("Portfolio Risk-Return Comparison")
ax.set_xlabel("Annualized Volatility (%)")
ax.set_ylabel("Annualized Return (%)")
ax.margins(x=0.25, y=0.15)

save_chart(fig, "15_risk_return_comparison.png")


# ============================================================
# CHART 16: Sharpe ratio comparison
# ============================================================

df = risk.sort_values("SharpeRatio")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["SharpeRatio"]
)

ax.bar_label(
    bars,
    fmt="%.4f",
    padding=5
)

ax.set_title("Portfolio Risk-Adjusted Performance")
ax.set_xlabel("Sharpe Ratio")
ax.margins(x=0.20)

save_chart(fig, "16_sharpe_ratio_comparison.png")


# ============================================================
# CHART 17: Maximum drawdown
# ============================================================

df = drawdown.sort_values("MaximumDrawdownPct")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["MaximumDrawdownPct"]
)

ax.bar_label(
    bars,
    fmt="%.2f%%",
    padding=5
)

ax.set_title("Maximum Portfolio Drawdown")
ax.set_xlabel("Maximum Drawdown (%)")

ax.set_xlim(
    df["MaximumDrawdownPct"].min() * 1.25,
    0
)

save_chart(fig, "17_maximum_drawdown.png")


# ============================================================
# CHART 18: Portfolio beta comparison
# ============================================================

df = risk.sort_values("Beta")

fig, ax = plt.subplots()

bars = ax.barh(
    df["portfolio_name"],
    df["Beta"]
)

ax.bar_label(
    bars,
    fmt="%.4f",
    padding=5
)

ax.axvline(
    1.0,
    linestyle="--",
    label="Market Beta = 1.0"
)

ax.set_title("Portfolio Market Risk: Beta Comparison")
ax.set_xlabel("Beta Relative to SPY")
ax.set_xlim(0, max(1.2, df["Beta"].max() * 1.2))
ax.legend()

save_chart(fig, "18_portfolio_beta_comparison.png")


# ============================================================
# Completion report
# ============================================================

print("\n" + "=" * 65)
print("HISTORICAL PERFORMANCE AND RISK CHARTS COMPLETED")
print("=" * 65)

print(f"Daily portfolio observations: {len(daily):,}")
print(f"Annual portfolio observations: {len(annual):,}")
print(f"Portfolios analyzed: {len(risk)}")

print("\n========== PORTFOLIO RISK SUMMARY ==========")

print(
    risk[[
        "portfolio_name",
        "AnnualizedReturnPct",
        "AnnualizedVolatilityPct",
        "SharpeRatio",
        "SortinoRatio",
        "MaximumDrawdownPct",
        "Beta",
        "JensenAlphaPct"
    ]].sort_values(
        "SharpeRatio",
        ascending=False
    ).to_string(index=False)
)

print("\nCharts generated: 6")
print("Output folder:", CHARTS_DIR)
