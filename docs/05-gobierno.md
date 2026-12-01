# Lake Formation · Compartir Gold

Trabajá en tu cuenta personal de AWS, en Norte de Virginia (`us-east-1`). Desde la raíz del clon, obtené los valores de tu despliegue:

```sh
BASE=$(terraform -chdir=infra output -raw database)
BUCKET=$(terraform -chdir=infra output -raw bucket_consultas)
terraform -chdir=infra output -raw workgroup
echo "Rol del equipo: analista-${BASE}"
echo "Resultados del analista: s3://${BUCKET}/resultados-analista/"
```

En PowerShell, podés obtener esos mismos valores así:

```powershell
$base = terraform -chdir=infra output -raw database
$bucket = terraform -chdir=infra output -raw bucket_consultas
terraform -chdir=infra output -raw workgroup
"Rol del equipo: analista-$base"
"Resultados del analista: s3://$bucket/resultados-analista/"
```

Con tu identidad administradora, creá en IAM el rol con el nombre indicado y autorizá a tu identidad a asumirlo. En Athena, usá el prefijo indicado para las consultas del analista. Su acceso S3 a resultados debe limitarse a ese prefijo. El workgroup de Terraform permite que cada cliente indique su ubicación de resultados, así Athena respeta el prefijo del analista. En IAM y Lake Formation, revisá que el analista carezca de lectura directa de los datos y de permisos amplios por `IAMAllowedPrincipals` u otros grants. Los permisos de ejecución necesarios se detallan en el paso 2.

1. En tu cuenta, registrá en Lake Formation la ubicación S3 de las tablas Iceberg (`modelos/` en el bucket de consultas). El rol de registro debe poder leer los objetos. Si la cuenta usa acceso híbrido, habilitá el control de Lake Formation para el par analista/recurso.
2. Concedé al analista DESCRIBE en la base y SELECT sobre fct_ventas, dim_producto, dim_cliente y dim_fecha. Seleccioná las cuatro tablas por nombre. El rol necesita además autorización IAM para ejecutar consultas en el workgroup, consultar metadatos de Glue, invocar lakeformation:GetDataAccess y usar la ubicación de resultados. Para esta prueba usá resultados privados del analista, separados de los del constructor.
3. Con el rol analista, elegí el mismo workgroup y la base del equipo, desactivá la reutilización de resultados y ejecutá la consulta de Gold. Compará el resultado con el de la etapa anterior.
4. Intentá leer slv_items_pedido con ese rol. Debe fallar por falta de permiso. Si funciona, revisá los permisos efectivos antes de dar por terminado el ejercicio.
