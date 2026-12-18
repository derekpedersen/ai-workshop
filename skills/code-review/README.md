# Code Review

A review skill for evaluating implementation quality across correctness, security, maintainability, portability and testability. Use it to assess real risk and identify practical, actionable improvements.

## Use When

Use this skill when you want to:

- assess a change before merge
- check for logic or edge-case bugs
- review an implementation for security risk
- identify maintainability and refactoring opportunities
- evaluate whether tests cover the real behavior

## Review lenses

Apply the following lenses in order, reporting only findings with concrete evidence and meaningful impact:

- [Correctness](references/correctness.md) — behavior, contracts, edge cases, state transitions, and failure paths
- [Security](references/security.md) — authentication, authorization, input trust, secret handling, and unsafe defaults
- [Maintainability](references/maintainability.md) — change cost, responsibility boundaries, complexity, and misleading abstractions
- [Testing](references/testing.md) — public-contract coverage, regression protection, and confidence in the change

## Typical outputs

- prioritized findings with severity
- code quality feedback with rationale
- bug risk analysis and likely failure modes
- refactoring and simplification suggestions
- test gaps and missing regression coverage

## Review principles

- focus on real behavior and user impact
- separate observation from recommendation
- identify the concrete risk, not just a stylistic preference
- suggest fixes that are small, clear, and testable
- prefer evidence and examples over vague criticism

## Related skill
