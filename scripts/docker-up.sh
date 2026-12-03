#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

mkdir -p profiles outputs

compose() {
  if docker compose version >/dev/null 2>&1; then
    docker compose "$@"
    return
  fi
  if command -v docker-compose >/dev/null 2>&1; then
    docker-compose "$@"
    return
  fi
  echo "docker compose not available (missing 'docker compose' plugin and 'docker-compose')" >&2
  exit 1
}

compose up -d

MCP_PORT="${MCP_PORT:-8931}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
VIEWER="${VIEWER:-none}"

printf 'MCP endpoint: http://localhost:%s/mcp\n' "${MCP_PORT}"
if [ "${VIEWER}" = "novnc" ]; then
  printf 'Viewer URL: http://localhost:%s\n' "${NOVNC_PORT}"
fi
