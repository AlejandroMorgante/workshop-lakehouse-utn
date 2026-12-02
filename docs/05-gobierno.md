# Compartir tablas por LF-Tag

## Crear el rol analista

Desde la raíz del clon, con el perfil constructor de las etapas anteriores. Terraform registra modelos/ en Lake Formation y crea el rol y su workgroup de Athena.

```sh
cd infra
terraform apply "-var=etapa=5"
```

## Asumir el rol

Configurá el perfil workshop-analista. Si tu perfil constructor tiene otro nombre, reemplazá workshop en source_profile. Al usar --profile workshop-analista, la CLI llama a STS AssumeRole.

```sh
aws configure set role_arn "$(terraform output -raw rol_analista_arn)" --profile workshop-analista
aws configure set source_profile workshop --profile workshop-analista
aws configure set region us-east-1 --profile workshop-analista
aws sts get-caller-identity --profile workshop-analista --query Arn --output text
```

## Consultar Gold antes del permiso

El ARN debe contener assumed-role/analista-. Ejecutá esta consulta con ese perfil. Athena devuelve un QueryExecutionId.

```sh
aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT sum(importe) FROM fct_ventas"
```

## Ver el estado

Reemplazá ID_CONSULTA por el ID que devolvió Athena. Si sigue en QUEUED o RUNNING, repetí el comando. Esperá FAILED y revisá el motivo: debe corresponder al acceso a la tabla.

```sh
aws athena get-query-execution --profile workshop-analista --query-execution-id ID_CONSULTA --query QueryExecution.Status --output table
```

## Conceder SELECT por LF-Tag

Con el perfil constructor, aplicá el permiso de lectura sobre las tablas del equipo clasificadas como public.

```sh
terraform apply "-var=etapa=5" "-var=autorizar_gold=true"
```

## Repetir la consulta

Volvé a ejecutar el mismo SELECT sobre fct_ventas y consultá el estado con el nuevo ID. Cuando figure SUCCEEDED, leé el resultado: 214,00.

```sh
aws athena get-query-results --profile workshop-analista --query-execution-id ID_CONSULTA --output table
```

## Probar una tabla unclassified

Usá el mismo rol y workgroup para consultar Silver. Comprobá el estado con el ID de esta ejecución: debe fallar por permisos.

```sh
aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT item_id FROM slv_items_pedido LIMIT 1"
```

Volvé a la raíz con `cd ..` para seguir con la [limpieza](limpieza.md).
