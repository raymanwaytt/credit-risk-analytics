/*
    Successful payments should not materially exceed total expected repayment
    (allows overpayment buffer of 5%).
*/

with payment_totals as (
    select
        loan_id,
        round(sum(payment_amount), 2) as total_paid
    from {{ ref('stg_payments') }}
    where payment_status = 'success'
    group by loan_id
),

loan_totals as (
    select
        loan_id,
        round(total_repayment_amount, 2) as expected_total
    from {{ ref('stg_loans') }}
)

select
    l.loan_id,
    l.expected_total,
    p.total_paid,
    round(p.total_paid * 100.0 / nullif(l.expected_total, 0), 2) as payment_coverage_pct
from loan_totals l
inner join payment_totals p
    on l.loan_id = p.loan_id
where p.total_paid > l.expected_total * 1.05
