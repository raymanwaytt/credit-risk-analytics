{% test risk_band_accuracy(model, column_name, band_column='risk_band') %}

{#
    Validates score -> risk band mapping used by the synthetic credit model:
      score >= 700 -> low
      score >= 600 -> medium
      score <  600 -> high

    column_name is the credit score column.
#}

select *
from {{ model }}
where {{ column_name }} is not null
  and {{ band_column }} is not null
  and not (
        ({{ column_name }} >= 700 and {{ band_column }} = 'low')
        or ({{ column_name }} >= 600 and {{ column_name }} < 700 and {{ band_column }} = 'medium')
        or ({{ column_name }} < 600 and {{ band_column }} = 'high')
  )

{% endtest %}
