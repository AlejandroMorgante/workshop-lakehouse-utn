{{ config(unique_key='pedido_id') }}

with versiones as (
    select *,
        row_number() over (partition by pedido_id order by archivo_origen desc) as posicion
    from {{ ref('brz_pedidos') }}
    {% if var('solo_carga_inicial', false) %}
    where archivo_origen like '%/0/0/0/%'
    {% endif %}
)
select pedido_id, cliente_id, estado, creado_en, actualizado_en, op, archivo_origen
from versiones
where posicion = 1
{% if not is_incremental() %}
  and op <> 'D'
{% endif %}
