# Vue Skills

## Status

Available as an opt-in upstream skill library. This package does not install Vue or other application dependencies.

## Upstream Source

[antfu/skills](https://github.com/antfu/skills) provides Vue and ecosystem guidance, including Pinia, Vite, Vitest, and Nuxt. Its generated skills favor modern Vue, TypeScript, and the Composition API; check guidance against the versions and conventions in your project.

## Install

From the target project:

```bash
/path/to/ai-workshop/install.sh --package vue --wrapper copilot --all
/path/to/ai-workshop/install.sh --package vue --wrapper copilot --skill pinia --skill vitest
```

The first command installs only the `vue` skill. Package defaults, including `--all`, select `vue` rather than the entire upstream collection; choose additional skills explicitly with `--skill`. Node.js and network access are required.

## Assistant Targeting

The root installer applies assistant targeting and calls this package's `install.sh` directly.

## Verification

From the target project, run `npx skills list` and inspect the installed skills. To remove an explicitly selected skill, use `npx skills remove <skill-name>` from the same project.
