{{
    config(
        materialized='table',
        schema='core'
    )
}}

with loans as (
    select * from {{ ref('dim_loan') }}
),

customers as (
    select * from {{ ref('dim_customer') }}
),

dates as (
    select * from {{ ref('dim_date') }}
),

final as (
    select
        -- Surrogate key
        l.loan_key,
        
        -- Foreign keys
        c.customer_key,
        d_disb.date_key as disbursement_date_key,
        d_mat.date_key as maturity_date_key,
        
        -- Natural keys
        l.loan_id,
        l.customer_id,
        l.application_id,
        
        -- Dates
        l.disbursement_date,
        l.maturity_date,
        
        -- Loan measures
        l.principal_amount,
        l.total_repayment_amount,
        l.total_repayment_amount - l.principal_amount as total_interest_amount,
        l.tenure_months,
        l.loan_age_days,
        
        -- Payment measures
        l.total_payments_made,
        l.total_amount_paid,
        l.outstanding_balance,
        l.payment_completion_pct,
        l.max_days_past_due,
        
        -- Attributes
        l.loan_status,
        l.loan_purpose,
        l.application_channel,
        l.credit_score,
        l.risk_band,
        l.delinquency_bucket,
        l.loan_size_category,
        l.tenure_category,
        l.disbursement_month,
        l.disbursement_quarter,
        l.disbursement_year,
        
        -- Binary flags
        case when l.loan_status = 'active' then 1 else 0 end as is_active,
        case when l.delinquency_bucket != 'Current' then 1 else 0 end as is_delinquent,
        case when l.max_days_past_due > 30 then 1 else 0 end as is_dpd_30_plus,
        case when l.max_days_past_due > 60 then 1 else 0 end as is_dpd_60_plus,
        case when l.max_days_past_due > 90 then 1 else 0 end as is_dpd_90_plus,
        
        -- Metadata
        current_timestamp as dbt_updated_at
        
    from loans l
    left join customers c on l.customer_id = c.customer_id
    left join dates d_disb on l.disbursement_date = d_disb.date_actual
    left join dates d_mat on l.maturity_date = d_mat.date_actual
)

select * from final