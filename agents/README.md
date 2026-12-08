# Agents

This directory contains specialized agents that combine skills, instructions, and workflow context to accomplish a task.

## Included agents

- product-manager
- architect
- developer

Agents should stay focused on roles, responsibilities, and system boundaries while delegating detailed work to skills and workflows.

## Copilot workspace agents

Runnable VS Code Copilot workspace agents live in `.github/agents/` as `*.agent.md` files.
Their reusable role guidance lives in each package's `README.md`; `.github/agents/*.agent.md` files are thin, harness-specific adapters that load that guidance. Install metadata is maintained in [manifest.tsv](manifest.tsv): each record declares the agent ID, supported harness, adapter file, canonical README, and required skill directories. The install, list, and uninstall scripts use this registry; CI checks that every adapter, README, and skill is registered and present. Add a package README, adapter, and manifest record for each new agent. The current installer supports the `vscode-copilot` harness.

- [Local Code Reviewer](../.github/agents/local-code-review.agent.md) reviews local changes and writes findings under `.ai-workshop/reviews/`. Its [canonical role guidance](local-code-review/README.md) defines review behavior; it also uses the code-review skill.
- [Local Test Validator](../.github/agents/local-test-validator.agent.md) runs project-declared validation commands and writes results under `.ai-workshop/validation/`. Its [canonical role guidance](local-test-validator/README.md) defines validation behavior; it also uses the testing skill.

Install either with `./install.sh --source local --agent <name> --project-dir /path/to/project`, or both with `./install.sh --source local --all-agents --project-dir /path/to/project`. See the root README for usage, safety boundaries, listing, and uninstall instructions.
