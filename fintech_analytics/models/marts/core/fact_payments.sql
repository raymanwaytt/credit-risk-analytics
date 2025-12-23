{{
    config(
        materialized='table',
        schema='core'
    )
}}

with payments as (
    select * from {{ ref('stg_payments') }}
),

schedule as (
    select * from {{ ref('stg_repayment_schedule') }}
),

loans as (
    select * from {{ ref('dim_loan') }}
),

dates as (
    select * from {{ ref('dim_date') }}
),

-- Match payments to schedule (approximate by date)
payment_schedule_match as (
    select
        p.payment_id,
        p.loan_id,
        p.payment_amount,
        p.payment_channel,
        p.payment_timestamp,
        p.payment_date,
        s.schedule_id,
        s.installment_number,
        s.due_date,
        s.total_due,
        
        -- Calculate if payment was late
        p.payment_date - s.due_date as days_late,
        
        case
            when p.payment_date <= s.due_date then 'On Time'
            when p.payment_date - s.due_date <= 5 then 'Late (1-5 days)'
            when p.payment_date - s.due_date <= 15 then 'Late (6-15 days)'
            when p.payment_date - s.due_date <= 30 then 'Late (16-30 days)'
            else 'Late (30+ days)'
        end as payment_timeliness,
        
        row_number() over (
            partition by p.payment_id 
            order by abs(p.payment_date - s.due_date)
        ) as match_rank
        
    from payments p
    left join schedule s 
        on p.loan_id = s.loan_id
        and p.payment_date >= s.due_date - 5  -- Allow 5 days early
        and p.payment_date <= s.due_date + 60  -- Allow up to 60 days late
),

best_matches as (
    select * 
    from payment_schedule_match 
    where match_rank = 1
),

final as (
    select
        -- Surrogate key
        {{ dbt_utils.generate_surrogate_key(['pm.payment_id']) }} as payment_key,
        
        -- Foreign keys
        l.loan_key,
        l.customer_key,
        d.date_key as payment_date_key,
        
        -- Natural keys
        pm.payment_id,
        pm.loan_id,
        l.customer_id,
        pm.schedule_id,
        
        -- Payment details
        pm.payment_amount,
        pm.payment_channel,
        pm.payment_timestamp,
        pm.payment_date,
        
        -- Schedule details
        pm.installment_number,
        pm.due_date,
        pm.total_due,
        pm.days_late,
        pm.payment_timeliness,
        
        -- Payment analysis
        pm.payment_amount - pm.total_due as overpayment_amount,
        case 
            when pm.payment_amount >= pm.total_due then 'Full Payment'
            when pm.payment_amount >= pm.total_due * 0.9 then 'Partial (90%+)'
            when pm.payment_amount >= pm.total_due * 0.5 then 'Partial (50-90%)'
            else 'Partial (<50%)'
        end as payment_coverage,
        
        -- Binary flags
        case when pm.days_late <= 0 then 1 else 0 end as is_on_time,
        case when pm.days_late > 0 then 1 else 0 end as is_late,
        case when pm.days_late > 30 then 1 else 0 end as is_severely_late,
        
        -- Metadata
        current_timestamp as dbt_updated_at
        
    from best_matches pm
    left join loans l on pm.loan_id = l.loan_id
    left join dates d on pm.payment_date = d.date_actual
)

select * from final