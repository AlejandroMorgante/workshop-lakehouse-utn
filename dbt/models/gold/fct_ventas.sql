{{ config(lf_tags_config={'enabled': true, 'inherited_tags': ['sensitivity_' ~ target.schema], 'tags': {'sensitivity_' ~ target.schema: 'public'}}) }}

select
    i.item_id, p.pedido_id, p.cliente_id, i.producto_id,
    cast(substr(p.creado_en, 1, 10) as date) as fecha,
    i.cantidad, i.cantidad * i.precio_unitario as importe
from {{ ref('slv_items_pedido') }} i
join {{ ref('slv_pedidos') }} p on i.pedido_id = p.pedido_id
where p.estado in ('pagado', 'enviado')
