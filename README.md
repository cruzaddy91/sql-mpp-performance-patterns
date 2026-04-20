# sql-mpp-performance-patterns

Hands-on performance patterns for distributed SQL, demonstrated against a local PostgreSQL container and annotated with the equivalent Synapse, Redshift, and Snowflake DDL.

## Overview

Four patterns that show up in every large analytical workload:

1. **Distribution strategy** (HASH vs ROUND_ROBIN vs REPLICATE)
2. **Indexing for reporting workloads** (B-tree, BRIN, composite)
3. **Partitioning** (range partitions and pruning)
4. **Columnstore behavior and wide aggregations**

Each pattern is a self-contained SQL file with commentary on how the idea maps across Azure Synapse Dedicated SQL Pool, Redshift, Snowflake, and Postgres. The demos run in plain Postgres so anyone can reproduce them in about a minute.

## Why This Exists

Most performance guidance for MPP warehouses is either abstract documentation or hidden behind a paid cluster. This repo shows the moving parts at a readable scale on a local container: same shape, same reasoning, tiny footprint. That is enough to internalize the tradeoffs before you touch a production cluster.

## Tech Stack

- PostgreSQL 16 (via Docker Compose)
- Python 3.12, pandas, SQLAlchemy, psycopg2 (for the data loader only)
- Makefile for orchestration

## Quick Start

Requires Docker and Python 3.12.

```bash
git clone https://github.com/cruzaddy91/sql-mpp-performance-patterns.git
cd sql-mpp-performance-patterns

python3.12 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

make demo
```

`make demo` does the following, in order:

1. `make up`            start Postgres in a container
2. `make setup`         create the `perf` schema and target tables
3. `make load`          populate 200,000 synthetic fact rows plus dimension tables
4. `make distribution`  run 02_distribution_strategy.sql
5. `make indexing`      run 03_indexing_patterns.sql
6. `make partitioning`  run 04_partitioning.sql
7. `make columnstore`   run 05_columnstore_and_wide_aggregations.sql

Each pattern file prints `EXPLAIN (ANALYZE, BUFFERS)` plans so you can see the planner's choices change as indexes and partitions come online.

## Repository Structure

```text
sql-mpp-performance-patterns/
├── README.md
├── Makefile
├── docker-compose.yml
├── requirements.txt
├── sql/
│   ├── 01_setup.sql
│   ├── 02_distribution_strategy.sql
│   ├── 03_indexing_patterns.sql
│   ├── 04_partitioning.sql
│   └── 05_columnstore_and_wide_aggregations.sql
├── src/
│   └── perf/
│       └── load_demo_data.py
└── data/                         (empty; no raw data shipped)
```

## The Patterns, In Brief

### 1. Distribution strategy (sql/02)

On an MPP warehouse every large fact table has a distribution strategy. Choose well and joins stay local on each node; choose badly and every query triggers a shuffle. The file walks through when to pick HASH, ROUND_ROBIN, and REPLICATE, and shows the local-Postgres analog (co-located access via a supporting index).

### 2. Indexing (sql/03)

Compares a sequential scan against a B-tree equality index, a BRIN index on an append-only date column, and a composite index that services a common dashboard grouping. The before-and-after plans are visible inline.

### 3. Partitioning (sql/04)

Builds a quarterly range-partitioned variant of the fact table, loads the same rows into the partitioned structure, and shows the planner pruning to a single partition for a narrow date predicate.

### 4. Columnstore and wide aggregations (sql/05)

Columnar storage shines when queries read a few columns across many rows. The file runs narrow and wide aggregations and a three-way join across fact and two dimensions, with commentary on how the same query lands on Synapse columnstore.

## Mapping to Synapse, Redshift, Snowflake

Each SQL file includes inline notes on the platform-specific DDL that would produce the same behavior on:

- Azure Synapse Dedicated SQL Pool (HASH distribution, CLUSTERED COLUMNSTORE INDEX, PARTITION RANGE RIGHT)
- Amazon Redshift (distribution keys, sort keys, columnar storage)
- Snowflake (clustering keys, micro-partitions)

## License

See [LICENSE](LICENSE). MIT.

## Author

Addy Cruz. [Portfolio](https://addycportfolio.netlify.app) · [LinkedIn](https://www.linkedin.com/in/cruzadam91)
