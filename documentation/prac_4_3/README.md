# Despliegue de la API con ECR y ECS

## Paso 1: Crear el repositorio de ECR

Primero creé un repositorio privado en ECR, que es donde se guarda la imagen para que ECS la pueda descargar, y lo llamé amsa/user-api. Dejé las etiquetas como Mutable porque así puedo volver a subir la imagen con la etiqueta latest sin tener que cambiarla cada vez, y la encriptación la dejé por defecto, AES-256.

![](01_ecr_create.png)

![](01b_ecr_created.png)

## Paso 2: Subir la imagen a ECR

Después configuré el AWS CLI con las credenciales del laboratorio y seguí los comandos del botón View push commands, haciendo login en el registro, construyendo la imagen, poniéndole la etiqueta con la URI del repositorio y subiéndola. En la consola la imagen latest aparece con unos 64 MB, junto con dos entradas sin etiqueta que crea Docker solo, siendo una la propia imagen, que es ARM64 porque la construí en mi portátil, que usa arquitectura ARM, y la otra la attestation, un registro que genera Docker con la información de cómo se construyó la imagen. La salida completa está en [02_ecr_push.txt](02_ecr_push.txt).

```
$ aws ecr get-login-password --region us-east-1 | docker login --username AWS --password-stdin 975050253056.dkr.ecr.us-east-1.amazonaws.com
Login Succeeded
$ docker build -t amsa/user-api .
$ docker tag amsa/user-api:latest 975050253056.dkr.ecr.us-east-1.amazonaws.com/amsa/user-api:latest
$ docker push 975050253056.dkr.ecr.us-east-1.amazonaws.com/amsa/user-api:latest
...
latest: digest: sha256:746e518149d589f635652d6f78e7a9d414db0615a485853b9cf09dbb45add9b8 size: 856
```

![](02_ecr_push.png)

## Paso 3: Crear la definición de tarea

A continuación creé la definición de tarea con Fargate y elegí Linux/ARM64 porque construí la imagen en mi Mac con Apple Silicon, dándole 0.25 vCPU y 0.5 GB de memoria, que es el mínimo y para esta API sobra. Como rol de ejecución usé LabRole, que es el que deja usar el laboratorio y permite bajar la imagen de ECR y mandar los logs a CloudWatch, y al contenedor lo llamé user-api, con la imagen amsa/user-api:latest y el puerto 8000, donde escucha FastAPI. Los logs los dejé por defecto y no puse variables de entorno, por eso en esta parte la API usa SQLite, y los números 1, 3 y 1 en gris en los límites del contenedor son solo texto de ejemplo, ya que los campos quedaron vacíos.

![](03a_task_infra.png)

![](03b_task_container.png)

![](03c_task_limits_logs.png)

![](03d_task_logs.png)

![](03e_task_storage.png)

![](03f_task_created.png)

## Paso 4: Crear el servicio

Con la definición lista, creé un servicio en el cluster amsa2526-ECSCluster, y lo hice como servicio y no como tarea suelta porque el servicio mantiene siempre una tarea funcionando y permite el auto scaling. En la red elegí la VPC amsa2526-vpc y dejé solo la subred pública, porque las privadas no tienen salida a Internet, usé el grupo de seguridad amsa2526-svc-sg, que abre el puerto 8000, y activé la IP pública. En el auto scaling puse un mínimo de 1 y un máximo de 5 tareas, con una política que añade tareas cuando la CPU media pasa del 70 %.

![](04a_service_details.png)

![](04b_service_deployment.png)

![](04c_service_network.png)

![](04d_service_autoscaling.png)

![](04e_service_running.png)

## Paso 5: Prueba

Al cabo de un par de minutos la tarea quedó en ejecución con la IP pública 3.90.187.89, así que abrí /docs en el puerto 8000 desde el navegador, que cargó bien, y también probé con curl a crear un usuario y después a listarlos. La salida está en [05_test.txt](05_test.txt).

![](05a_task_running.png)

![](05b_task_public_ip.png)

```
$ curl -X POST http://3.90.187.89:8000/users/ -H 'content-type: application/json' -d '{"username":"pablo","name":"Pablo","role":"admin","password":"x"}'
{"username":"pablo","name":"Pablo","role":"admin","id":1}

$ curl http://3.90.187.89:8000/users/
[{"username":"pablo","name":"Pablo","role":"admin","id":1}]
```

![](05c_docs.png)
