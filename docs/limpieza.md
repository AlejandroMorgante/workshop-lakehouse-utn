# Limpieza del taller

Desde la raíz del clon, con el perfil constructor, el estado del equipo y las consultas terminadas:

```sh
python scripts/limpiar.py
```

En Windows también podés usar `py -3 scripts/limpiar.py`. El comando muestra la cuenta y los recursos del equipo y pide confirmación. El destroy vacía todo el bucket de consultas dedicado al taller.

Si se aplicó Gobernanza, el script vuelve a la etapa 2 para retirar el registro de Lake Formation antes del DDL de Iceberg. Luego dbt ejecuta `DROP TABLE IF EXISTS` para los doce modelos de Gold, Silver y Bronze. Finalmente Terraform destruye la infraestructura y verifica que el estado quede vacío. Si solo hiciste Landing, pasa directamente a destruirla.

Conservá el estado y la misma configuración de equipo. Si falla un paso, el script se detiene. Corregí el error y repetí el comando. En despliegues anteriores al cambio de `force_destroy`, aplicá primero un plan normal revisado que habilite esa opción para el bucket de consultas.
