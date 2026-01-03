{{ config(materialized='view') }}

with source as (
    select * 
    from {{ source('bronze', 'customers') }}
),

typed as (
    select
        -- IDs
        cast(customer_id as uuid)                 as customer_id,

        -- Attributes
        cast(phone_number as varchar)             as phone_number,
        cast(email as varchar)                    as email,
        cast(bvn as varchar)                      as bvn,
        cast(kyc_level as smallint)               as kyc_level,
        cast(status as varchar)                   as customer_status,

        -- Timestamps
        cast(created_at as timestamp)             as customer_created_at,

        -- Metadata
        current_timestamp                         as dbt_loaded_at
    from source
)

select * from typed