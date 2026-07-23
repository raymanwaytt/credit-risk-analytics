# Architecture

## Medallion + analytics engineering

```text
OLTP CSVs (data/oltp_raw)
        │
        ▼
PostgreSQL bronze          ◄── sql/bronze/*
        │
        ▼
dbt staging views          ◄── models/staging  (typed, renamed, light derived fields)
        │
        ├──► intermediate (ephemeral)  ◄── payment aggregates, customer history, performance bridge
        │
        ▼
core marts (tables)        ◄── dims / facts / daily balances / SCD2
        │
        ├──► analytics marts (tables)  ◄── vintage, cohort, PAR, CLV, channel
        │
        └──► data quality views        ◄── orphans, timeline violations, scorecard
```

## Layer responsibilities

| Layer | Materialization | Purpose |
|---|---|---|
| `staging` | view | 1:1 with bronze tables; casting, renaming, basic derived fields |
| `intermediate` | ephemeral | Business transforms reused by multiple marts |
| `marts.core` | table | Conformed dims/facts for BI and analytics |
| `marts.analytics` | table | Risk / growth / finance decision tables |
| `marts.data_quality` | view | Exception marts and DQ scorecard |
| `snapshots` | snapshot table | Type-2 history for customer profiles |

## Key grains

- `dim_customer`: 1 row / customer (current)
- `dim_customer_scd`: 1 row / customer version (`customer_id` × `valid_from`)
- `dim_loan`: 1 row / loan
- `fact_loans`: 1 row / loan (current snapshot measures)
- `fact_loan_balance_daily`: 1 row / loan / as-of date
- `fact_payments`: 1 row / payment
- `loan_vintage_analysis`: 1 row / vintage month / months-on-book

## Recommended run order

```bash
dbt deps
dbt snapshot                 # customer profile history
dbt build                    # models + tests
```

Or:

```bash
dbt deps && dbt build --exclude resource_type:snapshot
dbt snapshot
dbt run --select dim_customer_scd
```

## Testing posture

- Source/staging: uniqueness, nulls, accepted values, relationships
- Generic tests: timeline consistency, risk-band accuracy
- Singular tests: schedule sum reconciliation, payment coverage
- DQ marts: orphan + timeline exception lists and executive scorecard
- Failures stored in `test_failures` schema (`store_failures: true`)

## Notes

- Staging currently reads `source('bronze', ...)`. Silver DDL exists under `sql/silver/` for a future hardened landing zone; until silver load is wired, bronze → staging is the practical silver layer.
- `stg_ledger_entries` feeds loan performance reconciliation (`int_loan_performance_metrics`) and orphan checks.
