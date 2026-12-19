# AGENTS.md

This repository is the AI Workshop. It is organized around reusable skills and specialized agents.

## Purpose

Use this repo as a learning and experimentation space for AI-assisted product, architecture, and engineering work.

## Conventions

- Keep skills focused and reusable.
- Keep agents role-based and task-oriented.
- Keep agent processes end-to-end and clear.
- Keep supporting material with its relevant skill.
- Favor modular structure over monolithic implementations.

## Project structure

- `skills/`: local capability modules and upstream skill packages
- `agents/`: role-oriented AI helpers

## Expectations

Every agent involved in a task must preserve one UUIDv4 `Task ID`. The first planning role generates it when absent; parent, subagent, plan, validation, and review handoffs reuse the same ID. Only plan-producing roles write timestamped plan artifacts, while agents that do not produce plans or reports carry the Task ID in their chat and delegation context.

When adding new work to this repo:

1. place capability-specific content in the matching `skills/` folder
2. add or update a role-specific agent in `agents/` when needed
3. describe end-to-end execution in the relevant agent guidance
4. keep README files clear and concise
5. prefer upstream specialist skill libraries for well-established domain knowledge
6. use this repo as the central workshop layer for curation and local orchestration
7. keep the workshop easy to extend

## External skill references

When a mature upstream library already covers a domain well, prefer referencing and integrating it rather than reimplementing it locally.

Examples include:

- Samber Go skills: https://github.com/samber/cc-skills-golang/

Use this repo to connect those upstream capabilities to your own agents and project conventions.

## Cursor and Codex artifacts

- Generate role-based agent artifacts for all supported wrappers with `python3 agents/manifest.py generate`; verify them with `python3 agents/manifest.py generate --check`.
- Cursor Agents Window subagents use `.cursor/agents/<id>.md` with YAML frontmatter. Codex subagents use `.codex/agents/<id>.toml`.
- Codex and Cursor skills use `SKILL.md` packages generated from local skill metadata and source guidance. Keep each wrapper's native scope and removal behavior explicit in `install.sh`, `list.sh`, and `uninstall.sh`.
