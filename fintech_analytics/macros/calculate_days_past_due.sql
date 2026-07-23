{% macro calculate_days_past_due(due_date_column, as_of_date=none) -%}
    {#-
        Days past due relative to an as-of date (defaults to current_date).
        Returns 0 when the installment is not yet due.
    -#}
    {%- set as_of = as_of_date if as_of_date is not none else 'current_date' -%}
    greatest(
        ({{ as_of }})::date - ({{ due_date_column }})::date,
        0
    )::int
{%- endmacro %}
