with esperado (periodo, categoria, importe) as (
    values ('2026-10', 'Accesorios', 24.00),
           ('2026-10', 'Pantallas', 140.00),
           ('2026-11', 'Accesorios', 50.00)
), obtenido as (
    select date_format(cast(d.fecha as timestamp), '%Y-%m') as periodo,
           p.categoria, sum(f.importe) as importe
    from {{ ref('fct_ventas') }} f
    join {{ ref('dim_fecha') }} d on d.fecha = f.fecha
    join {{ ref('dim_producto') }} p on p.producto_id = f.producto_id
    group by 1, 2
)
select *
from esperado e full join obtenido o
    on e.periodo = o.periodo and e.categoria = o.categoria
where e.importe is distinct from o.importe
