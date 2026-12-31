# Agents

Reusable role guidance and manifest-managed adapters for product, architecture, implementation, review, and delivery workflows.

## Catalog

| Role | Purpose | Guidance |
|---|---|---|
| Product Manager | Clarify outcomes, scope, evidence, and tradeoffs | [product-manager/README.md](product-manager/README.md) |
| Solutions Architect | Analyze decisions and write implementation plans | [solutions-architect/README.md](solutions-architect/README.md) |
| Software Developer | Implement approved work and track progress | [software-developer/README.md](software-developer/README.md) |
| Johnny-5 Alive | Coordinate specialists, implementation, and bounded review cycles | [johnny-5-alive/README.md](johnny-5-alive/README.md) |
| Code Reviewer | Run declared checks and review the final diff | [code-reviewer/README.md](code-reviewer/README.md) |

## Dependencies

| Parent agent | Required helpers |
|---|---|
| Software Developer | Solutions Architect, Code Reviewer |
| Johnny-5 Alive | Software Developer, Product Manager, Code Reviewer, Solutions Architect |
| Product Manager | Solutions Architect |
| Solutions Architect | None |
| Code Reviewer | None |

The installer computes these dependencies from [manifest.json](manifest.json). Install all agents with:

```bash
./install.sh --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer --project-dir /path/to/project
```

## Wrapper Formats

Canonical role guidance lives in `agents/<id>/README.md`. The generator creates native artifacts for Copilot, Claude, Codex, and Cursor:

| Wrapper | Project artifact |
|---|---|
| Copilot | `.github/agents/*.agent.md` |
| Claude | `.claude/agents/*.md` |
| Codex | `.codex/agents/*.toml` |
| Cursor | `.cursor/agents/*.md` |

Run `python3 agents/manifest.py generate` after canonical changes and `python3 agents/manifest.py generate --check` to verify generated artifacts. The manifest in [manifest.json](manifest.json) defines display names, descriptions, dependencies, aliases, and legacy paths.

## Lifecycle

| Lifecycle | Command |
|---|---|
| Install | `./install.sh --source local --agents code-reviewer --project-dir /path/to/project` |
| Inspect | `./list.sh --source agents --wrapper copilot --project-dir /path/to/project` |
| Remove | `./uninstall.sh --source local --agents code-reviewer --project-dir /path/to/project` |

Aliases `local-code-review` and `local-developer` remain accepted for compatibility. Codex and Cursor native locations and Claude/Copilot coexistence rules are documented by [install.sh](../install.sh), [list.sh](../list.sh), and [uninstall.sh](../uninstall.sh).
