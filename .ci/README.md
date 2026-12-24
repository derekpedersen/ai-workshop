# CI and Validation

Validate shell scripts, workshop policy, agent/skill lifecycle behavior, and generated wrappers without a general-purpose build system.

## Stages

1. **Prepare** clears old reports and makes `.ci/*.sh` executable.
2. **Bash Syntax** runs `.ci/lint-bash-syntax.sh` across repository shell scripts.
3. **Bootstrap CI Tools** installs ShellCheck when missing on a supported Linux package manager.
4. **ShellCheck** runs warning-level linting and writes `reports/shellcheck-checkstyle.xml`.
5. **Policy Validation** validates the agent manifest and dependency graph, then checks lifecycle entry points, package layout, executable install scripts, and placeholder package rules.
6. **Lifecycle Smoke Tests** exercise skill and agent install/list/uninstall flows, helper dependencies, wrapper targeting, and conflict preservation in isolated temporary targets.
7. **Optional External Checks** runs only when `RUN_EXTERNAL_SKILL_CHECKS=true`.

The pipeline disables concurrent builds, retains recent build metadata, and limits build and external-check stages with timeouts. `reports/**/*` is archived and JUnit XML reports are published on every build.

## Run Locally

Required tools are `bash`, `python3`, and ShellCheck.

| Check | Command |
|---|---|
| Agent manifest | `python3 agents/manifest.py validate && python3 agents/manifest.py generate --check` |
| Bash syntax | `.ci/lint-bash-syntax.sh` |
| ShellCheck | `.ci/lint-shellcheck.sh` |
| Workshop policy | `.ci/verify-workshop-policy.sh` |
| Lifecycle smoke | `.ci/smoke-local-lifecycle.sh` |

Run the local pipeline commands with: The Jenkins bootstrap supports `apk`, `apt-get`, `dnf`, and `yum`; local validation does not bootstrap tools automatically.

```bash
rm -rf reports && mkdir -p reports
.ci/lint-bash-syntax.sh
.ci/lint-shellcheck.sh
.ci/verify-workshop-policy.sh
.ci/smoke-local-lifecycle.sh
```

Coverage is not configured in this repository. Optional external package checks are disabled by default and require `node` and `npx`:

```bash
RUN_EXTERNAL_SKILL_CHECKS=true .ci/smoke-external-references.sh
```

Python is a placeholder. External validation must preserve its no-upstream status and must not install or contact invented repositories. Pipeline helpers live in `.ci/` because they are repository automation utilities, not skill content.