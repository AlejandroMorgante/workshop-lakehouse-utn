SELECT date_format(cast(d.fecha as timestamp), '%Y-%m') AS periodo,
       pr.categoria, sum(f.importe) AS importe
FROM fct_ventas f
JOIN dim_fecha d ON d.fecha = f.fecha
JOIN dim_producto pr ON pr.producto_id = f.producto_id
GROUP BY 1, 2
ORDER BY 1, 2
