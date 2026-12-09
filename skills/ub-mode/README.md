# ub-mode Skill

## Status

Available as an opt-in upstream engineering practice skill, not a workshop-wide instruction.

## Upstream Source

[unclebob/ub-mode](https://github.com/unclebob/ub-mode) provides the `ub-mode` skill. See the upstream repository for its documentation. `UB_MODE_REPO_URL` can override the default source.

## Install

From the target project:

```bash
/path/to/ai-workshop/install.sh --package ub-mode --wrapper copilot --all
/path/to/ai-workshop/install.sh --package ub-mode --wrapper copilot --skill ub-mode
```

Node.js and network access are required. The package's `install.sh` also forwards arguments to `npx skills add`.

## Wrappers

The `copilot`, `claude`, `codex`, and `cursor` wrappers delegate to the package installer. The root installer applies assistant targeting.

## Verification

From the target project, run `npx skills list` and inspect the `ub-mode` skill.