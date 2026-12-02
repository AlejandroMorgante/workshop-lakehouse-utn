# Gold · Una fila por línea vendida

Queremos medir ventas por mes y categoría. En este ejercicio una venta es una línea vigente de un pedido pagado o enviado. Usamos el mes de creación del pedido y el precio unitario pactado en la línea. Importe = cantidad × precio unitario.

Abrí una terminal en la raíz de workshop-lakehouse-utn, donde están infra/ y dbt/. Si estás dentro de una de esas carpetas, volvé con `cd ..`. Todos los bloques empiezan y terminan en la raíz.

Usá el perfil constructor con el que hiciste login y aplicaste Terraform. Si abriste otra terminal, definí `export AWS_PROFILE=workshop` o `$env:AWS_PROFILE = "workshop"` (sustituí workshop si usaste otro perfil). Si venció la sesión, repetí `aws login --profile workshop` con ese mismo nombre. Para perfiles de IAM Identity Center usá `aws sso login --profile workshop`.

El asistente reutiliza .venv, vuelve a validar los outputs y ejecuta `dbt debug` antes de `dbt build --select path:models/gold`, que incluye los tests seleccionados.

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  .venv/bin/python scripts/dbt_lab.py gold
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  .\.venv\Scripts\python.exe scripts/dbt_lab.py gold
  if ($LASTEXITCODE -ne 0) { throw "Se detuvo la etapa. Revisá el error anterior." }
}
```

La tabla de hechos `fct_ventas` registra una fila por `item_id`, con cantidad, importe y claves hacia tres dimensiones. `dim_cliente` permite agrupar por ciudad, `dim_producto` por categoría y `dim_fecha` por año y mes. Las dimensiones de cliente y producto reflejan su estado vigente.

En el editor SQL de Athena usá el mismo workgroup y la misma base para ejecutar [la consulta sobre Silver](../consultas/ventas_silver.sql) y [la consulta sobre Gold](../consultas/ventas_gold.sql). En Silver tenés que elegir pedidos elegibles, unir cabeceras y líneas y calcular la medida. En Gold esas decisiones ya están en la tabla de hechos.

| Mes | Categoría | Importe |
| --- | --- | ---: |
| 2026-10 | Accesorios | 24.00 |
| 2026-10 | Pantallas | 140.00 |
| 2026-11 | Accesorios | 50.00 |

Ambas consultas deben sumar 214.00. ¿Qué cambiaría si multiplicaras por el precio actual del catálogo? ¿Cuál de las dos consultas necesita conocer la regla de pedidos elegibles?
