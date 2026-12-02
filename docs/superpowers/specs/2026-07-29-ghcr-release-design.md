# GHCR Release Image Design

## Goal

Publish the Cloak MCP container image from GitHub infrastructure when a GitHub
Release is published. Local Docker Compose and Apple `container` build commands
must keep their current behavior.

## Release Flow

1. A maintainer publishes a GitHub Release with a semantic version tag such as
   `v1.2.3`.
2. GitHub Actions checks out that tagged revision.
3. Docker Buildx builds the repository `Dockerfile` for `linux/amd64`.
4. The workflow authenticates to GitHub Container Registry using the workflow's
   short-lived `GITHUB_TOKEN`.
5. The image is pushed as:
   - `ghcr.io/rabbitcybersec/cloak-mcp:1.2.3`
   - `ghcr.io/rabbitcybersec/cloak-mcp:1.2`
   - `ghcr.io/rabbitcybersec/cloak-mcp:1`
   - `ghcr.io/rabbitcybersec/cloak-mcp:latest`

The tags are derived from the GitHub Release tag. A non-semantic release tag
still receives a tag matching the release tag and `latest`.

## Permissions and Safety

The workflow receives only `contents: read` and `packages: write`. It does not
use a long-lived registry secret. It runs only for the `release.published`
event, so pushes and pull requests do not publish images.

GitHub-hosted runners perform the build. The existing `docker-compose.yml`,
`Makefile`, and local scripts remain unchanged.

## Failure Behavior

Checkout, metadata generation, login, build, and push must all succeed for the
job to pass. A failed build or registry push leaves the GitHub Release intact
but marks its workflow run as failed; maintainers can re-run the job after
correcting the underlying issue.

## Verification

- Parse the workflow as YAML.
- Confirm the event is restricted to published releases.
- Confirm job permissions are least-privilege.
- Confirm the build platform is `linux/amd64`.
- Confirm generated tags include semantic versions and `latest`.
- Confirm local build files have no diff.
