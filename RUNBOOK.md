# Runbook · Lakehouse en AWS

Usá Bash, Zsh o PowerShell para los comandos de terminal y ejecutá cada sentencia SQL por separado en el editor de Athena. Usá la misma cuenta, región y copia del repositorio durante la práctica. Conservá el archivo de estado de Terraform hasta la limpieza.

## Preparar el entorno

Si ya clonaste el repo, abrí una terminal en su raíz. Para empezar desde cero:

```sh
git clone https://github.com/AlejandroMorgante/workshop-lakehouse-utn.git
cd workshop-lakehouse-utn
```

Usá AWS CLI 2.32.0 o superior, Terraform 1.7 o superior (serie 1.x) y Python con venv.

1. **En Google Chrome**, abrí el menú ⋮ y elegí **Nueva ventana de incógnito**. El atajo es `Ctrl + Mayús + N` en Windows/Linux o `⌘ + Mayús + N` en macOS.
2. **En la terminal**, seleccioná el perfil local del taller y la región Norte de Virginia. Ejecutá:

   ```sh
   export AWS_PROFILE=workshop
   export AWS_REGION=us-east-1
   export AWS_DEFAULT_REGION=us-east-1
   aws login
   ```

   En PowerShell, usá:

   ```powershell
   $env:AWS_PROFILE = "workshop"
   $env:AWS_REGION = "us-east-1"
   $env:AWS_DEFAULT_REGION = "us-east-1"
   aws login
   ```

   Si el CLI pregunta por la región, ingresá `us-east-1`. Si el CLI abre una pestaña normal, cerrala sin identificarte y pegá en la ventana de incógnito la URL de autorización que aparece en la terminal.
3. **En incógnito**, iniciá sesión con tu cuenta personal de AWS y autorizá el acceso. Usá esa ventana también para la consola de Athena y Lake Formation.
4. **En la misma terminal**, ejecutá `aws sts get-caller-identity`. Verificá que `Account` sea el ID de tu cuenta personal y que `Arn` identifique al usuario o rol con el que vas a crear los recursos antes de aplicar Terraform.

Si tu cuenta usa IAM Identity Center, ejecutá `aws configure list-profiles` para identificar tu perfil SSO ya configurado. En el paso 2 exportá su nombre en `AWS_PROFILE`, mantené la región del taller y usá `aws sso login`.

