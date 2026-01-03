{{
    config(
        materialized='ephemeral'
    )
}}

with loans as (
    select * from {{ ref('stg_loans') }}
),

payments as (
    select * from {{ ref('stg_payments') }}
),

schedule as (
    select * from {{ ref('stg_repayment_schedule') }}
),

-- Aggregate payments by loan
payment_summary as (
    select
        loan_id,
        count(*) as total_payments_made,
        sum(payment_amount) as total_amount_paid,
        min(payment_date) as first_payment_date,
        max(payment_date) as last_payment_date,
        avg(payment_amount) as avg_payment_amount
    from payments
    where payment_status = 'success'
    group by loan_id
),

-- Calculate expected payments
schedule_summary as (
    select
        loan_id,
        count(*) as total_installments_expected,
        sum(total_due) as total_amount_expected,
        min(due_date) as first_due_date,
        max(due_date) as last_due_date,
        sum(case when is_overdue then 1 else 0 end) as overdue_installments_count,
        max(days_past_due) as max_days_past_due
    from schedule
    group by loan_id
),

-- Combine
final as (
    select
        l.application_id,
        l.loan_id,
        l.customer_id,
        l.principal_amount,
        l.total_repayment_amount,
        l.tenure_months,
        l.disbursement_date,
        l.maturity_date,
        l.loan_status,
        l.loan_age_days,
        
        -- Payment metrics
        coalesce(ps.total_payments_made, 0) as total_payments_made,
        coalesce(ps.total_amount_paid, 0) as total_amount_paid,
        ps.first_payment_date,
        ps.last_payment_date,
        
        -- Schedule metrics
        ss.total_installments_expected,
        ss.total_amount_expected,
        ss.first_due_date,
        ss.last_due_date,
        coalesce(ss.overdue_installments_count, 0) as overdue_installments_count,
        coalesce(ss.max_days_past_due, 0) as max_days_past_due,
        
        -- Calculated metrics
        ss.total_amount_expected - coalesce(ps.total_amount_paid, 0) as outstanding_balance,
        
        round(
            coalesce(ps.total_amount_paid, 0) * 100.0 / nullif(ss.total_amount_expected, 0), 
            2
        ) as payment_completion_pct,
        
        case
            when ss.max_days_past_due = 0 then 'Current'
            when ss.max_days_past_due <= 30 then 'DPD 1-30'
            when ss.max_days_past_due <= 60 then 'DPD 31-60'
            when ss.max_days_past_due <= 90 then 'DPD 61-90'
            else 'DPD 90+'
        end as delinquency_bucket
        
    from loans l
    left join payment_summary ps on l.loan_id = ps.loan_id
    left join schedule_summary ss on l.loan_id = ss.loan_id
)

select * from final