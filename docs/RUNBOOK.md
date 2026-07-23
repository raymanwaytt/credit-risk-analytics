# Runbook

## Prerequisites

- PostgreSQL database `credit_risk_analytics`
- Python 3.10+ (optional, for regenerating synthetic data)
- dbt Core + adapter: `pip install dbt-postgres`
- Profile from [`fintech_analytics/profiles.example.yml`](../fintech_analytics/profiles.example.yml)

## Load bronze

```bash
psql -d credit_risk_analytics -f sql/bronze/bronze_ddl.sql
psql -d credit_risk_analytics -f sql/bronze/bronze_load.sql
```

Adjust `\copy` / paths in the load script for your environment.

## Transform + test

```bash
cd fintech_analytics
dbt deps
dbt snapshot
dbt build
```

Useful selects:

```bash
dbt build --select staging intermediate
dbt build --select marts.core
dbt build --select marts.analytics
dbt build --select marts.data_quality
dbt test --select test_type:singular
```

## Regenerate synthetic data

```bash
python scripts/synthetic_generator.py
# then reload bronze
```

## Documentation site

```bash
cd fintech_analytics
dbt docs generate
dbt docs serve
```

## Interpreting DQ

1. Check `data_quality.dq_metric_summary` for fail/warn rows.
2. Drill into `dq_orphaned_records` or `dq_timeline_violations` for record-level exceptions.
3. Inspect `test_failures` schema for stored dbt test failure rows.
