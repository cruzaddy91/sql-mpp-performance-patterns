"""Populate perf.fact_order_lines, perf.dim_customer, and perf.dim_material
with a deterministic synthetic dataset large enough to make EXPLAIN plans
interesting.
"""

from __future__ import annotations

import argparse
import os
import random
from datetime import date, timedelta

import pandas as pd
from sqlalchemy import create_engine, text

DEFAULT_DB_URL = os.environ.get(
    "DATABASE_URL",
    "postgresql+psycopg2://postgres:postgres@localhost:5432/perf_demo",
)


def _build_customers(n: int, seed: int) -> pd.DataFrame:
    rng = random.Random(seed)
    rows = []
    regions = ["NA", "EU", "APAC", "LATAM"]
    tiers = ["BRONZE", "SILVER", "GOLD", "PLATINUM"]
    for i in range(n):
        rows.append({
            "customer_id": f"C{1000 + i}",
            "region": rng.choice(regions),
            "tier": rng.choice(tiers),
        })
    return pd.DataFrame.from_records(rows)


def _build_materials(n: int, seed: int) -> pd.DataFrame:
    rng = random.Random(seed + 1)
    rows = []
    categories = ["WIDGET", "GADGET", "ASSEMBLY", "CONSUMABLE"]
    for i in range(n):
        rows.append({
            "material_id": f"M{2000 + i}",
            "category": rng.choice(categories),
            "unit_cost_usd": round(rng.uniform(5.0, 500.0), 2),
        })
    return pd.DataFrame.from_records(rows)


def _build_fact(
    n_rows: int,
    customers: pd.DataFrame,
    materials: pd.DataFrame,
    seed: int,
    start: date,
    span_days: int,
) -> pd.DataFrame:
    rng = random.Random(seed + 2)
    customer_ids = customers["customer_id"].tolist()
    material_ids = materials["material_id"].tolist()
    plants = ["P10", "P20", "P30", "P40"]
    sales_orgs = ["US01", "US02", "CA01", "EU01"]
    rows = []
    for i in range(n_rows):
        order_date = start + timedelta(days=rng.randint(0, span_days - 1))
        rows.append({
            "order_line_id": 10_000_000 + i,
            "order_id": 500_000 + (i // 3),
            "customer_id": rng.choice(customer_ids),
            "material_id": rng.choice(material_ids),
            "plant_id": rng.choice(plants),
            "sales_org": rng.choice(sales_orgs),
            "order_date": order_date,
            "order_qty": rng.randint(1, 400),
            "net_value_usd": round(rng.uniform(25.0, 9500.0), 2),
        })
    return pd.DataFrame.from_records(rows)


def load(db_url: str, n_rows: int, seed: int, start: date, span_days: int) -> None:
    engine = create_engine(db_url, future=True)

    customers = _build_customers(n=200, seed=seed)
    materials = _build_materials(n=100, seed=seed)
    fact = _build_fact(
        n_rows=n_rows,
        customers=customers,
        materials=materials,
        seed=seed,
        start=start,
        span_days=span_days,
    )

    with engine.begin() as conn:
        conn.execute(text("CREATE SCHEMA IF NOT EXISTS perf;"))

    # Reload from scratch so this script is idempotent.
    customers.to_sql("dim_customer", engine, schema="perf", if_exists="replace", index=False)
    materials.to_sql("dim_material", engine, schema="perf", if_exists="replace", index=False)
    fact.to_sql("fact_order_lines", engine, schema="perf", if_exists="replace", index=False, chunksize=10_000)

    with engine.begin() as conn:
        conn.execute(text("ANALYZE perf.dim_customer;"))
        conn.execute(text("ANALYZE perf.dim_material;"))
        conn.execute(text("ANALYZE perf.fact_order_lines;"))

    print(f"Loaded {len(customers):,} customers, {len(materials):,} materials, {len(fact):,} fact rows.")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--db-url", type=str, default=DEFAULT_DB_URL)
    parser.add_argument("--rows", type=int, default=200_000)
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--start", type=str, default="2025-01-01")
    parser.add_argument("--span-days", type=int, default=365)
    args = parser.parse_args()

    load(
        db_url=args.db_url,
        n_rows=args.rows,
        seed=args.seed,
        start=date.fromisoformat(args.start),
        span_days=args.span_days,
    )


if __name__ == "__main__":
    main()
