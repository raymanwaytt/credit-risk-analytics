{{
    config(
        materialized='view',
        schema='data_quality',
        tags=['data_quality']
    )
}}

/*
    Orphan / referential integrity exceptions across key relationships.
    Empty result set means no orphan issues found for that check.
*/

with orphan_checks as (

    select
        'loan_applications.customer_id' as check_name,
        'loan_applications' as child_table,
        'customers' as parent_table,
        cast(a.application_id as text) as record_id,
        cast(a.customer_id as text) as orphan_key,
        'Application references missing customer' as issue_detail
    from {{ ref('stg_loan_applications') }} a
    left join {{ ref('stg_customers') }} c
        on a.customer_id = c.customer_id
    where c.customer_id is null

    union all

    select
        'credit_decisions.application_id',
        'credit_decisions',
        'loan_applications',
        cast(d.decision_id as text),
        cast(d.application_id as text),
        'Decision references missing application'
    from {{ ref('stg_credit_decisions') }} d
    left join {{ ref('stg_loan_applications') }} a
        on d.application_id = a.application_id
    where a.application_id is null

    union all

    select
        'loans.application_id',
        'loans',
        'loan_applications',
        cast(l.loan_id as text),
        cast(l.application_id as text),
        'Loan references missing application'
    from {{ ref('stg_loans') }} l
    left join {{ ref('stg_loan_applications') }} a
        on l.application_id = a.application_id
    where a.application_id is null

    union all

    select
        'loans.customer_id',
        'loans',
        'customers',
        cast(l.loan_id as text),
        cast(l.customer_id as text),
        'Loan references missing customer'
    from {{ ref('stg_loans') }} l
    left join {{ ref('stg_customers') }} c
        on l.customer_id = c.customer_id
    where c.customer_id is null

    union all

    select
        'payments.loan_id',
        'payments',
        'loans',
        cast(p.payment_id as text),
        cast(p.loan_id as text),
        'Payment references missing loan'
    from {{ ref('stg_payments') }} p
    left join {{ ref('stg_loans') }} l
        on p.loan_id = l.loan_id
    where l.loan_id is null

    union all

    select
        'repayment_schedule.loan_id',
        'repayment_schedule',
        'loans',
        cast(s.schedule_id as text),
        cast(s.loan_id as text),
        'Schedule references missing loan'
    from {{ ref('stg_repayment_schedule') }} s
    left join {{ ref('stg_loans') }} l
        on s.loan_id = l.loan_id
    where l.loan_id is null

    union all

    select
        'ledger_entries.loan_id',
        'ledger_entries',
        'loans',
        cast(e.entry_id as text),
        cast(e.loan_id as text),
        'Ledger entry references missing loan'
    from {{ ref('stg_ledger_entries') }} e
    left join {{ ref('stg_loans') }} l
        on e.loan_id = l.loan_id
    where l.loan_id is null

    union all

    select
        'customer_profiles.customer_id',
        'customer_profiles',
        'customers',
        cast(p.customer_id as text),
        cast(p.customer_id as text),
        'Profile references missing customer'
    from {{ ref('stg_customer_profiles') }} p
    left join {{ ref('stg_customers') }} c
        on p.customer_id = c.customer_id
    where c.customer_id is null
)

select
    check_name,
    child_table,
    parent_table,
    record_id,
    orphan_key,
    issue_detail,
    current_timestamp as dbt_checked_at
from orphan_checks
