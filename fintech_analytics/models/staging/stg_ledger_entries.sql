with source as (
    select * from {{ source('bronze', 'ledger_entries') }}
),

renamed as (
    select
        -- IDs
        cast(entry_id as uuid)                       as entry_id,
        cast(loan_id as uuid)                            as loan_id,

        -- Ledger Details
        cast(entry_type as varchar)                       as entry_type,
        cast(account as varchar)                           as account_name,
        cast(amount as numeric)                            as entry_amount,

        -- Classify entry type
        cast(case
            when entry_type = 'credit' then amount
            else 0
        end as numeric) as credit_amount,

        cast(case
            when entry_type = 'debit' then amount
            else 0
        end as numeric) as debit_amount,

        -- Timestamps
        cast(created_at as timestamp) as entry_timestamp,
        cast(date(created_at) as date) as entry_date,

        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed