{% macro get_vintage_cohort(disbursement_date_column, grain='month') -%}
    {#-
        Vintage / origination cohort label from a disbursement date.
        grain: month (YYYY-MM), quarter (YYYY-"Q"Q), year (YYYY)
    -#}
    {%- if grain == 'month' -%}
        to_char({{ disbursement_date_column }}, 'YYYY-MM')
    {%- elif grain == 'quarter' -%}
        to_char({{ disbursement_date_column }}, 'YYYY-"Q"Q')
    {%- elif grain == 'year' -%}
        extract(year from {{ disbursement_date_column }})::int
    {%- else -%}
        {{ exceptions.raise_compiler_error("get_vintage_cohort grain must be month, quarter, or year") }}
    {%- endif -%}
{%- endmacro %}
