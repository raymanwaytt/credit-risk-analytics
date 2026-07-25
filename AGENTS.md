# AGENTS.md

## Cursor Cloud specific instructions

This repo is a single product: a **dbt Core + PostgreSQL** credit-risk analytics
warehouse (see `README.md`, `docs/RUNBOOK.md`, `fintech_analytics/`). There is
one backing service (PostgreSQL) and one transformation engine (dbt).

### Environment (already provisioned in the VM snapshot)
- PostgreSQL 16 is apt-installed; DB `credit_risk_analytics`, user/pass
  `postgres`/`postgres` on `localhost:5432`.
- dbt runs from the Python venv at `/workspace/.venv` (`dbt-postgres`). The dbt
  profile lives at `~/.dbt/profiles.yml` (copied from
  `fintech_analytics/profiles.example.yml`). Invoke dbt as
  `/workspace/.venv/bin/dbt` (or activate the venv).

### Starting the database (NOT automatic — no systemd in the VM)
Start Postgres at the beginning of a session before running dbt:
`sudo pg_ctlcluster 16 main start`

### Loading bronze source data (gotcha)
`sql/bronze/bronze_load.sql` has hard-coded Windows `\copy` paths. Rewrite them
to the repo's Linux path before loading, e.g.:
`sed 's#C:/Users/User/WORKSPACE/PROJECTS/credit-risk-analytics/data/oltp_raw/#/workspace/data/oltp_raw/#g' sql/bronze/bronze_load.sql > /tmp/bronze_load_linux.sql`
Then, from repo root:
`psql -h localhost -U postgres -d credit_risk_analytics -f sql/bronze/bronze_ddl.sql`
`psql -h localhost -U postgres -d credit_risk_analytics -f /tmp/bronze_load_linux.sql`
(the CSVs in `data/oltp_raw/` are already committed, so the Python generator is
not needed to run the pipeline).

### Running the pipeline (gotcha)
The RUNBOOK order `dbt snapshot` then `dbt build` fails on a fresh DB: the
snapshot reads staging model `stg_customer_profiles`, which is not materialized
yet. Instead run `dbt build` (from `fintech_analytics/`), which resolves the full
DAG including the snapshot. Use `dbt run` if you need models built while a data
test is failing.

### Known pre-existing issues (repo bugs/data, NOT environment problems)
- Data test `..._stg_credit_decisions_credit_score__850__300` FAILs: 484 rows in
  the committed synthetic data have `credit_score` outside 300–850.
- Model `fact_loan_balance_daily` errors with `cannot cast type interval to
  integer`; this skips `loan_vintage_analysis` and errors its downstream tests.
  The other 22 models build fine, including 4 of the 5 analytics marts.

### Lint / test / build / run
- No separate linter is configured; `dbt parse` / compilation validates SQL.
- Tests are dbt data tests: `dbt test` (from `fintech_analytics/`).
- Build/run the product: `dbt deps` → `dbt build` (or `dbt run`) from
  `fintech_analytics/`. Query results in schemas `core`, `analytics`,
  `data_quality`.
