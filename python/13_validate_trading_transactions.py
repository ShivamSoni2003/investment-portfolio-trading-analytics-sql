
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 13: Independent Trade Validation

import pandas as pd
import numpy as np
from pathlib import Path
from collections import defaultdict
from decimal import Decimal

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"
RESULTS_DIR = PROJECT_DIR / "results"

trades = pd.read_csv(
    DATA_DIR / "trades.csv"
)

portfolios = pd.read_csv(
    DATA_DIR / "portfolios.csv"
)

securities = pd.read_csv(
    DATA_DIR / "securities.csv"
)

prices = pd.read_csv(
    DATA_DIR / "market_prices.csv"
)

simulation_summary = pd.read_csv(
    RESULTS_DIR / "trade_simulation_summary.csv"
)

trades = trades.sort_values(
    "trade_id"
).reset_index(drop=True)

print("========== STRUCTURAL VALIDATION ==========")

checks = {}

checks["Incorrect transaction count"] = int(
    len(trades) != 10000
)

checks["Missing values"] = int(
    trades.isna().sum().sum()
)

checks["Duplicate trade IDs"] = int(
    trades["trade_id"].duplicated().sum()
)

checks["Invalid portfolio IDs"] = int(
    (~trades["portfolio_id"].isin(
        portfolios["portfolio_id"]
    )).sum()
)

checks["Invalid security IDs"] = int(
    (~trades["security_id"].isin(
        securities["security_id"]
    )).sum()
)

checks["Invalid transaction sides"] = int(
    (~trades["side"].isin(
        ["BUY", "SELL"]
    )).sum()
)

checks["Invalid quantities"] = int(
    (
        (trades["quantity"] <= 0) |
        (trades["quantity"] % 1 != 0)
    ).sum()
)

checks["Invalid execution prices"] = int(
    (trades["execution_price"] <= 0).sum()
)

checks["Invalid commissions"] = int(
    (trades["commission"] != 1.00).sum()
)

checks["Invalid slippage rates"] = int(
    (~trades["slippage_bps"].between(
        1, 10
    )).sum()
)

checks["Invalid trades per portfolio"] = int(
    (
        trades.groupby("portfolio_id").size()
        .reindex(portfolios["portfolio_id"], fill_value=0)
        != 2000
    ).sum()
)

checks["Incorrect chronological order"] = int(
    not trades["trade_date"].is_monotonic_increasing
)

print("\n========== MARKET PRICE VALIDATION ==========")

price_check = trades.merge(
    prices[[
        "security_id",
        "trade_date",
        "close_price"
    ]],
    on=["security_id", "trade_date"],
    how="left",
    validate="many_to_one"
)

checks["Missing market price matches"] = int(
    price_check["close_price"].isna().sum()
)

checks["Incorrect reference prices"] = int(
    (
        ~np.isclose(
            price_check["reference_price"],
            price_check["close_price"].round(4),
            atol=0.0001,
            rtol=0
        )
    ).sum()
)

print("\n========== TRANSACTION AMOUNT VALIDATION ==========")

expected_gross = (
    trades["quantity"] *
    trades["execution_price"]
).round(2)

checks["Incorrect gross amounts"] = int(
    (~np.isclose(
        trades["gross_amount"],
        expected_gross,
        atol=0.010001,
        rtol=0
    )).sum()
)

expected_cash_flow = np.where(
    trades["side"] == "BUY",
    -trades["gross_amount"] - trades["commission"],
    trades["gross_amount"] - trades["commission"]
)

checks["Incorrect net cash flows"] = int(
    (~np.isclose(
        trades["net_cash_flow"],
        expected_cash_flow,
        atol=0.000001,
        rtol=0
    )).sum()
)

expected_slippage = (
    abs(
        trades["execution_price"] -
        trades["reference_price"]
    ) * trades["quantity"]
).round(2)

checks["Incorrect slippage costs"] = int(
    (~np.isclose(
        trades["slippage_cost"],
        expected_slippage,
        atol=0.010001,
        rtol=0
    )).sum()
)

expected_execution = np.where(
    trades["side"] == "BUY",
    trades["reference_price"] *
    (1 + trades["slippage_bps"] / 10000),
    trades["reference_price"] *
    (1 - trades["slippage_bps"] / 10000)
)

checks["Incorrect execution price adjustments"] = int(
    (~np.isclose(
        trades["execution_price"],
        expected_execution,
        atol=0.000051,
        rtol=0
    )).sum()
)

