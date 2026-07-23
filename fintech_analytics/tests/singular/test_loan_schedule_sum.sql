/*
    Schedule principal + interest should reconcile to loan total repayment
    within a 1.00 currency-unit tolerance (rounding).
*/

with schedule_totals as (
    select
        loan_id,
        round(sum(principal_due + interest_due), 2) as schedule_total_due
    from {{ ref('stg_repayment_schedule') }}
    group by loan_id
),

loan_totals as (
    select
        loan_id,
        round(total_repayment_amount, 2) as loan_total_repayment
    from {{ ref('stg_loans') }}
)

select
    l.loan_id,
    l.loan_total_repayment,
    s.schedule_total_due,
    abs(l.loan_total_repayment - s.schedule_total_due) as absolute_variance
from loan_totals l
inner join schedule_totals s
    on l.loan_id = s.loan_id
where abs(l.loan_total_repayment - s.schedule_total_due) > 1.00
