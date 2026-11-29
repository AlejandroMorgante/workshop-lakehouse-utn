# Runbook · Lakehouse en AWS

Seguí los bloques de terminal en Bash o Zsh y ejecutá cada sentencia SQL por separado en el editor de Athena. Usá la misma cuenta, región y copia del repositorio durante la práctica. Conservá ambos archivos de estado de Terraform hasta la limpieza.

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

   Si el CLI pregunta por la región, ingresá `us-east-1`. Si el CLI abre una pestaña normal, cerrala sin identificarte y pegá en la ventana de incógnito la URL de autorización que aparece en la terminal.
3. **En incógnito**, iniciá sesión con tu cuenta personal de AWS y autorizá el acceso. Usá esa ventana también para la consola de Athena y Lake Formation.
4. **En la misma terminal**, ejecutá `aws sts get-caller-identity`. Verificá que `Account` sea el ID de tu cuenta personal y que `Arn` identifique al usuario o rol con el que vas a crear los recursos antes de aplicar Terraform.

Si tu cuenta usa IAM Identity Center, ejecutá `aws configure list-profiles` para identificar tu perfil SSO ya configurado. En el paso 2 exportá su nombre en `AWS_PROFILE`, mantené la región del taller y usá `aws sso login`.

Si `aws login` te devuelve un error de permisos, revisá en IAM si tu usuario o rol tiene los permisos de la política `SignInLocalDevelopmentAccess`. [Requisitos de AWS CLI](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sign-in.html#cli-configure-sign-in-prerequisites)

## 1. Cargar la landing

**Terminal.** Landing y Athena son dos configuraciones raíz de Terraform, cada una con su propio estado local. En un clon nuevo, ejecutá `init` una vez por carpeta para inicializar su backend y preparar los proveedores. Podés repetir `plan` sin volver a inicializar mientras no cambien el backend, los módulos ni los requisitos de proveedores.

```sh
terraform -chdir=infra/01-landing init
terraform -chdir=infra/01-landing plan -out=cambios.tfplan
```

En una cuenta recién preparada, buscá un bucket de landing y diez objetos CSV bajo `tienda/`. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform -chdir=infra/01-landing show cambios.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform -chdir=infra/01-landing apply cambios.tfplan
aws s3 ls "s3://$(terraform -chdir=infra/01-landing output -raw bucket)/tienda/" --recursive
```

**Comprobación.** Deben aparecer cuatro prefijos bajo `tienda/`, uno por entidad, y diez CSV en total. Cada entidad incluye un `0/0/0/LOAD00000001.csv`.

## 2. Crear el workgroup y registrar las tablas

**Terminal.**

```sh
terraform -chdir=infra/02-athena init
terraform -chdir=infra/02-athena plan -out=cambios.tfplan
```

Buscá el workgroup SQL, el bucket de consultas, la base de Glue, las cuatro tablas externas y sus particiones. Para generar este plan, primero completá el apply de landing: Athena lee los outputs del estado de esa carpeta. Revisá el resumen de altas, modificaciones y bajas. Para volver a ver el detalle, ejecutá `terraform -chdir=infra/02-athena show cambios.tfplan`. Cuando estés conforme, aplicá el plan guardado. Este comando ejecuta los cambios sin pedir otra confirmación.

```sh
terraform -chdir=infra/02-athena apply cambios.tfplan
terraform -chdir=infra/02-athena output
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

3. Vaciá el bucket indicado por `terraform -chdir=infra/02-athena output -raw bucket_consultas` desde S3. Limpiá también los resultados del analista correspondientes al taller.
4. Desde la raíz, con el perfil constructor, destruí en orden inverso y revisá los nombres antes de confirmar:

```sh
terraform -chdir=infra/02-athena destroy
terraform -chdir=infra/01-landing destroy
```

**Comprobación.** Ejecutá `terraform -chdir=infra/02-athena state list` y `terraform -chdir=infra/01-landing state list`. Ambos estados deben quedar vacíos.

## Antes de dejar la PC del laboratorio

1. Completá la limpieza de AWS de la sección anterior. Si un `destroy` falla, conservá la carpeta del taller para poder reintentarlo.
2. Cuando ambos estados estén vacíos, salí de la raíz del clon con `cd ..`. Desde el explorador de archivos, eliminá tu carpeta `workshop-lakehouse-utn/`, incluidos los estados locales, sus backups y los directorios `.terraform/`. Si usaste la papelera, eliminá de ella únicamente esa carpeta.
3. En la misma terminal y con el perfil del taller, ejecutá `aws logout`. Si ingresaste con `aws sso login`, ejecutá `aws sso logout`.
4. Cerrá **todas las ventanas de incógnito** de Chrome que usaste en la PC y cerrá la terminal.