checks["Incorrect slippage direction"] = int(
    (
        (
            (trades["side"] == "BUY") &
            (
                trades["execution_price"] <
                trades["reference_price"]
            )
        ) |
        (
            (trades["side"] == "SELL") &
            (
                trades["execution_price"] >
                trades["reference_price"]
            )
        )
    ).sum()
)

print("\n========== CASH AND HOLDINGS RECONSTRUCTION ==========")

cash = {
    int(row.portfolio_id):
    Decimal(str(row.initial_capital))
    for row in portfolios.itertuples(index=False)
}

holdings = defaultdict(int)

minimum_cash = cash.copy()

negative_cash_events = 0
negative_holdings_events = 0

for trade in trades.itertuples(index=False):

    pid = int(trade.portfolio_id)
    sid = int(trade.security_id)
    qty = int(trade.quantity)

    cash[pid] += Decimal(
        str(trade.net_cash_flow)
    )

    if trade.side == "BUY":
        holdings[(pid, sid)] += qty
    else:
        holdings[(pid, sid)] -= qty

    if cash[pid] < 0:
        negative_cash_events += 1

    if holdings[(pid, sid)] < 0:
        negative_holdings_events += 1

    minimum_cash[pid] = min(
        minimum_cash[pid],
        cash[pid]
    )

checks["Negative cash events"] = negative_cash_events

checks["Negative holdings events"] = (
    negative_holdings_events
)

reconciliation = []

for portfolio in portfolios.itertuples(index=False):

    pid = int(portfolio.portfolio_id)

    original = simulation_summary[
        simulation_summary["portfolio_id"] == pid
    ].iloc[0]

    ending_cash = float(cash[pid])

    open_positions = sum(
        qty > 0
        for (portfolio_id, sid), qty
        in holdings.items()
        if portfolio_id == pid
    )

    reconciliation.append({
        "portfolio_id": pid,
        "portfolio_name": portfolio.portfolio_name,
        "initial_capital": portfolio.initial_capital,
        "reconstructed_ending_cash": ending_cash,
        "reported_ending_cash": original["ending_cash"],
        "cash_difference": round(
            ending_cash - original["ending_cash"], 2
        ),
        "minimum_cash_balance": float(
            minimum_cash[pid]
        ),
        "reconstructed_open_positions": open_positions,
        "reported_open_positions": original["open_positions"],
        "position_difference": (
            open_positions -
            original["open_positions"]
        )
    })

reconciliation = pd.DataFrame(reconciliation)

checks["Cash reconciliation differences"] = int(
    (reconciliation["cash_difference"] != 0).sum()
)

checks["Position reconciliation differences"] = int(
    (reconciliation["position_difference"] != 0).sum()
)

validation_report = pd.DataFrame([
    {
        "validation_check": name,
        "exceptions": count,
        "status": "PASS" if count == 0 else "FAIL"
    }
    for name, count in checks.items()
])

print("\n========== FINAL VALIDATION REPORT ==========")

print(validation_report.to_string(index=False))

print("\n========== PORTFOLIO RECONCILIATION ==========")

print(reconciliation.to_string(index=False))

ending_positions = pd.DataFrame([
    {
        "portfolio_id": pid,
        "security_id": sid,
        "ending_quantity": qty
    }
    for (pid, sid), qty in holdings.items()
    if qty > 0
])

validation_report.to_csv(
    RESULTS_DIR / "trade_validation_report.csv",
    index=False
)

reconciliation.to_csv(
    RESULTS_DIR / "portfolio_cash_reconciliation.csv",
    index=False
)

ending_positions.to_csv(
    RESULTS_DIR / "ending_positions_validation.csv",
    index=False
)

passed = sum(
    count == 0 for count in checks.values()
)

failed = sum(
    count != 0 for count in checks.values()
)

print("\n========== VALIDATION SUMMARY ==========")

print("Total checks:", len(checks))
print("Passed checks:", passed)
print("Failed checks:", failed)

print("Total ending open positions:",
      len(ending_positions))

print("Total ending cash: $"
      f"{sum(cash.values()):,.2f}")

if failed == 0:
    print("\nALL VALIDATION CHECKS PASSED.")
else:
    print("\nVALIDATION EXCEPTIONS REQUIRE REVIEW.")

print("\nValidation reports saved in:")
print(RESULTS_DIR)

print("Source datasets were not modified.")
