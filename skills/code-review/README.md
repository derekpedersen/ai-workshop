# Code Review

Evaluate implementation quality across correctness, security, maintainability, and testing. Identify real risk and practical, actionable improvements.

## Quickstart

| Use | Command |
|---|---|
| Install Code Review | <code>installer="$(curl -fsSL https://raw.githubusercontent.com/derekpedersen/ai-workshop/main/install.sh)" && bash -c "$installer" -- --source local --skill code-review --wrapper copilot --project-dir .</code> |

## Use When

- Assess a change before merge or deployment.
- Check logic, edge cases, behavioral contracts, and failure paths.
- Review security boundaries, sensitive data, dependencies, and defaults.
- Identify material maintainability or test coverage risks.

## Lenses

Apply each lens in order and report only findings with concrete evidence and meaningful impact:

- [Correctness](references/correctness.md) — requirements, contracts, edge cases, state transitions, and failure paths
- [Security](references/security.md) — trust boundaries, access control, sensitive data, dependencies, and defaults
- [Maintainability](references/maintainability.md) — responsibility boundaries, complexity, conventions, and future change cost
- [Testing](references/testing.md) — public behavior, regression protection, edge cases, and test evidence

## Severity levels

- **P0 - Critical**: Immediate or likely system compromise or unrecoverable failure. Examples: SQL injection, authentication or authorization bypass, data loss, crashes, panics, and nil or null reference failures.
- **P1 - High**: Significant reliability or security risk that may affect correctness or availability. Examples: potential race conditions, unsafe concurrency, missing tests for critical paths, and errors that can corrupt state or expose sensitive data.
- **P2 - Medium**: Reproducible but limited-impact bugs or missing non-critical tests. Examples: repetition, inconsistent behavior, avoidable complexity, and bounded regression risk.
- **P3 - Low**: Minor polish or style issues with limited behavioral or maintenance impact. Examples: formatting, naming preferences, comment cleanup, and non-substantive conventions.
- **P4 - Trivial**: Optional refinements or information-only suggestions with negligible impact. Examples: non-blocking wording changes, minor documentation preferences, and speculative ideas outside the change's scope.

## Outputs

- Prioritized P0/P1/P2/P3/P4 findings with evidence
- Concrete impact and proposed solution for each finding
- Review disposition and unresolved uncertainty
- Handoff-ready combined Markdown report

## Focus

- Focus on real behavior and user impact.
- Separate observation from recommendation.
- Report concrete risk, not stylistic preference or speculation.
- Recommend fixes that are small, clear, and testable.
- Prefer evidence and current test results over vague criticism or raw coverage percentages.
