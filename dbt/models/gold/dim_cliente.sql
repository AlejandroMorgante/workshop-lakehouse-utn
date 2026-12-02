{{ config(lf_tags_config={'enabled': true, 'inherited_tags': ['sensitivity_' ~ target.schema], 'tags': {'sensitivity_' ~ target.schema: 'public'}}) }}

select cliente_id, nombre, ciudad from {{ ref('slv_clientes') }}
