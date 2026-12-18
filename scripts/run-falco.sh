#!/usr/bin/env bash
set -euo pipefail

export MSYS_NO_PATHCONV=1

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
FALCO_DIR="$(cd "${SCRIPT_DIR}/../falco" && pwd)"
RULES_FILE="${FALCO_DIR}/falco_rules.local.yaml"

if [[ ! -f "${RULES_FILE}" ]]; then
  echo "ERROR: No se encontró ${RULES_FILE}" >&2
  exit 1
fi

echo "=== Verificando compatibilidad de kernel para Falco (modern_ebpf) ==="
KERNEL_UNAME="$(docker run --rm alpine:3.21 uname -a 2>/dev/null || uname -a)"
echo "Kernel detectado: ${KERNEL_UNAME}"

HAS_BTF=false
if docker run --rm --privileged --pid=host alpine:3.21 sh -c 'test -e /sys/kernel/btf/vmlinux' 2>/dev/null; then
  HAS_BTF=true
fi

if [[ "${HAS_BTF}" != "true" ]]; then
  echo ""
  echo "ADVERTENCIA: El kernel actual (${KERNEL_UNAME}) NO expone /sys/kernel/btf/vmlinux (típico de WSL 2 / Docker Desktop)."
  echo "Se intentará iniciar Falco con modern_ebpf; si falla por falta de BTF/eBPF, usa el despliegue rápido en VM Ubuntu:"
  echo "  1. En una VM Ubuntu 22.04/24.04 (con Docker instalado) copia infra-orquestacion/"
  echo "  2. Ejecuta: cd infra-orquestacion && docker compose up -d --build"
  echo "  3. Ejecuta: bash scripts/run-falco.sh"
  echo "  4. En otra terminal: bash scripts/test-falco-alerts.sh"
  echo ""
fi

echo "=== Iniciando Falco (falcosecurity/falco:latest) con modern_ebpf ==="
set +e
docker run --rm -i \
  --name entradasya-falco \
  --privileged \
  --pid=host \
  -v /var/run/docker.sock:/host/var/run/docker.sock \
  -v /proc:/host/proc:ro \
  -v /etc:/host/etc:ro \
  -v "${RULES_FILE}:/etc/falco/falco_rules.local.yaml:ro" \
  falcosecurity/falco:latest \
  falco -o engine.kind=modern_ebpf \
        -r /etc/falco/falco_rules.yaml \
        -r /etc/falco/falco_rules.local.yaml \
        -o json_output=false
EXIT_CODE=$?
set -e

if [[ ${EXIT_CODE} -ne 0 ]]; then
  echo ""
  echo "FALLO AL INICIAR FALCO (código ${EXIT_CODE}): el kernel local de WSL 2 / Docker Desktop no soporta modern_ebpf."
  echo "Para la defensa, ejecuta exactamente este script dentro de una VM Ubuntu 22.04/24.04 con Docker."
  exit ${EXIT_CODE}
fi
