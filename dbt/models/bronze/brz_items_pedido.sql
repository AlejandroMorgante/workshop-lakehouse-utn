select
    op,
    cast(item_id as bigint) as item_id,
    cast(pedido_id as bigint) as pedido_id,
    cast(producto_id as bigint) as producto_id,
    cast(cantidad as bigint) as cantidad,
    cast(precio_unitario as decimal(12,2)) as precio_unitario,
    "$path" as archivo_origen
from {{ source('tienda', 'items_pedido') }}
