{{ config(lf_tags_config={'enabled': true, 'inherited_tags': ['sensitivity_' ~ target.schema], 'tags': {'sensitivity_' ~ target.schema: 'public'}}) }}

select producto_id, nombre, categoria from {{ ref('slv_productos') }}
