# Agents

This directory contains specialized agents that combine skills, instructions, and workflow context to accomplish a task.

## Included agents

- product-manager
- solutions-architect
- developer
- johnny-5-alive
- reviewer
- test-validator

Agents should stay focused on roles, responsibilities, and system boundaries while delegating detailed work to skills and workflows.

## Copilot workspace agents

Runnable VS Code Copilot workspace agents live in `.github/agents/` as `*.agent.md` files.
Their reusable role guidance lives in `agents/<id>/README.md`. The generator discovers every role directory with a README and creates a checked-in `.github/agents/<id>.agent.md` file. Unregistered roles use their directory name and README to derive the display name and description, and use VS Code's default tools. Add a record to [manifest.json](manifest.json) when a role needs explicit metadata, tools, skill guidance, helper dependencies, or aliases. Generated files include the role and any configured skill guidance; they do not read workshop files at runtime. Run `python3 agents/manifest.py generate` after changing sources, and `python3 agents/manifest.py generate --check` to verify the artifacts are current. CI also checks generated content and dependency cycles.

- [Code Reviewer](../.github/agents/reviewer.agent.md) reviews local changes and writes findings under `.ai-workshop/reviews/`. Its [canonical role guidance](reviewer/README.md) defines review behavior; it also uses the code-review skill.
- [Test Validator](../.github/agents/test-validator.agent.md) runs project-declared validation commands and writes results under `.ai-workshop/validation/`. Its [canonical role guidance](test-validator/README.md) defines validation behavior; it also uses the testing skill.
- [Developer](../.github/agents/developer.agent.md) consults Solutions Architect when substantial design decisions are needed, waits for plan approval, tracks execution, then invokes the validator and reviewer. Its [canonical role guidance](developer/README.md) defines this workflow.
- [Johnny-5 Alive](../.github/agents/johnny-5-alive.agent.md) always plans with Solutions Architect, then iteratively validates and fixes in-scope P1 and P2 review findings; it asks which remaining P3 findings to fix.
- [Solutions Architect](../.github/agents/solutions-architect.agent.md) analyzes the request, asks focused discovery questions, and writes implementation plans with design tradeoffs.
- [Product Manager](../.github/agents/product-manager.agent.md) supports product goals, scope, and requirements, consulting Solutions Architect when technical feasibility or tradeoffs matter.

Install one with `./install.sh --source local --agent reviewer --project-dir /path/to/project`, or install the entire agent set with `./install.sh --source local --all-agents --project-dir /path/to/project`. Installing `developer` or `johnny-5-alive` also installs Solutions Architect, the validator, and the reviewer; installing `product-manager` includes Solutions Architect. The former IDs `local-code-review`, `local-test-validator`, and `local-developer` remain accepted as aliases unless an old copy is already in the target. Python 3 is required for JSON manifest operations. See the root README for migration, usage, listing, and uninstall instructions.

Solutions Architect plans live under the target project's `.ai-workshop/plans/`: a single file for small tasks, or an index and ordered phase files for larger ones. New plans avoid existing names. Developer waits for explicit plan approval and tracks progress and blockers in the plan. Plans are not automatically ignored by Git or excluded from review.
