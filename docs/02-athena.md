# 2. Leer la landing con Athena

```sh
terraform -chdir=infra/02-athena init
terraform -chdir=infra/02-athena plan -out=cambios.tfplan
```

Buscá el workgroup SQL, el bucket de consultas, la base de Glue, las cuatro tablas externas y sus particiones. Para generar este plan, primero completá el apply de landing: Athena lee los outputs del estado de esa carpeta. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform -chdir=infra/02-athena show cambios.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform -chdir=infra/02-athena apply cambios.tfplan
terraform -chdir=infra/02-athena output
```

La segunda etapa toma el bucket y la región del estado local de la primera. Crea un workgroup SQL de Athena, un bucket para resultados y modelos, y cuatro tablas externas de Glue con las particiones que existen para cada entidad. El nombre de la base lleva un sufijo por equipo. En la consola de Athena, seleccioná Norte de Virginia (`us-east-1`) y elegí ese workgroup, el catálogo `AwsDataCatalog` y la base indicada por el output `database`.

```sql
SELECT op, pedido_id, estado, "$path" AS archivo
FROM pedidos
WHERE pedido_id = '1001'
ORDER BY anio, mes, dia;
```

Deberías ver tres filas para el mismo pedido: pendiente (I), pagado (U) y enviado (U). Compará la ruta de cada fila con las tres claves de S3 de la etapa 1.

Desde el editor de Athena ejecutá `SHOW TABLES` y verificá que figuren clientes, productos, pedidos e items_pedido. Este mismo workgroup ejecutará los modelos SQL de dbt.
