# Workshop 2 · Lakehouse  
## Athena SQL + Glue Data Catalog + Lake Formation

Terraform crea la landing en S3, registra las cuatro tablas del OLTP en Glue Data Catalog y configura el workgroup de Athena SQL. dbt Core materializa las capas Bronze y Silver y el esquema estrella de Gold como tablas Iceberg. En la etapa 5, Terraform registra los modelos en Lake Formation, crea los roles y administra el acceso de lectura a Gold.

**[Abrir el runbook paso a paso](RUNBOOK.md)** · Comandos de Terraform y dbt, consultas en Athena, prueba de permisos y limpieza.

```sh
git clone https://github.com/AlejandroMorgante/workshop-lakehouse-utn.git
cd workshop-lakehouse-utn
```

Usá Bash o Zsh, [Python 3.12 para dbt](docs/03-bronze.md), Terraform 1.7 o superior (serie 1.x), AWS CLI 2.32.0 o superior y tu cuenta personal de AWS con acceso de administración. La región del taller es Norte de Virginia (`us-east-1`) y el perfil local se llama `workshop`. Ejecutá los comandos desde la raíz del clon. Conservá el archivo de estado entre etapas.

1. [Recibir las cuatro entidades de tienda en S3](docs/01-landing.md)
2. [Registrar la landing en Glue y consultarla con Athena SQL](docs/02-athena.md)
3. [Construir Bronze y Silver con dbt](docs/03-bronze.md)
4. [Modelar Gold y comparar las consultas en Athena](docs/04-gold.md)
5. [Dar acceso de lectura a Gold con Lake Formation](docs/05-gobierno.md)

Si venís de la versión con grants por nombre y ya hiciste gobernanza, volvé primero a etapa 2 con esa versión. Actualizá el clon, aplicá la nueva etapa 2 para crear el LF-Tag y volvé a ejecutar Bronze, Silver y Gold antes de la etapa 5.

Al terminar, seguí la [guía de limpieza](docs/limpieza.md).

Si ya desplegaste la versión con dos estados, completá la [limpieza con la versión anterior](https://github.com/AlejandroMorgante/workshop-lakehouse-utn/blob/15aab71/docs/limpieza.md) desde ese clon antes de usar la raíz única. El estado nuevo no incorpora automáticamente recursos de los estados anteriores.
