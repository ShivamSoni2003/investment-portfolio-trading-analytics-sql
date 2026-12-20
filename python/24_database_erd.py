
# ============================================================
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Program 24: Database Entity Relationship Diagram
# ============================================================

from pathlib import Path
import pandas as pd
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, FancyArrowPatch

# ------------------------------------------------------------
# SECTION 1: Project directories
# ------------------------------------------------------------

BASE_DIR = Path(__file__).resolve().parent.parent
RESULTS_DIR = BASE_DIR / "results"
DOCS_DIR = BASE_DIR / "documentation"

DOCS_DIR.mkdir(exist_ok=True)

# ------------------------------------------------------------
# SECTION 2: Load database metadata
# ------------------------------------------------------------

tables = pd.read_csv(
    RESULTS_DIR / "database_table_schema.csv"
)

columns = pd.read_csv(
    RESULTS_DIR / "database_column_schema.csv"
)

foreign_keys = pd.read_csv(
    RESULTS_DIR / "database_foreign_keys.csv"
)

objects = pd.read_csv(
    RESULTS_DIR / "database_object_summary.csv"
)

for df in [tables, columns, foreign_keys, objects]:
    df.columns = df.columns.str.strip()

print("=" * 65)
print("DATABASE SCHEMA VALIDATION")
print("=" * 65)

# ------------------------------------------------------------
# SECTION 3: Validate database structure
# ------------------------------------------------------------

expected_tables = {
    "BenchmarkPrices",
    "CompanyFundamentals",
    "MarketPrices",
    "Portfolios",
    "SECCompanyMapping",
    "Securities",
    "Trades"
}

assert set(tables["TableName"]) == expected_tables

assert not columns.duplicated(
    ["TableName", "ColumnName"]
).any()

assert tables["TotalColumns"].sum() == len(columns)

column_lookup = set(
    zip(columns["TableName"], columns["ColumnName"])
)

for _, fk in foreign_keys.iterrows():

    assert (
        fk["ChildTable"],
        fk["ChildColumn"]
    ) in column_lookup

    assert (
        fk["ParentTable"],
        fk["ParentColumn"]
    ) in column_lookup

print("\nDatabase tables:", len(tables))
print("Total database columns:", len(columns))

print(
    "Primary key columns:",
    columns["IsPrimaryKey"].sum()
)

print(
    "Foreign key constraints:",
    foreign_keys["ForeignKeyName"].nunique()
)

print("\n========== DATABASE OBJECTS ==========")
print(objects.to_string(index=False))

print("\n========== TABLE INVENTORY ==========")
print(tables.to_string(index=False))

print("\n========== FOREIGN KEY RELATIONSHIPS ==========")

print(
    foreign_keys[
        [
            "ForeignKeyName",
            "ChildTable",
            "ChildColumn",
            "ParentTable",
            "ParentColumn"
        ]
    ].to_string(index=False)
)

print("\nDatabase schema validation: PASS")

# ------------------------------------------------------------
# SECTION 4: Prepare improved ER diagram layout
# ------------------------------------------------------------

fig, ax = plt.subplots(figsize=(26, 18))

fig.patch.set_facecolor("#F4F6F9")
ax.set_facecolor("#F4F6F9")

ax.set_xlim(0, 32)
ax.set_ylim(0, 26)
ax.axis("off")

# BenchmarkPrices is placed in a separate bottom row.
# This prevents it from obstructing foreign key arrows.

positions = {
    "Portfolios": (1, 19),
    "Securities": (12, 19),
    "SECCompanyMapping": (23, 19),
    "Trades": (1, 10),
    "MarketPrices": (12, 10),
    "CompanyFundamentals": (23, 10),
    "BenchmarkPrices": (12, 4)
}

table_width = 8
header_height = 0.75
row_height = 0.35

bounds = {}

fk_columns = set(
    zip(
        foreign_keys["ChildTable"],
        foreign_keys["ChildColumn"]
    )
)

# ------------------------------------------------------------
# SECTION 5: Format SQL data types
# ------------------------------------------------------------

