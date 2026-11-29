select
    op,
    cast(cliente_id as bigint) as cliente_id,
    nombre,
    ciudad,
    creado_en,
    "$path" as archivo_origen
from {{ source('tienda', 'clientes') }}
