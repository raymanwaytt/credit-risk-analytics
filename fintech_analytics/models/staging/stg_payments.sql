with source as (
    select * from {{ source('bronze', 'payments') }}
),

renamed as (
    select
        -- IDs
        payment_id,
        loan_id,
        
        -- Payment Details
        amount as payment_amount,
        channel as payment_channel,
        status as payment_status,
        reference as payment_reference,
        
        -- Timestamps
        paid_at as payment_timestamp,
        date(paid_at) as payment_date,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed