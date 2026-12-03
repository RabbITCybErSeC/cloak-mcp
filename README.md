# CloakBrowser + Playwright MCP Container

Self-contained container runtime for:

1. CloakBrowser (stealth Chromium)
2. Microsoft Playwright MCP server in HTTP mode
3. Optional noVNC browser viewing for live monitoring

The design keeps browser + MCP dependencies inside the container so host machines only need a container runtime.

## Security Model

- Default bind is localhost only (`127.0.0.1`) for MCP and noVNC.
- MCP is privileged browser control, not a security boundary.
- Do not expose MCP/noVNC publicly without additional auth and network controls.
- `INSECURE_NO_SANDBOX=false` by default.
- CDP exposure is disabled by default.

## Requirements

- Docker-compatible runtime for Docker path.
- Apple silicon macOS + Apple `container` CLI for native path.
- Prefer macOS 26+ for Apple `container` networking behavior.

## Fastest Path

```bash
git clone git@github.com:RabbITCybErSeC/cloak-mcp.git
```

For Docker:

```bash
cp .env.example .env
make docker-build
make docker-up
```

For native macOS:

```bash
cp .env.example .env
make container-build
make container-run
```

Then configure your agent with:

```json
{
  "mcpServers": {
    "cloakbrowser": {
      "url": "http://localhost:8931/mcp"
    }
  }
}
```

To watch the browser, set `VIEWER=novnc` in `.env`, restart, and open [http://localhost:6080](http://localhost:6080).

## Quick Start (Docker)

```bash
cp .env.example .env
make preflight
make docker-build
make docker-up
```

Endpoints:

- MCP: [http://localhost:8931/mcp](http://localhost:8931/mcp)
- noVNC (only when `VIEWER=novnc`): [http://localhost:6080](http://localhost:6080)

## Quick Start (Apple Native `container`)

```bash
cp .env.example .env
make preflight
make container-build
make container-run
```

Stop:

```bash
make container-stop
```

## MCP Client Config

Use HTTP mode in your MCP client:

```json
{
  "mcpServers": {
    "cloakbrowser": {
      "url": "http://localhost:8931/mcp"
    }
  }
}
```

For project-local Codex CLI testing, this repo includes `.codex/config.toml`:

```bash
CODEX_HOME="$PWD/.codex" codex mcp list
CODEX_HOME="$PWD/.codex" codex
```

The first command should show `cloakbrowser` pointing at `http://localhost:8931/mcp`.
Start the container before opening a Codex test session:

```bash
make docker-up
```

## Configuration

Edit `.env`:

- `VIEWER=none|novnc`
- `HEADLESS=auto|true|false`
- `PROFILE_NAME=default`
- `MCP_PORT=8931`
- `NOVNC_PORT=6080`
- `PLAYWRIGHT_MCP_VERSION=0.0.75` (build time; rebuild to change it)
- `PLAYWRIGHT_MCP_CAPS=` (optional: `vision,pdf,devtools`)
- `PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT=true` (reuse one browser context across HTTP MCP clients)
- `PLAYWRIGHT_MCP_ALLOWED_HOSTS=` (auto-fills localhost + port when empty)
- `CLOAKBROWSER_BINARY_PATH=` (optional override)
- `PROXY_SERVER=` (optional proxy URL)
- `NOVNC_PASSWORD=` (optional noVNC password; generated at startup when empty)
- `ENABLE_CDP=false` (guarded; raw CDP launch is not enabled by default)
- `INSECURE_NO_SANDBOX=false`

## Runtime Notes

- CloakBrowser path is discovered at container startup in this order:
1. `CLOAKBROWSER_BINARY_PATH`
2. `/cloakbrowser-linux-x64/chrome`
3. `python3 -m cloakbrowser info` (`Binary` or `Executable`)
4. `/root/.cloakbrowser/.../chrome`
5. `which chrome`
6. `which chromium`

- A persistent profile is stored at `/profiles/$PROFILE_NAME`.
- `PLAYWRIGHT_MCP_SHARED_BROWSER_CONTEXT=true` keeps HTTP clients on the same browser context so noVNC can monitor and reuse the active session.
- `HEADLESS=auto` runs headless unless `VIEWER=novnc` is enabled.
- noVNC mode runs a headed browser via `Xvfb + fluxbox + x11vnc + noVNC`.
- If neither `NOVNC_PASSWORD` nor its legacy alias `VNC_PASSWORD` is set, read the generated password with `docker exec cloak-mcp cat /run/secrets/novnc.password`.

## Troubleshooting

1. MCP endpoint does not respond:
   - Check logs: `make docker-logs` or `make container-logs`.
   - Confirm `MCP_PORT` matches published port and client URL.

2. CloakBrowser binary not found:
   - Set `CLOAKBROWSER_BINARY_PATH` in `.env`.
   - Re-run and inspect startup logs for attempted paths.

3. Apple native run fails on architecture:
   - Run `make preflight`.
   - If the base image has no `linux/arm64`, native Apple `container` is blocked.

4. noVNC blank screen:
   - Ensure `VIEWER=novnc`.
   - Confirm port `6080` is reachable and `x11vnc` is running in logs.

5. Browser instability:
   - Keep `shm_size: 2gb` (Docker path).
   - If absolutely needed for debug only, set `INSECURE_NO_SANDBOX=true`.

## What Is Included

- [Dockerfile](/Users/jp/Documents/repos/cloackwright/Dockerfile)
- [docker-compose.yml](/Users/jp/Documents/repos/cloackwright/docker-compose.yml)
- [entrypoint.sh](/Users/jp/Documents/repos/cloackwright/entrypoint.sh)
- [supervisord.conf](/Users/jp/Documents/repos/cloackwright/supervisord.conf)
- [Makefile](/Users/jp/Documents/repos/cloackwright/Makefile)
- [scripts/](/Users/jp/Documents/repos/cloackwright/scripts)

## Upstream References

- Playwright MCP docs: [playwright.dev/docs/getting-started-mcp](https://playwright.dev/docs/getting-started-mcp)
- Playwright MCP repo: [github.com/microsoft/playwright-mcp](https://github.com/microsoft/playwright-mcp)
- CloakBrowser repo: [github.com/CloakHQ/CloakBrowser](https://github.com/CloakHQ/CloakBrowser)
- CloakBrowser image: [hub.docker.com/r/cloakhq/cloakbrowser](https://hub.docker.com/r/cloakhq/cloakbrowser)
- Apple `container` tutorial: [docs/tutorial.md](https://raw.githubusercontent.com/apple/container/refs/heads/main/docs/tutorial.md)
