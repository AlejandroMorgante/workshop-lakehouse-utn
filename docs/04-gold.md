# Gold · Una fila por línea vendida

Queremos medir ventas por mes y categoría. En este ejercicio una venta es una línea vigente de un pedido pagado o enviado. Usamos el mes de creación del pedido y el precio unitario pactado en la línea. Importe = cantidad × precio unitario.

Desde la raíz, con el entorno y las variables de la etapa 3. El build crea el hecho y las tres dimensiones, y prueba el grano de ventas y los importes por categoría.

```sh
cd dbt
dbt build --select tag:gold --profiles-dir .
```

En PowerShell usá `..\.venv\Scripts\dbt.exe` en lugar de `dbt` dentro de esa carpeta.

Las cuatro tablas Gold de este ejercicio usan datos ficticios y declaran public en su configuración dbt. Un modelo nuevo hereda unclassified, incluso dentro de Gold. En la etapa 5 el rol analista obtiene SELECT por esa etiqueta.

Desde `dbt/`, listá los modelos por la clasificación declarada en el proyecto:

```sh
dbt --quiet ls --selector public --output name
dbt --quiet ls --selector unclassified --output name
```

La tabla de hechos `fct_ventas` registra una fila por `item_id`, con cantidad, importe y claves hacia tres dimensiones. `dim_cliente` permite agrupar por ciudad, `dim_producto` por categoría y `dim_fecha` por año y mes. Las dimensiones de cliente y producto reflejan su estado vigente.

En el editor SQL de Athena usá el mismo workgroup y la misma base para ejecutar [la consulta sobre Silver](../consultas/ventas_silver.sql) y [la consulta sobre Gold](../consultas/ventas_gold.sql). En Silver tenés que elegir pedidos elegibles, unir cabeceras y líneas y calcular la medida. En Gold esas decisiones ya están en la tabla de hechos.

| Mes | Categoría | Importe |
| --- | --- | ---: |
| 2026-10 | Accesorios | 24.00 |
| 2026-10 | Pantallas | 140.00 |
| 2026-11 | Accesorios | 50.00 |

Ambas consultas deben sumar 214.00. ¿Qué cambiaría si multiplicaras por el precio actual del catálogo? ¿Cuál de las dos consultas necesita conocer la regla de pedidos elegibles?

## Explorar el linaje en dbt docs

Desde dbt/, después de comprobar los importes:

```sh
dbt docs generate --profiles-dir . &&
dbt docs serve --host 127.0.0.1 --port 8080 --profiles-dir .
```

PowerShell:

```powershell
..\.venv\Scripts\dbt.exe docs generate --profiles-dir .
if ($LASTEXITCODE) { throw "Falló dbt docs generate." }
..\.venv\Scripts\dbt.exe docs serve --host 127.0.0.1 --port 8080 --profiles-dir .
```

Abrí fct_ventas y su gráfico de linaje. Seguí slv_items_pedido hacia atrás hasta brz_items_pedido y la fuente items_pedido. En fct_ventas podés ver cómo se calcula importe. Cerrá el servidor con Ctrl+C y volvé a la raíz con `cd ..`.
