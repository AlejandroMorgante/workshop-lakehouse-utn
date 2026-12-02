# Conectar dbt Core y construir Bronze y Silver

Desde la raíz de workshop-lakehouse-utn, con el perfil AWS de la etapa 2. Requisito: [Python 3.12](https://utn.almorgan.dev/#python-dms).

### Bash / Zsh

#### Preparar el entorno (solo la primera vez)

```sh
python3.12 -m venv .venv &&
source .venv/bin/activate &&
python -m pip install dbt-core dbt-athena "botocore[crt]"
```

#### Cargar la configuración en la misma terminal

```sh
export AWS_REGION="$(terraform -chdir=infra output -raw region)"
export GLUE_DATABASE="$(terraform -chdir=infra output -raw database)"
export ATHENA_WORKGROUP="$(terraform -chdir=infra output -raw workgroup)"
export BUCKET_CONSULTAS="$(terraform -chdir=infra output -raw bucket_consultas)"
```

Con `terraform -chdir=infra output` comprobá que los cuatro outputs tengan valor. Si Terraform muestra un error o «No outputs found», revisá que estés en el clon donde aplicaste la etapa 2.

#### Validar la conexión y construir Bronze y Silver

```sh
cd dbt &&
dbt debug --profiles-dir . &&
dbt run --select tag:bronze --profiles-dir . &&
dbt run --select tag:silver --profiles-dir .
```

Volver a la raíz: `cd ..`.

<details><summary>Windows · PowerShell</summary>

#### Preparar el entorno (solo la primera vez)

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install dbt-core dbt-athena "botocore[crt]"
```

#### Cargar la configuración en la misma terminal

```powershell
$env:AWS_REGION = (terraform -chdir=infra output -raw region)
$env:GLUE_DATABASE = (terraform -chdir=infra output -raw database)
$env:ATHENA_WORKGROUP = (terraform -chdir=infra output -raw workgroup)
$env:BUCKET_CONSULTAS = (terraform -chdir=infra output -raw bucket_consultas)
```

Con `terraform -chdir=infra output` comprobá que los cuatro outputs tengan valor. Si Terraform muestra un error o «No outputs found», revisá que estés en el clon donde aplicaste la etapa 2.

#### Validar la conexión y construir Bronze y Silver

```powershell
cd dbt
..\.venv\Scripts\dbt.exe debug --profiles-dir .
if ($LASTEXITCODE) { throw "Falló dbt debug." }
..\.venv\Scripts\dbt.exe run --select tag:bronze --profiles-dir .
if ($LASTEXITCODE) { throw "Falló Bronze." }
..\.venv\Scripts\dbt.exe run --select tag:silver --profiles-dir .
```

Volver a la raíz: `cd ..`.

</details>

<details><summary>Entorno y sesión AWS</summary>

Si retomás en otra terminal, en Bash/Zsh activá .venv con `source .venv/bin/activate`. Si venció la sesión, repetí `aws login` con el mismo perfil.

Si el entorno tenía otro Python, desactivalo con `deactivate` y renombralo antes de crear .venv: `mv .venv .venv-respaldo` o `Rename-Item .venv .venv-respaldo` en Windows. Para comprobar las versiones usá `python --version` y `dbt --version` dentro del entorno (en Windows, los ejecutables de `.venv\Scripts`).

</details>

Bronze guarda el historial de cada entidad como una tabla Iceberg. Conserva operación y archivo de origen, y asigna tipos numéricos a las claves, cantidades y precios. Compará las versiones de la línea 2 con esta consulta:

```sql
SELECT op, item_id, cantidad, archivo_origen
FROM brz_items_pedido WHERE item_id = 2 ORDER BY archivo_origen;
```

Los cuatro modelos Silver usan MERGE de Iceberg. Cada uno cruza por su clave: cliente_id, pedido_id, producto_id o item_id. En Silver queda una fila por clave vigente. Se elige la versión más reciente y luego se descartan las bajas. Comprobalo con `SELECT * FROM slv_items_pedido WHERE item_id = 2`: en Bronze había un alta y una baja, y en Silver la línea ya no figura. La línea 1 queda con cantidad 2.

En estos archivos cada clave aparece como máximo una vez por archivo; los nombres y prefijos ordenan los lotes cronológicamente. Si el origen entrega varios cambios de una clave en el mismo archivo, hace falta conservar además la secuencia de cambios de DMS para poder ordenarlos.

## Probar el MERGE de Iceberg

Desde dbt/, antes de construir Gold. Para ver los dos lotes por separado, reconstruí solo esta tabla con la carga inicial del taller. La consulta en Athena debe devolver los ítems 1 y 2, ambos con cantidad 1. En PowerShell usá `..\.venv\Scripts\dbt.exe` en lugar de `dbt`.

```sh
dbt run --select slv_items_pedido --full-refresh --vars 'solo_carga_inicial: true' --profiles-dir .
```

```sql
SELECT item_id, cantidad FROM slv_items_pedido WHERE item_id IN (1, 2) ORDER BY item_id;
```

Volvé a correr el modelo con todo el historial. El MERGE por item_id actualiza el ítem 1 a cantidad 2 y borra el ítem 2. Repetí la consulta y luego el run: el resultado debe mantenerse.

```sh
dbt run --select slv_items_pedido --profiles-dir .
```

Volvé a la raíz con `cd ..`.