def format_type(row):

    dtype = str(row["DataType"])

    if dtype in ["decimal", "numeric"]:

        return (
            f"{dtype}("
            f"{int(row['NumericPrecision'])},"
            f"{int(row['NumericScale'])})"
        )

    if dtype in ["varchar", "char", "nvarchar", "nchar"]:

        length = int(row["MaxLengthBytes"])

        if length == -1:
            return f"{dtype}(max)"

        if dtype in ["nvarchar", "nchar"]:
            length //= 2

        return f"{dtype}({length})"

    return dtype

# ------------------------------------------------------------
# SECTION 6: Draw database tables
# ------------------------------------------------------------

for table_name, (x, y) in positions.items():

    table_columns = columns[
        columns["TableName"] == table_name
    ].sort_values("ColumnPosition")

    height = (
        header_height
        + len(table_columns) * row_height
    )

    bounds[table_name] = (
        x,
        y,
        table_width,
        height
    )

    # Main table background

    ax.add_patch(
        Rectangle(
            (x, y),
            table_width,
            height,
            facecolor="white",
            edgecolor="#245B78",
            linewidth=1.5,
            zorder=3
        )
    )

    # Table header

    ax.add_patch(
        Rectangle(
            (x, y + height - header_height),
            table_width,
            header_height,
            facecolor="#245B78",
            edgecolor="#245B78",
            zorder=4
        )
    )

    ax.text(
        x + table_width / 2,
        y + height - header_height / 2,
        table_name,
        ha="center",
        va="center",
        fontsize=14,
        color="white",
        fontweight="bold",
        zorder=5
    )

    # Individual database columns

    for i, (_, col) in enumerate(
        table_columns.iterrows()
    ):

        row_y = (
            y + height
            - header_height
            - (i + 0.5) * row_height
        )

        # Alternating row shading

        if i % 2 == 0:

            ax.add_patch(
                Rectangle(
                    (x + 0.03, row_y - row_height / 2),
                    table_width - 0.06,
                    row_height,
                    facecolor="#F1F5F9",
                    edgecolor="none",
                    zorder=4
                )
            )

        tags = []

        if int(col["IsPrimaryKey"]) == 1:
            tags.append("PK")

        if (
            table_name,
            col["ColumnName"]
        ) in fk_columns:

            tags.append("FK")

        key_label = "/".join(tags)

        # Primary and foreign key labels

        ax.text(
            x + 0.15,
            row_y,
            key_label,
            fontsize=9,
            color="#B7791F",
            fontweight="bold",
            va="center",
            zorder=5
        )

        # Column name

        ax.text(
            x + 1.15,
            row_y,
            col["ColumnName"],
            fontsize=9.5,
            color="#1F2937",
            va="center",
            zorder=5
        )

        # SQL data type

        ax.text(
            x + table_width - 0.15,
            row_y,
            format_type(col),
            fontsize=9,
            ha="right",
            va="center",
            color="#526174",
            zorder=5
        )

# ------------------------------------------------------------
# SECTION 7: Define relationship connection points
# ------------------------------------------------------------

def connection_point(source, target):

    x, y, w, h = bounds[source]
    tx, ty, tw, th = bounds[target]

    cx = x + w / 2
    cy = y + h / 2

    tcx = tx + tw / 2
    tcy = ty + th / 2

    dx = tcx - cx
    dy = tcy - cy

    if abs(dx) / w > abs(dy) / h:

        return (
            x + w if dx > 0 else x,
            cy
        )

    return (
        cx,
        y + h if dy > 0 else y
    )

# ------------------------------------------------------------
# SECTION 8: Draw actual foreign key relationships
# ------------------------------------------------------------

relationships = foreign_keys.drop_duplicates(
    "ForeignKeyName"
)

