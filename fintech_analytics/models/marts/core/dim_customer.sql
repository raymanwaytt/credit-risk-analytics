{{
    config(
        materialized='table',
        schema='core'
    )
}}

with customers as (
    select * from {{ ref('stg_customers') }}
),

profiles as (
    select * from {{ ref('stg_customer_profiles') }}
),

history as (
    select * from {{ ref('int_customer_loan_history') }}
),

final as (
    select
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(['c.customer_id']) }} as customer_key,
        
        -- Natural key
        c.customer_id,
        
        -- Identity attributes
        c.phone_number,
        c.email,
        c.bvn,
        c.kyc_level,
        c.customer_status,
        c.customer_created_at,
        
        -- Profile attributes
        p.first_name,
        p.last_name,
        p.full_name,
        p.gender,
        p.date_of_birth,
        p.age_years,
        p.state,
        p.occupation,
        p.monthly_income,
        p.income_bracket,
        
        -- Lifetime metrics
        h.total_applications,
        h.approved_applications,
        h.total_loans,
        h.total_principal_borrowed,
        h.total_repaid,
        h.total_outstanding,
        h.active_loans_count,
        h.delinquent_loans_count,
        h.approval_rate_pct,
        h.avg_days_between_loans,
        h.worst_dpd_ever,
        extract(day from h.customer_tenure) as customer_tenure_days,

        -- Customer segmentation
        case
            when h.total_loans = 0 then 'Never Borrowed'
            when h.total_loans = 1 then 'One-Time Borrower'
            when h.total_loans <= 3 then 'Repeat Borrower'
            else 'Frequent Borrower'
        end as customer_segment,
        
        case
            when h.delinquent_loans_count > 0 then 'Delinquent'
            when h.active_loans_count > 0 then 'Active Good Standing'
            when h.total_loans > 0 then 'Paid Off'
            else 'No Loans'
        end as customer_risk_status,
        
        -- Metadata
        current_timestamp as dbt_updated_at
        
    from customers c
    left join profiles p on c.customer_id = p.customer_id
    left join history h on c.customer_id = h.customer_id
)

select * from final