with versiones as (
    select *,
        row_number() over (partition by producto_id order by archivo_origen desc) as posicion
    from {{ ref('brz_productos') }}
)
select producto_id, nombre, categoria, precio, stock
from versiones
where posicion = 1 and op <> 'D'
