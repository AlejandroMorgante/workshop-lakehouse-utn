with versiones as (
    select *,
        row_number() over (partition by cliente_id order by archivo_origen desc) as posicion
    from {{ ref('brz_clientes') }}
)
select cliente_id, nombre, ciudad, creado_en
from versiones
where posicion = 1 and op <> 'D'
