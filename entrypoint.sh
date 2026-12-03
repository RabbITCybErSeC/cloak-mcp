#!/usr/bin/env bash
set -euo pipefail

log() {
  printf '[entrypoint] %s\n' "$*"
}

require_int() {
  local key="$1"
  local val="$2"
  if ! [[ "$val" =~ ^[0-9]+$ ]]; then
    log "error: ${key} must be numeric (got '${val}')"
    exit 1
  fi
}

resolve_browser_path() {
  if [ -n "${CLOAKBROWSER_BINARY_PATH:-}" ] && [ -x "${CLOAKBROWSER_BINARY_PATH}" ]; then
    echo "${CLOAKBROWSER_BINARY_PATH}"
    return 0
  fi

  if [ -x "/cloakbrowser-linux-x64/chrome" ]; then
    echo "/cloakbrowser-linux-x64/chrome"
    return 0
  fi

  if command -v python3 >/dev/null 2>&1; then
    local parsed
    parsed="$(python3 -m cloakbrowser info 2>/dev/null | awk -F': *' '/^(Binary|Executable):/{print $2; exit}')"
    if [ -n "${parsed}" ] && [ -x "${parsed}" ]; then
      echo "${parsed}"
      return 0
    fi
  fi

  local cached
  cached="$(find /root/.cloakbrowser -maxdepth 2 -type f -name chrome -perm /111 2>/dev/null | sort -V | tail -n 1)"
  if [ -n "${cached}" ] && [ -x "${cached}" ]; then
    echo "${cached}"
    return 0
  fi

  if command -v chrome >/dev/null 2>&1; then
    command -v chrome
    return 0
  fi

  if command -v chromium >/dev/null 2>&1; then
    command -v chromium
    return 0
  fi

  return 1
}

gen_vnc_password() {
  local out="/run/secrets/vnc.pass"
  local configured_password="${NOVNC_PASSWORD:-${VNC_PASSWORD:-}}"
  if [ -n "${configured_password}" ]; then
    x11vnc -storepasswd "${configured_password}" "${out}" >/dev/null
    chmod 600 "${out}"
    return 0
  fi

  local generated
  generated="$(python3 -c 'import secrets, string; print("".join(secrets.choice(string.ascii_letters + string.digits) for _ in range(8)))')"
  x11vnc -storepasswd "${generated}" "${out}" >/dev/null
  chmod 600 "${out}"
  install -m 600 /dev/null /run/secrets/novnc.password
  printf '%s\n' "${generated}" > /run/secrets/novnc.password
  log "To read the generated noVNC password, run: docker exec cloak-mcp cat /run/secrets/novnc.password"
}

mkdir -p /profiles /outputs /workspace /run/secrets /run/mcp /var/log/supervisor

MCP_PORT="${MCP_PORT:-8931}"
NOVNC_PORT="${NOVNC_PORT:-6080}"
VNC_PORT="${VNC_PORT:-5900}"
XVFB_WHD="${XVFB_WHD:-1920x1080x24}"
PROFILE_NAME="${PROFILE_NAME:-default}"
VIEWER="${VIEWER:-none}"
HEADLESS="${HEADLESS:-auto}"
ENABLE_CDP="${ENABLE_CDP:-false}"
INSECURE_NO_SANDBOX="${INSECURE_NO_SANDBOX:-false}"
PLAYWRIGHT_MCP_ALLOWED_HOSTS="${PLAYWRIGHT_MCP_ALLOWED_HOSTS:-localhost:${MCP_PORT},127.0.0.1:${MCP_PORT},localhost,127.0.0.1}"
PLAYWRIGHT_MCP_CAPS="${PLAYWRIGHT_MCP_CAPS:-}"
PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT="${PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT:-true}"

require_int "MCP_PORT" "${MCP_PORT}"
require_int "NOVNC_PORT" "${NOVNC_PORT}"
require_int "VNC_PORT" "${VNC_PORT}"

