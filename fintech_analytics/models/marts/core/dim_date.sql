{{
    config(
        materialized='table',
        schema='core'
    )
}}

with date_spine as (
    {{
        dbt_utils.date_spine(
            datepart="day",
            start_date="cast('2022-01-01' as date)",
            end_date="cast('2026-12-31' as date)"
        )
    }}
),

final as (
    select
        -- Surrogate key
        to_char(date_day, 'YYYYMMDD')::integer as date_key,
        
        -- Date
        date_day as date_actual,
        
        -- Day attributes
        extract(day from date_day) as day_of_month,
        extract(doy from date_day) as day_of_year,
        to_char(date_day, 'Day') as day_name,
        to_char(date_day, 'Dy') as day_name_short,
        extract(dow from date_day) as day_of_week,
        
        case when extract(dow from date_day) in (0, 6) then true else false end as is_weekend,
        
        -- Week attributes
        extract(week from date_day) as week_of_year,
        date_trunc('week', date_day)::date as week_start_date,
        
        -- Month attributes
        extract(month from date_day) as month_number,
        to_char(date_day, 'Month') as month_name,
        to_char(date_day, 'Mon') as month_name_short,
        date_trunc('month', date_day)::date as month_start_date,
        (date_trunc('month', date_day) + interval '1 month - 1 day')::date as month_end_date,
        
        -- Quarter attributes
        extract(quarter from date_day) as quarter_number,
        'Q' || extract(quarter from date_day) as quarter_name,
        date_trunc('quarter', date_day)::date as quarter_start_date,
        
        -- Year attributes
        extract(year from date_day) as year_number,
        date_trunc('year', date_day)::date as year_start_date,
        
        -- Fiscal year (assuming April-March for Nigeria)
        case
            when extract(month from date_day) >= 4 
            then extract(year from date_day)
            else extract(year from date_day) - 1
        end as fiscal_year,
        
        -- Relative dates
        case when date_day = current_date then true else false end as is_today,
        case when date_day = current_date - 1 then true else false end as is_yesterday,
        current_date - date_day as days_from_today
        
    from date_spine
)

select * from final