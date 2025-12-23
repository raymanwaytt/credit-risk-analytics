with source as (
    select * from {{ source('bronze', 'credit_decisions') }}
),

renamed as (
    select
        -- IDs
        decision_id,
        application_id,
        
        -- Decision Details
        decision,
        model_score as credit_score,
        risk_band,
        reason_codes,
        model_version,
        
        -- Timestamps
        decision_at as decision_timestamp,
        date(decision_at) as decision_date,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed