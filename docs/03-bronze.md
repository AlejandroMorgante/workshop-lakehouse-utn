# Conectar dbt Core y construir Bronze y Silver

Desde la raíz del proyecto, con el mismo perfil AWS y un entorno Python que tenga `dbt-core` y `dbt-athena` instalados. Podés prepararlo con estos comandos desde la raíz:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install dbt-core dbt-athena "boto3[crt]"
```

En Git Bash con Python para Windows, activá el entorno con `source .venv/Scripts/activate`. Para PowerShell, seguí los comandos del [runbook](../RUNBOOK.md#3-construir-bronze-y-silver).

Luego ejecutá:

```sh
export AWS_REGION="$(terraform -chdir=infra output -raw region)"
export GLUE_DATABASE="$(terraform -chdir=infra output -raw database)"
export ATHENA_WORKGROUP="$(terraform -chdir=infra output -raw workgroup)"
export BUCKET_CONSULTAS="$(terraform -chdir=infra output -raw bucket_consultas)"
cd dbt
dbt debug --profiles-dir .
dbt run --select path:models/bronze --profiles-dir .
dbt run --select path:models/silver --profiles-dir .
cd ..
```

Bronze guarda el historial de cada entidad como una tabla Iceberg. Conserva operación y archivo de origen, y asigna tipos numéricos a las claves, cantidades y precios. Compará las versiones de la línea 2 con esta consulta:

```sql
SELECT op, item_id, cantidad, archivo_origen
FROM brz_items_pedido WHERE item_id = 2 ORDER BY archivo_origen;
```

En Silver queda una fila por clave vigente. Se elige la versión más reciente y luego se descartan las bajas. Comprobalo con `SELECT * FROM slv_items_pedido WHERE item_id = 2`: en Bronze había un alta y una baja, y en Silver la línea ya no figura. La línea 1 queda con cantidad 2.

En estos archivos cada clave aparece como máximo una vez por archivo; los nombres y prefijos ordenan los lotes cronológicamente. Si el origen entrega varios cambios de una clave en el mismo archivo, hace falta conservar además la secuencia de cambios de DMS para poder ordenarlos.
