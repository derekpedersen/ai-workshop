# Vue Skills

Vue and ecosystem guidance for modern applications, including core Vue, Pinia, Vite, Vitest, and Nuxt. This package does not install Vue or application dependencies.

## Quickstart

Install the Vue skill:

```bash
installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --source external --skills vue --wrapper copilot --project-dir /path/to/project
```

## Upstream Source

| Package | Source | Status |
|---|---|---|
| Vue Skills | [antfu/skills](https://github.com/antfu/skills) | Available, opt-in |

The default installs the `vue` skill. Ecosystem skills require explicit `--skill` selection. Node.js and network access are required.

## Use When

- Building or reviewing Vue components and Composition API behavior.
- Selecting Pinia, Vite, Vitest, or Nuxt conventions.
- Adding or changing typed Vue application code.

## Focus

- Check guidance against the project's Vue and ecosystem versions.
- Follow existing components, state, routing, and test conventions.
- Prefer public-behavior tests and focused regression coverage.
