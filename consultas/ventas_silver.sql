SELECT substr(p.creado_en, 1, 7) AS periodo, pr.categoria,
       sum(i.cantidad * i.precio_unitario) AS importe
FROM slv_items_pedido i
JOIN slv_pedidos p ON p.pedido_id = i.pedido_id
JOIN slv_productos pr ON pr.producto_id = i.producto_id
WHERE p.estado IN ('pagado', 'enviado')
GROUP BY 1, 2
ORDER BY 1, 2
