# Al terminar

Si construiste Bronze, ejecutá `DROP TABLE brz_pedidos` desde Athena en la base del equipo. Vaciá el bucket que figura en `bucket_consultas` desde S3 para retirar los resultados de las consultas del taller. Desde la raíz ejecutá primero `terraform -chdir=infra/02-athena destroy` y después `terraform -chdir=infra/01-landing destroy`. Terraform retira los tres CSV que cargó en la primera etapa.
