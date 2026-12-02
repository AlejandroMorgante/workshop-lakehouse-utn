# Compartir tablas por LF-Tag

## Crear el rol analista

Desde la raíz del clon, con el perfil constructor de las etapas anteriores. El primer apply permite ejecutar consultas en Athena y describir la base en Lake Formation. [Política IAM del workgroup](https://github.com/AlejandroMorgante/workshop-lakehouse-utn/blob/f2a1b82913f1e649cdd19b302750aa54f481e59e/infra/05-gobierno/main.tf#L47-L61) · [Permiso DESCRIBE](https://github.com/AlejandroMorgante/workshop-lakehouse-utn/blob/f2a1b82913f1e649cdd19b302750aa54f481e59e/infra/05-gobierno/main.tf#L105-L110).

```sh
cd infra
terraform apply "-var=etapa=5"
```

## Asumir el rol

Configurá el perfil workshop-analista. Si tu perfil constructor tiene otro nombre, reemplazá workshop en source_profile. Al usar --profile workshop-analista, la CLI llama a STS AssumeRole. [Quién puede asumir el rol](https://github.com/AlejandroMorgante/workshop-lakehouse-utn/blob/f2a1b82913f1e649cdd19b302750aa54f481e59e/infra/05-gobierno/main.tf#L20-L28).

```sh
aws configure set role_arn "$(terraform output -raw rol_analista_arn)" --profile workshop-analista
aws configure set source_profile workshop --profile workshop-analista
aws configure set region us-east-1 --profile workshop-analista
aws sts get-caller-identity --profile workshop-analista --query Arn --output text
```

## Consultar Gold antes del permiso

El ARN debe contener assumed-role/analista-. Ejecutá la consulta y guardá su ID en la misma terminal.

Bash / Zsh

```sh
query_id=$(aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT sum(importe) FROM fct_ventas" --query QueryExecutionId --output text)
```

PowerShell

```powershell
$query_id = aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT sum(importe) FROM fct_ventas" --query QueryExecutionId --output text
```

## Ver el estado

Si figura QUEUED o RUNNING, repetí este comando. Antes del permiso, esperá FAILED y revisá que el motivo sea la falta de acceso a la tabla.

```sh
aws athena get-query-execution --profile workshop-analista --query-execution-id "$query_id" --query QueryExecution.Status --output table
```

## Conceder SELECT por LF-Tag

Con autorizar_gold=true, Terraform concede SELECT al rol analista sobre las tablas con el LF-Tag public del equipo. [Permiso SELECT y filtro por LF-Tag](https://github.com/AlejandroMorgante/workshop-lakehouse-utn/blob/f2a1b82913f1e649cdd19b302750aa54f481e59e/infra/05-gobierno/main.tf#L112-L124) · [Dónde dbt marca fct_ventas como public](https://github.com/AlejandroMorgante/workshop-lakehouse-utn/blob/f2a1b82913f1e649cdd19b302750aa54f481e59e/dbt/models/gold/fct_ventas.sql#L1).

```sh
terraform apply "-var=etapa=5" "-var=autorizar_gold=true"
```

## Repetir la consulta

Bash / Zsh

```sh
query_id=$(aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT sum(importe) FROM fct_ventas" --query QueryExecutionId --output text)
```

PowerShell

```powershell
$query_id = aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT sum(importe) FROM fct_ventas" --query QueryExecutionId --output text
```

Consultá el estado del nuevo SELECT. Si sigue en RUNNING o QUEUED, repetí este comando.

```sh
aws athena get-query-execution --profile workshop-analista --query-execution-id "$query_id" --query QueryExecution.Status --output table
```

Cuando figure SUCCEEDED, leé el total esperado de 214,00.

```sh
aws athena get-query-results --profile workshop-analista --query-execution-id "$query_id" --output table
```

## Probar una tabla unclassified

Usá el mismo rol y workgroup para consultar Silver. Volvé a usar el comando de estado. Esta consulta debe fallar por permisos.

Bash / Zsh

```sh
query_id=$(aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT item_id FROM slv_items_pedido LIMIT 1" --query QueryExecutionId --output text)
```

PowerShell

```powershell
$query_id = aws athena start-query-execution --profile workshop-analista --work-group "$(terraform output -raw workgroup_analista)" --query-execution-context "Database=$(terraform output -raw database)" --query-string "SELECT item_id FROM slv_items_pedido LIMIT 1" --query QueryExecutionId --output text
```

Volvé a la raíz con `cd ..` para seguir con la [limpieza](limpieza.md).
