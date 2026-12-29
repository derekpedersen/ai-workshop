# Skills

Local capability guidance and verified upstream skill packages.

## Quickstart

| Action | Command |
|---|---|
| Install local Code Review | <code>installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --source local --skill code-review --wrapper copilot --project-dir .</code> |
| Inspect local skills | `./list.sh --source local --wrapper copilot --project-dir .` |

## Included Skills

| Skill | Kind | Guidance |
|---|---|---|
| Code Review | Internally built | [code-review/README.md](code-review/README.md) |

## Upstream Packages

| Package | Source | Status |
|---|---|---|
| Go | [golang/README.md](golang/README.md) | Available |
| ub-mode | [ub-mode/README.md](ub-mode/README.md) | Available |
| Vue | [vue/README.md](vue/README.md) | Available |
| Docker | [docker/README.md](docker/README.md) | Available |
| Python | [python/README.md](python/README.md) | Placeholder |

## Use When

- Install reusable capability guidance for a project or assistant.
- Review a local skill or verified upstream package before installation.
- Combine a local skill with an assistant-specific wrapper and target project.

## Focus

- Prefer verified upstream libraries for mature domains.
- Keep package installers thin and root them in the workshop package directory.
- Preserve native wrapper scope and user-modified files.
- Add no upstream source or repository that has not been verified.
