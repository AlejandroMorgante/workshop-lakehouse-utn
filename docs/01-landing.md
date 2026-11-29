# 1. Recibir pedidos en S3

En el escenario del taller, DMS entrega una carga inicial y luego registra los cambios de la tabla de origen. El primer apply reproduce esa entrega con los CSV incluidos en el repositorio. En `ventas/pedidos/`, **ventas** es el esquema y **pedidos** es la tabla.

```sh
terraform -chdir=infra/01-landing init
terraform -chdir=infra/01-landing apply
aws s3 ls "s3://$(terraform -chdir=infra/01-landing output -raw bucket)/ventas/pedidos/" --recursive
```

| Prefijo dentro de ventas/pedidos/ | Archivo | Contenido |
| --- | --- | --- |
| 0/0/0/ | LOAD00000001.csv | Estado inicial de los pedidos 1001 y 1002 |
| 2026/11/20/ | 20261120-1015300000.csv | Pago del pedido 1001 y alta del 1003 |
| 2026/11/21/ | 20261121-0842000000.csv | Envío del pedido 1001 y baja del 1003 |

En nuestra landing, la carga inicial ocupa la partición especial `0/0/0/`. Las carpetas con fecha agrupan los cambios por día de commit. Los CSV del ejercicio usan el mismo orden de columnas y vienen sin encabezado. La primera columna contiene la operación (`I` alta, `U` actualización, `D` baja), seguida de `pedido_id`, `cliente_id` y `estado`. La carga inicial incluye `I`, como en una entrega con `IncludeOpForFullLoad=true`.
