# Skills

This directory contains local capability modules and packages that install upstream skill libraries.

## Included skills

- project-planning
- requirements-discovery
- architecture-design
- code-review
- testing

Each skill should focus on a specific responsibility and be reusable across multiple workflows and agents.

The code-review skill is intentionally structured as a single capability with supporting review lenses for correctness, security, maintainability, and testing.

## Upstream packages

- [golang](golang/README.md): Go skills from samber/cc-skills-golang.
- [ub-mode](ub-mode/README.md): engineering practice skill from unclebob/ub-mode.
- [docker](docker/README.md), [python](python/README.md), and [vue](vue/README.md): placeholders with no selected upstream library.

Package directories contain `install.sh` and assistant-specific `wrappers/`; local skill directories do not. Root `--skill` and local `--all` select only local skills. Use root `--package` or `--skills` for upstream packages.

Codex and Cursor local skills are rendered from `manifest.json` metadata and each skill's `README.md` into native `SKILL.md` folders. Install to `.agents/skills/` for project Codex scope, `.cursor/skills/` for project Cursor scope, or the corresponding `~/.agents/skills/` and `~/.cursor/skills/` user directories. The packager preserves reference and resource directories and refuses to overwrite an existing target.
