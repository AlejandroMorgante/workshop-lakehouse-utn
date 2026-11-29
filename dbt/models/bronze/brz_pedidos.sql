select
    op,
    cast(pedido_id as bigint) as pedido_id,
    cast(cliente_id as bigint) as cliente_id,
    estado,
    creado_en,
    actualizado_en,
    "$path" as archivo_origen
from {{ source('tienda', 'pedidos') }}
