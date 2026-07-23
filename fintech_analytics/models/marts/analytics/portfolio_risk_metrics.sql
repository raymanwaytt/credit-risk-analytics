{{
    config(
        materialized='table',
        schema='analytics'
    )
}}

with loans as (
    select * from {{ ref('fact_loans') }}
),

customers as (
    select * from {{ ref('dim_customer') }}
),

-- Current portfolio snapshot
current_portfolio as (
    select
        loan_status,
        delinquency_bucket,
        risk_band,
        loan_size_category,
        tenure_category,
        disbursement_quarter,
        application_channel,
        
        count(*) as loan_count,
        sum(principal_amount) as total_principal,
        sum(outstanding_balance) as total_outstanding,
        sum(total_amount_paid) as total_repaid,
        
        sum(case when is_dpd_30_plus = 1 then outstanding_balance else 0 end) as balance_dpd_30_plus,
        sum(case when is_dpd_60_plus = 1 then outstanding_balance else 0 end) as balance_dpd_60_plus,
        sum(case when is_dpd_90_plus = 1 then outstanding_balance else 0 end) as balance_dpd_90_plus
        
    from loans
    group by 
        loan_status,
        delinquency_bucket,
        risk_band,
        loan_size_category,
        tenure_category,
        disbursement_quarter,
        application_channel
),

-- Overall portfolio metrics
overall_metrics as (
    select
        'Total Portfolio' as metric_segment,
        'All' as segment_value,
        
        count(*) as total_loans,
        count(distinct customer_id) as total_customers,
        sum(principal_amount) as total_principal_disbursed,
        sum(outstanding_balance) as total_outstanding_balance,
        sum(total_amount_paid) as total_amount_repaid,
        
        -- Portfolio at Risk calculations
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
        
        -- Delinquency rates (by count)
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
        
        -- Average metrics
        round(avg(principal_amount), 2) as avg_loan_size,
        round(avg(outstanding_balance), 2) as avg_outstanding_balance,
        round(avg(max_days_past_due), 2) as avg_days_past_due
        
    from loans
),

-- Risk band breakdown
risk_band_metrics as (
    select
        'By Risk Band' as metric_segment,
        risk_band as segment_value,
        
        count(*) as total_loans,
        count(distinct customer_id) as total_customers,
        sum(principal_amount) as total_principal_disbursed,
        sum(outstanding_balance) as total_outstanding_balance,
        sum(total_amount_paid) as total_amount_repaid,
        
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
        
        round(avg(principal_amount), 2) as avg_loan_size,
        round(avg(outstanding_balance), 2) as avg_outstanding_balance,
        round(avg(max_days_past_due), 2) as avg_days_past_due
        
    from loans
    group by risk_band
),

-- Channel breakdown
channel_metrics as (
    select
        'By Channel' as metric_segment,
        application_channel as segment_value,
        
        count(*) as total_loans,
        count(distinct customer_id) as total_customers,
        sum(principal_amount) as total_principal_disbursed,
        sum(outstanding_balance) as total_outstanding_balance,
        sum(total_amount_paid) as total_amount_repaid,
        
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
        
        round(avg(principal_amount), 2) as avg_loan_size,
        round(avg(outstanding_balance), 2) as avg_outstanding_balance,
        round(avg(max_days_past_due), 2) as avg_days_past_due
        
    from loans
    group by application_channel
),

-- Loan size breakdown
size_metrics as (
    select
        'By Loan Size' as metric_segment,
        loan_size_category as segment_value,
        
        count(*) as total_loans,
        count(distinct customer_id) as total_customers,
        sum(principal_amount) as total_principal_disbursed,
        sum(outstanding_balance) as total_outstanding_balance,
        sum(total_amount_paid) as total_amount_repaid,
        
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
        
        round(avg(principal_amount), 2) as avg_loan_size,
        round(avg(outstanding_balance), 2) as avg_outstanding_balance,
        round(avg(max_days_past_due), 2) as avg_days_past_due
        
    from loans
    group by loan_size_category
),

-- Concentration risk - Top 10 customers
concentration_risk as (
    select
        'Concentration Risk' as metric_segment,
        'Top 10 Customers' as segment_value,
        
        10 as total_loans,
        10 as total_customers,
        sum(total_outstanding) as total_principal_disbursed,
        sum(total_outstanding) as total_outstanding_balance,
        null::numeric as total_amount_repaid,
        null::numeric as par_30,
        null::numeric as par_60,
        null::numeric as par_90,
        null::numeric as dpd_30_plus_rate,
        null::numeric as dpd_60_plus_rate,
        null::numeric as dpd_90_plus_rate,
        null::numeric as avg_loan_size,
        null::numeric as avg_outstanding_balance,
        null::numeric as avg_days_past_due
        
    from (
        select customer_id, sum(outstanding_balance) as total_outstanding
        from loans
        group by customer_id
        order by total_outstanding desc
        limit 10
    ) top_customers
),

-- Union all segments
final as (
    select * from overall_metrics
    union all
    select * from risk_band_metrics
    union all
    select * from channel_metrics
    union all
    select * from size_metrics
    union all
    select * from concentration_risk
)

select 
    *,
    current_timestamp as dbt_updated_at
from final