#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

if docker compose version >/dev/null 2>&1; then
  exec docker compose logs -f cloak-mcp
fi

if command -v docker-compose >/dev/null 2>&1; then
  exec docker-compose logs -f cloak-mcp
fi

echo "docker compose not available (missing 'docker compose' plugin and 'docker-compose')" >&2
exit 1
