# Go Skills

## Status

Available as an opt-in upstream skill library. This package does not install the Go toolchain.

## Upstream Source

[samber/cc-skills-golang](https://github.com/samber/cc-skills-golang) provides Go skills for project layout, testing, architecture, documentation, and refactoring. See the upstream repository for its documentation. `SKILLS_REPO_URL` can override the default source.

## Install

From the target project:

```bash
/path/to/ai-workshop/install.sh --package golang --wrapper copilot --all
/path/to/ai-workshop/install.sh --package golang --wrapper copilot --skill golang-testing
```

Node.js and network access are required. The package's `install.sh` also forwards arguments to `npx skills add`.

## Wrappers

The `copilot`, `claude`, `codex`, and `cursor` wrappers delegate to the package installer. The root installer applies assistant targeting.

## Verification

From the target project, run `npx skills list` and inspect the Go skills.
