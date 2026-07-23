{{
    config(
        materialized='table',
        schema='core',
        tags=['core', 'mart', 'scd']
    )
}}

/*
    Customer dimension SCD Type 2 built from the customer profile snapshot.
    Run `dbt snapshot` before `dbt run` / `dbt build` so snapshot history exists.
    Grain: one row per customer_id × valid_from version.
*/

with snapshot_history as (
    select
        customer_id,
        first_name,
        last_name,
        full_name,
        gender,
        date_of_birth,
        age_years,
        state,
        occupation,
        monthly_income,
        income_bracket,
        profile_updated_at,
        dbt_valid_from as valid_from,
        dbt_valid_to as valid_to,
        dbt_valid_to is null as is_current
    from {{ ref('customer_profile_snapshot') }}
),

customers as (
    select * from {{ ref('stg_customers') }}
),

history as (
    select * from {{ ref('int_customer_loan_history') }}
),

final as (
    select
        {{ dbt_utils.generate_surrogate_key([
            's.customer_id',
            's.valid_from'
        ]) }} as customer_scd_key,

        s.customer_id,

        c.phone_number,
        c.email,
        c.bvn,
        c.kyc_level,
        c.customer_status,
        c.customer_created_at,

        s.first_name,
        s.last_name,
        s.full_name,
        s.gender,
        s.date_of_birth,
        s.age_years,
        s.state,
        s.occupation,
        s.monthly_income,
        s.income_bracket,
        s.profile_updated_at,

        coalesce(h.total_loans, 0) as total_loans,
        coalesce(h.total_principal_borrowed, 0) as total_principal_borrowed,
        coalesce(h.total_outstanding, 0) as total_outstanding,
        coalesce(h.active_loans_count, 0) as active_loans_count,
        coalesce(h.delinquent_loans_count, 0) as delinquent_loans_count,
        h.worst_dpd_ever,

        s.valid_from,
        s.valid_to,
        s.is_current,

        current_timestamp as dbt_updated_at

    from snapshot_history s
    left join customers c
        on s.customer_id = c.customer_id
    left join history h
        on s.customer_id = h.customer_id
)

select * from final
