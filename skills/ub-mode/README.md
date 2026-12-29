# ub-mode Skill

Opt-in engineering practice guidance for deliberate implementation, testing, and delivery workflows.

## Quickstart

Install UB-Mode guidance:

```bash
installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --source external --skills ub-mode --wrapper copilot --project-dir /path/to/project
```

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
