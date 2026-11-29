select cliente_id, nombre, ciudad from {{ ref('slv_clientes') }}
