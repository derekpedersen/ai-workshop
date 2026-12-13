# AI Workshop

This repository is my AI Workshop: a structured space for building, testing, and refining AI-driven skills and agents.

The goal is to create a reusable, modular environment for experimenting with practical AI patterns across product, architecture, engineering, and delivery work.

## Quick Start

From the root of your application repository, run the interactive installer:

```bash
installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer"
```

Or install an agent without prompts:

```bash
installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --agent software-developer --wrapper cursor --project-dir .
```

The installer downloads workshop files to a temporary directory and removes them after use; installed content remains in its target location. Forced termination may leave temporary files behind. It requires Bash, curl, tar, and mktemp. Python 3 is required for agents and native Codex or Cursor skills; upstream packages may have additional prerequisites. The commands run the current `main` branch.

To inspect or remove installed content with `list.sh` and `uninstall.sh`, use a workshop checkout or copy.

| Wrapper | Agent files | Local skill destination |
|---|---|---|
| Copilot | Project `.github/agents/*.agent.md` | Workshop store `$AI_WORKSHOP_TARGET_DIR/skills/` |
| Claude | Project `.claude/agents/*.md` | Workshop store `$AI_WORKSHOP_TARGET_DIR/skills/` |
| Codex | Project `.codex/agents/*.toml`; user `$CODEX_HOME/agents/` | Project `.agents/skills/`; user `~/.agents/skills/` |
| Cursor | Project `.cursor/agents/*.md`; user `~/.cursor/agents/` | Project `.cursor/skills/`; user `~/.cursor/skills/` |

## Repository Layout

- `skills/` contains local guidance and upstream package installers.
- `agents/` contains canonical role guidance, the agent manifest, and generator.
- `.github/agents/`, `.claude/agents/`, `.codex/agents/`, and `.cursor/agents/` contain generated wrapper artifacts.
- `.ci/` contains repository validation scripts and CI documentation.

## Purpose

The workshop organizes reusable skills, role-focused agents, and verified upstream packages for practical product and engineering workflows.

## Upstream Sources

The workshop curates verified upstream packages rather than reimplementing mature skill libraries. See [skills/README.md](skills/README.md) for sources, package status, and installation details.

## Installation

`install.sh`, `list.sh`, and `uninstall.sh` support interactive and headless workflows. Use `--wrapper` to select Copilot, Claude, Codex, or Cursor, and `--project-dir` to target another project. See [agents/README.md](agents/README.md) and [skills/README.md](skills/README.md) for command details and lifecycle behavior.

## Skills

The `skills/` directory contains local capability guidance and upstream packages. See [skills/README.md](skills/README.md) for the catalog, package status, and installation details.

## Agents

The `agents/` directory contains focused roles for architecture, product, implementation, review, and validation. Their behavior, workflow, and usage live with each role:

| Role | Guidance |
|---|---|
| Product Manager | [agents/product-manager/README.md](agents/product-manager/README.md) |
| Solutions Architect | [agents/solutions-architect/README.md](agents/solutions-architect/README.md) |
| Software Developer | [agents/software-developer/README.md](agents/software-developer/README.md) |
| Johnny-5 Alive | [agents/johnny-5-alive/README.md](agents/johnny-5-alive/README.md) |
| Code Reviewer | [agents/code-reviewer/README.md](agents/code-reviewer/README.md) |
| Test Validator | [agents/test-validator/README.md](agents/test-validator/README.md) |

Install, inspect, or remove agents with `install.sh`, `list.sh`, and `uninstall.sh`. The generator discovers roles in `agents/<id>/README.md` and creates Copilot, Claude, Codex, and Cursor artifacts. Update source READMEs and run `python3 agents/manifest.py generate`; verify with `python3 agents/manifest.py generate --check`. See [agents/README.md](agents/README.md) for formats and lifecycle details.

## CI and Validation

CI runs shell syntax, ShellCheck, workshop policy, and lifecycle checks. See [.ci/README.md](.ci/README.md) for prerequisites, pipeline stages, local commands, and optional external checks.

## How to use this workshop

This repository is meant to evolve over time. The pattern is simple:

1. define a useful skill
2. assign it to an agent role
3. capture references that support the work

The structure is intentionally modular so new capabilities can be added without disrupting the overall system.

## Current focus

This is a living workshop and a foundation for future AI-assisted development patterns. The current structure is intended to grow into a practical library of reusable capabilities and agents.

Detailed skill and agent guidance lives in the linked documentation for each capability and role.
