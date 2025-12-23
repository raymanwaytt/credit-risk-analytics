{{
    config(
        materialized='ephemeral'
    )
}}

with customers as (
    select * from {{ ref('stg_customers') }}
),

applications as (
    select * from {{ ref('stg_loan_applications') }}
),

loans as (
    select * from {{ ref('int_loan_payments_aggregated') }}
),

-- Customer application metrics
app_metrics as (
    select
        customer_id,
        count(*) as total_applications,
        sum(case when application_status = 'approved' then 1 else 0 end) as approved_applications,
        sum(case when application_status = 'rejected' then 1 else 0 end) as rejected_applications,
        min(application_date) as first_application_date,
        max(application_date) as last_application_date,
        sum(requested_amount) as total_requested_amount,
        avg(requested_amount) as avg_requested_amount
    from applications
    group by customer_id
),

-- Customer loan metrics
loan_metrics as (
    select
        customer_id,
        count(*) as total_loans,
        sum(principal_amount) as total_principal_borrowed,
        avg(principal_amount) as avg_loan_size,
        sum(total_amount_paid) as total_repaid,
        sum(outstanding_balance) as total_outstanding,
        min(disbursement_date) as first_loan_date,
        max(disbursement_date) as last_loan_date,
        
        -- Current loan status
        sum(case when loan_status = 'active' then 1 else 0 end) as active_loans_count,
        sum(case when delinquency_bucket = 'Current' then 0 else 1 end) as delinquent_loans_count,
        
        -- Payment behavior
        avg(payment_completion_pct) as avg_payment_completion_pct,
        max(max_days_past_due) as worst_dpd_ever
        
    from loans
    group by customer_id
),

-- Calculate customer lifetime metrics
final as (
    select
        c.customer_id,
        c.customer_created_at,
        c.customer_status,
        c.kyc_level,
        
        -- Application metrics
        coalesce(am.total_applications, 0) as total_applications,
        coalesce(am.approved_applications, 0) as approved_applications,
        coalesce(am.rejected_applications, 0) as rejected_applications,
        am.first_application_date,
        am.last_application_date,
        
        -- Loan metrics
        coalesce(lm.total_loans, 0) as total_loans,
        coalesce(lm.total_principal_borrowed, 0) as total_principal_borrowed,
        lm.avg_loan_size,
        coalesce(lm.total_repaid, 0) as total_repaid,
        coalesce(lm.total_outstanding, 0) as total_outstanding,
        lm.first_loan_date,
        lm.last_loan_date,
        
        -- Current state
        coalesce(lm.active_loans_count, 0) as active_loans_count,
        coalesce(lm.delinquent_loans_count, 0) as delinquent_loans_count,
        lm.avg_payment_completion_pct,
        lm.worst_dpd_ever,
        
        -- Approval rate
        case 
            when am.total_applications > 0 
            then round(am.approved_applications * 100.0 / am.total_applications, 2)
            else null
        end as approval_rate_pct,
        
        -- Days between loans
        case
            when lm.total_loans > 1
            then (lm.last_loan_date - lm.first_loan_date) / nullif(lm.total_loans - 1, 0)
            else null
        end as avg_days_between_loans,
        
        -- Customer tenure
        current_date - c.customer_created_at as customer_tenure_days
        
    from customers c
    left join app_metrics am on c.customer_id = am.customer_id
    left join loan_metrics lm on c.customer_id = lm.customer_id
)

select * from final