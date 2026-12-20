
# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Program 23: SQL Query Performance Visualizations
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

RESULTS_DIR.mkdir(exist_ok=True)
CHARTS_DIR.mkdir(exist_ok=True)

plt.style.use("seaborn-v0_8-whitegrid")

# ------------------------------------------------------------
# SECTION 2: Original SQL Program 34 benchmark results
# ------------------------------------------------------------

# Manually transcribed from previously recorded SQL Server
# benchmark results. These are not newly executed measurements.

performance = pd.DataFrame({
    "TableName": [
        "Trades",
        "MarketPrices",
        "CompanyFundamentals"
    ],
    "LogicalReadsBefore": [123, 1432, 88],
    "LogicalReadsAfter": [6, 14, 2],
    "ElapsedMsBefore": [6, 278, 3],
    "ElapsedMsAfter": [0, 56, 1]
})

performance["LogicalReadsSaved"] = (
    performance["LogicalReadsBefore"]
    - performance["LogicalReadsAfter"]
)

performance["LogicalReadReductionPct"] = (
    performance["LogicalReadsSaved"]
    / performance["LogicalReadsBefore"]
    * 100
)

performance["MeasurementSource"] = (
    "Previously recorded SQL Program 34 benchmark"
)

assert len(performance) == 3

assert (
    performance["LogicalReadsAfter"]
    < performance["LogicalReadsBefore"]
).all()

performance.to_csv(
    RESULTS_DIR / "sql_query_optimization_benchmark.csv",
    index=False,
    float_format="%.4f"
)

print("=" * 65)
print("SQL QUERY PERFORMANCE OPTIMIZATION")
print("=" * 65)

print("\nBenchmark report saved successfully.")

print(
    performance[
        [
            "TableName",
            "LogicalReadsBefore",
            "LogicalReadsAfter",
            "LogicalReadReductionPct"
        ]
    ].to_string(index=False)
)

# ------------------------------------------------------------
# SECTION 3: Chart 27 - Logical reads before and after
# ------------------------------------------------------------

fig, ax = plt.subplots(figsize=(12, 7))

x = np.arange(len(performance))
width = 0.35

before = ax.bar(
    x - width / 2,
    performance["LogicalReadsBefore"],
    width,
    label="Before Indexing",
    color="#9CA3AF"
)

after = ax.bar(
    x + width / 2,
    performance["LogicalReadsAfter"],
    width,
    label="After Indexing",
    color="#245B78"
)

ax.bar_label(before, padding=4, fmt="%.0f")
ax.bar_label(after, padding=4, fmt="%.0f")

ax.set_xticks(x)
ax.set_xticklabels(performance["TableName"])

ax.set_ylabel("Logical Reads")
ax.set_ylim(
    0,
    performance["LogicalReadsBefore"].max() * 1.18
)

ax.set_title(
    "SQL Query Logical Reads Before and After Indexing",
    fontsize=16,
    fontweight="bold"
)

ax.legend()

fig.tight_layout()

fig.savefig(
    CHARTS_DIR / "27_sql_logical_reads_comparison.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 27_sql_logical_reads_comparison.png")

# ------------------------------------------------------------
# SECTION 4: Chart 28 - Logical read reduction
# ------------------------------------------------------------

reduction = performance.sort_values(
    "LogicalReadReductionPct"
)

fig, ax = plt.subplots(figsize=(11, 7))

bars = ax.barh(
    reduction["TableName"],
    reduction["LogicalReadReductionPct"],
    color="#2E8B57"
)

ax.bar_label(
    bars,
    fmt="%.2f%%",
    padding=5
)

ax.set_xlim(0, 110)
ax.set_xlabel("Reduction in Logical Reads (%)")

ax.set_title(
    "SQL Index Optimization Efficiency",
    fontsize=16,
    fontweight="bold"
)

fig.text(
    0.5, 0.02,
    "Observed reductions for three specific benchmark queries.",
    ha="center",
    fontsize=9
)

fig.tight_layout(rect=[0, 0.05, 1, 1])

fig.savefig(
    CHARTS_DIR / "28_sql_logical_read_reduction.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 28_sql_logical_read_reduction.png")

# ------------------------------------------------------------
# SECTION 5: Chart 29 - Observed query execution time
# ------------------------------------------------------------

fig, ax = plt.subplots(figsize=(12, 7))

before = ax.bar(
    x - width / 2,
    performance["ElapsedMsBefore"],
    width,
    label="Before Indexing",
    color="#9CA3AF"
)

after = ax.bar(
    x + width / 2,
    performance["ElapsedMsAfter"],
    width,
    label="After Indexing",
    color="#245B78"
)

ax.bar_label(before, fmt="%.0f ms", padding=4)
ax.bar_label(after, fmt="%.0f ms", padding=4)

ax.set_xticks(x)
ax.set_xticklabels(performance["TableName"])

ax.set_ylabel("Observed Elapsed Time (Milliseconds)")

ax.set_ylim(
    0,
    performance["ElapsedMsBefore"].max() * 1.2
)

ax.set_title(
    "Observed SQL Query Execution Time",
    fontsize=16,
    fontweight="bold"
)

ax.legend()

fig.text(
    0.5, 0.02,
    "Single-run measurements; affected by caching and system load.",
    ha="center",
    fontsize=9
)

fig.tight_layout(rect=[0, 0.05, 1, 1])

fig.savefig(
    CHARTS_DIR / "29_sql_query_execution_time.png",
    dpi=300,
    bbox_inches="tight"
)

plt.close(fig)

print("Chart saved: 29_sql_query_execution_time.png")

# ------------------------------------------------------------
# SECTION 6: Final optimization summary
# ------------------------------------------------------------

total_before = performance["LogicalReadsBefore"].sum()
total_after = performance["LogicalReadsAfter"].sum()

total_saved = total_before - total_after

overall_reduction = (
    total_saved / total_before * 100
)

print("\n" + "=" * 65)
print("SQL OPTIMIZATION VISUALIZATIONS COMPLETED")
print("=" * 65)

print(f"Benchmark queries: {len(performance)}")
print(f"Combined logical reads before: {total_before:,}")
print(f"Combined logical reads after: {total_after:,}")
print(f"Combined logical reads saved: {total_saved:,}")
print(f"Combined logical read reduction: {overall_reduction:.2f}%")

print("\nCharts generated: 3")
print(f"Output folder: {CHARTS_DIR}")

print("\nMethodological limitations:")
print("- Benchmark values were manually transcribed.")
print("- Results originate from SQL Program 34.")
print("- Measurements apply to specific benchmark queries.")
print("- Elapsed times are single-run observations.")
print("- Cache conditions and system load may affect timings.")
print("- A reported 0 ms does not imply zero execution time.")
print("- Results do not establish database-wide performance gains.")
