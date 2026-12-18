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
- [vue](vue/README.md): Vue ecosystem skills from antfu/skills, defaulting to Vue core.
- [docker](docker/README.md) and [python](python/README.md): placeholders with no selected upstream library.

## Install Upstream References

This workshop curates verified upstream skill packages and local workflow guidance rather than reimplementing mature skill libraries. The Go package uses [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang/); general engineering practice uses [unclebob/ub-mode](https://github.com/unclebob/ub-mode) as an opt-in reference.

Install upstream skills directly with `npx`:

```bash
npx skills add https://github.com/samber/cc-skills-golang --all
npx skills add https://github.com/samber/cc-skills-golang --skill golang-testing
```

Or use the workshop package installer:

```bash
./install.sh --source external --package ub-mode --wrapper claude --all
./install.sh --package golang --wrapper copilot --skill golang-testing
./install.sh --package vue --wrapper copilot --skill vue
```

Python and Docker are placeholders with no configured upstream library; their install commands report the placeholder status without contacting a repository.

## Install Local Skills

```bash
./install.sh --skill testing
./install.sh --skill testing --wrapper cursor --project-dir /path/to/project
./install.sh --skill project-planning --wrapper codex
./list.sh --source local --wrapper codex
./uninstall.sh --source local --skill testing --wrapper cursor --project-dir /path/to/project
```

Local skills are copied to `$AI_WORKSHOP_TARGET_DIR/skills` (default `~/.ai-workshop/skills`) for the workshop-private, Copilot, and Claude flows. Codex renders `SKILL.md` packages to project `.agents/skills/` or user `~/.agents/skills/`; Cursor uses project `.cursor/skills/` or user `~/.cursor/skills/`. Both native packagers preserve resource directories and refuse to overwrite existing targets. Uninstall preserves modified or unmanaged files.

Reference package directories contain a single `install.sh`; the root installer applies assistant targeting before delegating to it. Local skill directories do not contain package installers. Root `--skill` and local `--all` select only local skills. Use root `--package` or `--skills` for upstream packages.
