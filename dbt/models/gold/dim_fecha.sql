{{ config(lf_tags_config={'enabled': true, 'inherited_tags': ['sensitivity_' ~ target.schema], 'tags': {'sensitivity_' ~ target.schema: 'public'}}) }}

with fechas as (
    select distinct cast(substr(creado_en, 1, 10) as date) as fecha
    from {{ ref('slv_pedidos') }}
)
select fecha, year(fecha) as anio, month(fecha) as mes from fechas
