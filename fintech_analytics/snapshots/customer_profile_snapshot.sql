{% snapshot customer_profile_snapshot %}

{{
    config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='timestamp',
        updated_at='profile_updated_at',
        invalidate_hard_deletes=True
    )
}}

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
    profile_updated_at
from {{ ref('stg_customer_profiles') }}

{% endsnapshot %}
