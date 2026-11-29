{{ config(materialized='table', table_type='iceberg', format='parquet') }}

select
    op,
    cast(pedido_id as bigint) as pedido_id,
    cast(cliente_id as bigint) as cliente_id,
    estado,
    "$path" as archivo_origen
from {{ source('ventas', 'pedidos') }}
