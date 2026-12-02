# Conectar dbt Core y construir Bronze y Silver

Abrí una terminal en la raíz de workshop-lakehouse-utn, donde están infra/ y dbt/. Si estás dentro de una de esas carpetas, volvé con `cd ..`. Si ya tenías el clon, actualizalo con `git pull --ff-only` para descargar el asistente scripts/dbt_lab.py. Todos los bloques empiezan y terminan en la raíz.

macOS con Homebrew: `brew install python@3.12`. Ubuntu 24.04: `sudo apt install python3.12 python3.12-venv`. En otras distribuciones instalá Python 3.12 con soporte de venv. Verificá con `python3.12 --version`. En Windows usá `winget install -e --id Python.Python.3.12`, reabrí PowerShell y verificá con `py -3.12 --version`.

Si .venv usa otra versión, ejecutá `deactivate` si está activo. Desde la raíz renombralo con `mv .venv .venv-respaldo` (Bash/Zsh) o `Rename-Item .venv .venv-respaldo` (PowerShell). Elegí otro nombre si el respaldo ya existe. Si .venv ya usa Python 3.12, podés reutilizarlo.

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  if [ ! -e .venv ]; then python3.12 -m venv .venv; fi
  source .venv/bin/activate
  python -c "import sys; from pathlib import Path; print(sys.executable); sys.exit(0 if sys.version_info[:2] == (3, 12) and Path(sys.prefix).resolve() == Path('.venv').resolve() else 'Revisá la versión y la ruta de .venv.')"
  python --version
  python -m pip install dbt-core dbt-athena "botocore[crt]"
  command -v dbt
  .venv/bin/dbt --version
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  if (!(Test-Path .venv)) {
    py -3.12 -m venv .venv
    if ($LASTEXITCODE -ne 0) { throw "Falló la creación de .venv." }
  }
  .\.venv\Scripts\python.exe -c "import sys; from pathlib import Path; print(sys.executable); sys.exit(0 if sys.version_info[:2] == (3, 12) and Path(sys.prefix).resolve() == Path('.venv').resolve() else 'Revisá la versión y la ruta de .venv.')"
  if ($LASTEXITCODE -ne 0) { throw "Revisá el entorno .venv antes de continuar." }
  .\.venv\Scripts\python.exe --version
  if ($LASTEXITCODE -ne 0) { throw "Revisá el entorno .venv antes de continuar." }
  .\.venv\Scripts\python.exe -m pip install dbt-core dbt-athena "botocore[crt]"
  if ($LASTEXITCODE -ne 0) { throw "Revisá el entorno .venv antes de continuar." }
  .\.venv\Scripts\dbt.exe --version
  if ($LASTEXITCODE -ne 0) { throw "Revisá el entorno .venv antes de continuar." }
}
```

Usá el perfil constructor con el que hiciste login y aplicaste Terraform. Si abriste otra terminal, definí `export AWS_PROFILE=workshop` o `$env:AWS_PROFILE = "workshop"` (sustituí workshop si usaste otro perfil). Si venció la sesión, repetí `aws login --profile workshop` con ese mismo nombre. Para perfiles de IAM Identity Center usá `aws sso login --profile workshop`.

El asistente lee `terraform -chdir=infra output -json` y comprueba region, database, workgroup y bucket_consultas antes de pasarlos a dbt. Si faltan, revisá el estado y el apply de la etapa 2. Después ejecuta `dbt debug`, construye Bronze y recién entonces Silver. Cada paso requiere que el anterior termine bien.

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  .venv/bin/python scripts/dbt_lab.py bronze-silver
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  .\.venv\Scripts\python.exe scripts/dbt_lab.py bronze-silver
  if ($LASTEXITCODE -ne 0) { throw "Se detuvo la etapa. Revisá el error anterior." }
}
```

Con Python 3.12.16, dbt-core 1.12.7, dbt-athena 1.11.2 y botocore[crt], dbt debug devolvió «All checks passed!». Con Python 3.15 se reprodujo un fallo de mashumaro al iniciar dbt. La ejecución completa de Bronze, Silver, Gold y sus tests con esa combinación sigue pendiente.

Bronze guarda el historial de cada entidad como una tabla Iceberg. Conserva operación y archivo de origen, y asigna tipos numéricos a las claves, cantidades y precios. Compará las versiones de la línea 2 con esta consulta:

```sql
SELECT op, item_id, cantidad, archivo_origen
FROM brz_items_pedido WHERE item_id = 2 ORDER BY archivo_origen;
```

En Silver queda una fila por clave vigente. Se elige la versión más reciente y luego se descartan las bajas. Comprobalo con `SELECT * FROM slv_items_pedido WHERE item_id = 2`: en Bronze había un alta y una baja, y en Silver la línea ya no figura. La línea 1 queda con cantidad 2.

En estos archivos cada clave aparece como máximo una vez por archivo; los nombres y prefijos ordenan los lotes cronológicamente. Si el origen entrega varios cambios de una clave en el mismo archivo, hace falta conservar además la secuencia de cambios de DMS para poder ordenarlos.
