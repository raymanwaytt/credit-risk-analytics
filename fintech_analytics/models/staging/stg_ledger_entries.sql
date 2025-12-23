with source as (
    select * from {{ source('bronze', 'ledger_entries') }}
),

renamed as (
    select
        -- IDs
        entry_id,
        loan_id,
        
        -- Ledger Details
        entry_type,
        account as account_name,
        amount as entry_amount,
        
        -- Classify entry type
        case
            when entry_type = 'credit' then amount
            else 0
        end as credit_amount,
        
        case
            when entry_type = 'debit' then amount
            else 0
        end as debit_amount,
        
        -- Timestamps
        created_at as entry_timestamp,
        date(created_at) as entry_date,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed