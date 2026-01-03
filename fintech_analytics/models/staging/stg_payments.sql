with source as (
    select * from {{ source('bronze', 'payments') }}
),

renamed as (
    select
        -- IDs
        cast(payment_id as uuid)                       as payment_id,
        cast(loan_id as uuid)                           as loan_id,

        -- Payment Details
        cast(amount as numeric)                         as payment_amount,
        cast(channel as varchar)                        as payment_channel,
        cast(status as varchar)                         as payment_status,
        cast(reference as varchar)                      as payment_reference,
        
        -- Timestamps
        cast(paid_at as timestamp) as payment_timestamp,
        cast(date(paid_at) as date) as payment_date,

        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed