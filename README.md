# AI Workshop

This repository is my AI Workshop: a structured space for building, testing, and refining AI-driven skills and agents.

The goal is to create a reusable, modular environment for experimenting with practical AI patterns across product, architecture, engineering, and delivery work.

## Repository structure

```text
ai-workshop/
├── skills/
│   ├── project-planning/
│   ├── requirements-discovery/
│   ├── architecture-design/
│   ├── code-review/
│   ├── testing/
│   ├── golang/
│   ├── ub-mode/
│   ├── docker/
│   ├── python/
│   └── vue/
│
├── .github/
│   └── agents/
│       ├── johnny-5-alive.agent.md
│       ├── solutions-architect.agent.md
│       ├── product-manager.agent.md
│       ├── reviewer.agent.md
│       ├── test-validator.agent.md
│       └── developer.agent.md
│
├── agents/
│   ├── manifest.json
│   ├── manifest.py
│   ├── johnny-5-alive/README.md
│   ├── reviewer/README.md
│   ├── test-validator/README.md
│   └── developer/README.md
│   ├── product-manager/
│   ├── solutions-architect/
│
└── README.md
```

## Purpose

This workshop is organized to support:

- reusable skills for focused technical and product work
- specialized agents that embody different roles and responsibilities
- agent-defined processes for common delivery tasks
- reference materials for experimentation
- practical learning through real project-oriented examples

## Upstream skill sources

This repository acts as the central workshop hub for organizing, curating, and applying reusable AI skills. It is not intended to replace proven upstream skill libraries; instead, it brings them together with agents.

