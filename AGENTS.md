# AGENTS.md

This repository is the AI Workshop: a modular learning and experimentation space for reusable AI skills and role-based agents across product, architecture, engineering, and delivery work.

## Source of Truth

- `skills/<name>/`: capability-specific guidance and package installers
- `agents/<id>/README.md`: canonical role guidance
- `agents/manifest.json`: canonical agent metadata, dependencies, aliases, and wrapper paths
- `.github/`, `.claude/`, `.codex/`, and `.cursor/`: generated wrapper artifacts

Update canonical sources first. Generate wrappers with:

```bash
python3 agents/manifest.py generate
python3 agents/manifest.py generate --check
```

## Conventions

- Keep skills and agents focused, reusable, and end-to-end clear.
- Prefer a verified upstream specialist library over reimplementing mature domain knowledge.
- Add capability-specific content under `skills/`
- Add role behavior under `agents/`.
- Keep README and installer guidance concise and consistent across lifecycle entry points.
- Preserve wrapper-native scope and removal behavior in `install.sh`, `list.sh`, and `uninstall.sh`.
- Before implementation or approval handoff, address the applicable code-review lenses: correctness, security, maintainability, testing, and portability.
- For each code-review lens, use the same reference format: flat `Guidelines` bullets with `Do not` first and `Do` below, `Are`-prefixed review questions, `Did`-prefixed review outcomes, and a `Suggested prompt`.
- Internally built skill READMEs use this order: `# Name`, overview paragraph, `## Quickstart` table, `## Use When`, `## Lenses` if applicable, `## Outputs`, and `## Focus`.
- Upstream package READMEs use this order: `# Name`, overview paragraph, `## Quickstart` table, `## Upstream Source` with a source/status table, `## Use When`, and `## Focus`.
- Canonical agent READMEs use `# Name`, overview paragraph, workflow `##` sections, and a final `## Install` section. Use tables for helper dependencies and lifecycle commands where an install surface is documented.
- Repository reference READMEs use a short overview, a Quickstart or Run Locally table when commands are repeated, flat sections, and no duplicate purpose/install content.

## Task Handoffs

Every agent involved in a task preserves one UUIDv4 `Task ID`. The first planning role generates it when absent; plans, parent agents, subagents, validation, review, and follow-ups reuse the same ID.

- Product Manager briefs use `.ai-workshop/briefs/`.
- Solutions Architect plans use `.ai-workshop/plans/`.
- Code Reviewer reports use `.ai-workshop/reviews/`.
- Do not claim approval, implementation, validation, or review success without explicit evidence.
- Agent installs in Git repositories ignore `.ai-workshop/` in both the target project directory and repository root when those `.gitignore` files differ.

## Validation

Before completion, run the relevant project checks and repository gates:

```bash
python3 agents/manifest.py validate
python3 agents/manifest.py generate --check
bash .ci/verify-workshop-policy.sh
bash -n install.sh list.sh uninstall.sh
```

See [README.md](README.md) for installation entry points and [agents/README.md](agents/README.md) for the role catalog and wrapper behavior.
