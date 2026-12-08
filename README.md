# AI Workshop

This repository is my AI Workshop: a structured space for building, testing, and refining AI-driven skills, agents, and workflows.

The goal is to create a reusable, modular environment for experimenting with practical AI patterns across product, architecture, engineering, and delivery work.

## Repository structure

```text
ai-workshop/
├── skills/
│   ├── project-planning/
│   ├── requirements-discovery/
│   ├── architecture-design/
│   ├── frontend-development/
│   ├── backend-development/
│   ├── code-review/
│   └── testing/
│
├── .github/
│   └── agents/
│       ├── local-code-review.agent.md
│       └── local-test-validator.agent.md
│
├── agents/
│   ├── manifest.tsv
│   ├── local-code-review/
│   │   └── README.md
│   ├── local-test-validator/
│   │   └── README.md
│   ├── product-manager/
│   ├── architect/
│   └── developer/
│
├── workflows/
│   ├── new-project/
│   ├── feature-development/
│   └── code-review/
│
├── prompts/
├── references/
└── README.md
```

## Purpose

This workshop is organized to support:

- reusable skills for focused technical and product work
- specialized agents that embody different roles and responsibilities
- repeatable workflows for common delivery patterns
- prompt libraries and reference materials for experimentation
- practical learning through real project-oriented examples

## Upstream skill sources

This repository acts as the central workshop hub for organizing, curating, and applying reusable AI skills. It is not intended to replace proven upstream skill libraries; instead, it brings them together with project-specific workflows and prompts.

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
- architect
- developer

Each agent is intended to represent a specific perspective or execution role in the software lifecycle.

### Use the local Copilot code reviewer

The [Local Code Reviewer](.github/agents/local-code-review.agent.md) is a VS Code workspace agent. To use it in this repository:

1. Open the repository folder in VS Code and open Copilot Chat.
2. Select **Local Code Reviewer** from the agent selector.
3. Ask it to review your branch against the pull request target, for example: `Review my changes against origin/main before I push`.

The reviewer inspects committed branch changes and local staged, unstaged, and untracked changes using local Git refs; it does not fetch. Specify the target branch if it cannot infer the right one. It writes its findings once to `.ai-workshop/reviews/review_<short-sha>.md` and returns a short summary in chat. The report includes prioritized findings with impacts and proposed solutions, plus a disposition: **Changes recommended**, **Follow-ups suggested**, **No blockers found**, or **Unable to assess**. This is a pre-PR signal, not formal approval; tests are not run. It does not edit source files. It has command execution for Git inspection and report creation; instructions restrict it to those operations, but this is not a technical sandbox.

Review reports are left in the project and may appear as untracked files. The reviewer ignores `.ai-workshop/reviews/` on later runs. Add that path to the project's `.gitignore` if you do not want to commit reports.

Install it into another existing project with:

```bash
./install.sh --source local --agent local-code-review --project-dir /path/to/project
```

The installer copies the Copilot adapter into `.github/agents/`, the canonical role guidance into `agents/local-code-review/README.md`, and its skill into `skills/code-review/`. It refuses to overwrite different files at any destination. To inspect or remove workshop-installed agents:

Projects installed before the adapter/package split may have the old full instructions in `.github/agents/` and no canonical README. The installer will report a conflict rather than overwrite that file; back it up and reconcile or remove it manually before reinstalling.

```bash
./list.sh --source agents --project-dir /path/to/project
./uninstall.sh --source local --agent local-code-review --project-dir /path/to/project
```

Uninstall removes only unchanged files that this installer created; it preserves files modified after installation. With no arguments, the lifecycle scripts prompt interactively. Arguments select headless mode. The agent and its review guidance are copied snapshots, so rerun the install in each project to pick up workshop updates; conflicting customized files must be reconciled manually.

### Use the local Copilot test validator

The [Local Test Validator](.github/agents/local-test-validator.agent.md) runs only validation commands declared by the project's CI or documented workflow. To use it, open Copilot Chat, select **Local Test Validator**, and ask: `Run the project's local validation checks before I push`.

It loads its canonical role guidance from `agents/local-test-validator/README.md`, then records each command, exit status, warnings, and coverage status in `.ai-workshop/validation/validation_<short-sha>.md`. It returns a short summary in chat. It does not install dependencies, edit source files, or run network-dependent checks. Missing tools are reported as blocked rather than installed. For this workshop it mirrors the local Jenkins checks: Bash syntax, ShellCheck, policy validation, and lifecycle smoke tests. It skips tool bootstrap and optional external checks.

This repository does not currently collect code coverage or define a coverage threshold, so the validator reports coverage as **NOT CONFIGURED**. Coverage becomes a gate only after the project configures a coverage tool and threshold. Test commands may create their documented build or test artifacts; command execution is constrained by instructions, not a technical sandbox.

Install the validator into another project with:

```bash
./install.sh --source local --agent local-test-validator --project-dir /path/to/project
```

The installer also copies its canonical role guidance into `agents/local-test-validator/README.md` and testing guidance into `skills/testing/`. Use `./uninstall.sh --source local --agent local-test-validator --project-dir /path/to/project` to remove unchanged workshop-installed files. Install both workspace agents with `--all-agents`.

Agent install metadata lives in [`agents/manifest.tsv`](agents/manifest.tsv), which declares each agent's supported harness, Copilot adapter, canonical README, and required skills. Install, list, and uninstall read this registry, and CI verifies its entries. New agents should add a package README, a runtime adapter, and a registry record rather than hardcoding dependencies into lifecycle scripts.

## Workflows

The `workflows/` section captures end-to-end delivery patterns such as:

- new-project
- feature-development
- code-review

These workflows connect skills and agents into structured execution paths for common tasks.

## prompts and references

- `prompts/` is for reusable prompts, templates, and role instructions.
- `references/` is for research, design notes, external resources, and supporting documentation.

## How to use this workshop

This repository is meant to evolve over time. The pattern is simple:

1. define a useful skill
2. assign it to an agent role
3. connect the combination to a workflow
4. capture prompts and references that support the work

The structure is intentionally modular so new capabilities can be added without disrupting the overall system.

## Current focus

This is a living workshop and a foundation for future AI-assisted development patterns. The current structure is intended to grow into a practical library of reusable capabilities and team workflows.

## CI and validation

The Jenkins pipeline is defined in `Jenkinsfile`. It validates shell scripts and lifecycle behavior without introducing a general-purpose build system.

Stages:

1. **Prepare** — clears old reports and makes repository automation scripts executable.
2. **Bash Syntax** — runs `bash -n` across all repository shell scripts.
3. **Bootstrap CI Tools** — installs ShellCheck when missing on supported Linux package managers.
4. **ShellCheck** — runs warning-level linting and writes `reports/shellcheck-checkstyle.xml`.
5. **Policy Validation** — verifies lifecycle entry points, package layout, wrapper delegation, executable scripts, and placeholder package rules.
6. **Lifecycle Smoke Tests** — tests specific and all-skill install/list/uninstall flows in an isolated temporary target.
7. **Optional External Checks** — runs only when `RUN_EXTERNAL_SKILL_CHECKS=true`.

The pipeline disables concurrent builds, keeps the most recent build metadata, and limits the overall build and external-check stages with timeouts. `reports/**/*` is archived and JUnit XML reports are published on every build.

Pipeline helper scripts live in `.ci/` because they are repository automation utilities, not workshop skill content.

### Jenkins agent prerequisites

Required:

- `bash`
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
