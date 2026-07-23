with source as (
    select * from {{ source('bronze', 'repayment_schedule') }}
),

renamed as (
    select
        -- IDs
        cast(schedule_id as uuid)                       as schedule_id,
        cast(loan_id as uuid)                            as loan_id,

        -- Schedule Details
        cast(installment_number as int)                 as installment_number,
        cast(due_date as date)                           as due_date,
        cast(principal_due as numeric)                   as principal_due,
        cast(interest_due as numeric)                    as interest_due,
        cast(principal_due + interest_due as numeric) as total_due,

        -- Calculate if overdue
        cast(
            {{ calculate_days_past_due('due_date') }} > 0
            as boolean
        ) as is_overdue,

        -- Days past due (if applicable)
        cast({{ calculate_days_past_due('due_date') }} as int) as days_past_due,

        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed