# Limpieza del taller

Desde la raíz del clon, usá el perfil constructor, el mismo estado y la configuración de tu equipo. Terminá las consultas de Athena antes de empezar.

## 1. Volvemos a etapa 2

Si aplicaste Gobernanza, ejecutá:

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  terraform -chdir=infra apply "-var=etapa=2"
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  terraform -chdir=infra apply "-var=etapa=2"
  if ($LASTEXITCODE -ne 0) { throw "Terraform se detuvo." }
}
```

Antes de confirmar, verificá que el plan retira solo recursos de la etapa 5: los roles del analista y de registro, sus políticas, los permisos de Lake Formation, el registro de modelos/ y el workgroup del analista. Athena, Glue y S3 siguen disponibles para dbt. Si ya estás en etapa 2, seguí al paso 2.

## 2. dbt borra las tablas Iceberg

Abrí una terminal en la raíz de workshop-lakehouse-utn, donde están infra/ y dbt/. Si estás dentro de una de esas carpetas, volvé con `cd ..`. Todos los bloques empiezan y terminan en la raíz.

Usá el perfil constructor con el que hiciste login y aplicaste Terraform. Si abriste otra terminal, definí `export AWS_PROFILE=workshop` o `$env:AWS_PROFILE = "workshop"` (sustituí workshop si usaste otro perfil). Si venció la sesión, repetí `aws login --profile workshop` con ese mismo nombre. Para perfiles de IAM Identity Center usá `aws sso login --profile workshop`.

El asistente valida los outputs y la conexión antes de ejecutar `dbt run-operation limpiar_modelos`. Avanzá al destroy solo cuando termine correctamente.

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  .venv/bin/python scripts/dbt_lab.py limpiar
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  .\.venv\Scripts\python.exe scripts/dbt_lab.py limpiar
  if ($LASTEXITCODE -ne 0) { throw "Se detuvo la etapa. Revisá el error anterior." }
}
```

## 3. Terraform destruye la etapa 2

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  terraform -chdir=infra destroy "-var=etapa=2"
  terraform -chdir=infra state list
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  terraform -chdir=infra destroy "-var=etapa=2"
  if ($LASTEXITCODE -ne 0) { throw "Terraform se detuvo." }
  terraform -chdir=infra state list
  if ($LASTEXITCODE -ne 0) { throw "Revisá el estado." }
}
```

Revisá los nombres antes de confirmar. Terraform elimina los recursos restantes, incluidas las tablas externas y particiones de Glue, la base, el workgroup y los dos buckets. El bucket de consultas se vacía por completo. Al terminar, state list debe quedar vacío.

Si solo aplicaste Landing, pasá directamente al paso 3 usando `-var=etapa=1`. Si aplicaste Catálogo pero nunca construiste modelos con dbt, omití el paso 2.

## Atajo desde la raíz

Bash / Zsh

```sh
(
  set -e
  [ -d infra ] && [ -d dbt ] || { echo "Volvé a la raíz del clon (infra/ y dbt/)." >&2; exit 1; }
  python3 scripts/limpiar.py
)
```

PowerShell

```powershell
& {
  $ErrorActionPreference = "Stop"
  if (!(Test-Path infra -PathType Container) -or !(Test-Path dbt -PathType Container)) { throw "Volvé a la raíz del clon (infra/ y dbt/)." }
  py -3.12 scripts/limpiar.py
  if ($LASTEXITCODE -ne 0) { throw "Falló la limpieza." }
}
```

El script detecta hasta dónde llegaste y ejecuta la secuencia correspondiente. Conservá el estado si falla algún paso. Para despliegues anteriores a force_destroy, revisá y aplicá esa opción en el bucket de consultas antes de destruirlo.
