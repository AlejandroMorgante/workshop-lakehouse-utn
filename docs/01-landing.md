# 1. Recibir pedidos en S3

El apply reproduce una entrega de DMS en el esquema `tienda` del workshop 1. Cada tabla conserva el orden y los nombres de sus columnas de origen. Los CSV empiezan con el indicador de operación y vienen sin encabezado.

Con el perfil de AWS autenticado según el [runbook](../RUNBOOK.md#preparar-el-entorno), ejecutá desde la raíz:

```sh
export AWS_REGION=us-east-1
export AWS_DEFAULT_REGION=us-east-1
terraform -chdir=infra/01-landing init
terraform -chdir=infra/01-landing plan -out=cambios.tfplan
```

En una cuenta recién preparada, buscá un bucket de landing y diez objetos CSV bajo `tienda/`. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform -chdir=infra/01-landing show cambios.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform -chdir=infra/01-landing apply cambios.tfplan
aws s3 ls "s3://$(terraform -chdir=infra/01-landing output -raw bucket)/tienda/" --recursive
```

Cada entidad tiene una carga inicial en `0/0/0/LOAD00000001.csv`. Los cambios posteriores usan prefijos por día de commit. Abrí los archivos en [data/tienda](../data/tienda) y seguí estas relaciones:

| Tabla | Clave | Qué contiene |
| --- | --- | --- |
| clientes | cliente_id | Nombre y ciudad del comprador |
| productos | producto_id | Categoría, precio de catálogo y stock |
| pedidos | pedido_id | Cliente, estado y fechas de la cabecera |
| items_pedido | item_id | Pedido, producto, cantidad y precio de la operación |

Buscá el pedido 1001, sus dos líneas iniciales y el producto de cada una. El primer lote de cambios ajusta una cantidad; el segundo elimina una línea. En los archivos permanecen las imágenes originales y los cambios. El precio de catálogo también cambia, por lo que calcular ventas con ese precio alteraría el importe histórico.
