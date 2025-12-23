with source as (
    select * from {{ source('bronze', 'loans') }}
),

renamed as (
    select
        -- IDs
        loan_id,
        application_id,
        customer_id,
        
        -- Loan Details
        principal_amount,
        interest_rate,
        tenure_months,
        
        -- Calculate total repayment
        principal_amount + (principal_amount * interest_rate) as total_repayment_amount,
        principal_amount * interest_rate as total_interest_amount,
        
        -- Monthly payment
        round(
            (principal_amount + (principal_amount * interest_rate)) / tenure_months, 
            2
        ) as monthly_payment_amount,
        
        -- Status
        status as loan_status,
        
        -- Timestamps
        disbursed_at as disbursement_timestamp,
        date(disbursed_at) as disbursement_date,
        maturity_date,
        
        -- Calculate loan age in days
        current_date - date(disbursed_at) as loan_age_days,
        
        -- Metadata
        current_timestamp as dbt_loaded_at
        
    from source
)

select * from renamed