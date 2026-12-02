# 2. Leer la landing con Athena

```sh
cd infra
terraform plan -var=etapa=2 -out=etapa-2.tfplan
```

Buscá el workgroup SQL, el bucket de consultas, la base de Glue, las cuatro tablas externas y sus particiones. Si ya aplicaste la etapa 1, el plan debe conservar el bucket de landing y sus objetos. Una vez aplicada la etapa 2, mantené `-var=etapa=2` hasta avanzar a gobernanza con `etapa=5`: volver a 1 propone retirar el módulo Athena. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform show etapa-2.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform apply etapa-2.tfplan
terraform output
cd ..
```

Si varios equipos comparten cuenta y región, cada uno debe guardar un identificador distinto en `infra/terraform.tfvars` antes de generar el plan. Por ejemplo, `equipo = "azul"` da los nombres `ventas_azul` y `utn-workshop-lakehouse-azul`. Conservá ese valor hasta la limpieza.

Terraform crea el LF-Tag sensitivity_ventas (sensitivity_ventas_azul para el equipo azul) y asigna unclassified a la base. Las tablas heredan ese valor. El perfil constructor necesita permisos de Lake Formation para crear y asignar el LF-Tag.

Si ya habías completado la etapa 2 antes de incorporar los LF-Tags, aplicá el plan actualizado antes de ejecutar dbt.

Terraform asigna el tag `Workshop=utn-workshop-lakehouse` a los dos buckets, los CSV de landing, la base y el workgroup. El proveedor del taller no expone tags para las tablas externas y las particiones de Glue. Los archivos que escriben Athena y dbt quedan fuera de este etiquetado.

Si ya aplicaste la etapa 2 con los nombres anteriores, revisá los reemplazos en el plan antes de aplicarlo. El cambio de base afecta también a los metadatos de las tablas que creó dbt.

El módulo Athena recibe el bucket y las particiones directamente del módulo Landing. Crea un workgroup SQL de Athena, un bucket para resultados y modelos, y cuatro tablas externas de Glue con las particiones que existen para cada entidad. La base se llama `ventas` y el workgroup `utn-workshop-lakehouse`. En la consola de Athena, seleccioná Norte de Virginia (`us-east-1`) y elegí ese workgroup, el catálogo `AwsDataCatalog` y la base indicada por el output `database`.

```sql
SELECT op, pedido_id, estado, "$path" AS archivo
FROM pedidos
WHERE pedido_id = '1001'
ORDER BY anio, mes, dia;
```

Deberías ver tres filas para el mismo pedido: pendiente (I), pagado (U) y enviado (U). Compará la ruta de cada fila con las tres claves de S3 de la etapa 1.

Desde el editor de Athena ejecutá `SHOW TABLES` y verificá que figuren clientes, productos, pedidos e items_pedido. Este mismo workgroup ejecutará los modelos SQL de dbt.
