# Compartir Gold con Lake Formation

Después de construir las doce tablas con dbt, usá desde la raíz el mismo perfil constructor, estado y equipo. El constructor debe poder administrar los permisos de Lake Formation del taller, registrar la ubicación y pasar el rol de registro a Lake Formation. Usá una identidad IAM de usuario o rol, con el mismo perfil para Terraform y AWS CLI.

## Antes del grant

```sh
terraform -chdir=infra init
terraform -chdir=infra plan "-var=etapa=5" "-out=gobierno.tfplan"
terraform -chdir=infra show "gobierno.tfplan"
terraform -chdir=infra apply "gobierno.tfplan"
```

Terraform registra exclusivamente el prefijo modelos/ en modo Lake Formation, crea el rol de registro y el rol analista, y configura un workgroup exclusivo con resultados en resultados-analista/. El analista puede describir la base. Todavía no tiene SELECT. El módulo retira el permiso heredado de IAMAllowedPrincipals si existe en la base y en las doce tablas Iceberg del equipo. No cambia los ajustes globales de la cuenta. Si ya configuraste gobernanza a mano, reconciliá los recursos existentes con el estado antes del apply.

La AWS CLI asume el rol automáticamente al usar el perfil workshop-analista. Configuralo una vez (si tu perfil constructor tiene otro nombre, reemplazá workshop):

```sh
aws configure set role_arn "$(terraform -chdir=infra output -raw rol_analista_arn)" --profile workshop-analista
aws configure set source_profile workshop --profile workshop-analista
```

En Bash/Zsh usá el Python del entorno de dbt. En Windows podés sustituir python por py -3. El script verifica la identidad, ejecuta SELECT 1 y luego la consulta de Gold. El primer SELECT debe funcionar; la consulta de Gold debe fallar por autorización.

```sh
python scripts/probar_acceso.py antes
```

## Después del grant

```sh
terraform -chdir=infra plan "-var=etapa=5" "-var=autorizar_gold=true" "-out=gold.tfplan"
terraform -chdir=infra show "gold.tfplan"
terraform -chdir=infra apply "gold.tfplan"
python scripts/probar_acceso.py despues
python scripts/probar_acceso.py silver
```

El segundo plan agrega cuatro grants SELECT. Con el mismo rol y la misma consulta, Gold debe devolver los tres subtotales de la etapa 4. Silver sigue restringida. Athena puede ocultar una tabla sin permisos como inexistente: verificá con el constructor que la tabla existe antes de interpretar ese error. Si falla SELECT 1, revisá el perfil, el workgroup y la ubicación de resultados antes de evaluar Lake Formation.

Para volver a ejecutar DDL de Iceberg o limpiar, regresá primero a etapa 2 siguiendo la [guía de limpieza](limpieza.md). Eso retira la gobernanza mientras las tablas aún existen.
