{{ config(unique_key='cliente_id') }}

with versiones as (
    select *,
        row_number() over (partition by cliente_id order by archivo_origen desc) as posicion
    from {{ ref('brz_clientes') }}
    {% if var('solo_carga_inicial', false) %}
    where archivo_origen like '%/0/0/0/%'
    {% endif %}
)
select cliente_id, nombre, ciudad, creado_en, op, archivo_origen
from versiones
where posicion = 1
{% if not is_incremental() %}
  and op <> 'D'
{% endif %}