Si `aws login` te devuelve un error de permisos, revisá en IAM si tu usuario o rol tiene los permisos de la política `SignInLocalDevelopmentAccess`. [Requisitos de AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html#cli-configure-sign-in-prerequisites)

## 1. Cargar la landing

**Terminal.** Desde la raíz del clon, inicializá `infra/` una sola vez. Landing y Athena son módulos locales que comparten el proveedor AWS y el estado `infra/terraform.tfstate`. La etapa 1 habilita Landing; la etapa 2 conserva Landing y agrega Athena y Glue. Podés repetir `plan` sin volver a inicializar mientras no cambien el backend, los módulos ni los requisitos de proveedores.

```sh
terraform -chdir=infra init
terraform -chdir=infra plan -var=etapa=1 -out=etapa-1.tfplan
```

En una cuenta recién preparada, buscá un bucket de landing y diez objetos CSV bajo `tienda/`. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform -chdir=infra show etapa-1.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform -chdir=infra apply etapa-1.tfplan
aws s3 ls "s3://$(terraform -chdir=infra output -raw bucket)/tienda/" --recursive
```

En PowerShell, reemplazá el listado de S3 por:

```powershell
$bucket = terraform -chdir=infra output -raw bucket
aws s3 ls "s3://$bucket/tienda/" --recursive
```

**Comprobación.** Deben aparecer cuatro prefijos bajo `tienda/`, uno por entidad, y diez CSV en total. Cada entidad incluye un `0/0/0/LOAD00000001.csv`.

## 2. Crear el workgroup y registrar las tablas

**Terminal.**

```sh
terraform -chdir=infra plan -var=etapa=2 -out=etapa-2.tfplan
```

Buscá el workgroup SQL, el bucket de consultas, la base de Glue, las cuatro tablas externas y sus particiones. Si ya aplicaste la etapa 1, el plan debe conservar el bucket de landing y sus objetos. Una vez aplicada la etapa 2, usá `-var=etapa=2` en los planes siguientes: volver a 1 propone retirar el módulo Athena. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform -chdir=infra show etapa-2.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform -chdir=infra apply etapa-2.tfplan
terraform -chdir=infra output
```

**Athena.** Elegí Norte de Virginia (`us-east-1`), el workgroup del output `workgroup`, el catálogo `AwsDataCatalog` y la base del output `database`. Ejecutá:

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

**Terminal.** Desde la raíz, prepará el entorno dbt una vez. En Bash o Zsh:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install dbt-core dbt-athena "boto3[crt]"
```

En Git Bash con Python para Windows, usá `source .venv/Scripts/activate` para activar el entorno.

En Windows, también podés ejecutar dbt directamente desde PowerShell. Desde la raíz:

```powershell
$env:AWS_REGION = terraform -chdir=infra output -raw region
$env:GLUE_DATABASE = terraform -chdir=infra output -raw database
$env:ATHENA_WORKGROUP = terraform -chdir=infra output -raw workgroup
$env:BUCKET_CONSULTAS = terraform -chdir=infra output -raw bucket_consultas
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install dbt-core dbt-athena "boto3[crt]"
.\.venv\Scripts\dbt.exe debug --project-dir dbt --profiles-dir dbt
.\.venv\Scripts\dbt.exe run --select path:models/bronze --project-dir dbt --profiles-dir dbt
.\.venv\Scripts\dbt.exe run --select path:models/silver --project-dir dbt --profiles-dir dbt
```

Para construir y probar Gold en PowerShell, usá el mismo ejecutable con
`.\.venv\Scripts\dbt.exe build --select path:models/gold --project-dir dbt --profiles-dir dbt`.

En Bash o Zsh, seguí con los comandos de abajo.

Cargá las variables de conexión desde los outputs. Si retomás en otra terminal, reactivá `.venv` y volvé a exportar estas variables con el mismo perfil AWS.

```sh
export AWS_REGION="$(terraform -chdir=infra output -raw region)"
export GLUE_DATABASE="$(terraform -chdir=infra output -raw database)"
export ATHENA_WORKGROUP="$(terraform -chdir=infra output -raw workgroup)"
export BUCKET_CONSULTAS="$(terraform -chdir=infra output -raw bucket_consultas)"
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

**Consola de Lake Formation, administrador.** Prepará el rol analista del equipo y su ubicación de resultados siguiendo la [guía de gobierno](docs/05-gobierno.md). Registrá el prefijo de modelos del taller y concedé al analista DESCRIBE en la base y SELECT en `dim_cliente`, `dim_producto`, `dim_fecha` y `fct_ventas`. Si usás acceso híbrido, completá la activación para ese rol y esos recursos. Esta etapa es manual.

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

3. Vaciá el bucket indicado por `terraform -chdir=infra output -raw bucket_consultas` desde S3. Limpiá también los resultados del analista correspondientes al taller.
4. Eliminá el rol IAM del analista si lo creaste exclusivamente para esta práctica.
5. Desde la raíz, con el perfil constructor, ejecutá el destroy de la raíz y revisá los nombres antes de confirmar:

```sh
terraform -chdir=infra destroy -var=etapa=2
```

Si solo aplicaste la etapa 1, ejecutá `terraform -chdir=infra destroy -var=etapa=1` para retirar la landing.

**Comprobación.** Ejecutá `terraform -chdir=infra state list`. El estado debe quedar vacío.

## Antes de dejar la PC del laboratorio

1. Completá la limpieza de AWS de la sección anterior. Si un `destroy` falla, conservá la carpeta del taller para poder reintentarlo.
2. Cuando el estado esté vacío, salí de la raíz del clon con `cd ..`. Desde el explorador de archivos, eliminá tu carpeta `workshop-lakehouse-utn/`, incluidos el estado local, sus backups y el directorio `.terraform/`. Si usaste la papelera, eliminá de ella únicamente esa carpeta.
3. En la misma terminal y con el perfil del taller, ejecutá `aws logout`. Si ingresaste con `aws sso login`, ejecutá `aws sso logout`.
4. Cerrá **todas las ventanas de incógnito** de Chrome que usaste en la PC y cerrá la terminal.
