# Conexión de ECS con RDS

En la práctica anterior la API guardaba los usuarios en un SQLite dentro del contenedor, y se perdían cada vez que la tarea se reiniciaba, así que en esta parte creé una base de datos PostgreSQL en RDS y conecté la API a ella con variables de entorno.

## Paso 1: Crear la instancia de RDS

Primero creé la instancia con PostgreSQL 18.1-R1, usando la configuración completa para ver todas las opciones, y elegí la plantilla de nivel gratuito y una única zona de disponibilidad, como pide el enunciado, ya que para un entorno de pruebas no hace falta tener réplica.

![](01a_rds_engine.png)

A la instancia la llamé user-api-db, dejé el usuario como postgres y definí la contraseña manualmente para usarla después en la variable DB_PASSWORD de la tarea.

![](01b_rds_credentials.png)

La clase la puse en db.t3.micro, que es la única que permite el LabRole, y el almacenamiento lo dejé en el mínimo, 20 GiB en gp2.

![](01c_rds_instance_storage.png)

En la conectividad elegí la VPC amsa2526-vpc y el grupo de subredes amsa2526-dbsubnetgroup, que tiene las dos subredes privadas, y no le di acceso público, así la base de datos solo es accesible desde dentro de la VPC. Usé el grupo de seguridad amsa2526-DBSecurityGroup, que abre el puerto 5432 para el servicio de ECS, y la zona us-east-1a, que es la de la subred privada 10.0.2.0/24 del diagrama.

![](01d_rds_connectivity.png)

En la monitorización quité las métricas detalladas y el Enhanced Monitoring, porque no los necesito y el Enhanced Monitoring se paga aparte.

![](01e_rds_monitoring.png)

El nombre de la base de datos inicial lo dejé vacío, porque PostgreSQL ya trae una base de datos por defecto llamada postgres que se puede usar directamente, y el resto de opciones las dejé por defecto, con copias de seguridad guardadas 1 día, cifrado activado y protección contra eliminación desactivada, ya que es una base de datos temporal de laboratorio. El escalado automático del almacenamiento quedó activado con un límite de 1000 GiB, pero la base de datos solo usa una pequeña parte de los 20 GiB iniciales.

![](01h_rds_backups.png)

![](01i_rds_configuration.png)

Cuando la base de datos estuvo disponible, copié el endpoint, que es la dirección a la que se va a conectar la API.

![](01f_rds_created.png)

![](01g_rds_endpoint.png)

## Paso 2: Nueva revisión de la definición de tarea

Después creé una revisión nueva de user-api-task a partir de la primera, añadiendo al contenedor las variables de entorno que lee el archivo db/db.py, y con PROD=true la API deja de usar SQLite y pasa a conectarse a PostgreSQL. La contraseña quedó escrita directamente en la definición de tarea, lo que vale para el laboratorio, pero en un proyecto real la guardaría en Secrets Manager.

| Variable | Valor |
|---|---|
| PROD | true |
| DB_HOST | endpoint de RDS |
| DB_PORT | 5432 |
| DB_NAME | postgres |
| DB_USER | postgres |
| DB_PASSWORD | la contraseña de RDS, tapada en la captura |

![](02_task_env.png)

![](02b_task_revision2.png)

## Paso 3: Redesplegar el servicio

A continuación actualicé el servicio para que use la revisión 2 y marqué la opción de forzar un nuevo despliegue, así que ECS levantó una tarea nueva con la revisión 2 y paró la vieja cuando la nueva ya estaba funcionando, y la IP pública cambió porque es otra tarea.

![](03_redeploy.png)

![](03b_redeploy_done.png)

![](03c_task_running_rev2.png)

![](03d_deployment_revisions.png)

## Paso 4: Prueba

Por último revisé los logs en CloudWatch, donde aparece el mensaje Using production PostgreSQL database, y después creé un usuario y lo listé con la IP nueva. El usuario pablo de la práctica anterior ya no sale, porque estaba en el SQLite de la tarea vieja, y ahora los datos están en RDS y no se pierden cuando la tarea se reinicia. La salida está en [04_test.txt](04_test.txt).

```
$ curl -X POST http://23.20.40.162:8000/users/ -H 'content-type: application/json' -d '{"username":"ori","name":"Oriol","role":"user","password":"y"}'
{"username":"ori","name":"Oriol","role":"user","id":1}

$ curl http://23.20.40.162:8000/users/
[{"username":"ori","name":"Oriol","role":"user","id":1}]
```

![](04_logs.png)

![](04_docs.png)