CLOAKBROWSER_BINARY_PATH="$(resolve_browser_path || true)"
if [ -z "${CLOAKBROWSER_BINARY_PATH}" ]; then
  log "error: failed to locate CloakBrowser executable"
  log "tried: CLOAKBROWSER_BINARY_PATH, /cloakbrowser-linux-x64/chrome, python3 -m cloakbrowser info, /root/.cloakbrowser cache, which chrome/chromium"
  exit 1
fi

export CLOAKBROWSER_BINARY_PATH
export USER_DATA_DIR="/profiles/${PROFILE_NAME}"
mkdir -p "${USER_DATA_DIR}"

MCP_EXTRA_ARGS=()
MCP_EXTRA_ARGS+=("--port" "${MCP_PORT}")
MCP_EXTRA_ARGS+=("--host" "0.0.0.0")
MCP_EXTRA_ARGS+=("--allowed-hosts" "${PLAYWRIGHT_MCP_ALLOWED_HOSTS}")
MCP_EXTRA_ARGS+=("--executable-path" "${CLOAKBROWSER_BINARY_PATH}")
MCP_EXTRA_ARGS+=("--user-data-dir" "${USER_DATA_DIR}")

if [ -n "${PLAYWRIGHT_MCP_CAPS}" ]; then
  MCP_EXTRA_ARGS+=("--caps" "${PLAYWRIGHT_MCP_CAPS}")
fi

if [ "${PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT}" = "true" ]; then
  MCP_EXTRA_ARGS+=("--shared-browser-context")
elif [ "${PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT}" != "false" ]; then
  log "error: PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT must be true or false"
  exit 1
fi

if [ -n "${PROXY_SERVER:-}" ]; then
  MCP_EXTRA_ARGS+=("--proxy-server" "${PROXY_SERVER}")
fi

if [ "${HEADLESS}" = "auto" ]; then
  if [ "${VIEWER}" = "novnc" ]; then
    RESOLVED_HEADLESS="false"
  else
    RESOLVED_HEADLESS="true"
  fi
else
  RESOLVED_HEADLESS="${HEADLESS}"
fi

if [ "${RESOLVED_HEADLESS}" = "true" ]; then
  MCP_EXTRA_ARGS+=("--headless")
elif [ "${RESOLVED_HEADLESS}" != "false" ]; then
  log "error: HEADLESS must be auto, true, or false (got '${HEADLESS}')"
  exit 1
fi

if [ "${INSECURE_NO_SANDBOX}" = "true" ]; then
  MCP_EXTRA_ARGS+=("--no-sandbox")
elif [ "${INSECURE_NO_SANDBOX}" != "false" ]; then
  log "error: INSECURE_NO_SANDBOX must be true or false"
  exit 1
fi

if [ "${ENABLE_CDP}" = "true" ]; then
  log "error: ENABLE_CDP=true is not wired yet; Playwright MCP does not expose a simple launch-args flag"
  log "use --caps=devtools for MCP DevTools tools, or add a JSON config with launchOptions.args for CDP"
  exit 1
elif [ "${ENABLE_CDP}" != "false" ]; then
  log "error: ENABLE_CDP must be true or false"
  exit 1
fi

{
  printf '#!/usr/bin/env bash\n'
  printf 'set -euo pipefail\n'
  printf 'exec playwright-mcp'
  for arg in "${MCP_EXTRA_ARGS[@]}"; do
    printf ' %q' "${arg}"
  done
  printf '\n'
} > /run/mcp/start-mcp.sh
chmod 700 /run/mcp/start-mcp.sh

if [ "${VIEWER}" = "novnc" ]; then
  gen_vnc_password
  export VIEWER_ENABLED="1"
else
  export VIEWER_ENABLED="0"
fi

log "CloakBrowser executable: ${CLOAKBROWSER_BINARY_PATH}"
log "Profile directory: ${USER_DATA_DIR}"
log "Viewer mode: ${VIEWER}"
log "Headless mode: ${RESOLVED_HEADLESS}"
log "Shared browser context: ${PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT}"
log "Starting supervisord"

exec /usr/bin/supervisord -c /etc/supervisor/supervisord.conf
