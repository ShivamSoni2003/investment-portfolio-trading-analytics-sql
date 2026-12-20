
# Project: Investment Portfolio & Trading Analytics
# Author: Shivam Soni
# Python Program 12: Simulated Trading Transactions

import pandas as pd
import numpy as np
from pathlib import Path
from collections import defaultdict

PROJECT_DIR = Path(__file__).resolve().parent.parent
DATA_DIR = PROJECT_DIR / "data"
RESULTS_DIR = PROJECT_DIR / "results"

RESULTS_DIR.mkdir(parents=True, exist_ok=True)

rng = np.random.default_rng(42)

securities = pd.read_csv(
    DATA_DIR / "securities.csv"
)

prices = pd.read_csv(
    DATA_DIR / "market_prices.csv"
)

portfolios = pd.read_csv(
    DATA_DIR / "portfolios.csv"
)

prices["trade_date"] = pd.to_datetime(
    prices["trade_date"]
)

price_lookup = prices.set_index([
    "trade_date", "security_id"
])["close_price"].to_dict()

trading_dates = sorted(
    prices["trade_date"].unique()
)

available_ids = set(
    prices["security_id"].unique()
)

tradable = securities[
    securities["security_id"].isin(available_ids)
].copy()

sector_preferences = {
    1: [
        "Information Technology",
        "Consumer Discretionary",
        "Communication Services",
        "Health Care"
    ],
    2: [
        "Financials",
        "Energy",
        "Industrials",
        "Materials"
    ],
    3: [
        "Information Technology"
    ],
    4: [
        "Consumer Staples",
        "Utilities",
        "Health Care"
    ],
    5: tradable["sector"].unique().tolist()
}

TRADES_PER_PORTFOLIO = 2000
COMMISSION = 1.00
MAX_TRADE_VALUE = 25000

transactions = []
portfolio_summaries = []

print("========== TRADING SIMULATION ==========")

