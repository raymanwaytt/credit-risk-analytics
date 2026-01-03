with source as (
    select * from {{ source('bronze', 'loans') }}
),

renamed as (
    select
        -- IDs
        cast(loan_id as uuid)                       as loan_id,
        cast(application_id as uuid)                 as application_id,
        cast(customer_id as uuid)                     as customer_id,

        -- Loan Details
        cast(principal_amount as numeric)            as principal_amount,
        cast(interest_rate as numeric)               as interest_rate,
        cast(tenure_months as int)                   as tenure_months,

        -- Calculate total repayment
        cast(principal_amount + (principal_amount * interest_rate) as numeric) as total_repayment_amount,
        cast(principal_amount * interest_rate as numeric) as total_interest_amount,

        -- Monthly payment
       cast(
        round(
            (principal_amount + (principal_amount * interest_rate)) / tenure_months, 
            2
        ) as numeric) as monthly_payment_amount,
        
        -- Status
        cast(status as varchar) as loan_status,

        -- Timestamps
        cast(disbursed_at as timestamp) as disbursement_timestamp,
        cast(date(disbursed_at) as date) as disbursement_date,
        cast(maturity_date as date) as maturity_date,

        -- Calculate loan age in days
       cast(current_date - date(disbursed_at) as int) as loan_age_days,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed