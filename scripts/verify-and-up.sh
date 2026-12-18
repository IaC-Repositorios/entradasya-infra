#!/usr/bin/env bash
set -euo pipefail

# Evita que Git Bash en Windows convierta rutas POSIX en docker run
export MSYS_NO_PATHCONV=1

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INFRA_DIR="$(cd "${SCRIPT_DIR}/.." && pwd)"
PUB_KEY="${INFRA_DIR}/.cosign/cosign.pub"

if [[ -f "${INFRA_DIR}/.env" ]]; then
  set -a
  # shellcheck disable=SC1091
  source "${INFRA_DIR}/.env"
  set +a
fi

if [[ -z "${DOCKERHUB_USERNAME:-}" || "${DOCKERHUB_USERNAME}" == "tu-usuario-dockerhub" ]]; then
  echo "ERROR: Define DOCKERHUB_USERNAME en ${INFRA_DIR}/.env o como variable de entorno." >&2
  exit 1
fi

if [[ ! -f "${PUB_KEY}" ]]; then
  echo "ERROR: No se encontró la llave pública Cosign en ${PUB_KEY}" >&2
  exit 1
fi

SERVICES=(
  "entradasya-auth"
  "entradasya-events"
  "entradasya-orders"
  "entradasya-payments"
  "entradasya-tickets"
  "entradasya-notifications"
  "entradasya-checkin"
  "entradasya-frontend"
)

verify_image() {
  local image="$1"
  if command -v cosign >/dev/null 2>&1; then
    cosign verify --key "${PUB_KEY}" "${image}"
  else
    # Contenedor efímero como primera opción sin instalar cosign en Windows
    docker run --rm \
      -v "${INFRA_DIR}/.cosign:/keys:ro" \
      -v "${HOME}/.docker:/root/.docker:ro" \
      ghcr.io/sigstore/cosign/cosign:latest \
      verify --key /keys/cosign.pub "${image}"
  fi
}

echo "=== Verificando firmas criptográficas Cosign para ${#SERVICES[@]} imágenes ==="
for svc in "${SERVICES[@]}"; do
  IMG="${DOCKERHUB_USERNAME}/${svc}:develop"
  echo "-> Verificando ${IMG} ..."
  if ! verify_image "${IMG}" >/dev/null; then
    echo "BLOQUEADO: Firma inválida o ausente para ${IMG}. Abortando despliegue." >&2
    exit 1
  fi
  echo "   OK: Firma verificada para ${IMG}"
done

echo "=== Todas las firmas son válidas. Levantando stack con Docker Compose ==="
cd "${INFRA_DIR}"
docker compose pull
docker compose up -d
docker compose ps
