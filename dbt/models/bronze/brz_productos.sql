select
    op,
    cast(producto_id as bigint) as producto_id,
    nombre,
    categoria,
    cast(precio as decimal(12,2)) as precio,
    cast(stock as bigint) as stock,
    "$path" as archivo_origen
from {{ source('tienda', 'productos') }}
