-- PATTERN 4: Columnstore and wide aggregations
--
-- MPP warehouses default large fact tables to a columnar format:
--   Synapse:  CLUSTERED COLUMNSTORE INDEX
--   Redshift: columnar storage by default; sort keys and distribution keys tune it
--   Snowflake: micro-partitions with automatic columnar storage and clustering
--
-- Why columnar wins for reporting:
--   1. Aggregation queries only read the columns they reference
--   2. Compression is much better because similar values are adjacent
--   3. Vectorized execution operates on batches of values per column
--
-- Postgres does not have a native columnstore. For this demo we approximate
-- the benefit with BRIN on order_date and by writing queries that only touch
-- the columns they actually need. The shape of the optimization carries over.

-- Narrow aggregation: the planner should choose a cheap path because we only
-- care about two columns out of many.
EXPLAIN (ANALYZE, BUFFERS)
SELECT sales_org, SUM(net_value_usd) AS revenue_usd
FROM perf.fact_order_lines
GROUP BY sales_org
ORDER BY revenue_usd DESC;

-- Wide aggregation over a time window: with BRIN on order_date the planner
-- skips chunks that do not overlap the predicate.
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    DATE_TRUNC('month', order_date) AS month,
    COUNT(*)                        AS order_lines,
    SUM(order_qty)                  AS total_qty,
    SUM(net_value_usd)              AS revenue_usd
FROM perf.fact_order_lines
WHERE order_date BETWEEN DATE '2025-01-01' AND DATE '2025-06-30'
GROUP BY 1
ORDER BY 1;

-- Join pattern: fact to two small dimensions. On Synapse the dimensions would
-- be REPLICATE-distributed so the join stays local on every compute node.
EXPLAIN (ANALYZE, BUFFERS)
SELECT
    c.region,
    m.category,
    SUM(f.net_value_usd) AS revenue_usd
FROM perf.fact_order_lines f
JOIN perf.dim_customer c ON c.customer_id = f.customer_id
JOIN perf.dim_material m ON m.material_id = f.material_id
WHERE f.order_date >= DATE '2025-03-01'
GROUP BY c.region, m.category
ORDER BY revenue_usd DESC;
