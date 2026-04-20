PYTHON ?= python3
DB_URL ?= postgresql+psycopg2://postgres:postgres@localhost:5432/perf_demo
PSQL_URL = $(subst postgresql+psycopg2,postgresql,$(DB_URL))

.PHONY: help up down load setup distribution indexing partitioning columnstore demo clean

help:
	@echo "make up            -- start local Postgres"
	@echo "make down          -- stop local Postgres"
	@echo "make load          -- populate perf.fact_order_lines and dimensions"
	@echo "make setup         -- apply 01_setup.sql"
	@echo "make distribution  -- run 02_distribution_strategy.sql"
	@echo "make indexing      -- run 03_indexing_patterns.sql"
	@echo "make partitioning  -- run 04_partitioning.sql"
	@echo "make columnstore   -- run 05_columnstore_and_wide_aggregations.sql"
	@echo "make demo          -- up + setup + load + all four pattern files"
	@echo "make clean         -- drop the perf schema"

up:
	docker compose up -d

down:
	docker compose down

load:
	$(PYTHON) -m src.perf.load_demo_data --db-url "$(DB_URL)"

setup:
	psql "$(PSQL_URL)" -f sql/01_setup.sql

distribution:
	psql "$(PSQL_URL)" -f sql/02_distribution_strategy.sql

indexing:
	psql "$(PSQL_URL)" -f sql/03_indexing_patterns.sql

partitioning:
	psql "$(PSQL_URL)" -f sql/04_partitioning.sql

columnstore:
	psql "$(PSQL_URL)" -f sql/05_columnstore_and_wide_aggregations.sql

demo: up setup load distribution indexing partitioning columnstore

clean:
	psql "$(PSQL_URL)" -c "DROP SCHEMA IF EXISTS perf CASCADE;"
