{{ config(unique_key='producto_id') }}

with versiones as (
    select *,
        row_number() over (partition by producto_id order by archivo_origen desc) as posicion
    from {{ ref('brz_productos') }}
    {% if var('solo_carga_inicial', false) %}
    where archivo_origen like '%/0/0/0/%'
    {% endif %}
)
select producto_id, nombre, categoria, precio, stock, op, archivo_origen
from versiones
where posicion = 1
{% if not is_incremental() %}
  and op <> 'D'
{% endif %}
