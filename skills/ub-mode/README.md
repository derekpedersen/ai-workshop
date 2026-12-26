# ub-mode Skill

Opt-in engineering practice guidance for deliberate implementation, testing, and delivery workflows.

## Quickstart

| Use | Command |
|---|---|
| Install all ub-mode guidance | <code>installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --package ub-mode --wrapper copilot --all --project-dir /path/to/project</code> |
| Install ub-mode skill | <code>installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --package ub-mode --wrapper copilot --skill ub-mode --project-dir /path/to/project</code> |

## Upstream Source

| Package | Source | Status |
|---|---|---|
| ub-mode | [unclebob/ub-mode](https://github.com/unclebob/ub-mode) | Available, opt-in |

`UB_MODE_REPO_URL` can override the default source. Node.js and network access are required.

## Use When

- Applying disciplined engineering practices to implementation work.
- Structuring tests, refactoring, or change sequencing.
- Reviewing whether a change is focused and complete.

## Focus

- Keep changes small and behavior-focused.
- Treat existing tests and project conventions as evidence.
- Prefer incremental verification over large, unverified changes.
