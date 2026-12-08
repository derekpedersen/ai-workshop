# Agents

This directory contains specialized agents that combine skills, instructions, and workflow context to accomplish a task.

## Included agents

- product-manager
- architect
- developer

Agents should stay focused on roles, responsibilities, and system boundaries while delegating detailed work to skills and workflows.

## Copilot workspace agents

Runnable VS Code Copilot workspace agents live in `.github/agents/` as `*.agent.md` files.
Their reusable role guidance lives in `agents/local/<id>/README.md`; `.github/agents/*.agent.md` files are thin, harness-specific adapters that load it. Structured install metadata is maintained in [manifest.json](manifest.json) and validated/queried by [manifest.py](manifest.py). Records declare IDs, display names, harnesses, adapter and README paths, required skills, helper dependencies, and legacy aliases/paths. CI validates paths and dependency cycles. Add a local package README, flat adapter, and JSON record for each new Copilot agent.

- [Local Code Reviewer](../.github/agents/reviewer.agent.md) reviews local changes and writes findings under `.ai-workshop/reviews/`. Its [canonical role guidance](local/reviewer/README.md) defines review behavior; it also uses the code-review skill.
- [Local Test Validator](../.github/agents/test-validator.agent.md) runs project-declared validation commands and writes results under `.ai-workshop/validation/`. Its [canonical role guidance](local/test-validator/README.md) defines validation behavior; it also uses the testing skill.
- [Local Developer](../.github/agents/developer.agent.md) implements a feature or bug fix, then invokes the validator and reviewer on the stable change. Its [canonical role guidance](local/developer/README.md) defines this workflow.

Install one with `./install.sh --source local --agent reviewer --project-dir /path/to/project`, or install the entire agent set with `./install.sh --source local --all-agents --project-dir /path/to/project`. Installing `developer` also installs its declared validator and reviewer dependencies. The former IDs `local-code-review`, `local-test-validator`, and `local-developer` remain accepted as aliases unless an old copy is already in the target. Python 3 is required for JSON manifest operations. See the root README for migration, usage, listing, and uninstall instructions.
