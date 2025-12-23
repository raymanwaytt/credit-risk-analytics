with source as (
    select * from {{ source('bronze', 'customer_profiles') }}
),

renamed as (
    select
        -- IDs
        customer_id,
        
        -- Personal Info
        first_name,
        last_name,
        first_name || ' ' || last_name as full_name,
        gender,
        date_of_birth,
        
        -- Calculate age
        date_part('year', age(current_date, date_of_birth))::int as age_years,
        
        -- Location
        state,
        
        -- Financial
        occupation,
        monthly_income,
        
        -- Categorize income
        case
            when monthly_income < 50000 then 'Low (<50k)'
            when monthly_income < 100000 then 'Medium (50k-100k)'
            when monthly_income < 200000 then 'High (100k-200k)'
            else 'Very High (200k+)'
        end as income_bracket,
        
        -- Timestamps
        updated_at as profile_updated_at,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed