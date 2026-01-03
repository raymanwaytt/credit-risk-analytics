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

-- Define customer acquisition cohorts
customer_cohorts as (
    select
        c.customer_id,
        c.customer_created_at,
        date_trunc('month', c.customer_created_at)::date as cohort_month,
        to_char(c.customer_created_at, 'YYYY-"Q"Q') as cohort_quarter,
        extract(year from c.customer_created_at) as cohort_year,
        c.total_loans,
        c.total_principal_borrowed,
        c.total_repaid,
        c.customer_status,
        c.customer_segment
        
    from customers c
),

-- Get loan activity by customer and period
loan_activity as (
    select
        l.customer_id,
        date_trunc('month', l.disbursement_date)::date as activity_month,
        count(*) as loans_in_month,
        sum(l.principal_amount) as principal_in_month
        
    from loans l
    group by l.customer_id, date_trunc('month', l.disbursement_date)::date
),

-- Calculate months since acquisition
cohort_activity as (
    select
        c.cohort_month,
        c.cohort_quarter,
        c.cohort_year,
        la.activity_month,
        
        -- Calculate month index
        extract(year from age(la.activity_month, c.cohort_month)) * 12 +
        extract(month from age(la.activity_month, c.cohort_month)) as months_since_acquisition,
        
        count(distinct la.customer_id) as active_customers,
        sum(la.loans_in_month) as total_loans,
        sum(la.principal_in_month) as total_principal
        
    from customer_cohorts c
    inner join loan_activity la on c.customer_id = la.customer_id
    group by c.cohort_month, c.cohort_quarter, c.cohort_year, la.activity_month
),

-- Calculate cohort sizes
cohort_sizes as (
    select
        cohort_month,
        cohort_quarter,
        cohort_year,
        count(distinct customer_id) as cohort_size,
        sum(total_principal_borrowed) as cohort_total_borrowed
        
    from customer_cohorts
    group by cohort_month, cohort_quarter, cohort_year
),

-- Combine and calculate retention rates
retention_metrics as (
    select
        ca.cohort_month,
        ca.cohort_quarter,
        ca.cohort_year,
        ca.months_since_acquisition,
        cs.cohort_size,
        cs.cohort_total_borrowed,
        ca.active_customers,
        ca.total_loans,
        ca.total_principal,
        
        -- Retention rate
        round(
            ca.active_customers * 100.0 / nullif(cs.cohort_size, 0),
            2
        ) as retention_rate,
        
        -- Average loans per active customer
        round(
            ca.total_loans::numeric / nullif(ca.active_customers, 0),
            2
        ) as avg_loans_per_active_customer,
        
        -- Average principal per active customer
        round(
            ca.total_principal / nullif(ca.active_customers, 0),
            2
        ) as avg_principal_per_active_customer
        
    from cohort_activity ca
    left join cohort_sizes cs 
        on ca.cohort_month = cs.cohort_month
),

-- Calculate repeat borrowing rates
repeat_borrowing as (
    select
        cohort_month,
        cohort_quarter,
        cohort_year,
        
        sum(case when total_loans >= 1 then 1 else 0 end) as customers_with_1_plus_loans,
        sum(case when total_loans >= 2 then 1 else 0 end) as customers_with_2_plus_loans,
        sum(case when total_loans >= 3 then 1 else 0 end) as customers_with_3_plus_loans,
        sum(case when total_loans >= 4 then 1 else 0 end) as customers_with_4_plus_loans,
        
        count(distinct customer_id) as total_customers,
        
        round(
            sum(case when total_loans >= 2 then 1 else 0 end) * 100.0 / 
            nullif(count(distinct customer_id), 0),
            2
        ) as repeat_borrower_rate
        
    from customer_cohorts
    group by cohort_month, cohort_quarter, cohort_year
),

final as (
    select
        rm.*,
        rb.repeat_borrower_rate,
        rb.customers_with_1_plus_loans,
        rb.customers_with_2_plus_loans,
        rb.customers_with_3_plus_loans,
        rb.customers_with_4_plus_loans,
        
        -- Cohort maturity
        case
            when rm.months_since_acquisition >= 18 then 'Mature (18+ months)'
            when rm.months_since_acquisition >= 12 then 'Maturing (12-18 months)'
            when rm.months_since_acquisition >= 6 then 'Growing (6-12 months)'
            else 'New (0-6 months)'
        end as cohort_maturity_stage,
        
        current_timestamp as dbt_updated_at
        
    from retention_metrics rm
    left join repeat_borrowing rb 
        on rm.cohort_month = rb.cohort_month
)

select * from final
order by cohort_month, months_since_acquisition