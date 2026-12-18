# Inventario de Servicios — EntradasYa (Rama `develop`)

Auditoría realizada sobre los 8 repositorios en rama `develop` (remoto destino `iac`: `https://github.com/IaC-Repositorios/entradasya-*.git`).

## 1. Resumen de Microservicios

| # | Carpeta / Repo | Servicio Compose | Lenguaje / Framework | Imagen Base Final | Puerto | Endpoint `/health` | Lockfile |
|---|---|---|---|---|---:|---|---|
| 1 | `entradasya-auth` | `auth` | TypeScript / NestJS + Bun | `gcr.io/distroless/nodejs22-debian12:nonroot` | `4001` | Sí (`GET /health` -> 200) | `bun.lock` |
| 2 | `entradasya-events` | `events` | Rust / Axum | `gcr.io/distroless/static-debian12:nonroot` | `4002` | Sí (`GET /health` -> 200) | **Falta `Cargo.lock`** |
| 3 | `entradasya-orders` | `orders` | Go (`net/http`) | `gcr.io/distroless/static-debian12:nonroot` | `4003` | Sí (`GET /health` -> 200) | `go.sum` |
| 4 | `entradasya-payments` | `payments` | Go (`net/http`) | `gcr.io/distroless/static-debian12:nonroot` | `4004` | Sí (`GET /health` -> 200) | **Falta `go.sum`** |
| 5 | `entradasya-tickets` | `tickets` | Rust / Axum | `gcr.io/distroless/static-debian12:nonroot` | `4005` | Sí (`GET /health` -> 200) | **Falta `Cargo.lock`** |
| 6 | `entradasya-notifications` | `notifications` | TypeScript / NestJS + Bun | `gcr.io/distroless/nodejs22-debian12:nonroot` | `4006` | Sí (`GET /health` -> 200) | `bun.lock` |
| 7 | `entradasya-checkin` | `checkin` | Go (`net/http`) | `gcr.io/distroless/static-debian12:nonroot` | `4007` | Sí (`GET /health` -> 200) | `go.sum` |
| 8 | `entradasya-frontend` | `web` | React / Vite + Nginx | `nginxinc/nginx-unprivileged:alpine` | `8080` | N/A (sirve `/` HTTP 200) | `package-lock.json` |

---

## 2. Dependencias de Infraestructura y Variables de Entorno

### Almacenamiento e infraestructura externa
* **Sin bases de datos externas requeridas en esta versión:** ninguno de los 7 backends declara variables de PostgreSQL, Redis, MongoDB ni SMTP/Mailpit en su código o `.env.example`. Toda la persistencia actual es en memoria (`storage: "memory"`).
* Por tanto, `docker-compose.yml` solo necesita los 8 microservicios conectados en la red privada `intranet`.

### Variables de entorno y grafo de dependencias HTTP
* **`auth` (`4001`)** — Depende de: ninguno.
  * Env: `PORT=4001`, `JWT_SECRET`, `JWT_EXPIRES_IN=8h`.
* **`events` (`4002`)** — Depende de: ninguno.
  * Env: `PORT=4002`, `JWT_SECRET`, `INTERNAL_API_KEY`, `RUST_LOG=info`.
* **`payments` (`4004`)** — Depende de: ninguno.
  * Env: `PORT=4004`, `INTERNAL_API_KEY`.
* **`notifications` (`4006`)** — Depende de: ninguno.
  * Env: `PORT=4006`.
* **`tickets` (`4005`)** — Depende de: `events`.
  * Env: `PORT=4005`, `JWT_SECRET`, `INTERNAL_API_KEY`, `EVENTS_URL=http://events:4002`, `HTTP_TIMEOUT_MS=2000`, `RUST_LOG=info`.
* **`checkin` (`4007`)** — Depende de: `tickets`.
  * Env: `PORT=4007`, `JWT_SECRET`, `INTERNAL_API_KEY`, `TICKETS_URL=http://tickets:4005`, `HTTP_TIMEOUT_MS=2000`, `OPERATION_TIMEOUT_MS=6000`.
* **`orders` (`4003`)** — Depende de: `events`, `payments`, `tickets` (y opcionalmente `notifications`).
  * Env: `PORT=4003`, `JWT_SECRET`, `INTERNAL_API_KEY`, `EVENTS_URL=http://events:4002`, `PAYMENTS_URL=http://payments:4004`, `TICKETS_URL=http://tickets:4005`, `NOTIFICATIONS_URL=http://notifications:4006`, `HTTP_TIMEOUT_MS=2000`, `OPERATION_TIMEOUT_MS=6000`, `RECOVERY_INTERVAL_MS=1000`.
* **`web` (`8080`)** — Depende de: `auth`, `events`, `orders`, `tickets`, `checkin`.
  * Build args: `VITE_API_URL=/api`, `VITE_USE_MOCKS=false`, `VITE_API_TIMEOUT_MS=8000`.

---

## 3. Estado de `nginx.conf` en `entradasya-frontend`
* Ya incluye `resolver 127.0.0.11 valid=10s ipv6=off;`.
* Ya enruta usando nombres DNS internos (no `localhost`):
  * `/api/auth/` -> `http://auth:4001`
  * `/api/events` -> `http://events:4002`
  * `/api/orders` -> `http://orders:4003`
  * `/api/tickets` -> `http://tickets:4005`
  * `/api/checkin` -> `http://checkin:4007`
* Bloquea explícitamente `/api/.../internal/` y cualquier otra ruta `/api/` (como `payments` y `notifications`).

---

## 4. Hallazgos previos a Fase 2 y Fase 3
1. **Lockfiles faltantes:** `entradasya-events` y `entradasya-tickets` no tienen `Cargo.lock`; `entradasya-payments` no tiene `go.sum`. Es necesario generarlos para que **OSV-Scanner** audite todas las dependencias.
2. **Healthchecks en `distroless`:** ninguno de los 8 `Dockerfile` tiene aún instrucción `HEALTHCHECK`.
3. **Hadolint `DL3018`:** presente en `entradasya-events/Dockerfile` y `entradasya-tickets/Dockerfile` (`RUN apk add --no-cache musl-dev`), y potencialmente en el tag no fijado `nginxinc/nginx-unprivileged:alpine` en `entradasya-frontend/Dockerfile`.
4. **Historial Git y `.dockerignore`:** ningún repo tiene `.env` real commiteado en el historial (solo `.env.example`). Todos poseen `.dockerignore`, pero hay que añadir exclusiones para `*.key`, `.cosign/cosign.key`, `*-report.json` y `sbom-*.json`.
5. **CI existente:** los 8 repos ya cuentan con `.github/workflows/ci.yml` en `develop`. El nuevo `.github/workflows/devsecops.yml` convivirá en paralelo sin modificar `ci.yml`.
