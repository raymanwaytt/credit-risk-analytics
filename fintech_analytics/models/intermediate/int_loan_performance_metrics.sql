{{
    config(
        materialized='ephemeral'
    )
}}

with loans as (
    select * from {{ ref('stg_loans') }}
),

payment_agg as (
    select * from {{ ref('int_loan_payments_aggregated') }}
),

schedule as (
    select * from {{ ref('stg_repayment_schedule') }}
),

payments as (
    select * from {{ ref('stg_payments') }}
    where payment_status = 'success'
),

ledger as (
    select * from {{ ref('stg_ledger_entries') }}
),

installment_progress as (
    select
        loan_id,
        count(*) as installments_total,
        sum(case when due_date <= current_date then 1 else 0 end) as installments_due_to_date,
        sum(case when due_date > current_date then 1 else 0 end) as installments_remaining
    from schedule
    group by loan_id
),

payment_behavior as (
    select
        loan_id,
        count(*) as successful_payment_count,
        avg(payment_amount) as avg_successful_payment_amount,
        max(payment_date) as last_successful_payment_date,
        min(payment_date) as first_successful_payment_date
    from payments
    group by loan_id
),

ledger_summary as (
    select
        loan_id,
        sum(credit_amount) as ledger_credit_total,
        sum(debit_amount) as ledger_debit_total,
        sum(credit_amount) - sum(debit_amount) as ledger_net_amount,
        count(*) as ledger_entry_count
    from ledger
    group by loan_id
),

final as (
    select
        l.loan_id,
        l.customer_id,
        l.application_id,
        l.principal_amount,
        l.total_repayment_amount,
        l.tenure_months,
        l.loan_status,
        l.disbursement_date,
        l.maturity_date,
        l.loan_age_days,

        -- From payment aggregation
        pa.total_payments_made,
        pa.total_amount_paid,
        pa.outstanding_balance,
        pa.payment_completion_pct,
        pa.max_days_past_due,
        pa.delinquency_bucket,
        pa.total_installments_expected,
        pa.overdue_installments_count,

        -- Installment progress
        coalesce(ip.installments_total, 0) as installments_total,
        coalesce(ip.installments_due_to_date, 0) as installments_due_to_date,
        coalesce(ip.installments_remaining, 0) as installments_remaining,
        round(
            coalesce(pa.total_payments_made, 0) * 100.0
            / nullif(ip.installments_due_to_date, 0),
            2
        ) as installment_coverage_pct,

        -- Payment velocity / recency
        pb.last_successful_payment_date,
        pb.first_successful_payment_date,
        case
            when pb.last_successful_payment_date is null then null
            else current_date - pb.last_successful_payment_date
        end as days_since_last_payment,

        round(
            coalesce(pa.total_amount_paid, 0)
            / nullif(greatest(l.loan_age_days, 1), 0),
            2
        ) as avg_daily_repayment_amount,

        -- Utilization / exposure
        round(
            greatest(pa.outstanding_balance, 0) * 100.0
            / nullif(l.total_repayment_amount, 0),
            2
        ) as outstanding_utilization_pct,

        -- Cure / severity helpers
        case
            when pa.max_days_past_due = 0
                and pa.overdue_installments_count = 0
                and coalesce(pa.total_amount_paid, 0) > 0
            then true
            else false
        end as is_currently_cured,

        case
            when pa.max_days_past_due > 90 then 'Severe'
            when pa.max_days_past_due > 60 then 'High'
            when pa.max_days_past_due > 30 then 'Moderate'
            when pa.max_days_past_due > 0 then 'Early'
            else 'None'
        end as delinquency_severity,

        -- Ledger reconciliation signals
        coalesce(ls.ledger_credit_total, 0) as ledger_credit_total,
        coalesce(ls.ledger_debit_total, 0) as ledger_debit_total,
        coalesce(ls.ledger_net_amount, 0) as ledger_net_amount,
        round(
            abs(coalesce(ls.ledger_credit_total, 0) - coalesce(pa.total_amount_paid, 0)),
            2
        ) as payment_ledger_variance_abs,

        case
            when abs(coalesce(ls.ledger_credit_total, 0) - coalesce(pa.total_amount_paid, 0)) <= 1.00
            then true
            else false
        end as is_payment_ledger_reconciled

    from loans l
    left join payment_agg pa on l.loan_id = pa.loan_id
    left join installment_progress ip on l.loan_id = ip.loan_id
    left join payment_behavior pb on l.loan_id = pb.loan_id
    left join ledger_summary ls on l.loan_id = ls.loan_id
)

select * from final
