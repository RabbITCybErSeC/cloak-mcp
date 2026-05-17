#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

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

if [ "${1:-}" = "--no-cache" ]; then
  compose build --no-cache
  exit 0
fi

compose build
