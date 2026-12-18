# Agents

This directory contains specialized agents that combine skills and instructions to accomplish a task.

## Included agents

- product-manager
- solutions-architect
- software-developer
- johnny-5-alive
- code-reviewer
- test-validator

Agents should stay focused on roles, responsibilities, and system boundaries while using relevant skills for detailed guidance.

## Workspace agents

VS Code Copilot agents live in `.github/agents/` as `*.agent.md` files; Claude Code agents live in `.claude/agents/` as `*.md` files; Codex custom agents live in `.codex/agents/` as TOML files; Cursor subagents live in `.cursor/agents/` as Markdown files with YAML frontmatter. A project may use only one workshop VS Code agent format at a time because VS Code discovers both `.github/agents/` and `.claude/agents/`; Codex and Cursor agents can coexist with either. Generated Claude agents are marked non-user-invocable for VS Code, keeping Claude subagent support while avoiding duplicate picker entries.
Their reusable role guidance lives in `agents/<id>/README.md`. The generator discovers every role directory with a README and creates artifacts for Copilot, Claude, Codex, and Cursor. Unregistered roles use their directory name and README to derive the display name and description, and use each assistant's defaults. Add a record to [manifest.json](manifest.json) when a role needs explicit metadata, skill guidance, helper dependencies, or aliases. Codex TOML embeds role and configured skill guidance in `developer_instructions`; Codex subagents inherit the parent permission and sandbox, so their instructions are not a security boundary. Cursor Markdown includes role and configured skill guidance after its frontmatter. Run `python3 agents/manifest.py generate` after changing sources, and `python3 agents/manifest.py generate --check` to verify all formats are current. CI also checks generated content and dependency cycles.

- [Code Reviewer](../.github/agents/code-reviewer.agent.md) reviews local changes and writes findings under `.ai-workshop/reviews/`. Its [canonical role guidance](code-reviewer/README.md) defines review behavior; it also uses the code-review skill.
- [Test Validator](../.github/agents/test-validator.agent.md) runs project-declared validation commands and writes results under `.ai-workshop/validation/`. Its [canonical role guidance](test-validator/README.md) defines validation behavior.
- [Software Developer](../.github/agents/software-developer.agent.md) consults Solutions Architect when substantial design decisions are needed, waits for plan approval, tracks execution, then invokes the validator and reviewer. Its [canonical role guidance](software-developer/README.md) defines this workflow.
- [Johnny-5 Alive](../.github/agents/johnny-5-alive.agent.md) always plans with Solutions Architect, then iteratively validates and fixes in-scope P1 and P2 review findings; it asks which remaining P3 findings to fix.
- [Solutions Architect](../.github/agents/solutions-architect.agent.md) analyzes the request, asks focused discovery questions, and writes implementation plans with design tradeoffs.
- [Product Manager](../.github/agents/product-manager.agent.md) supports product goals, scope, and requirements, consulting Solutions Architect when technical feasibility or tradeoffs matter.

Install one with `./install.sh --source local --agent code-reviewer --project-dir /path/to/project`, or install the entire agent set with `./install.sh --source local --all-agents --project-dir /path/to/project`. Installing `software-developer` or `johnny-5-alive` also installs Solutions Architect, the validator, and the Code Reviewer; installing `product-manager` includes Solutions Architect. The former IDs `local-code-review`, `local-test-validator`, and `local-developer` remain accepted as aliases unless an old copy is already in the target. Python 3 is required for JSON manifest operations. See the root README for migration, usage, listing, and uninstall instructions.

For Claude, use `./install.sh --agent johnny-5-alive --skills golang --wrapper claude --project-dir /path/to/project`. The installer rejects an install when workshop agents from the other VS Code format already exist. For Codex, use `./install.sh --agent software-developer --wrapper codex --project-dir /path/to/project`, or omit `--project-dir` for the user scope; a Codex agent-only command does not install external packages. Cursor follows the same scope policy with `--wrapper cursor`, writing `.cursor/agents/<id>.md` in a project or `~/.cursor/agents/<id>.md` for user scope. The default agent listing reports installed harnesses and paths; add `--wrapper copilot`, `claude`, `codex`, or `cursor` to filter. Codex and Cursor agents may coexist with Copilot or Claude. Claude subagents return questions and approval requests to their parent conversation.

Every agent involved in a task must preserve one UUIDv4 `Task ID`. The first planning role generates it if none exists; all parent, subagent, plan, validation, and review handoffs reuse that same ID. Agents that do not create plans or reports carry the Task ID in their chat and delegation context. Code Reviewer and Test Validator write `Task ID: Not provided` only when no parent or plan supplied an ID.

Solutions Architect plans live under the target project's `.ai-workshop/plans/` with names such as `YYYY_MM_DD_HHMMSS_<lowercase-kebab-slug>.md`: a single file for small tasks, or a timestamped directory with `index.md` and ordered phase files for larger ones. Plans include a UUIDv4 Task ID, an approval status, and remain a human-reviewable handoff until the user approves execution. New plans avoid existing names. Software Developer waits for explicit plan approval and tracks progress and blockers in the plan. Plans are not automatically ignored by Git or excluded from review.
