# AI Workshop

A reusable, modular workshop for curating AI skills and agents across product discovery, architecture, engineering, and delivery workflows.

## Quickstart

Choose a copyable command based on whether you are installing from GitHub or an existing workshop checkout.

| Source | Command |
|---|---|
| Remote | `installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer"` |
| Local | `./install.sh --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer --wrapper copilot --project-dir .` |

Raw GitHub installs require Bash, curl, tar, and mktemp. Agent installation requires Python 3. See [agents/README.md](agents/README.md) for options and [skills/README.md](skills/README.md) for package details.

## Wrappers

The selected wrapper determines where agent adapters and local skills are installed.

| Wrapper | Agents | Skills |
|---|---|---|
| Copilot | `.github/agents/*.agent.md` | `$AI_WORKSHOP_TARGET_DIR/skills/` |
| Claude | `.claude/agents/*.md` | `$AI_WORKSHOP_TARGET_DIR/skills/` |
| Codex | `.codex/agents/*.toml` or `$CODEX_HOME/agents/` | `.agents/skills/` or `~/.agents/skills/` |
| Cursor | `.cursor/agents/*.md` or `~/.cursor/agents/` | `.cursor/skills/` or `~/.cursor/skills/` |

## Agents

These are the reusable roles available from the workshop, with detailed guidance in each canonical README.

| Role | Guidance |
|---|---|
| Product Manager | [agents/product-manager/README.md](agents/product-manager/README.md) |
| Solutions Architect | [agents/solutions-architect/README.md](agents/solutions-architect/README.md) |
| Software Developer | [agents/software-developer/README.md](agents/software-developer/README.md) |
| Johnny-5 Alive | [agents/johnny-5-alive/README.md](agents/johnny-5-alive/README.md) |
| Code Reviewer | [agents/code-reviewer/README.md](agents/code-reviewer/README.md) |

Use the root lifecycle scripts to install, inspect, or remove agent content in a target project.

| Lifecycle | Script | Example |
|---|---|---|
| Install | [install.sh](install.sh) | `./install.sh --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer --wrapper copilot --project-dir .` |
| Inspect | [list.sh](list.sh) | `./list.sh --source agents --wrapper copilot --project-dir .` |
| Remove | [uninstall.sh](uninstall.sh) | `./uninstall.sh --source local --agents product-manager solutions-architect software-developer johnny-5-alive code-reviewer --wrapper copilot --project-dir .` |

See [agents/README.md](agents/README.md) for wrapper formats and dependency behavior.

## Repository

- [Skills](skills/README.md) - local guidance and upstream packages
- [Agent catalog](agents/README.md) - canonical roles and wrapper generation
- [CI documentation](.ci/README.md) - validation prerequisites and commands
- [Repository conventions](AGENTS.md) - contributor structure and conventions
