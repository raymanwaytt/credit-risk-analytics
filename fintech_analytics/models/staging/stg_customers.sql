{{
    config(
        materialized='view'
    )
}}

with source as (
    select * from {{ source('bronze', 'customers') }}
),

renamed as (
    select
        -- IDs
        customer_id,
        
        -- Attributes
        phone_number,
        email,
        bvn,
        kyc_level,
        status as customer_status,
        
        -- Timestamps
        created_at as customer_created_at,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed