# Limpieza de los recursos del taller

Con tu identidad administradora, revocá los permisos del ejercicio y retirá el registro de la ubicación de Lake Formation si lo creaste en la etapa 5. En Athena, con la identidad constructora y la base del equipo seleccionada, ejecutá un DROP TABLE por cada tabla Iceberg del taller: primero fct_ventas y las tres dim_, luego las cuatro slv_ y las cuatro brz_. Comprobá los nombres con SHOW TABLES. Las tablas externas de landing las retira Terraform.

Vaciá los resultados y archivos residuales del bucket indicado por bucket_consultas después de terminar las consultas. Desde la raíz ejecutá primero `terraform -chdir=infra/02-athena destroy` y después `terraform -chdir=infra/01-landing destroy`. Si usaste una ubicación de resultados adicional para el analista, limpiá los resultados de esta práctica allí.
