{% macro generate_schema_name(custom_schema_name, node) -%}
    {#-
        Keep custom schemas clean in non-prod and prod.
        Default schema is used when no custom schema is set;
        otherwise use only the custom schema (staging, core, analytics, etc.).
    -#}
    {%- set default_schema = target.schema -%}
    {%- if custom_schema_name is none -%}
        {{ default_schema }}
    {%- else -%}
        {{ custom_schema_name | trim }}
    {%- endif -%}
{%- endmacro %}
