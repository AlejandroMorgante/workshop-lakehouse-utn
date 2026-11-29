with versiones as (
    select *,
        row_number() over (partition by pedido_id order by archivo_origen desc) as posicion
    from {{ ref('brz_pedidos') }}
)
select pedido_id, cliente_id, estado, creado_en, actualizado_en
from versiones
where posicion = 1 and op <> 'D'
