with source as (
    select * from {{ source('bronze', 'loan_applications') }}
),

renamed as (
    select
        -- IDs
        application_id,
        customer_id,
        
        -- Application Details
        requested_amount,
        requested_tenure as requested_tenure_months,
        purpose as loan_purpose,
        channel as application_channel,
        status as application_status,
        
        -- Timestamps
        applied_at as application_timestamp,
        date(applied_at) as application_date,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed