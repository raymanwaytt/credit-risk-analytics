{{
    config(
        materialized='view',
        schema='data_quality',
        tags=['data_quality']
    )
}}

with orphan_summary as (
    select
        'orphaned_records' as dq_domain,
        check_name as metric_name,
        count(*) as failure_count
    from {{ ref('dq_orphaned_records') }}
    group by check_name
),

timeline_summary as (
    select
        'timeline_violations' as dq_domain,
        check_name as metric_name,
        count(*) as failure_count
    from {{ ref('dq_timeline_violations') }}
    group by check_name
),

reconciliation_summary as (
    select
        'reconciliation' as dq_domain,
        'payment_ledger_variance' as metric_name,
        count(*) as failure_count
    from {{ ref('int_loan_performance_metrics') }}
    where not is_payment_ledger_reconciled
),

volume_checks as (
    select 'volume' as dq_domain, 'customers' as metric_name, count(*) as failure_count
    from {{ ref('stg_customers') }}
    union all
    select 'volume', 'loans', count(*) from {{ ref('stg_loans') }}
    union all
    select 'volume', 'payments', count(*) from {{ ref('stg_payments') }}
    union all
    select 'volume', 'repayment_schedule', count(*) from {{ ref('stg_repayment_schedule') }}
),

combined as (
    select * from orphan_summary
    union all
    select * from timeline_summary
    union all
    select * from reconciliation_summary
    union all
    select
        dq_domain,
        metric_name,
        -- volume rows store counts as informational metrics, not failures
        failure_count
    from volume_checks
),

final as (
    select
        dq_domain,
        metric_name,
        failure_count,
        case
            when dq_domain = 'volume' then 'info'
            when failure_count = 0 then 'pass'
            when failure_count <= 10 then 'warn'
            else 'fail'
        end as dq_status,
        case
            when dq_domain = 'volume' then 'Row counts for pipeline observability'
            when dq_domain = 'orphaned_records' then 'Referential integrity exceptions'
            when dq_domain = 'timeline_violations' then 'Chronology / business-order exceptions'
            when dq_domain = 'reconciliation' then 'Payment vs ledger reconciliation exceptions'
        end as metric_description,
        current_timestamp as dbt_checked_at
    from combined
)

select * from final
order by
    case dq_status
        when 'fail' then 1
        when 'warn' then 2
        when 'pass' then 3
        else 4
    end,
    dq_domain,
    metric_name
