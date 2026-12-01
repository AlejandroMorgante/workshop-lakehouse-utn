# Limpieza del taller

Desde la raíz del clon, usá el perfil constructor, el mismo estado y la configuración de tu equipo. Terminá las consultas de Athena antes de empezar.

## 1. Volvemos a etapa 2

Si aplicaste Gobernanza, ejecutá:

```sh
terraform -chdir=infra apply "-var=etapa=2"
```

Antes de confirmar, verificá que el plan retira solo recursos de la etapa 5: los roles del analista y de registro, sus políticas, los permisos de Lake Formation, el registro de modelos/ y el workgroup del analista. Athena, Glue y S3 siguen disponibles para dbt. Si ya estás en etapa 2, seguí al paso 2.

## 2. dbt borra las tablas Iceberg

Usá las variables de conexión y el entorno dbt de la etapa 3. Desde la raíz:

```sh
cd dbt
dbt run-operation limpiar_modelos --profiles-dir .
cd ..
```

En PowerShell, si instalaste dbt sin activar el entorno, usá `..\.venv\Scripts\dbt.exe` en lugar de `dbt` desde esa carpeta. La macro ejecuta DROP TABLE IF EXISTS para los 12 modelos de Gold, Silver y Bronze. Avanzá cuando termine correctamente.

## 3. Terraform destruye la etapa 2

```sh
terraform -chdir=infra destroy "-var=etapa=2"
terraform -chdir=infra state list
```

Revisá los nombres antes de confirmar. Terraform elimina los recursos restantes, incluidas las tablas externas y particiones de Glue, la base, el workgroup y los dos buckets. El bucket de consultas se vacía por completo. Al terminar, state list debe quedar vacío.

Si solo aplicaste Landing, pasá directamente al paso 3 usando `-var=etapa=1`. Si aplicaste Catálogo pero nunca construiste modelos con dbt, omití el paso 2.

## Atajo desde la raíz

```sh
python scripts/limpiar.py
```

En Windows también podés usar `py -3 scripts/limpiar.py`. El script detecta hasta dónde llegaste y ejecuta la secuencia correspondiente. Conservá el estado si falla algún paso. Para despliegues anteriores a force_destroy, revisá y aplicá esa opción en el bucket de consultas antes de destruirlo.
