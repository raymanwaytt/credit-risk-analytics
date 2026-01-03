{{
    config(
        materialized='table',
        schema='analytics'
    )
}}

with customers as (
    select * from {{ ref('dim_customer') }}
),

loans as (
    select * from {{ ref('fact_loans') }}
),

-- Calculate revenue per customer
customer_revenue as (
    select
        l.customer_id,
        count(*) as total_loans,
        sum(l.total_interest_amount) as total_interest_revenue,
        sum(l.principal_amount) as total_principal,
        avg(l.total_interest_amount) as avg_interest_per_loan,
        
        -- Time between loans
        case
            when count(*) > 1 then
                (max(l.disbursement_date) - min(l.disbursement_date)) / nullif(count(*) - 1, 0)
            else null
        end as avg_days_between_loans
        
    from loans l
    group by l.customer_id
),

-- Calculate customer metrics
customer_metrics as (
    select
        c.customer_id,
        c.customer_segment,
        c.customer_risk_status,
        c.state,
        c.income_bracket,
        c.customer_created_at,
        c.customer_tenure_days,
        
        cr.total_loans,
        cr.total_interest_revenue,
        cr.total_principal,
        cr.avg_interest_per_loan,
        cr.avg_days_between_loans,
        
        -- Estimated future loans (simple projection)
        case
            when cr.avg_days_between_loans is not null and cr.avg_days_between_loans > 0
            then floor((365 * 3) / cr.avg_days_between_loans)  -- Project 3 years
            else 0
        end as projected_future_loans_3yr,
        
        -- Customer acquisition cost (assumed values - adjust based on channel)
        case
            when c.customer_created_at between '2022-01-01' and '2022-12-31' then 5000
            when c.customer_created_at between '2023-01-01' and '2023-12-31' then 4000
            else 3500
        end as estimated_cac
        
    from customers c
    left join customer_revenue cr on c.customer_id = cr.customer_id
),

-- Calculate CLV
clv_calculation as (
    select
        *,
        
        -- Historical revenue
        total_interest_revenue as historical_revenue,
        
        -- Projected future revenue (simple model)
        case
            when projected_future_loans_3yr > 0
            then projected_future_loans_3yr * avg_interest_per_loan * 0.7  -- 70% retention discount
            else 0
        end as projected_future_revenue,
        
        -- Total CLV (undiscounted)
        total_interest_revenue + 
        case
            when projected_future_loans_3yr > 0
            then projected_future_loans_3yr * avg_interest_per_loan * 0.7
            else 0
        end as total_clv_undiscounted,
        
        -- Apply discount rate (15% annually = 0.85 discount factor per year)
        (total_interest_revenue + 
        case
            when projected_future_loans_3yr > 0
            then projected_future_loans_3yr * avg_interest_per_loan * 0.7 * 0.85  -- Simple discount
            else 0
        end) as total_clv_discounted
        
    from customer_metrics
),

-- Calculate CLV:CAC ratio and segments
final as (
    select
        customer_id,
        customer_segment,
        customer_risk_status,
        state,
        income_bracket,
        customer_tenure_days,
        total_loans,
        total_interest_revenue as historical_revenue,
        projected_future_revenue,
        total_clv_undiscounted,
        total_clv_discounted,
        estimated_cac,
        
        -- CLV:CAC ratio
        round(
            total_clv_discounted::numeric / nullif(estimated_cac::numeric, 0),
            2
        ) as clv_to_cac_ratio,
        
        -- Payback period (months to recover CAC)
        case
            when avg_interest_per_loan > 0
            then round(
                estimated_cac::numeric / nullif(avg_interest_per_loan::numeric, 0) * 
                (avg_days_between_loans::numeric / 30.0::numeric),
                1
            )
            else null
        end as cac_payback_period_months,
        
        -- Value segmentation
        case
            when total_clv_discounted >= 50000 then 'High Value (50k+)'
            when total_clv_discounted >= 20000 then 'Medium Value (20k-50k)'
            when total_clv_discounted >= 5000 then 'Low Value (5k-20k)'
            else 'Minimal Value (<5k)'
        end as clv_segment,
        
        -- Profitability flag
        case
            when total_clv_discounted > estimated_cac then 'Profitable'
            when total_clv_discounted > estimated_cac * 0.5 then 'Marginal'
            else 'Unprofitable'
        end as profitability_status,
        
        avg_days_between_loans,
        projected_future_loans_3yr,
        
        current_timestamp as dbt_updated_at
        
    from clv_calculation
)

select * from final
order by total_clv_discounted desc