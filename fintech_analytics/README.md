# fintech_analytics (dbt)

Production-style dbt project for credit risk, growth, and unit-economics analytics.

## Project tree

```text
fintech_analytics/
├── dbt_project.yml
├── packages.yml
├── models/
│   ├── staging/                 # bronze → typed staging views
│   ├── intermediate/            # ephemeral business transforms
│   └── marts/
│       ├── core/                # dims + facts
│       ├── analytics/           # vintage, cohort, PAR, CLV, channel
│       └── data_quality/        # orphan / timeline / scorecard
├── snapshots/
│   └── customer_profile_snapshot.sql
├── tests/
│   ├── generic/                 # timeline_consistency, risk_band_accuracy
│   └── singular/                # schedule sum, payment coverage
├── macros/
│   ├── generate_schema_name.sql
│   ├── calculate_days_past_due.sql
│   ├── get_vintage_cohort.sql
│   └── delinquency_bucket.sql
└── analyses/
    └── ad_hoc_queries.sql
```

## Models by layer

### Staging
`stg_customers`, `stg_customer_profiles`, `stg_loan_applications`, `stg_credit_decisions`, `stg_loans`, `stg_repayment_schedule`, `stg_payments`, `stg_ledger_entries`

### Intermediate
- `int_loan_payments_aggregated` — payments vs schedule, DPD bucket
- `int_customer_loan_history` — customer lifetime loan behavior
- `int_loan_performance_metrics` — installment progress, velocity, ledger reconciliation

### Core marts
- Dimensions: `dim_customer`, `dim_customer_scd` (Type 2), `dim_date`, `dim_loan`
- Facts: `fact_loan_applications`, `fact_loans`, `fact_payments`, `fact_loan_balance_daily`

### Analytics marts
`loan_vintage_analysis`, `customer_cohort_analysis`, `portfolio_risk_metrics`, `customer_lifetime_value`, `channel_performance`

### Data quality
`dq_orphaned_records`, `dq_timeline_violations`, `dq_metric_summary`

## Commands

```bash
dbt deps
dbt snapshot
dbt build
dbt docs generate && dbt docs serve
```

See also:
- [Architecture](../docs/ARCHITECTURE.md)
- [Metric definitions](../docs/METRICS.md)
