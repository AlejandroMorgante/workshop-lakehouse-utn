with versiones as (
    select *,
        row_number() over (partition by item_id order by archivo_origen desc) as posicion
    from {{ ref('brz_items_pedido') }}
)
select item_id, pedido_id, producto_id, cantidad, precio_unitario
from versiones
where posicion = 1 and op <> 'D'
