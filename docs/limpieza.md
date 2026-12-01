# Limpieza del taller

Trabajá desde la raíz del clon, en us-east-1, con el perfil constructor y el mismo estado que usaste en el taller. Terminá las consultas y los procesos dbt antes de empezar.

## 1. Identificá qué pertenece a tu despliegue

```sh
aws sts get-caller-identity
terraform -chdir=infra output
terraform -chdir=infra state list
```

Si solo aplicaste Landing, pasá al paso 5 con `-var=etapa=1`. Terraform administra ese bucket y sus diez CSV. Desde la etapa 2 también administra el bucket de consultas, el workgroup (incluido su historial), la base de Glue, las cuatro tablas externas y sus particiones. Los modelos de dbt, los archivos de resultados y los permisos creados a mano quedan fuera del estado.

Para la etapa 2 en adelante, guardá los nombres de los outputs en esta terminal.

**Bash / Zsh**

```sh
BASE=$(terraform -chdir=infra output -raw database)
BUCKET=$(terraform -chdir=infra output -raw bucket_consultas)
ROL="analista-${BASE}"
```

**Windows · PowerShell**

```powershell
$BASE = terraform -chdir=infra output -raw database
$BUCKET = terraform -chdir=infra output -raw bucket_consultas
$ROL = "analista-${BASE}"
```

## 2. Eliminá las tablas que creó dbt

Si ejecutaste dbt, abrí Athena con la identidad constructora. Elegí el workgroup y la base de tus outputs. Ejecutá `SHOW TABLES;` y revisá los nombres. Si hay tablas ajenas al taller, detené la limpieza antes de borrar la base. Ejecutá una sentencia por vez. Athena elimina también los datos de cada tabla Iceberg.

```sql
DROP TABLE IF EXISTS dim_cliente;
DROP TABLE IF EXISTS dim_fecha;
DROP TABLE IF EXISTS dim_producto;
DROP TABLE IF EXISTS fct_ventas;
DROP TABLE IF EXISTS slv_clientes;
DROP TABLE IF EXISTS slv_items_pedido;
DROP TABLE IF EXISTS slv_pedidos;
DROP TABLE IF EXISTS slv_productos;
DROP TABLE IF EXISTS brz_clientes;
DROP TABLE IF EXISTS brz_items_pedido;
DROP TABLE IF EXISTS brz_pedidos;
DROP TABLE IF EXISTS brz_productos;
```

## 3. Retirá lo que configuraste en Gobernanza

Solo si hiciste la etapa 5. Con la identidad administradora, abrí Lake Formation y revisá los permisos del rol indicado por `$ROL`. Retirá sus grants del taller (DESCRIBE en la base y SELECT en las cuatro Gold si todavía aparecen), y los opt-ins que hayas creado para ese rol. Retirá el registro de S3 **solo si lo registraste para el ejercicio** y coincide exactamente con el ARN listado:

```sh
aws lakeformation list-resources --query 'ResourceInfoList[].ResourceArn'
aws lakeformation deregister-resource --resource-arn "arn:aws:s3:::${BUCKET}/modelos"
```

Si creaste un rol dedicado al ejercicio, inspeccioná sus políticas. Para cada política inline del ejercicio ejecutá `aws iam delete-role-policy --role-name "$ROL" --policy-name NOMBRE`. Para cada política adjunta ejecutá `aws iam detach-role-policy --role-name "$ROL" --policy-arn ARN` con el valor listado. Eliminá únicamente el rol creado para el taller. Si usaste uno existente, conservá el rol y retirá solo los accesos que agregaste.

```sh
aws iam get-role --role-name "$ROL"
aws iam list-role-policies --role-name "$ROL"
aws iam list-attached-role-policies --role-name "$ROL"
```

```sh
aws iam delete-role --role-name "$ROL"
```

## 4. Vaciá los prefijos del taller

Volvé al perfil constructor. Confirmá que BUCKET coincide con el output bucket_consultas. Este inventario abarca resultados de Athena y objetos residuales de dbt. Los comandos funcionan en Bash/Zsh y PowerShell.

```sh
aws s3 ls "s3://${BUCKET}/" --recursive
aws s3 rm "s3://${BUCKET}/resultados/" --recursive --dryrun
aws s3 rm "s3://${BUCKET}/resultados-analista/" --recursive --dryrun
aws s3 rm "s3://${BUCKET}/modelos/" --recursive --dryrun
```

Después de revisar los nombres, ejecutá:

```sh
aws s3 rm "s3://${BUCKET}/resultados/" --recursive
aws s3 rm "s3://${BUCKET}/resultados-analista/" --recursive
aws s3 rm "s3://${BUCKET}/modelos/" --recursive
aws s3 ls "s3://${BUCKET}/" --recursive
```

La última consulta debe quedar vacía. Si quedan otros prefijos, identificá su dueño. Si configuraste resultados del analista en otra ubicación, limpiá solo el prefijo dedicado a esta práctica.

## 5. Revisá el plan de destrucción y aplicalo

Usá el mismo valor de etapa que aplicaste. Para etapa 2:

```sh
terraform -chdir=infra plan -destroy "-var=etapa=2" "-out=limpieza.tfplan"
terraform -chdir=infra show "limpieza.tfplan"
```

Verificá que figuren tus buckets, tu base y tu workgroup. El siguiente comando ejecuta exactamente el plan guardado, sin volver a pedir confirmación.

```sh
terraform -chdir=infra apply "limpieza.tfplan"
terraform -chdir=infra state list
```

Conservá el estado hasta que la última salida esté vacía. Si el workgroup de un despliegue anterior rechaza el borrado por contener consultas, revisá un plan normal con la misma configuración de ese despliegue y aplicá únicamente si el cambio esperado es habilitar `force_destroy` en ese workgroup. Después generá un nuevo plan de destrucción.