for _, fk in relationships.iterrows():

    parent = fk["ParentTable"]
    child = fk["ChildTable"]

    start = connection_point(parent, child)
    end = connection_point(child, parent)

    # Use separate attachment points for relationships
    # entering Trades to improve visual clarity.

    if parent == "Portfolios" and child == "Trades":

        px, py, pw, ph = bounds[parent]
        cx, cy, cw, ch = bounds[child]

        start = (px + pw * 0.30, py)
        end = (cx + cw * 0.30, cy + ch)

    elif parent == "Securities" and child == "Trades":

        px, py, pw, ph = bounds[parent]
        cx, cy, cw, ch = bounds[child]

        start = (px + pw * 0.20, py)
        end = (cx + cw * 0.75, cy + ch)

    elif parent == "Securities" and child == "MarketPrices":

        px, py, pw, ph = bounds[parent]
        cx, cy, cw, ch = bounds[child]

        start = (px + pw * 0.50, py)
        end = (cx + cw * 0.50, cy + ch)

    elif (
        parent == "Securities"
        and child == "CompanyFundamentals"
    ):

        px, py, pw, ph = bounds[parent]
        cx, cy, cw, ch = bounds[child]

        start = (px + pw * 0.80, py)
        end = (cx + cw * 0.50, cy + ch)

    arrow = FancyArrowPatch(
        start,
        end,
        arrowstyle="-|>",
        mutation_scale=17,
        linewidth=1.8,
        color="#64748B",
        connectionstyle="arc3,rad=0",
        shrinkA=0,
        shrinkB=2,
        zorder=2
    )

    ax.add_patch(arrow)

    # Identify composite foreign keys.

    key_count = (
        foreign_keys["ForeignKeyName"]
        == fk["ForeignKeyName"]
    ).sum()

    if key_count > 1:

        mid_x = (start[0] + end[0]) / 2
        mid_y = (start[1] + end[1]) / 2

        ax.text(
            mid_x,
            mid_y + 0.45,
            "Composite FK",
            ha="center",
            va="center",
            fontsize=9,
            color="#526174",
            bbox={
                "facecolor": "#F4F6F9",
                "edgecolor": "none",
                "pad": 2
            },
            zorder=6
        )

# ------------------------------------------------------------
# SECTION 9: Standalone benchmark annotation
# ------------------------------------------------------------

benchmark_x, benchmark_y, benchmark_w, benchmark_h = (
    bounds["BenchmarkPrices"]
)

ax.text(
    benchmark_x + benchmark_w / 2,
    benchmark_y - 0.35,
    "Standalone benchmark reference table",
    ha="center",
    va="top",
    fontsize=10,
    color="#526174",
    fontstyle="italic"
)

# ------------------------------------------------------------
# SECTION 10: Diagram title and legend
# ------------------------------------------------------------

ax.text(
    16,
    25.1,
    "Investment Portfolio & Trading Analytics",
    ha="center",
    fontsize=25,
    fontweight="bold",
    color="#173B57"
)

ax.text(
    16,
    24.35,
    "SQL Server Relational Database Architecture",
    ha="center",
    fontsize=17,
    color="#526174"
)

ax.text(
    16,
    2.5,
    "PK = Primary Key     |     FK = Foreign Key"
    "     |     Arrows: Referenced Table to Referencing Table",
    ha="center",
    fontsize=12,
    color="#526174"
)

ax.text(
    16,
    1.7,
    f"{len(tables)} Tables  |  "
    f"{len(columns)} Columns  |  "
    f"{foreign_keys['ForeignKeyName'].nunique()} "
    "Foreign Key Constraints",
    ha="center",
    fontsize=14,
    fontweight="bold",
    color="#245B78"
)

ax.text(
    16,
    0.9,
    "Author: Shivam Soni | Microsoft SQL Server",
    ha="center",
    fontsize=11,
    color="#526174"
)

# ------------------------------------------------------------
# SECTION 11: Export high-resolution diagram
# ------------------------------------------------------------

fig.savefig(
    DOCS_DIR / "database_entity_relationship_diagram.png",
    dpi=300,
    bbox_inches="tight",
    facecolor=fig.get_facecolor()
)

fig.savefig(
    DOCS_DIR / "database_entity_relationship_diagram.svg",
    bbox_inches="tight",
    facecolor=fig.get_facecolor()
)

plt.close(fig)

# ------------------------------------------------------------
# SECTION 12: Final output
# ------------------------------------------------------------

print("\n" + "=" * 65)
print("DATABASE ARCHITECTURE DIAGRAM COMPLETED")
print("=" * 65)

print("\nFiles generated:")
print("database_entity_relationship_diagram.png")
print("database_entity_relationship_diagram.svg")

print(f"\nOutput folder: {DOCS_DIR}")

print("\nDiagram improvements:")
print("- Standalone benchmark table separated.")
print("- Foreign key arrows use dedicated connection points.")
print("- Composite foreign key relationship labeled.")
print("- Alternating row shading added.")
print("- Column readability improved.")
print("- All relationships derived from SQL Server metadata.")
