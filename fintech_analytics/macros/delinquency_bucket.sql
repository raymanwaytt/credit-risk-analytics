{% macro delinquency_bucket(days_past_due_column) -%}
    case
        when coalesce({{ days_past_due_column }}, 0) = 0 then 'Current'
        when {{ days_past_due_column }} <= 30 then 'DPD 1-30'
        when {{ days_past_due_column }} <= 60 then 'DPD 31-60'
        when {{ days_past_due_column }} <= 90 then 'DPD 61-90'
        else 'DPD 90+'
    end
{%- endmacro %}
