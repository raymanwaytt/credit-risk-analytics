with source as (
    select * 
    from {{ source('bronze', 'credit_decisions') }}
),

renamed as (
    select
        -- IDs
        cast(decision_id as uuid)            as decision_id,
        cast(application_id as uuid)         as application_id,

        -- Decision Details
        cast(decision as varchar)            as decision,
        cast(model_score as numeric)         as credit_score,
        cast(risk_band as varchar)           as risk_band,

        case
            when reason_codes is null or reason_codes = '[]' then null
            else replace(reason_codes, '''', '"')::jsonb
        end                                  as reason_codes,

        cast(model_version as varchar)       as model_version,

        -- Timestamps
        cast(decision_at as timestamp)       as decision_timestamp,
        cast(date(decision_at) as date)      as decision_date,

        -- Metadata
        current_timestamp                    as dbt_loaded_at
    from source
)

select * from renamed