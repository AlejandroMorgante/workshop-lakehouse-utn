# Lake Formation · Compartir Gold

Para esta etapa, el instructor prepara un rol analista del sandbox y una ubicación de resultados de Athena que ese rol pueda utilizar. La identidad que construyó los modelos conserva su acceso. Usá una base del taller con Lake Formation habilitado y permisos administrados por Lake Formation para el analista. Verificá con el instructor que el rol no reciba permisos amplios por IAMAllowedPrincipals, grants heredados o lectura directa de los objetos de datos en S3.

1. Como administrador del sandbox, registrá en Lake Formation la ubicación S3 de las tablas Iceberg (`modelos/` en el bucket de consultas). El rol de registro debe poder leer los objetos. Si la cuenta usa acceso híbrido, habilitá el control de Lake Formation para el par analista/recurso.
2. Concedé al analista DESCRIBE en la base y SELECT sobre fct_ventas, dim_producto, dim_cliente y dim_fecha. Seleccioná las cuatro tablas por nombre. El rol necesita además autorización IAM para ejecutar consultas en el workgroup, consultar metadatos de Glue, invocar lakeformation:GetDataAccess y usar la ubicación de resultados. Para esta prueba usá resultados privados del analista, separados de los del constructor.
3. Con el rol analista, elegí el mismo workgroup y la base del equipo, desactivá la reutilización de resultados y ejecutá la consulta de Gold. Compará el resultado con el de la etapa anterior.
4. Intentá leer slv_items_pedido con ese rol. Debe fallar por falta de permiso. Si funciona, revisá los permisos efectivos antes de dar por terminado el ejercicio.
