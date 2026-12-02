{{ config(unique_key='item_id') }}

with versiones as (
    select *,
        row_number() over (partition by item_id order by archivo_origen desc) as posicion
    from {{ ref('brz_items_pedido') }}
    {% if var('solo_carga_inicial', false) %}
    where archivo_origen like '%/0/0/0/%'
    {% endif %}
)
select item_id, pedido_id, producto_id, cantidad, precio_unitario, op, archivo_origen
from versiones
where posicion = 1
{% if not is_incremental() %}
  and op <> 'D'
{% endif %}
