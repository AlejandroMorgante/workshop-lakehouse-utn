# Workshop 2 · De la landing a Bronze

Seguí el pedido 1001 desde la entrega de DMS en S3 hasta una tabla Iceberg. El taller reproduce la carga inicial y dos días de cambios con los CSV de `data/ventas/pedidos/`.

```sh
git clone https://github.com/AlejandroMorgante/workshop-lakehouse-utn.git
cd workshop-lakehouse-utn
```

Usá Bash o Zsh, Terraform 1.7 o superior (serie 1.x), AWS CLI y el perfil y la región de tu sandbox. Ejecutá los comandos desde la raíz del clon. Conservá los archivos de estado entre etapas.

1. [Crear la landing y cargar los archivos](docs/01-landing.md)
2. [Consultar los pedidos desde Athena](docs/02-athena.md)
3. [Construir Bronze con dbt Core](docs/03-bronze.md)

Al terminar, seguí la [guía de limpieza](docs/limpieza.md).
