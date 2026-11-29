# Runbook · Lakehouse en AWS

Seguí los bloques de terminal en Bash o Zsh y ejecutá cada sentencia SQL por separado en el editor de Athena. Usá la misma cuenta, región y copia del repositorio durante la práctica. Conservá ambos archivos de estado de Terraform hasta la limpieza.

## Preparar el entorno

Si ya clonaste el repo, abrí una terminal en su raíz. Para empezar desde cero:

```sh
git clone https://github.com/AlejandroMorgante/workshop-lakehouse-utn.git
cd workshop-lakehouse-utn
```

Usá AWS CLI 2.32.0 o superior, Terraform 1.7 o superior (serie 1.x) y Python con venv. Para ingresar con tu usuario o rol de la consola, abrí la sesión y elegí la cuenta del sandbox en el navegador. Si te pide región, indicá la asignada por el instructor.

```sh
aws login
aws sts get-caller-identity
```

Comprobá que `Account` y `Arn` correspondan al sandbox antes del primer apply. El CLI usa el perfil activo (por defecto, `default`). Si querés un perfil dedicado, exportá `AWS_PROFILE=workshop` antes del login y usá esa terminal para Terraform y dbt. Si el instructor te dio un perfil de IAM Identity Center, exportá su nombre en `AWS_PROFILE` y usá `aws sso login`.

