with source as (
    select * from {{ source('bronze', 'repayment_schedule') }}
),

renamed as (
    select
        -- IDs
        schedule_id,
        loan_id,
        
        -- Schedule Details
        installment_number,
        due_date,
        principal_due,
        interest_due,
        principal_due + interest_due as total_due,
        
        -- Calculate if overdue
        case
            when due_date < current_date then true
            else false
        end as is_overdue,
        
        -- Days past due (if applicable)
        case
            when due_date < current_date 
            then current_date - due_date
            else 0
        end as days_past_due,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed