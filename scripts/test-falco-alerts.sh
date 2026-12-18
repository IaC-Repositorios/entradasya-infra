#!/usr/bin/env bash
set -euo pipefail

export MSYS_NO_PATHCONV=1

WEB_CONTAINER="${1:-entradasya-frontend}"
DISTROLESS_CONTAINER="${2:-entradasya-orders}"

echo "=== Prueba 1: Disparar alertas reales en contenedor con shell (${WEB_CONTAINER}) ==="
echo "-> Ejecutando sh y leyendo archivos sensibles (/etc/passwd, /etc/shadow) dentro de ${WEB_CONTAINER}..."
docker exec "${WEB_CONTAINER}" sh -c "id && head -n 1 /etc/passwd >/dev/null && (cat /etc/shadow >/dev/null 2>&1 || true)"

echo ""
echo "=== Prueba 2: Demostrar defensa en profundidad en contenedor distroless (${DISTROLESS_CONTAINER}) ==="
echo "-> Intentando abrir sh dentro de ${DISTROLESS_CONTAINER} (debe fallar porque no existe shell)..."
set +e
docker exec "${DISTROLESS_CONTAINER}" sh -c "id"
DISTROLESS_EXIT=$?
set -e

if [[ ${DISTROLESS_EXIT} -ne 0 ]]; then
  echo "OK: ${DISTROLESS_CONTAINER} (distroless) bloqueó la ejecución de shell (código ${DISTROLESS_EXIT})."
else
  echo "ALERTA: ${DISTROLESS_CONTAINER} permitió ejecutar sh cuando debería ser distroless!" >&2
  exit 1
fi

echo ""
echo "=== Revisa la terminal donde corre Falco (run-falco.sh) para ver las alertas generadas en Prueba 1 ==="
