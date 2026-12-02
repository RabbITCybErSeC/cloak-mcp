#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${ROOT_DIR}"

if ! command -v container >/dev/null 2>&1; then
  echo "apple 'container' CLI not found" >&2
  exit 1
fi

if [ -f .env ]; then
  set -a
  # shellcheck disable=SC1091
  . ./.env
  set +a
fi

mkdir -p profiles outputs

MCP_PORT="${MCP_PORT:-8931}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
VIEWER="${VIEWER:-none}"

args=(
  run
  --name cloak-mcp
  --detach
  --rm
  --init
  --memory 4g
  --cpus 4
  -p "127.0.0.1:${MCP_PORT}:${MCP_PORT}"
  --volume "${ROOT_DIR}/profiles:/profiles"
  --volume "${ROOT_DIR}/outputs:/outputs"
  --env "PROFILE_NAME=${PROFILE_NAME:-default}"
  --env "VIEWER=${VIEWER}"
  --env "HEADLESS=${HEADLESS:-auto}"
  --env "MCP_PORT=${MCP_PORT}"
  --env "NOVNC_PORT=${NOVNC_PORT}"
  --env "VNC_PORT=${VNC_PORT:-5900}"
  --env "XVFB_WHD=${XVFB_WHD:-1920x1080x24}"
  --env "PLAYWRIGHT_MCP_VERSION=${PLAYWRIGHT_MCP_VERSION:-0.0.75}"
  --env "PLAYWRIGHT_MCP_CAPS=${PLAYWRIGHT_MCP_CAPS:-}"
  --env "PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT=${PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT:-true}"
  --env "PLAYWRIGHT_MCP_ALLOWED_HOSTS=${PLAYWRIGHT_MCP_ALLOWED_HOSTS:-}"
  --env "CLOAKBROWSER_BINARY_PATH=${CLOAKBROWSER_BINARY_PATH:-}"
  --env "ENABLE_CDP=${ENABLE_CDP:-false}"
  --env "CDP_PORT=${CDP_PORT:-9222}"
  --env "INSECURE_NO_SANDBOX=${INSECURE_NO_SANDBOX:-false}"
  --env "PROXY_SERVER=${PROXY_SERVER:-}"
  --env "NOVNC_PASSWORD=${NOVNC_PASSWORD:-}"
  --env "VNC_PASSWORD=${VNC_PASSWORD:-}"
  --env "TZ=${TZ:-UTC}"
  --env "LANG=${LANG:-C.UTF-8}"
)

if [ "${VIEWER}" = "novnc" ]; then
  args+=(-p "127.0.0.1:${NOVNC_PORT}:${NOVNC_PORT}")
fi

args+=(cloak-mcp)

container stop cloak-mcp >/dev/null 2>&1 || true
container delete cloak-mcp >/dev/null 2>&1 || true
container "${args[@]}"

printf 'MCP endpoint: http://localhost:%s/mcp\n' "${MCP_PORT}"
if [ "${VIEWER}" = "novnc" ]; then
  printf 'Viewer URL: http://localhost:%s\n' "${NOVNC_PORT}"
fi
