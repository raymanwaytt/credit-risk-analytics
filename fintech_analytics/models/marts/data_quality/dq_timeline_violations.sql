{{
    config(
        materialized='view',
        schema='data_quality',
        tags=['data_quality']
    )
}}

/*
    Business timeline violations:
    application -> decision -> disbursement -> payment / schedule due.
*/

with violations as (

    select
        'decision_before_application' as check_name,
        cast(a.application_id as text) as entity_id,
        'application' as entity_type,
        a.application_timestamp as earlier_event_at,
        d.decision_timestamp as later_event_at,
        'Credit decision timestamp precedes application timestamp' as issue_detail
    from {{ ref('stg_loan_applications') }} a
    inner join {{ ref('stg_credit_decisions') }} d
        on a.application_id = d.application_id
    where d.decision_timestamp < a.application_timestamp

    union all

    select
        'disbursement_before_decision',
        cast(l.loan_id as text),
        'loan',
        d.decision_timestamp,
        l.disbursement_timestamp,
        'Loan disbursement precedes credit decision'
    from {{ ref('stg_loans') }} l
    inner join {{ ref('stg_loan_applications') }} a
        on l.application_id = a.application_id
    inner join {{ ref('stg_credit_decisions') }} d
        on a.application_id = d.application_id
    where l.disbursement_timestamp < d.decision_timestamp

    union all

    select
        'maturity_before_disbursement',
        cast(l.loan_id as text),
        'loan',
        l.disbursement_date::timestamp,
        l.maturity_date::timestamp,
        'Maturity date is on or before disbursement date'
    from {{ ref('stg_loans') }} l
    where l.maturity_date <= l.disbursement_date

    union all

    select
        'payment_before_disbursement',
        cast(p.payment_id as text),
        'payment',
        l.disbursement_timestamp,
        p.payment_timestamp,
        'Payment timestamp precedes loan disbursement'
    from {{ ref('stg_payments') }} p
    inner join {{ ref('stg_loans') }} l
        on p.loan_id = l.loan_id
    where p.payment_timestamp < l.disbursement_timestamp

    union all

    select
        'schedule_due_before_disbursement',
        cast(s.schedule_id as text),
        'schedule',
        l.disbursement_date::timestamp,
        s.due_date::timestamp,
        'Installment due date precedes disbursement date'
    from {{ ref('stg_repayment_schedule') }} s
    inner join {{ ref('stg_loans') }} l
        on s.loan_id = l.loan_id
    where s.due_date < l.disbursement_date
)

select
    check_name,
    entity_id,
    entity_type,
    earlier_event_at,
    later_event_at,
    issue_detail,
    current_timestamp as dbt_checked_at
from violations
