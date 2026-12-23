# Docker Skills

## Status

Available as an opt-in upstream skill package. This package does not install Docker or application dependencies.

## Upstream Source

[docker/skills](https://github.com/docker/skills) is Docker's Apache-2.0 collection of agent skills for Dockerfiles, builds, Compose, documentation, and Docker platforms.

## Size Policy

Favor the smallest practical final runtime image. Prefer multi-stage builds, minimal runtime bases, copied artifacts instead of build tools, pinned base versions, and `.dockerignore` coverage. Measure final image size and report the reason for each size increase or tradeoff.

## Quickstart

From the target project:

```bash
/path/to/ai-workshop/install.sh --package docker --wrapper copilot
/path/to/ai-workshop/install.sh --package docker --wrapper copilot --skill docker-compose-patterns
```

The first command installs only `docker-build-strategies`, which focuses on small, secure images. The second explicitly selects Compose guidance. Request `docker-project-foundations` or another Docker skill with `--skill` when needed.

## Assistant Targeting

The root installer applies assistant targeting and calls this package's `install.sh` directly.

## Verification

Run `npx skills list` and inspect the installed Docker skills. Review final image size, runtime behavior, and the final Dockerfile stage before approving container changes.
