# Conectar dbt Core y construir Bronze

Desde la raíz del proyecto, con el mismo perfil AWS y un entorno Python que tenga `dbt-core` y `dbt-athena` instalados. Podés prepararlo con estos comandos desde la raíz:

```sh
python3 -m venv .venv
source .venv/bin/activate
python -m pip install dbt-core dbt-athena
```

Luego ejecutá:

```sh
export AWS_REGION="$(terraform -chdir=infra/01-landing output -raw region)"
export GLUE_DATABASE="$(terraform -chdir=infra/02-athena output -raw database)"
export ATHENA_WORKGROUP="$(terraform -chdir=infra/02-athena output -raw workgroup)"
export BUCKET_CONSULTAS="$(terraform -chdir=infra/02-athena output -raw bucket_consultas)"
cd dbt
dbt debug --profiles-dir .
dbt run --select brz_pedidos --profiles-dir .
cd ..
```

El modelo Bronze guarda el historial en Iceberg con formato Parquet. Convierte los identificadores a números y conserva la operación y la ruta del CSV. En Athena, ejecutá `SELECT op, count(*) FROM brz_pedidos GROUP BY op`. El resultado esperado es tres altas, dos actualizaciones y una baja.
