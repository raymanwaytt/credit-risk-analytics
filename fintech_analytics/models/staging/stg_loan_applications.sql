with source as (
    select * from {{ source('bronze', 'loan_applications') }}
),

renamed as (
    select
        -- IDs
        cast(application_id as uuid)                 as application_id,
        cast(customer_id as uuid)                     as customer_id,

        -- Application Details
        cast(requested_amount as numeric)            as requested_amount,
        cast(requested_tenure as int)                as requested_tenure_months,
        cast(purpose as varchar)                      as loan_purpose,
        cast(channel as varchar)                      as application_channel,
        cast(status as varchar)                       as application_status,

        -- Timestamps
        cast(applied_at as timestamp) as application_timestamp,
        cast(date(applied_at) as date) as application_date,

        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed