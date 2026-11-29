# Workshop 2 · Construcción de un lakehouse de ventas en AWS

¿Cómo pasamos de los cambios del OLTP a responder cuánto vendimos por categoría y por mes? Vamos a construir un lakehouse con S3, Glue Data Catalog, un workgroup de Athena SQL y dbt Core. Al final, un analista podrá consultar el modelo estrella de Gold con permisos de Lake Formation.

```sh
git clone https://github.com/AlejandroMorgante/workshop-lakehouse-utn.git
cd workshop-lakehouse-utn
```

Usá Bash o Zsh, Terraform 1.7 o superior (serie 1.x), AWS CLI y el perfil y la región de tu sandbox. Ejecutá los comandos desde la raíz del clon. Conservá los archivos de estado entre etapas.

1. [Recibir las cuatro entidades de tienda en S3](docs/01-landing.md)
2. [Registrar la landing en Glue y consultarla con Athena SQL](docs/02-athena.md)
3. [Construir Bronze y Silver con dbt](docs/03-bronze.md)
4. [Modelar Gold y comparar las consultas en Athena](docs/04-gold.md)
5. [Dar acceso de lectura a Gold con Lake Formation](docs/05-gobierno.md)

Al terminar, seguí la [guía de limpieza](docs/limpieza.md).
