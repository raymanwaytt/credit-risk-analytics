{% test timeline_consistency(model, column_name, earlier_column) %}

{#
    Fails when column_name occurs before earlier_column.
    Example: decision_timestamp should not precede application_timestamp.
#}

select *
from {{ model }}
where {{ column_name }} is not null
  and {{ earlier_column }} is not null
  and {{ column_name }} < {{ earlier_column }}

{% endtest %}
