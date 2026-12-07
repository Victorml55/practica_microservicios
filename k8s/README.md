# Despliegue en Kubernetes (kind + kubectl)

Esta carpeta despliega la tienda de microservicios en un clúster local de Kubernetes, como paso siguiente al `docker-compose.yml`.

## Qué es cada herramienta
- **Kubernetes**: orquestador de contenedores (reinicia lo que falla, escala, actualiza sin caída, separa configuración y secretos).
- **kubectl**: comando para controlar el clúster.
- **kind**: crea el clúster local usando un contenedor de Docker como nodo.

## Equivalencias Compose -> Kubernetes
| Docker Compose | Kubernetes |
|---|---|
| servicio | Deployment + Service |
| `ports: "8005:8005"` | Service NodePort + `extraPortMappings` de kind |
| `environment:` | ConfigMap (`01-config.yaml`) y Secret (`crear-secret.sh`) |
| volumen | PersistentVolumeClaim |
| red `red-tienda` | DNS interno del clúster (mismos nombres de servicio) |

## Archivos
- `kind/kind-config.yaml`: clúster y mapeo de puertos 8001-8008 y 4200.
- `00-namespace.yaml`: namespace `tienda`.
- `01-config.yaml`: ConfigMap con URLs y datos no secretos.
- `crear-secret.sh`: crea el Secret desde `.env` (los secretos no se guardan en el repo).
- `10-postgres.yaml`, `11-mongo.yaml`: bases de datos con PVC (solo accesibles dentro del clúster).
- `20-api-*.yaml`: los 8 microservicios.
- `30-frontend.yaml`: frontend (nginx, puerto 80).

## Requisitos
- Docker, `kubectl` y `kind` instalados.
- WSL2 con cgroup v2 y unos 8 GB de RAM.
- Archivo `.env` en la raíz (ver `.env.example`).
- Detener antes `docker compose down` (mismos puertos).

## Despliegue
```bash
kind create cluster --name tienda --config k8s/kind/kind-config.yaml
docker compose build
for s in api-usuarios api-productos api-envios api-inventario api-carrito api-pedidos api-pagos api-resenas frontend-tienda; do
  kind load docker-image tienda-microservicios-$s:latest --name tienda
done
kubectl apply -f k8s/00-namespace.yaml
kubectl -n tienda create configmap postgres-init --from-file=init.sql=db/postgres/init.sql
./k8s/crear-secret.sh
kubectl apply -f k8s/
kubectl -n tienda get pods
```
Esperar uno o dos minutos hasta que todos estén `1/1 Running`. Es normal que `api-pagos` se reinicie unas veces mientras arranca Postgres.

## Probar
```bash
for p in 8001 8002 8003 8004 8005 8006 8007 8008; do curl -s http://localhost:$p/health; echo; done
```
Frontend: http://localhost:4200 (demo@tienda.com / demo123).

## Comandos de kubectl para la demo
```bash
kubectl -n tienda get pods -o wide
kubectl -n tienda get svc
kubectl -n tienda logs deploy/api-pedidos --tail=20
kubectl -n tienda exec deploy/api-carrito -- wget -qO- http://api-productos:8002/health
kubectl -n tienda delete pod -l app=api-carrito      # auto-recuperacion
kubectl -n tienda scale deploy/frontend-tienda --replicas=3
kubectl -n tienda rollout restart deploy/api-productos
kubectl -n tienda rollout undo deploy/api-productos
```
No escalar `api-carrito` ni `api-inventario`: guardan su estado en memoria y cada réplica tendría datos distintos.

## Limpieza
```bash
kind delete cluster --name tienda
```
