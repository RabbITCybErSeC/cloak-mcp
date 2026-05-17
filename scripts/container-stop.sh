#!/usr/bin/env bash
set -euo pipefail

if ! command -v container >/dev/null 2>&1; then
  echo "apple 'container' CLI not found" >&2
  exit 1
fi

exec container stop cloak-mcp
