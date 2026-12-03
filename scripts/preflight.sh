#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

info() { printf '[preflight] %s\n' "$*"; }
warn() { printf '[preflight] warning: %s\n' "$*" >&2; }

info "workspace: ${ROOT_DIR}"

if command -v docker >/dev/null 2>&1; then
  info "docker: $(docker --version)"
  if docker compose version >/dev/null 2>&1; then
    info "docker compose: plugin available"
  elif command -v docker-compose >/dev/null 2>&1; then
    info "docker-compose: legacy binary available"
  else
    warn "no compose command found; install docker compose plugin or docker-compose"
  fi
else
  warn "docker CLI not found"
fi

if command -v container >/dev/null 2>&1; then
  info "apple container: available"
else
  warn "apple container CLI not found"
fi

arch="$(uname -m)"
info "host arch: ${arch}"

if command -v docker >/dev/null 2>&1; then
  manifest_file="$(mktemp)"
  trap 'rm -f -- "${manifest_file}"' EXIT
  if docker buildx imagetools inspect cloakhq/cloakbrowser:latest >"${manifest_file}" 2>/dev/null; then
    if grep -q 'linux/arm64' "${manifest_file}"; then
      info "cloakbrowser image advertises linux/arm64"
    else
      warn "cloakbrowser image does not advertise linux/arm64; native Apple container on arm64 may fail"
    fi
    if grep -q 'linux/amd64' "${manifest_file}"; then
      info "cloakbrowser image advertises linux/amd64"
    fi
  else
    warn "unable to inspect cloakhq/cloakbrowser:latest manifest (network/auth/buildx issue)"
  fi
fi

if command -v sw_vers >/dev/null 2>&1; then
  product_version="$(sw_vers -productVersion || true)"
  info "macOS version: ${product_version}"
  major="$(printf '%s' "${product_version}" | awk -F. '{print $1}')"
  if [ "${major:-0}" -lt 26 ]; then
    warn "Apple container has known networking limitations on macOS 15; macOS 26+ is preferred"
  fi
fi

info "preflight checks complete"
