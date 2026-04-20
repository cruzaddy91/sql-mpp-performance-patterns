-- Setup schema for performance pattern demos.
-- Postgres dialect; concepts map to Azure Synapse Dedicated SQL Pool, Redshift, Snowflake.

CREATE SCHEMA IF NOT EXISTS perf;

-- Fact table: order lines. Populated by src/perf/load_demo_data.py.
-- This is intentionally denormalized to keep the patterns readable.
CREATE TABLE IF NOT EXISTS perf.fact_order_lines (
    order_line_id   BIGINT      NOT NULL,
    order_id        BIGINT      NOT NULL,
    customer_id     TEXT        NOT NULL,
    material_id     TEXT        NOT NULL,
    plant_id        TEXT        NOT NULL,
    sales_org       TEXT        NOT NULL,
    order_date      DATE        NOT NULL,
    order_qty       INT         NOT NULL,
    net_value_usd   NUMERIC(12,2) NOT NULL,
    PRIMARY KEY (order_line_id)
);

CREATE TABLE IF NOT EXISTS perf.dim_customer (
    customer_id     TEXT        PRIMARY KEY,
    region          TEXT        NOT NULL,
    tier            TEXT        NOT NULL
);

CREATE TABLE IF NOT EXISTS perf.dim_material (
    material_id     TEXT        PRIMARY KEY,
    category        TEXT        NOT NULL,
    unit_cost_usd   NUMERIC(10,2) NOT NULL
);
