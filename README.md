# Credit Risk Analytics Platform

Production-style fintech credit analytics stack: synthetic lending data, medallion landing SQL, and a tested dbt warehouse for **risk, vintage performance, customer value, and channel economics**.

> **Status:** Analytics + data-quality layer complete. BI dashboards still optional/next.

---

## What’s in the repo

### 1. Vintage analysis
Loan performance by origination cohort and months-on-book, including PAR30/60/90 curves.

### 2. Cohort analysis
Acquisition-cohort retention, repeat borrowing, and lifetime volume.

### 3. Portfolio risk metrics
PAR and delinquency by risk band, channel, loan size, plus concentration signals.

### 4. Customer lifetime value
Historical + projected revenue, CAC, CLV:CAC, and payback.

### 5. Channel performance
Funnel (apply → approve → disburse) and unit economics by channel.

### 6. Production scaffolding
- Macros for DPD, vintage cohorts, schema naming, delinquency buckets
- SCD Type 2 customer profiles via dbt snapshot + `dim_customer_scd`
- Daily loan balances (`fact_loan_balance_daily`) for true time-series risk
- Generic + singular tests, stored failures
- Data-quality marts (orphans, timeline violations, scorecard)

---

## Architecture

```text
Postgres bronze (OLTP-style CSVs)
        ↓
dbt staging (typed / renamed)
        ↓
intermediate (ephemeral)
        ↓
core dims & facts (+ daily balances, SCD2)
        ↓
analytics marts + DQ views
        ↓
BI dashboards (optional next step)
```

Details: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)  
Metric dictionary: [docs/METRICS.md](docs/METRICS.md)  
Runbook: [docs/RUNBOOK.md](docs/RUNBOOK.md)

---

## Tooling

| Tool | Role |
|---|---|
| PostgreSQL | Source + analytics warehouse |
| dbt Core | Transforms, tests, docs, snapshots |
| dbt_utils / dbt_expectations | Helpers + optional expectation tests |
| Python (`scripts/synthetic_generator.py`) | Synthetic OLTP data generation |
| Power BI / any BI | Presentation layer (not checked in) |

---

## Quick start

1. Load bronze tables from `data/oltp_raw` using `sql/bronze/`.
2. Configure a dbt profile named `fintech_analytics` (see `fintech_analytics/profiles.example.yml`).
3. From `fintech_analytics/`:

```bash
dbt deps
dbt snapshot
dbt build
```

4. Explore marts in schemas `core`, `analytics`, and `data_quality`.

---

## Repository layout

```text
data/oltp_raw/          Synthetic source extracts
sql/bronze|silver/      Landing DDL / load helpers
scripts/                Data generator + EDA notebook
fintech_analytics/      dbt project
docs/                   Architecture + metric definitions
```

---

## Why this project exists

To demonstrate real credit analytics practice — not toy KPIs:

- Cohort/vintage thinking risk teams actually use
- Conformed dimensional modeling with tests
- Explicit data-quality exception marts
- Clear metric definitions for stakeholder review
