-- PATTERN 1: Distribution strategy
--
-- On an MPP warehouse (Azure Synapse Dedicated SQL Pool, Redshift, Snowflake)
-- every large fact table has a distribution strategy that determines how data
-- is sharded across compute nodes. Choosing badly causes data movement on
-- every query, which is the single biggest performance problem on these
-- platforms.
--
-- Synapse Dedicated SQL Pool DDL, for reference:
--
--   CREATE TABLE perf.fact_order_lines (
--       order_line_id BIGINT,
--       order_id      BIGINT,
--       customer_id   VARCHAR(32),
--       material_id   VARCHAR(32),
--       ...
--   )
--   WITH (
--       DISTRIBUTION = HASH(customer_id),   -- co-locate joins on customer_id
--       CLUSTERED COLUMNSTORE INDEX
--   );
--
-- When to pick each Synapse distribution:
--   HASH(column)     - large fact tables that frequently join on a single key
--   ROUND_ROBIN      - staging tables and intermediate artifacts without a clear join column
--   REPLICATE        - small dimension tables (< 2GB) that appear in many joins
--
-- Postgres does not have MPP distribution, but the same idea shows up as
-- partitioning (see 03_partitioning.sql) and co-located joins via clustering.
--
-- The payoff below is runnable in plain Postgres: show what an ideal B-tree
-- index on the "would-be" distribution key looks like and measure it.

-- Assumes perf.fact_order_lines was populated.
-- Observe the plan for an equality lookup on the proposed distribution key.
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM perf.fact_order_lines
WHERE customer_id = 'C1050';
