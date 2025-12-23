fintech_analytics/
├── dbt_project.yml
├── packages.yml
├── models/
│   ├── staging/
│   │   ├── _staging_sources.yml
│   │   ├── _staging_schema.yml
│   │   ├── stg_customers.sql
│   │   ├── stg_customer_profiles.sql
│   │   ├── stg_loan_applications.sql
│   │   ├── stg_credit_decisions.sql
│   │   ├── stg_loans.sql
│   │   ├── stg_repayment_schedule.sql
│   │   ├── stg_payments.sql
│   │   └── stg_ledger_entries.sql
│   ├── intermediate/
│   │   ├── _intermediate_schema.yml
│   │   ├── int_loan_payments_aggregated.sql
│   │   ├── int_customer_loan_history.sql
│   │   └── int_loan_performance_metrics.sql
│   ├── marts/
│   │   ├── core/
│   │   │   ├── _core_schema.yml
│   │   │   ├── dim_customer.sql
│   │   │   ├── dim_customer_scd.sql (SCD Type 2)
│   │   │   ├── dim_date.sql
│   │   │   ├── dim_loan.sql
│   │   │   ├── fact_loan_applications.sql
│   │   │   ├── fact_loans.sql
│   │   │   ├── fact_payments.sql
│   │   │   └── fact_loan_balance_daily.sql
│   │   ├── analytics/
│   │   │   ├── _analytics_schema.yml
│   │   │   ├── customer_cohort_analysis.sql
│   │   │   ├── loan_vintage_analysis.sql
│   │   │   ├── portfolio_risk_metrics.sql
│   │   │   ├── customer_lifetime_value.sql
│   │   │   └── channel_performance.sql
│   │   └── data_quality/
│   │       ├── _dq_schema.yml
│   │       ├── dq_orphaned_records.sql
│   │       ├── dq_timeline_violations.sql
│   │       └── dq_metric_summary.sql
│   └── snapshots/
│       └── customer_profile_snapshot.sql
├── tests/
│   ├── generic/
│   │   ├── test_timeline_consistency.sql
│   │   └── test_risk_band_accuracy.sql
│   └── singular/
│       ├── test_loan_schedule_sum.sql
│       └── test_payment_coverage.sql
├── macros/
│   ├── generate_schema_name.sql
│   ├── calculate_days_past_due.sql
│   └── get_vintage_cohort.sql
└── analyses/
    └── ad_hoc_queries.sql