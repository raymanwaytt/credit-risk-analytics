{{
    config(
        materialized='table',
        schema='core'
    )
}}

with loans as (
    select * from {{ ref('int_loan_payments_aggregated') }}
),

applications as (
    select * from {{ ref('stg_loan_applications') }}
),

decisions as (
    select * from {{ ref('stg_credit_decisions') }}
),

customers as (
    select * from {{ ref('dim_customer') }}
),

final as (
    select
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(['l.loan_id']) }} as loan_key,
        -- Foreign keys
        c.customer_key,

        -- Natural keys
        l.loan_id,
        l.customer_id,
        a.application_id,
        
        -- Loan attributes
        l.principal_amount,
        l.total_repayment_amount,
        l.tenure_months,
        l.loan_status,
        l.disbursement_date,
        l.maturity_date,
        l.loan_age_days,
        
        -- Application attributes
        a.loan_purpose,
        a.application_channel,
        a.requested_amount,
        
        -- Credit decision attributes
        d.credit_score,
        d.risk_band,
        d.model_version,
        
        -- Payment behavior
        l.total_payments_made,
        l.total_amount_paid,
        l.outstanding_balance,
        l.payment_completion_pct,
        l.max_days_past_due,
        l.delinquency_bucket,
        
        -- Loan product classification
        case
            when l.principal_amount <= 30000 then 'Micro (≤30k)'
            when l.principal_amount <= 100000 then 'Small (30k-100k)'
            else 'Medium (100k+)'
        end as loan_size_category,
        
        case
            when l.tenure_months <= 3 then 'Short Term (1-3mo)'
            when l.tenure_months <= 6 then 'Medium Term (4-6mo)'
            else 'Long Term (7-12mo)'
        end as tenure_category,
        
        -- Vintage (cohort) identification
        {{ get_vintage_cohort('l.disbursement_date', 'month') }} as disbursement_month,
        {{ get_vintage_cohort('l.disbursement_date', 'quarter') }} as disbursement_quarter,
        {{ get_vintage_cohort('l.disbursement_date', 'year') }} as disbursement_year,
        
        -- Metadata
        current_timestamp as dbt_updated_at
        
    from loans l
    left join customers c on l.customer_id = c.customer_id
    left join applications a on l.application_id = a.application_id  -- Note: loan_id links to application_id
    left join decisions d on a.application_id = d.application_id
)

select * from final