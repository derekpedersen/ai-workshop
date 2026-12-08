# Agents

This directory contains specialized agents that combine skills, instructions, and workflow context to accomplish a task.

## Included agents

- product-manager
- architect
- developer

Agents should stay focused on roles, responsibilities, and system boundaries while delegating detailed work to skills and workflows.

## Copilot workspace agents

Runnable VS Code Copilot workspace agents live in `.github/agents/` as `*.agent.md` files.
Their install metadata is maintained in [manifest.tsv](manifest.tsv): each record declares the agent ID, supported harness, source file, and required skill directories. The install, list, and uninstall scripts use this registry; CI checks that every agent file and skill is registered and present. Add a manifest record when adding an agent instead of adding another per-agent mapping to the lifecycle scripts. The current installer supports the `vscode-copilot` harness.

- [Local Code Reviewer](../.github/agents/local-code-review.agent.md) reviews local changes and writes findings under `.ai-workshop/reviews/`. It uses the code-review skill and does not edit source files.
- [Local Test Validator](../.github/agents/local-test-validator.agent.md) runs project-declared validation commands and writes results under `.ai-workshop/validation/`. It uses the testing skill and does not edit source files.

Install either with `./install.sh --source local --agent <name> --project-dir /path/to/project`, or both with `./install.sh --source local --all-agents --project-dir /path/to/project`. See the root README for usage, safety boundaries, listing, and uninstall instructions.
