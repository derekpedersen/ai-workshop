# Docker Skills

Docker build, Compose, Dockerfile, and platform guidance from a verified upstream collection. This package does not install Docker or application dependencies.

## Quickstart

| Use | Command |
|---|---|
| Install default Docker guidance | <code>installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --package docker --wrapper copilot --project-dir /path/to/project</code> |
| Install Compose guidance | <code>installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --package docker --skill docker-compose-patterns --project-dir /path/to/project</code> |

## Upstream Source

| Package | Source | Status |
|---|---|---|
| Docker Skills | [docker/skills](https://github.com/docker/skills) | Available, opt-in |

The default installs `docker-build-strategies`. Request `docker-project-foundations`, `docker-compose-patterns`, or another Docker skill explicitly with `--skill`.

## Use When

- Building or reviewing Dockerfiles and container images.
- Designing Compose services or local container workflows.
- Reducing image size without weakening runtime behavior or security.

## Focus

- Favor minimal, pinned runtime bases and multi-stage builds.
- Copy artifacts instead of retaining build tools in the final stage.
- Preserve `.dockerignore`, final-stage behavior, and explicit runtime configuration.
- Inspect final image size and Dockerfile changes before approval.