El administrador del sandbox debe habilitar el inicio de sesión local para tu identidad IAM. [Requisitos de AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html#cli-configure-sign-in-prerequisites)

En las PCs compartidas de la UTN, usá la cuenta temporal del sistema si está disponible. Para el acceso web, usá una ventana privada o de invitado y evitá guardar contraseñas. Si el CLI abre el navegador habitual, copiá la URL de autorización en la ventana privada antes de identificarte.

## 1. Cargar la landing

**Terminal.** Revisá el plan que presenta cada apply antes de confirmarlo.

```sh
terraform -chdir=infra/01-landing init
terraform -chdir=infra/01-landing apply
aws s3 ls "s3://$(terraform -chdir=infra/01-landing output -raw bucket)/tienda/" --recursive
```

**Comprobación.** Deben aparecer cuatro prefijos bajo `tienda/`, uno por entidad, y diez CSV en total. Cada entidad incluye un `0/0/0/LOAD00000001.csv`.

## 2. Crear el workgroup y registrar las tablas

**Terminal.**

```sh
terraform -chdir=infra/02-athena init
terraform -chdir=infra/02-athena apply
terraform -chdir=infra/02-athena output
```

**Athena.** Elegí la región del taller, el workgroup del output `workgroup`, el catálogo `AwsDataCatalog` y la base del output `database`. Ejecutá:

```sql
SHOW TABLES;
```

```sql
SELECT op, pedido_id, estado, "$path" AS archivo
FROM pedidos
WHERE pedido_id = '1001'
ORDER BY anio, mes, dia;
```

**Comprobación.** Debés encontrar clientes, productos, pedidos e items_pedido. Para el pedido 1001 aparecen tres versiones en orden: pendiente, pagado y enviado.

## 3. Construir Bronze y Silver

**Terminal.** Desde la raíz, prepará el entorno dbt una vez:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install dbt-core dbt-athena
```

Cargá las variables de conexión desde los outputs. Si retomás en otra terminal, reactivá `.venv` y volvé a exportar estas variables con el mismo perfil AWS.

```sh
export AWS_REGION="$(terraform -chdir=infra/01-landing output -raw region)"
export GLUE_DATABASE="$(terraform -chdir=infra/02-athena output -raw database)"
export ATHENA_WORKGROUP="$(terraform -chdir=infra/02-athena output -raw workgroup)"
export BUCKET_CONSULTAS="$(terraform -chdir=infra/02-athena output -raw bucket_consultas)"
cd dbt
dbt debug --profiles-dir .
dbt run --select path:models/bronze --profiles-dir .
dbt run --select path:models/silver --profiles-dir .
cd ..
```

**Athena.** Verificá el efecto de la baja de la línea 2:

```sql
SELECT op, item_id, cantidad, archivo_origen
FROM brz_items_pedido WHERE item_id = 2 ORDER BY archivo_origen;
```

```sql
SELECT * FROM slv_items_pedido WHERE item_id = 2;
```

**Comprobación.** Bronze conserva el alta y la baja. Silver devuelve cero filas para esa clave.

## 4. Construir Gold y conciliar ventas

**Terminal.** Desde la raíz y con el entorno de la etapa 3 activo:

```sh
cd dbt
dbt build --select path:models/gold --profiles-dir .
cd ..
```

**Athena.** Ejecutá primero [ventas_silver.sql](consultas/ventas_silver.sql) y luego [ventas_gold.sql](consultas/ventas_gold.sql) en la misma base. Ambas deben devolver:

| Período | Categoría | Importe |
| --- | --- | ---: |
| 2026-10 | Accesorios | 24.00 |
| 2026-10 | Pantallas | 140.00 |
| 2026-11 | Accesorios | 50.00 |

## 5. Probar permisos con Lake Formation

**Consola de Lake Formation, administrador.** El instructor prepara el rol analista y su ubicación privada de resultados según la [guía de gobierno](docs/05-gobierno.md). Registrá el prefijo de modelos del taller y concedé al analista DESCRIBE en la base y SELECT en `dim_cliente`, `dim_producto`, `dim_fecha` y `fct_ventas`. Si usás acceso híbrido, completá la activación para ese rol y esos recursos. Esta etapa es manual.

**Consola de Athena, rol analista.** Elegí el workgroup y la base del taller, usá la ubicación privada de resultados del analista y desactivá la reutilización de resultados. Ejecutá [ventas_gold.sql](consultas/ventas_gold.sql) y luego:

```sql
SELECT * FROM slv_items_pedido LIMIT 1;
```

**Comprobación.** Gold devuelve los tres subtotales anteriores. La lectura de Silver debe fallar por autorización. Si fallan ambas consultas, verificá primero identidad, workgroup y acceso a la ubicación de resultados.

## Limpieza

1. Como administrador, revocá los grants del ejercicio y retirá el registro de la ubicación si lo creaste para el taller.
2. En Athena, volvé a la identidad constructora y verificá que la base seleccionada sea la del equipo. Eliminá únicamente las tablas Iceberg creadas por dbt, una sentencia por ejecución.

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

3. Vaciá el bucket indicado por `terraform -chdir=infra/02-athena output -raw bucket_consultas` desde S3. Limpiá también los resultados del analista correspondientes al taller.
4. Desde la raíz, con el perfil constructor, destruí en orden inverso y revisá los nombres antes de confirmar:

```sh
terraform -chdir=infra/02-athena destroy
terraform -chdir=infra/01-landing destroy
```

**Comprobación.** Ejecutá `terraform -chdir=infra/02-athena state list` y `terraform -chdir=infra/01-landing state list`. Ambos estados deben quedar vacíos.

## Antes de dejar la PC del laboratorio

1. Completá la limpieza de AWS y verificá ambos estados de Terraform antes de cerrar sesión o borrar archivos.
2. En la terminal que usaste para el taller, ejecutá `aws logout`. Si elegiste un perfil por nombre, usá `aws logout --profile workshop` con el nombre correspondiente. Si entraste con IAM Identity Center, usá `aws sso logout`.
3. Cerrá sesión en la consola web de AWS y en el proveedor de identidad si lo usaste. Cerrá todas las ventanas privadas o de invitado que abriste.
4. Retirá los archivos de tu práctica (clon, estados de Terraform y descargas de Athena) y cerrá la sesión del sistema operativo. Si la UTN usa perfiles de sistema descartables, seguí el procedimiento del laboratorio para restablecerlos. El logout del CLI borra las credenciales en caché de esa sesión; la configuración del perfil y los archivos de trabajo pueden permanecer en disco. Conservá la configuración de AWS que pertenezca al laboratorio o a otros usuarios.
