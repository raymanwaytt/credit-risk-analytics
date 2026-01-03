with source as ( select * from {{ source('bronze', 'customer_profiles') }}),

renamed as (
    select
        -- IDs
        cast(customer_id as uuid)                 as customer_id,
        
        -- Personal Info
        cast(first_name as varchar)               as first_name,
        cast(last_name as varchar)                 as last_name,
        cast(first_name || ' ' || last_name as varchar) as full_name,
        cast(gender as varchar)                    as gender,
        cast(date_of_birth as date)                as date_of_birth,

        -- Calculate age
        cast(date_part('year', age(current_date, date_of_birth))::int as int) as age_years,
        
        -- Location
        cast(state as varchar)                       as state,
        
        -- Financial
        cast(occupation as varchar)                  as occupation,
        cast(monthly_income as numeric)              as monthly_income,
        
        -- Categorize income
        cast(case
            when monthly_income < 50000 then 'Low (<50k)'
            when monthly_income < 100000 then 'Medium (50k-100k)'
            when monthly_income < 200000 then 'High (100k-200k)'
            else 'Very High (200k+)'
        end as varchar) as income_bracket,
        
        -- Timestamps
        cast(updated_at as timestamp) as profile_updated_at,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed