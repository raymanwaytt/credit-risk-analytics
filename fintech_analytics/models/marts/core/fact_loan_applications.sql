{{
    config(
        materialized='table',
        schema='core'
    )
}}

with applications as (
    select * from {{ ref('stg_loan_applications') }}
),

decisions as (
    select * from {{ ref('stg_credit_decisions') }}
),

customers as (
    select * from {{ ref('dim_customer') }}
),

dates as (
    select * from {{ ref('dim_date') }}
),

final as (
    select
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(['a.application_id']) }} as application_key,
        
        -- Foreign keys
        c.customer_key,
        d_app.date_key as application_date_key,
        d_dec.date_key as decision_date_key,
        
        -- Natural keys
        a.application_id,
        a.customer_id,
        
        -- Dates
        a.application_timestamp,
        a.application_date,
        dec.decision_timestamp,
        dec.decision_date,
        
        -- Application details
        a.requested_amount,
        a.requested_tenure_months,
        a.loan_purpose,
        a.application_channel,
        a.application_status,
        
        -- Decision details
        dec.decision,
        dec.credit_score,
        dec.risk_band,
        dec.model_version,
        dec.reason_codes,
        
        -- Calculated measures
        extract(epoch from (dec.decision_timestamp - a.application_timestamp)) / 60 as decision_time_minutes,
        
        case when a.application_status = 'approved' then 1 else 0 end as is_approved,
        case when a.application_status = 'rejected' then 1 else 0 end as is_rejected,
        
        -- Metadata
        current_timestamp as dbt_updated_at
        
    from applications a
    left join decisions dec on a.application_id = dec.application_id
    left join customers c on a.customer_id = c.customer_id
    left join dates d_app on a.application_date = d_app.date_actual
    left join dates d_dec on dec.decision_date = d_dec.date_actual
)

select * from final