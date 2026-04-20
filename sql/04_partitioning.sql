-- PATTERN 3: Partitioning
--
-- Partition pruning is the single most reliable win for time-series fact
-- tables. The planner can ignore entire partitions when the predicate does
-- not match.
--
-- Synapse Dedicated SQL Pool supports partition switching for fast reloads:
--   CREATE TABLE ... WITH (
--     DISTRIBUTION = HASH(customer_id),
--     PARTITION (order_date RANGE RIGHT FOR VALUES (
--       '2025-01-01', '2025-02-01', '2025-03-01', ...
--     ))
--   );
--
-- Postgres declarative partitioning does the equivalent at the storage level.
-- The demo below creates a partitioned fact table, loads a subset, and shows
-- partition pruning in the plan.

DROP TABLE IF EXISTS perf.fact_order_lines_partitioned CASCADE;

CREATE TABLE perf.fact_order_lines_partitioned (
    order_line_id BIGINT NOT NULL,
    order_id      BIGINT NOT NULL,
    customer_id   TEXT   NOT NULL,
    material_id   TEXT   NOT NULL,
    plant_id      TEXT   NOT NULL,
    sales_org     TEXT   NOT NULL,
    order_date    DATE   NOT NULL,
    order_qty     INT    NOT NULL,
    net_value_usd NUMERIC(12,2) NOT NULL
) PARTITION BY RANGE (order_date);

CREATE TABLE perf.fact_order_lines_2025_q1
    PARTITION OF perf.fact_order_lines_partitioned
    FOR VALUES FROM ('2025-01-01') TO ('2025-04-01');

CREATE TABLE perf.fact_order_lines_2025_q2
    PARTITION OF perf.fact_order_lines_partitioned
    FOR VALUES FROM ('2025-04-01') TO ('2025-07-01');

CREATE TABLE perf.fact_order_lines_2025_q3
    PARTITION OF perf.fact_order_lines_partitioned
    FOR VALUES FROM ('2025-07-01') TO ('2025-10-01');

CREATE TABLE perf.fact_order_lines_2025_q4
    PARTITION OF perf.fact_order_lines_partitioned
    FOR VALUES FROM ('2025-10-01') TO ('2026-01-01');

-- Seed from the already-loaded fact table.
INSERT INTO perf.fact_order_lines_partitioned
SELECT * FROM perf.fact_order_lines
WHERE order_date BETWEEN DATE '2025-01-01' AND DATE '2025-12-31';

ANALYZE perf.fact_order_lines_partitioned;

-- Query the partitioned table restricted to Q2. The planner should only
-- touch the fact_order_lines_2025_q2 partition.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM perf.fact_order_lines_partitioned
WHERE order_date BETWEEN DATE '2025-05-01' AND DATE '2025-06-30';
