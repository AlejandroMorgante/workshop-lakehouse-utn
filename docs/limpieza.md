# Limpieza del taller

Trabajá desde la raíz del clon, en us-east-1, con el perfil constructor y el mismo estado que usaste en el taller. Terminá las consultas y los procesos dbt antes de empezar.

## 1. Identificá qué pertenece a tu despliegue

```sh
aws sts get-caller-identity
terraform -chdir=infra output
terraform -chdir=infra state list
```

Si solo aplicaste Landing, pasá al paso 5 con `-var=etapa=1`. Terraform administra ese bucket y sus diez CSV. Desde la etapa 2 también administra el bucket de consultas, el workgroup (incluido su historial), la base de Glue, las cuatro tablas externas y sus particiones. Los modelos de dbt, los archivos de resultados quedan fuera del estado.

Para la etapa 2 en adelante, guardá los nombres de los outputs en esta terminal.

**Bash / Zsh**

```sh
BASE=$(terraform -chdir=infra output -raw database)
BUCKET=$(terraform -chdir=infra output -raw bucket_consultas)
```

**Windows · PowerShell**

```powershell
$BASE = terraform -chdir=infra output -raw database
$BUCKET = terraform -chdir=infra output -raw bucket_consultas
```

## 2. Retirá Gobernanza si aplicaste la etapa 5

Con el perfil constructor, volvé a la etapa 2 antes de eliminar tablas Iceberg. El plan retira los grants, el registro, los roles del taller y el workgroup del analista. Verificá que conserva Landing y Catálogo.

```sh
terraform -chdir=infra plan "-var=etapa=2" "-out=retirar-gobierno.tfplan"
terraform -chdir=infra show "retirar-gobierno.tfplan"
terraform -chdir=infra apply "retirar-gobierno.tfplan"
```

## 3. Eliminá las tablas que creó dbt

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

## 4. Revisá qué contiene el bucket de consultas

Volvé al perfil constructor y verificá el bucket_consultas de tu equipo. Al destruir este bucket dedicado, Terraform elimina todos los objetos que queden dentro, incluidos resultados de Athena y archivos residuales de dbt. Si encontrás datos ajenos al taller, detenete antes de aplicar el plan.

```sh
aws s3 ls "s3://${BUCKET}/" --recursive
```

Si el bucket ya existía antes de este cambio, revisá y aplicá un plan normal de etapa 2 con el mismo estado y equipo para guardar force_destroy en el estado antes de planificar la destrucción. Si el plan propone reemplazos inesperados, no lo apliques.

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
