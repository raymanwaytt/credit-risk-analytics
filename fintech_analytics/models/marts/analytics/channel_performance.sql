{{
    config(
        materialized='table',
        schema='analytics'
    )
}}

with applications as (
    select * from {{ ref('fact_loan_applications') }}
),

loans as (
    select * from {{ ref('fact_loans') }}
),

customers as (
    select * from {{ ref('dim_customer') }}
),

clv as (
    select * from {{ ref('customer_lifetime_value') }}
),

-- Application funnel by channel
application_funnel as (
    select
        application_channel,
        
        count(*) as total_applications,
        sum(is_approved) as approved_applications,
        sum(is_rejected) as rejected_applications,
        
        round(
            sum(is_approved) * 100.0 / nullif(count(*), 0),
            2
        ) as approval_rate,
        
        avg(requested_amount) as avg_requested_amount,
        avg(decision_time_minutes) as avg_decision_time_minutes
        
    from applications
    group by application_channel
),

-- Loan performance by channel
loan_performance as (
    select
        application_channel,
        
        count(*) as total_loans_disbursed,
        count(distinct customer_id) as unique_customers,
        
        sum(principal_amount) as total_principal_disbursed,
        sum(total_interest_amount) as total_interest_revenue,
        sum(outstanding_balance) as total_outstanding,
        
        avg(principal_amount) as avg_loan_size,
        
        -- Delinquency metrics
        sum(is_dpd_30_plus) as loans_dpd_30_plus,
        sum(is_dpd_60_plus) as loans_dpd_60_plus,
        sum(is_dpd_90_plus) as loans_dpd_90_plus,
        
        round(
            sum(is_dpd_30_plus) * 100.0 / nullif(count(*), 0),
            2
        ) as dpd_30_plus_rate,
        
        round(
            sum(case when is_dpd_30_plus = 1 then outstanding_balance else 0 end) * 100.0 / 
            nullif(sum(outstanding_balance), 0),
            2
        ) as par_30,
        
        avg(payment_completion_pct) as avg_payment_completion_pct
        
    from loans
    group by application_channel
),

-- Customer acquisition metrics by channel
acquisition_metrics as (
    select
        -- Assume first loan's channel is acquisition channel
        l_first.application_channel as acquisition_channel,
        
        count(distinct c.customer_id) as customers_acquired,
        avg(c.total_loans) as avg_loans_per_customer,
        sum(c.total_principal_borrowed) as total_borrowed_by_cohort,
        
        -- Repeat borrower rate
        round(
            sum(case when c.total_loans >= 2 then 1 else 0 end) * 100.0 / 
            nullif(count(distinct c.customer_id), 0),
            2
        ) as repeat_borrower_rate
        
    from customers c
    inner join (
        -- Get first loan per customer
        select 
            customer_id, 
            application_channel,
            row_number() over (partition by customer_id order by disbursement_date) as loan_number
        from loans
    ) l_first on c.customer_id = l_first.customer_id and l_first.loan_number = 1
    group by l_first.application_channel
),

-- CLV by channel
clv_by_channel as (
    select
        l_first.application_channel as acquisition_channel,
        
        avg(clv.total_clv_discounted) as avg_clv,
        avg(clv.estimated_cac) as avg_cac,
        avg(clv.clv_to_cac_ratio) as avg_clv_to_cac_ratio,
        avg(clv.cac_payback_period_months) as avg_cac_payback_months
        
    from clv
    inner join (
        select 
            customer_id, 
            application_channel,
            row_number() over (partition by customer_id order by disbursement_date) as loan_number
        from loans
    ) l_first on clv.customer_id = l_first.customer_id and l_first.loan_number = 1
    group by l_first.application_channel
),

-- Combine all metrics
final as (
    select
        coalesce(af.application_channel, lp.application_channel, am.acquisition_channel, clv.acquisition_channel) as channel,
        
        -- Application funnel
        af.total_applications,
        af.approved_applications,
        af.approval_rate,
        af.avg_requested_amount,
        af.avg_decision_time_minutes,
        
        -- Loan performance
        lp.total_loans_disbursed,
        lp.unique_customers,
        lp.total_principal_disbursed,
        lp.total_interest_revenue,
        lp.total_outstanding,
        lp.avg_loan_size,
        lp.loans_dpd_30_plus,
        lp.dpd_30_plus_rate,
        lp.par_30,
        lp.avg_payment_completion_pct,
        
        -- Customer metrics
        am.customers_acquired,
        am.avg_loans_per_customer,
        am.repeat_borrower_rate,
        
        -- CLV metrics
        clv.avg_clv,
        clv.avg_cac,
        clv.avg_clv_to_cac_ratio,
        clv.avg_cac_payback_months,
        
        -- Unit economics
        round(
            lp.total_interest_revenue / nullif(lp.total_loans_disbursed, 0),
            2
        ) as revenue_per_loan,
        
        round(
            lp.total_interest_revenue / nullif(am.customers_acquired, 0),
            2
        ) as revenue_per_customer,
        
        -- Channel efficiency score (simple weighted score)
        round(
            (af.approval_rate * 0.2) +
            ((100 - lp.dpd_30_plus_rate) * 0.3) +
            (am.repeat_borrower_rate * 0.2) +
            (least(clv.avg_clv_to_cac_ratio * 10, 100) * 0.3),
            2
        ) as channel_efficiency_score,
        
        current_timestamp as dbt_updated_at
        
    from application_funnel af
    full outer join loan_performance lp on af.application_channel = lp.application_channel
    full outer join acquisition_metrics am on coalesce(af.application_channel, lp.application_channel) = am.acquisition_channel
    full outer join clv_by_channel clv on coalesce(af.application_channel, lp.application_channel, am.acquisition_channel) = clv.acquisition_channel
)

select * from final
order by channel_efficiency_score desc