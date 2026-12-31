# Go Skills

Go project, testing, architecture, documentation, and refactoring guidance from a verified upstream library. This package does not install the Go toolchain.

## Quickstart

Install the Go skills:

```bash
installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --source external --skills golang --wrapper copilot --project-dir /path/to/project
```

## Upstream Source

| Package | Source | Status |
|---|---|---|
| Go Skills | [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) | Available, opt-in |

`SKILLS_REPO_URL` can override the default source. Node.js and network access are required.

## Use When

- Designing Go packages, services, architecture, or project layout.
- Adding tests or refactoring existing Go code.
- Improving Go documentation or implementation conventions.

## Focus

- Follow project conventions and the selected upstream guidance.
- Prefer focused tests over implementation-detail assertions.
- Preserve public behavior, error handling, and package boundaries.
