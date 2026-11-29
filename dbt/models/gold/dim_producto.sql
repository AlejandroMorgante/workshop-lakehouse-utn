select producto_id, nombre, categoria from {{ ref('slv_productos') }}