For Go-focused capabilities, this workshop uses [samber/cc-skills-golang](https://github.com/samber/cc-skills-golang/) as a primary upstream source of reusable skills. The repository can be used as a central installation point for Go knowledge, while this workshop adds custom workflow orchestration, role-based agents, and project-specific patterns.

For general engineering practice, the workshop also references [unclebob/ub-mode](https://github.com/unclebob/ub-mode), a standalone agent skill that applies disciplined development principles when changing code. It stays an opt-in external reference rather than a global workshop instruction.

Example install patterns:

```bash
npx skills add https://github.com/samber/cc-skills-golang --all
# or a specific skill
npx skills add https://github.com/samber/cc-skills-golang --skill golang-project-layout
```

This keeps the workshop focused on integration, selection, and usage, while avoiding the maintenance burden of re-creating large upstream skill libraries from scratch.

## Skill installation pattern

This repo is intended to be the central place where you install, inspect, and curate external skill sources for your tooling and workflows.

```bash
# install all Go skills from the upstream library
npx skills add https://github.com/samber/cc-skills-golang --all

# install only a specific skill needed for a task
npx skills add https://github.com/samber/cc-skills-golang --skill golang-project-layout
npx skills add https://github.com/samber/cc-skills-golang --skill golang-testing
```

Install the `ub-mode` skill through the workshop package:

```bash
./install.sh --source external --package ub-mode --wrapper claude --all
```

This lets the workshop stay lightweight while still giving you access to mature upstream skill sets when you need them.

### Install from the workshop

Run the workshop's `install.sh` without arguments for interactive choices, or use these headless options from a project directory:

```bash
/path/to/ai-workshop/install.sh --agent developer
/path/to/ai-workshop/install.sh --all-agents
/path/to/ai-workshop/install.sh --skill testing
/path/to/ai-workshop/install.sh --package golang --wrapper copilot --all
/path/to/ai-workshop/install.sh --package golang --wrapper copilot --skill golang-testing
/path/to/ai-workshop/install.sh --wrapper copilot
/path/to/ai-workshop/install.sh --agent johnny-5-alive --skills docker golang ub-mode --wrapper copilot
/path/to/ai-workshop/install.sh --agent johnny-5-alive --skills golang ub-mode --wrapper claude
/path/to/ai-workshop/install.sh --skill testing --wrapper codex --project-dir /path/to/project
/path/to/ai-workshop/install.sh --agent developer --wrapper codex --project-dir /path/to/project
/path/to/ai-workshop/install.sh --agent reviewer --wrapper codex
/path/to/ai-workshop/install.sh --agent developer --wrapper cursor --project-dir /path/to/project
```

Agent installs target the current project and include required agents and local guidance. External references are opt-in and target the current project through `npx skills add`; select `--wrapper copilot`, `claude`, `codex`, or `cursor` to target that assistant. With `--wrapper none` (the default), `--all` targets all assistants. Use `--project-dir /path/to/project` to select another existing project for agents or external references.

The combined install requires `--wrapper` (including `none` for all assistants). Omitted or empty agent and `--skills` selections each default to all, so `--wrapper copilot` installs all workshop agents and requests every external package. Use `--agent johnny-5-alive` or `--agents reviewer developer` to select agents, and `--skills golang ub-mode` to select packages. `--wrapper claude` installs Claude Code agents under `.claude/agents/`; `--wrapper codex` installs custom agents as TOML under `.codex/agents/` when `--project-dir` is supplied, or under `$CODEX_HOME/agents/` (default `~/.codex/agents/`) otherwise. `--wrapper cursor` installs custom subagents as Markdown under `.cursor/agents/` when `--project-dir` is supplied, or `~/.cursor/agents/` otherwise. Codex and Cursor agent-only installs are standalone; adding `--skills` opts into a combined install, which requires `--project-dir`. Codex/Cursor agents can coexist with either VS Code agent format. Placeholder packages such as Docker report that no upstream library is configured. Singular `--skill` retains its existing individual-skill behavior. Failed external installs return an error; earlier installations are not rolled back.

List all installed agent formats, or filter to one harness:

```bash
./list.sh --source agents --project-dir /path/to/project
./list.sh --source agents --wrapper claude --project-dir /path/to/project
./list.sh --source agents --wrapper codex
./list.sh --source agents --wrapper cursor
./uninstall.sh --source local --agent johnny-5-alive --wrapper claude --project-dir /path/to/project
```

A project may contain only one VS Code agent format at a time because VS Code discovers both `.github/agents/` and `.claude/agents/`. Codex agents under `.codex/agents/` and Cursor agents under `.cursor/agents/` can coexist with either. The default agent listing reports each installed harness and path while flagging pre-existing Copilot/Claude duplicates. To switch VS Code formats, first remove the installed set with `./uninstall.sh --source local --all-agents --wrapper <copilot|claude> --project-dir /path/to/project`.

Claude Code agents can be started as the main session with `claude --agent johnny-5-alive`. When invoked as a subagent, questions and approval requests must be relayed through the parent conversation. Agent instructions guide behavior but are not a technical sandbox.

Other local workshop wrappers copy skills to `~/.ai-workshop/skills` (or `$AI_WORKSHOP_TARGET_DIR/skills`). Codex and Cursor use native `SKILL.md` folders under project `.agents/skills/` or `.cursor/skills/`; with no `--project-dir`, Codex uses `~/.agents/skills/` and Cursor uses `~/.cursor/skills/`. Uninstall preserves modified or unmanaged Codex/Cursor skill and agent files. Python, Docker, and Vue external references are placeholders; Go and ub-mode install verified upstream skills. Reference installs require Node.js and network access. Run `./install.sh --help` for all options.

## Skills

The `skills/` section contains focused capability modules. Each skill is intended to represent a reusable pattern or competency, such as:

- project planning
- requirements discovery
- architecture design
- frontend development
- backend development
- code review
- testing

These are designed to be composable and reusable across multiple workflows and agents.

## Agents

The `agents/` section contains role-based assistants that coordinate and apply skills in context. Examples in this workshop include:

- product-manager
- solutions-architect
- developer
- johnny-5-alive

Each agent is intended to represent a specific perspective or execution role in the software lifecycle.

### Use the Copilot solutions architect

The [Solutions Architect](.github/agents/solutions-architect.agent.md) analyzes the request before asking a small set of targeted questions. It uses answers to narrow any follow-up questions, then writes an implementation plan with its recommended design and tradeoffs. When consulted by another agent, it returns questions to that agent, which relays them to the user and supplies the answers in a follow-up consultation.

Plans are written under `.ai-workshop/plans/` in the target project: one file for a small task, or an index and ordered phase files for larger work. New plans use an unused name and do not overwrite existing plans. The Developer presents plan links and waits for explicit approval before implementing, then updates progress and blockers as it completes verified steps. Plans are not automatically ignored by Git or excluded from review.

Install it into another project with:

```bash
./install.sh --source local --agent solutions-architect --project-dir /path/to/project
```

The former `architect` ID is no longer accepted; use `solutions-architect`. If a project has an older `architect.agent.md`, the installer blocks the new agent to avoid duplicate entries. Back up or reconcile the old file before removing it and reinstalling. Check any old `.ai-workshop/installed-agents/architect.*` ownership markers and reconcile them manually; the installer does not migrate or remove them automatically.

### Use the Copilot reviewer

The [Code Reviewer](.github/agents/reviewer.agent.md) is a VS Code workspace agent. To use it in this repository:

1. Open the repository folder in VS Code and open Copilot Chat.
2. Select **Code Reviewer** from the agent selector.
3. Ask it to review your branch against the pull request target, for example: `Review my changes against origin/main before I push`.

The reviewer inspects committed branch changes and local staged, unstaged, and untracked changes using local Git refs; it does not fetch. Specify the target branch if it cannot infer the right one. It writes its findings relative to the target repository root at `.ai-workshop/reviews/review_<short-sha>.md` and returns a short summary in chat. The report includes prioritized findings with impacts and proposed solutions, plus a disposition: **Changes recommended**, **Follow-ups suggested**, **No blockers found**, or **Unable to assess**. This is a pre-PR signal, not formal approval; tests are not run. It does not edit source files. It has command execution for Git inspection and report creation; instructions restrict it to those operations, but this is not a technical sandbox.

Review and validation reports are left in the project and may appear as untracked files. The reviewer ignores both `.ai-workshop/reviews/` and `.ai-workshop/validation/` on later runs. Add those paths to the project's `.gitignore` if you do not want to commit reports.

Install it into another existing project with:

```bash
./install.sh --source local --agent reviewer --project-dir /path/to/project
```

The installer copies a self-contained generated agent into `.github/agents/`; its role and review skill guidance are embedded. Omit `--project-dir` to install into the current directory, which is treated as the project root. It refuses to overwrite a different agent file. Agent installation requires Python 3 to parse `agents/manifest.json`.

Projects installed with the old `local-*` IDs may still contain prefixed adapters and package directories. The new installer detects those legacy paths and refuses to create duplicate Copilot entries; back up and remove or reconcile the old files before installing the new IDs. Old IDs remain accepted as install aliases when no legacy files are present.

Earlier thin adapters that read `agents/<id>/README.md` also conflict with the new generated agents. Back up or reconcile any customized files, remove the old adapter deliberately, and reinstall. Old role and skill files are not needed by the new agents; retain or remove them only after checking whether the project uses them. Uninstall preserves files that differ from the current workshop sources.

To inspect or remove workshop-installed agents:

```bash
./list.sh --source agents --project-dir /path/to/project
./uninstall.sh --source local --agent reviewer --project-dir /path/to/project
```

Uninstall removes only unchanged files that this installer created; it preserves files modified after installation. With no arguments, the lifecycle scripts prompt interactively. Arguments select headless mode. Agent files are snapshots; to pick up workshop updates, reconcile the existing file before reinstalling, since differing files are not overwritten automatically.

### Use the Copilot test validator

The [Test Validator](.github/agents/test-validator.agent.md) runs only validation commands declared by the project's CI or documented workflow. To use it, open Copilot Chat, select **Test Validator**, and ask: `Run the project's local validation checks before I push`.

Its generated file contains its role and testing guidance. It records each command, exit status, warnings, and coverage status relative to the target repository root in `.ai-workshop/validation/validation_<short-sha>.md`. It returns a short summary in chat. It does not install dependencies, edit source files, or run network-dependent checks. Missing tools are reported as blocked rather than installed. For this workshop it mirrors the local Jenkins checks: Bash syntax, ShellCheck, policy validation, and lifecycle smoke tests. It skips tool bootstrap and optional external checks.

This repository does not currently collect code coverage or define a coverage threshold, so the validator reports coverage as **NOT CONFIGURED**. Coverage becomes a gate only after the project configures a coverage tool and threshold. Test commands may create their documented build or test artifacts; command execution is constrained by instructions, not a technical sandbox.

Install the validator into another project with:

```bash
./install.sh --source local --agent test-validator --project-dir /path/to/project
```

The installed agent includes its testing guidance. Use `./uninstall.sh --source local --agent test-validator --project-dir /path/to/project` to remove unchanged workshop-installed files.

### Use the Copilot developer

The [Developer](.github/agents/developer.agent.md) implements a feature or bug fix, consulting **Solutions Architect** before substantial design changes. It delegates completion checks to **Test Validator** followed by **Code Reviewer**. It runs those checks once the change is coherent, not after every small edit; if a check finds an in-scope issue, it fixes it and revalidates the final change. The two completion helpers return separate reports, which the developer links in its final summary.

Install the developer and its helper agents into another project with:

```bash
./install.sh --source local --agent developer --project-dir /path/to/project
```

The installer resolves helper dependencies automatically. When copying the Developer file manually, also install the Solutions Architect, Test Validator, and Code Reviewer agent files. Uninstalling the developer releases its dependency references and removes unchanged helpers only when no other installed agent still needs them. Directly installed or customized helper files are preserved.

The [Product Manager](.github/agents/product-manager.agent.md) also consults Solutions Architect when technical feasibility or architectural tradeoffs matter. Install it with `./install.sh --source local --agent product-manager --project-dir /path/to/project`; the installer includes Solutions Architect. Both roles skip architecture consultation for work that does not need it.

### Use Johnny-5 Alive

[Johnny-5 Alive](.github/agents/johnny-5-alive.agent.md) is an experimental development agent. It always consults Solutions Architect, relays its questions, and waits for plan approval before implementing. After validation, it automatically fixes in-scope P1 and P2 review findings and repeats validation and review until none remain. It then asks which P3 findings to fix. It stops and reports blockers if it cannot make safe progress; it does not commit or publish changes.

```bash
./install.sh --source local --agent johnny-5-alive --project-dir /path/to/project
```

The installer also includes Solutions Architect, Test Validator, and Code Reviewer. Review and validation reports are linked in the final response.

The generator discovers roles in `agents/<id>/README.md` and creates checked-in Copilot artifacts in `.github/agents/` and Claude artifacts in `.claude/agents/`. Add an entry to [`agents/manifest.json`](agents/manifest.json) when a role needs explicit metadata, tool restrictions, skill guidance, or helper dependencies; otherwise its name and description are derived from its directory and README, and each assistant supplies default tools. Run `python3 agents/manifest.py generate` after changing sources, or `python3 agents/manifest.py generate --check` to detect stale artifacts. Use `--wrapper copilot` or `--wrapper claude` with `generate` to target one format. Install, list, uninstall, and CI use the discovered roles and manifest; CI also checks generated content and dependency cycles.

## Skill Packages

Each upstream package under `skills/` documents its source, installation, and status. Supporting materials for local skills live alongside the relevant skill.

## How to use this workshop

This repository is meant to evolve over time. The pattern is simple:

1. define a useful skill
2. assign it to an agent role
3. capture references that support the work

The structure is intentionally modular so new capabilities can be added without disrupting the overall system.

## Current focus

This is a living workshop and a foundation for future AI-assisted development patterns. The current structure is intended to grow into a practical library of reusable capabilities and agents.

## CI and validation

The Jenkins pipeline is defined in `Jenkinsfile`. It validates shell scripts and lifecycle behavior without introducing a general-purpose build system.

Stages:

1. **Prepare** — clears old reports and makes repository automation scripts executable.
2. **Bash Syntax** — runs `bash -n` across all repository shell scripts.
3. **Bootstrap CI Tools** — installs ShellCheck when missing on supported Linux package managers.
4. **ShellCheck** — runs warning-level linting and writes `reports/shellcheck-checkstyle.xml`.
5. **Policy Validation** — validates the JSON agent manifest and dependency graph, then checks lifecycle entry points, package layout, wrapper delegation, executable scripts, and placeholder package rules.
6. **Lifecycle Smoke Tests** — tests specific and all-skill install/list/uninstall flows in an isolated temporary target.
7. **Optional External Checks** — runs only when `RUN_EXTERNAL_SKILL_CHECKS=true`.

The pipeline disables concurrent builds, keeps the most recent build metadata, and limits the overall build and external-check stages with timeouts. `reports/**/*` is archived and JUnit XML reports are published on every build.

Pipeline helper scripts live in `.ci/` because they are repository automation utilities, not workshop skill content.

### Jenkins agent prerequisites

Required:

- `bash`
- `python3` for JSON agent-manifest validation and lifecycle operations
- `shellcheck`, or a supported package manager for `.ci/bootstrap-ci-tools.sh`

Supported ShellCheck bootstrap package managers:

- `apk`
- `apt-get`
- `dnf`
- `yum`

ShellCheck is required by default. Builds fail when it cannot be installed or reports warning-level findings.

Optional external checks require:

- `node`
- `npx`

External checks are disabled by default. Enable them for a Jenkins build with:

```groovy
environment {
  RUN_EXTERNAL_SKILL_CHECKS = 'true'
}
```

Python, Docker, and Vue are placeholder packages. External validation must preserve their no-upstream status and must not install or contact invented repositories.

### Run CI locally

```bash
rm -rf reports && mkdir -p reports
.ci/lint-bash-syntax.sh
.ci/lint-shellcheck.sh
.ci/verify-workshop-policy.sh
.ci/smoke-local-lifecycle.sh
```

Run optional external validation:

```bash
RUN_EXTERNAL_SKILL_CHECKS=true .ci/smoke-external-references.sh
```

The external script skips network/install activity unless the environment switch is enabled. CI report files are written to `reports/` and are safe to inspect or archive.
