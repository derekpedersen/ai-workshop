# Agents

This directory contains specialized agents that combine skills, instructions, and workflow context to accomplish a task.

## Included agents

- product-manager
- architect
- developer

Agents should stay focused on roles, responsibilities, and system boundaries while delegating detailed work to skills and workflows.

## Copilot workspace agents

Runnable VS Code Copilot workspace agents live in `.github/agents/` as `*.agent.md` files. The [Local Code Reviewer](../.github/agents/local-code-review.agent.md) discovers local branch and working-tree changes, then writes one findings report under `.ai-workshop/reviews/`. It does not edit source files and is instructed not to run mutating Git commands or publish changes; it uses the code-review skill as its source of review criteria. Install it into a project with `./install.sh --source local --agent local-code-review --project-dir /path/to/project`; see the root README for listing and uninstalling.
