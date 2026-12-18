# EntradasYa — Orquestación y Seguridad en Runtime

Repositorio orquestador de los 8 microservicios de **EntradasYa** (Práctico 8: Cosign, Docker Compose y Falco).

## Estructura
- `docker-compose.yml`: red privada `intranet`, los 8 servicios (`auth`, `events`, `orders`, `payments`, `tickets`, `notifications`, `checkin`, `web`) con `healthcheck` y `depends_on: service_healthy`. Solo `web` expone `8080`.
- `.env.example`: plantilla de variables de entorno (copiar a `.env`, nunca versionar `.env`).
- `.cosign/cosign.pub`: llave pública para verificar firmas criptográficas de las imágenes en Docker Hub.
- `scripts/verify-and-up.sh`: verifica las 8 firmas Cosign (vía contenedor efímero o binario local) antes de levantar `docker compose up -d`.
- `falco/falco_rules.local.yaml`: reglas personalizadas de runtime para detectar shells, lecturas de archivos sensibles y escrituras en directorios del sistema.
- `scripts/run-falco.sh` y `scripts/test-falco-alerts.sh`: ejecución y prueba reproducible de alertas Falco (`modern_ebpf`) frente a contenedores `distroless`.
- `docs/`: inventario de servicios (`INVENTARIO_SERVICIOS.md`) e investigación comparativa (`INVESTIGACION_CYBERLENS_TENABLE.md`).

## Uso rápido (Git Bash)
```bash
cp .env.example .env
# Editar DOCKERHUB_USERNAME, JWT_SECRET e INTERNAL_API_KEY en .env
bash scripts/verify-and-up.sh
```
