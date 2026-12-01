{% macro limpiar_modelos() %}
  {% set modelos = [
    'fct_ventas', 'dim_cliente', 'dim_fecha', 'dim_producto',
    'slv_clientes', 'slv_items_pedido', 'slv_pedidos', 'slv_productos',
    'brz_clientes', 'brz_items_pedido', 'brz_pedidos', 'brz_productos'
  ] %}
  {% for modelo in modelos %}
    {% do log('DROP TABLE IF EXISTS ' ~ target.schema ~ '.' ~ modelo, info=true) %}
    {% do run_query('DROP TABLE IF EXISTS `' ~ target.schema ~ '`.`' ~ modelo ~ '`') %}
  {% endfor %}
{% endmacro %}
