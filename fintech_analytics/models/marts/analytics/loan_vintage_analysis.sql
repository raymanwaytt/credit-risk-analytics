{{
    config(
        materialized='table',
        schema='analytics'
    )
}}

/*
    Vintage analysis from daily balances.
    Each loan contributes to every months-on-book bucket it reaches,
    using point-in-time outstanding balance and DPD at that MOB.
*/

with loans as (
    select
        loan_id,
        customer_id,
        disbursement_date,
        {{ get_vintage_cohort('disbursement_date', 'month') }} as vintage_month,
        {{ get_vintage_cohort('disbursement_date', 'quarter') }} as vintage_quarter,
        {{ get_vintage_cohort('disbursement_date', 'year') }} as vintage_year,
        principal_amount,
        total_repayment_amount,
        loan_status
    from {{ ref('dim_loan') }}
),

daily as (
    select
        loan_id,
        as_of_date,
        months_on_book,
        outstanding_balance,
        days_past_due,
        is_dpd_30_plus,
        is_dpd_60_plus,
        is_dpd_90_plus,
        loan_status as status_as_of
    from {{ ref('fact_loan_balance_daily') }}
),

-- Pick one representative as-of row per loan × MOB (month anniversary / last day in bucket)
mob_points as (
    select
        d.*,
        row_number() over (
            partition by d.loan_id, d.months_on_book
            order by d.as_of_date desc
        ) as rn
    from daily d
),

vintage_cohorts as (
    select
        l.loan_id,
        l.customer_id,
        l.disbursement_date,
        l.vintage_month,
        l.vintage_quarter,
        l.vintage_year,
        l.principal_amount,
        l.total_repayment_amount,
        l.loan_status,
        m.months_on_book,
        m.as_of_date,
        m.outstanding_balance,
        m.days_past_due,
        m.is_dpd_30_plus,
        m.is_dpd_60_plus,
        m.is_dpd_90_plus
    from loans l
    inner join mob_points m
        on l.loan_id = m.loan_id
    where m.rn = 1
),

vintage_performance as (
    select
        vintage_month,
        vintage_quarter,
        vintage_year,
        months_on_book,

        count(distinct loan_id) as total_loans,
        count(distinct customer_id) as total_customers,

        sum(principal_amount) as total_principal_disbursed,
        sum(outstanding_balance) as total_outstanding_balance,

        avg(outstanding_balance * 100.0 / nullif(principal_amount, 0)) as avg_outstanding_pct,

        sum(case when is_dpd_30_plus = 1 then 1 else 0 end) as loans_dpd_30_plus,
        sum(case when is_dpd_60_plus = 1 then 1 else 0 end) as loans_dpd_60_plus,
        sum(case when is_dpd_90_plus = 1 then 1 else 0 end) as loans_dpd_90_plus,

        sum(case when is_dpd_30_plus = 1 then outstanding_balance else 0 end) as balance_dpd_30_plus,
        sum(case when is_dpd_60_plus = 1 then outstanding_balance else 0 end) as balance_dpd_60_plus,
        sum(case when is_dpd_90_plus = 1 then outstanding_balance else 0 end) as balance_dpd_90_plus,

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

        avg(days_past_due) as avg_days_past_due,
        max(days_past_due) as max_days_past_due_in_vintage,

        sum(case when loan_status = 'active' then 1 else 0 end) as active_loans,
        sum(case when loan_status = 'closed' then 1 else 0 end) as closed_loans,
        sum(case when loan_status = 'defaulted' then 1 else 0 end) as defaulted_loans

    from vintage_cohorts
    group by
        vintage_month,
        vintage_quarter,
        vintage_year,
        months_on_book
),

vintage_cumulative as (
    select
        *,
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
        total_loans,
        total_customers,
        total_principal_disbursed,
        total_outstanding_balance,
        avg_outstanding_pct,
        loans_dpd_30_plus,
        loans_dpd_60_plus,
        loans_dpd_90_plus,
        balance_dpd_30_plus,
        balance_dpd_60_plus,
        balance_dpd_90_plus,
        dpd_30_plus_rate,
        dpd_60_plus_rate,
        dpd_90_plus_rate,
        par_30,
        par_60,
        par_90,
        cumulative_dpd_30_plus_rate,
        cumulative_dpd_60_plus_rate,
        cumulative_dpd_90_plus_rate,
        avg_days_past_due,
        max_days_past_due_in_vintage,
        active_loans,
        closed_loans,
        defaulted_loans,
        current_timestamp as dbt_updated_at
    from vintage_cumulative
)

select * from final
order by vintage_month, months_on_book
