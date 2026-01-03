{{
    config(
        materialized='table',
        schema='analytics'
    )
}}

with loans as (
    select * from {{ ref('fact_loans') }}
),

dates as (
    select * from {{ ref('dim_date') }}
),

-- Create vintage cohorts
vintage_cohorts as (
    select
        loan_id,
        customer_id,
        disbursement_date,
        disbursement_month,
        disbursement_quarter,
        disbursement_year,
        principal_amount,
        total_repayment_amount,
        outstanding_balance,
        loan_status,
        delinquency_bucket,
        max_days_past_due,
        is_dpd_30_plus,
        is_dpd_60_plus,
        is_dpd_90_plus,
        loan_age_days,
        
        -- Calculate Month on Book (MOB)
        floor(loan_age_days / 30.0)::int as months_on_book
        
    from loans
),

-- Aggregate by vintage and MOB
vintage_performance as (
    select
        disbursement_month as vintage_month,
        disbursement_quarter as vintage_quarter,
        disbursement_year as vintage_year,
        months_on_book,
        
        -- Portfolio counts
        count(distinct loan_id) as total_loans,
        count(distinct customer_id) as total_customers,
        
        -- Portfolio amounts
        sum(principal_amount) as total_principal_disbursed,
        sum(outstanding_balance) as total_outstanding_balance,
        
        -- Repayment metrics
        avg(outstanding_balance * 100.0 / nullif(principal_amount, 0)) as avg_outstanding_pct,
        
        -- Delinquency metrics
        sum(case when is_dpd_30_plus = 1 then 1 else 0 end) as loans_dpd_30_plus,
        sum(case when is_dpd_60_plus = 1 then 1 else 0 end) as loans_dpd_60_plus,
        sum(case when is_dpd_90_plus = 1 then 1 else 0 end) as loans_dpd_90_plus,
        
        sum(case when is_dpd_30_plus = 1 then outstanding_balance else 0 end) as balance_dpd_30_plus,
        sum(case when is_dpd_60_plus = 1 then outstanding_balance else 0 end) as balance_dpd_60_plus,
        sum(case when is_dpd_90_plus = 1 then outstanding_balance else 0 end) as balance_dpd_90_plus,
        
        -- Delinquency rates
        round(
            sum(case when is_dpd_30_plus = 1 then 1 else 0 end) * 100.0 / 
            nullif(count(*), 0), 
            2
        ) as dpd_30_plus_rate,
        
        round(
            sum(case when is_dpd_60_plus = 1 then 1 else 0 end) * 100.0 / 
            nullif(count(*), 0), 
            2
        ) as dpd_60_plus_rate,
        
        round(
            sum(case when is_dpd_90_plus = 1 then 1 else 0 end) * 100.0 / 
            nullif(count(*), 0), 
            2
        ) as dpd_90_plus_rate,
        
        -- Portfolio at Risk (PAR)
        round(
            sum(case when is_dpd_30_plus = 1 then outstanding_balance else 0 end) * 100.0 / 
            nullif(sum(outstanding_balance), 0), 
            2
        ) as par_30,
        
        round(
            sum(case when is_dpd_60_plus = 1 then outstanding_balance else 0 end) * 100.0 / 
            nullif(sum(outstanding_balance), 0), 
            2
        ) as par_60,
        
        round(
            sum(case when is_dpd_90_plus = 1 then outstanding_balance else 0 end) * 100.0 / 
            nullif(sum(outstanding_balance), 0), 
            2
        ) as par_90,
        
        -- Average DPD
        avg(max_days_past_due) as avg_days_past_due,
        max(max_days_past_due) as max_days_past_due_in_vintage,
        
        -- Status distribution
        sum(case when loan_status = 'active' then 1 else 0 end) as active_loans,
        sum(case when loan_status = 'closed' then 1 else 0 end) as closed_loans,
        sum(case when loan_status = 'defaulted' then 1 else 0 end) as defaulted_loans
        
    from vintage_cohorts
    group by 
        disbursement_month,
        disbursement_quarter,
        disbursement_year,
        months_on_book
),

-- Calculate cumulative metrics
vintage_cumulative as (
    select
        *,
        
        -- Cumulative delinquency (loans that have EVER been DPD 30+)
        max(dpd_30_plus_rate) over (
            partition by vintage_month 
            order by months_on_book 
            rows between unbounded preceding and current row
        ) as cumulative_dpd_30_plus_rate,
        
        max(dpd_60_plus_rate) over (
            partition by vintage_month 
            order by months_on_book 
            rows between unbounded preceding and current row
        ) as cumulative_dpd_60_plus_rate,
        
        max(dpd_90_plus_rate) over (
            partition by vintage_month 
            order by months_on_book 
            rows between unbounded preceding and current row
        ) as cumulative_dpd_90_plus_rate,
        
        -- Vintage maturity indicator
        case
            when months_on_book >= 12 then 'Mature'
            when months_on_book >= 6 then 'Maturing'
            else 'Early'
        end as vintage_maturity_stage
        
    from vintage_performance
),

final as (
    select
        vintage_month,
        vintage_quarter,
        vintage_year,
        months_on_book,
        vintage_maturity_stage,
        
        -- Volume metrics
        total_loans,
        total_customers,
        total_principal_disbursed,
        total_outstanding_balance,
        avg_outstanding_pct,
        
        -- Delinquency counts
        loans_dpd_30_plus,
        loans_dpd_60_plus,
        loans_dpd_90_plus,
        
        -- Delinquency balances
        balance_dpd_30_plus,
        balance_dpd_60_plus,
        balance_dpd_90_plus,
        
        -- Delinquency rates (point-in-time)
        dpd_30_plus_rate,
        dpd_60_plus_rate,
        dpd_90_plus_rate,
        
        -- Portfolio at Risk
        par_30,
        par_60,
        par_90,
        
        -- Cumulative delinquency rates
        cumulative_dpd_30_plus_rate,
        cumulative_dpd_60_plus_rate,
        cumulative_dpd_90_plus_rate,
        
        -- DPD metrics
        avg_days_past_due,
        max_days_past_due_in_vintage,
        
        -- Status counts
        active_loans,
        closed_loans,
        defaulted_loans,
        
        -- Metadata
        current_timestamp as dbt_updated_at
        
    from vintage_cumulative
)

select * from final
order by vintage_month, months_on_book