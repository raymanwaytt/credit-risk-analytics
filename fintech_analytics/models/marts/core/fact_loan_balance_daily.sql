{{
    config(
        materialized='table',
        schema='core',
        tags=['core', 'mart', 'risk']
    )
}}

/*
    Daily loan balance and DPD fact.
    Grain: one row per loan_id × as_of_date from disbursement through
    least(current_date, maturity_date + 30 days).
*/

with loans as (
    select
        loan_id,
        customer_id,
        application_id,
        principal_amount,
        total_repayment_amount,
        tenure_months,
        loan_status,
        disbursement_date,
        maturity_date
    from {{ ref('stg_loans') }}
),

dates as (
    select
        date_actual,
        date_key
    from {{ ref('dim_date') }}
),

loan_dates as (
    select
        l.loan_id,
        l.customer_id,
        l.application_id,
        l.principal_amount,
        l.total_repayment_amount,
        l.tenure_months,
        l.loan_status,
        l.disbursement_date,
        l.maturity_date,
        d.date_actual as as_of_date,
        d.date_key as as_of_date_key
    from loans l
    inner join dates d
        on d.date_actual >= l.disbursement_date
        and d.date_actual <= least(
            current_date,
            (l.maturity_date + interval '30 days')::date
        )
),

schedule_due as (
    select
        loan_id,
        due_date,
        sum(total_due) as due_amount
    from {{ ref('stg_repayment_schedule') }}
    group by loan_id, due_date
),

schedule_running as (
    select
        loan_id,
        due_date,
        due_amount,
        sum(due_amount) over (
            partition by loan_id
            order by due_date
            rows between unbounded preceding and current row
        ) as running_due
    from schedule_due
),

payments_daily as (
    select
        loan_id,
        payment_date,
        sum(payment_amount) as paid_amount
    from {{ ref('stg_payments') }}
    where payment_status = 'success'
    group by loan_id, payment_date
),

cumulative_due as (
    select
        ld.loan_id,
        ld.as_of_date,
        coalesce(sum(sd.due_amount), 0) as cumulative_amount_due
    from loan_dates ld
    left join schedule_due sd
        on ld.loan_id = sd.loan_id
        and sd.due_date <= ld.as_of_date
    group by ld.loan_id, ld.as_of_date
),

cumulative_paid as (
    select
        ld.loan_id,
        ld.as_of_date,
        coalesce(sum(pd.paid_amount), 0) as cumulative_amount_paid
    from loan_dates ld
    left join payments_daily pd
        on ld.loan_id = pd.loan_id
        and pd.payment_date <= ld.as_of_date
    group by ld.loan_id, ld.as_of_date
),

oldest_unpaid as (
    select
        ld.loan_id,
        ld.as_of_date,
        min(sr.due_date) as oldest_unpaid_due_date
    from loan_dates ld
    inner join cumulative_paid cp
        on ld.loan_id = cp.loan_id
        and ld.as_of_date = cp.as_of_date
    inner join schedule_running sr
        on ld.loan_id = sr.loan_id
        and sr.due_date <= ld.as_of_date
        and sr.running_due > cp.cumulative_amount_paid
    group by ld.loan_id, ld.as_of_date
),

dim_loans as (
    select
        loan_id,
        loan_key,
        customer_key
    from {{ ref('dim_loan') }}
),

enriched as (
    select
        ld.loan_id,
        ld.customer_id,
        ld.application_id,
        ld.principal_amount,
        ld.total_repayment_amount,
        ld.tenure_months,
        ld.loan_status,
        ld.disbursement_date,
        ld.maturity_date,
        ld.as_of_date,
        ld.as_of_date_key,
        cd.cumulative_amount_due,
        cp.cumulative_amount_paid,
        greatest(cd.cumulative_amount_due - cp.cumulative_amount_paid, 0) as outstanding_balance,
        ou.oldest_unpaid_due_date,
        case
            when ou.oldest_unpaid_due_date is null then 0
            else {{ calculate_days_past_due('ou.oldest_unpaid_due_date', 'ld.as_of_date') }}
        end as days_past_due
    from loan_dates ld
    left join cumulative_due cd
        on ld.loan_id = cd.loan_id
        and ld.as_of_date = cd.as_of_date
    left join cumulative_paid cp
        on ld.loan_id = cp.loan_id
        and ld.as_of_date = cp.as_of_date
    left join oldest_unpaid ou
        on ld.loan_id = ou.loan_id
        and ld.as_of_date = ou.as_of_date
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key(['e.loan_id', 'e.as_of_date']) }} as loan_balance_daily_key,

        dl.loan_key,
        dl.customer_key,
        e.as_of_date_key,

        e.loan_id,
        e.customer_id,
        e.application_id,
        e.as_of_date,
        e.disbursement_date,
        e.maturity_date,
        e.loan_status,
        e.principal_amount,
        e.total_repayment_amount,
        e.tenure_months,

        (e.as_of_date - e.disbursement_date)::int as days_on_book,
        floor((e.as_of_date - e.disbursement_date) / 30.0)::int as months_on_book,

        e.cumulative_amount_due,
        e.cumulative_amount_paid,
        e.outstanding_balance,

        round(
            e.outstanding_balance * 100.0 / nullif(e.total_repayment_amount, 0),
            2
        ) as outstanding_pct_of_total,

        e.oldest_unpaid_due_date,
        e.days_past_due,
        {{ delinquency_bucket('e.days_past_due') }} as delinquency_bucket,

        case when e.days_past_due > 30 then 1 else 0 end as is_dpd_30_plus,
        case when e.days_past_due > 60 then 1 else 0 end as is_dpd_60_plus,
        case when e.days_past_due > 90 then 1 else 0 end as is_dpd_90_plus,

        case when e.as_of_date = current_date then true else false end as is_current_as_of,

        current_timestamp as dbt_updated_at

    from enriched e
    left join dim_loans dl
        on e.loan_id = dl.loan_id
)

select * from final
