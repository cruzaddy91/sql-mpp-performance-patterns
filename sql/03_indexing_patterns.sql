-- PATTERN 2: Indexing for reporting workloads
--
-- Reporting queries are usually:
--   - equality or range on a date
--   - equality on a dimension key (customer_id, material_id, plant_id)
--   - aggregation grouped by a small number of dimensions
--
-- Index strategy for each platform:
--
--   Synapse Dedicated SQL Pool:
--     - clustered columnstore index is the default for large fact tables
--     - nonclustered B-tree indexes on frequent equality filters
--     - keep the number of indexes small; every index costs load time
--
--   Postgres:
--     - B-tree for equality and ordered-range predicates
--     - BRIN for very large, append-only tables ordered by a natural column (date)
--     - partial indexes when most rows are not interesting
--
-- Below: compare scans with and without a supporting index.

-- Drop existing demo indexes so the script is re-runnable.
DROP INDEX IF EXISTS perf.fact_order_lines_customer_idx;
DROP INDEX IF EXISTS perf.fact_order_lines_order_date_brin;
DROP INDEX IF EXISTS perf.fact_order_lines_sales_org_plant_idx;

-- No-index baseline. The planner will do a sequential scan.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM perf.fact_order_lines WHERE customer_id = 'C1050';

-- Add a B-tree index on the equality predicate.
CREATE INDEX fact_order_lines_customer_idx ON perf.fact_order_lines (customer_id);
ANALYZE perf.fact_order_lines;

-- Now the same query should use the index.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM perf.fact_order_lines WHERE customer_id = 'C1050';

-- For a date-range predicate on an append-only fact table, BRIN is small and fast.
CREATE INDEX fact_order_lines_order_date_brin ON perf.fact_order_lines USING BRIN (order_date);
ANALYZE perf.fact_order_lines;

EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM perf.fact_order_lines
WHERE order_date BETWEEN DATE '2025-03-01' AND DATE '2025-03-31';

-- Composite index for a common dashboard grouping.
CREATE INDEX fact_order_lines_sales_org_plant_idx ON perf.fact_order_lines (sales_org, plant_id);
ANALYZE perf.fact_order_lines;

EXPLAIN (ANALYZE, BUFFERS)
SELECT sales_org, plant_id, SUM(net_value_usd) AS revenue_usd
FROM perf.fact_order_lines
WHERE order_date >= DATE '2025-03-01'
GROUP BY sales_org, plant_id
ORDER BY revenue_usd DESC;