for portfolio in portfolios.itertuples(index=False):

    portfolio_id = portfolio.portfolio_id

    cash = float(portfolio.initial_capital)

    holdings = defaultdict(int)

    eligible = tradable[
        tradable["sector"].isin(
            sector_preferences[portfolio_id]
        )
    ]

    eligible_ids = eligible["security_id"].tolist()

    scheduled_dates = sorted(
        rng.choice(
            trading_dates,
            size=TRADES_PER_PORTFOLIO,
            replace=True
        )
    )

    buy_count = 0
    sell_count = 0

    print(f"\nSimulating {portfolio.portfolio_name}...")

    for trade_date in scheduled_dates:

        held_ids = [
            sid for sid, qty in holdings.items()
            if qty > 0
            and (trade_date, sid) in price_lookup
        ]

        buy_candidates = [
            sid for sid in eligible_ids
            if (trade_date, sid) in price_lookup
            and (
                price_lookup[(trade_date, sid)]
                * 1.001 + COMMISSION
            ) <= cash
            and (
                price_lookup[(trade_date, sid)]
                * 1.001
            ) <= MAX_TRADE_VALUE
        ]

        if held_ids and buy_candidates:
            side = rng.choice(
                ["BUY", "SELL"],
                p=[0.55, 0.45]
            )

        elif buy_candidates:
            side = "BUY"

        elif held_ids:
            side = "SELL"

        else:
            raise RuntimeError(
                "No feasible trade available."
            )

        slippage_bps = int(
            rng.integers(1, 11)
        )

        slippage_rate = slippage_bps / 10000

        if side == "BUY":

            security_id = int(
                rng.choice(buy_candidates)
            )

            reference_price = round(
                float(price_lookup[
                    (trade_date, security_id)
                ]),
                4
            )

            execution_price = round(
                reference_price * (1 + slippage_rate),
                4
            )

            budget = min(
                float(rng.uniform(2000, MAX_TRADE_VALUE)),
                cash - COMMISSION
            )

            quantity = max(
                1,
                int(budget / execution_price)
            )

            gross_amount = round(
                quantity * execution_price, 2
            )

            net_cash_flow = -round(
                gross_amount + COMMISSION, 2
            )

            if cash + net_cash_flow < 0:
                raise RuntimeError(
                    "Insufficient cash."
                )

            holdings[security_id] += quantity

            buy_count += 1

        else:

            security_id = int(
                rng.choice(held_ids)
            )

            reference_price = round(
                float(price_lookup[
                    (trade_date, security_id)
                ]),
                4
            )

            execution_price = round(
                reference_price * (1 - slippage_rate),
                4
            )

            available_shares = holdings[security_id]

            quantity = int(
                rng.integers(
                    1, available_shares + 1
                )
            )

            gross_amount = round(
                quantity * execution_price, 2
            )

            net_cash_flow = round(
                gross_amount - COMMISSION, 2
            )

            holdings[security_id] -= quantity

            sell_count += 1

        cash = round(
            cash + net_cash_flow, 2
        )

        assert cash >= 0
        assert holdings[security_id] >= 0

        slippage_cost = round(
            abs(execution_price - reference_price)
            * quantity,
            2
        )

        transactions.append({
            "portfolio_id": portfolio_id,
            "security_id": security_id,
            "trade_date": pd.Timestamp(
                trade_date
            ).strftime("%Y-%m-%d"),
            "side": side,
            "quantity": quantity,
            "reference_price": reference_price,
            "execution_price": execution_price,
            "gross_amount": gross_amount,
            "commission": COMMISSION,
            "slippage_bps": slippage_bps,
            "slippage_cost": slippage_cost,
            "net_cash_flow": net_cash_flow
        })

    portfolio_summaries.append({
        "portfolio_id": portfolio_id,
        "portfolio_name": portfolio.portfolio_name,
        "buy_trades": buy_count,
        "sell_trades": sell_count,
        "total_trades": buy_count + sell_count,
        "ending_cash": cash,
        "open_positions": sum(
            qty > 0 for qty in holdings.values()
        )
    })

    print("Buy trades:", buy_count)
    print("Sell trades:", sell_count)
    print(f"Ending cash: ${cash:,.2f}")

trades = pd.DataFrame(transactions)

trades = trades.sort_values(
    ["trade_date", "portfolio_id"],
    kind="stable"
).reset_index(drop=True)

trades.insert(
    0,
    "trade_id",
    range(1, len(trades) + 1)
)

summary = pd.DataFrame(portfolio_summaries)

assert len(trades) == 10000
assert trades["trade_id"].is_unique
assert trades.isna().sum().sum() == 0
assert (trades["quantity"] > 0).all()

trades.to_csv(
    DATA_DIR / "trades.csv",
    index=False
)

summary.to_csv(
    RESULTS_DIR / "trade_simulation_summary.csv",
    index=False
)

print("\n========== FINAL TRADING SUMMARY ==========")

print("Total trades:", len(trades))

print("Portfolios traded:",
      trades["portfolio_id"].nunique())

print("Unique securities traded:",
      trades["security_id"].nunique())

print("Buy transactions:",
      (trades["side"] == "BUY").sum())

print("Sell transactions:",
      (trades["side"] == "SELL").sum())

print("Total gross trading volume: $"
      f"{trades['gross_amount'].sum():,.2f}")

print("Total commissions: $"
      f"{trades['commission'].sum():,.2f}")

print("Total slippage costs: $"
      f"{trades['slippage_cost'].sum():,.2f}")

print("Missing values:",
      trades.isna().sum().sum())

print("Duplicate trade IDs:",
      trades["trade_id"].duplicated().sum())

print("\nPortfolio summary:")
print(summary.to_string(index=False))

print("\nFirst 10 trades:")
print(trades.head(10).to_string(index=False))

print("\nFiles saved successfully.")
print(DATA_DIR / "trades.csv")
print(RESULTS_DIR / "trade_simulation_summary.csv")
