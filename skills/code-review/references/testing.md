# Testing review

Assess whether tests provide credible regression protection for the changed behavior.

## Guidelines

- Do not edit files, run fix actions, or change Git state.
- Do establish test scope from requirements, public behavior, risk, and current test evidence.
- Do report evidence-based coverage gaps or test weaknesses with source locations, material risk, and focused recommendations.
- Do use P0/P1/P2/P3/P4, `[P0|P1|P2|P3|P4] Short title — path/to/file:line`, **Impact**, and **Proposed solution**:
  - P0 (critical): missing tests for behavior whose failure could cause critical outage, data loss, or panic.
  - P1 (high): missing tests for critical or concurrency-sensitive behavior.
  - P2 (medium): non-critical test gaps, weak tests, repetitiveness.
  - P3 (low): formatting, syntax, minor conventions.
  - P4 (trivial): documentation and optional refinements.
- Do write findings into the combined `.ai-workshop/reviews/` report and keep the chat response concise.

## Review questions

- Are tests exercising public behavior and contracts rather than implementation details?
- Are high-risk edge cases, failure paths, and boundaries covered?
- Are assertions meaningful, deterministic, and isolated from unrelated state?
- Are test gaps a material regression risk, based on the change's scope and impact?
- Are coverage claims supported by current test results rather than stale reports or raw percentages?

## Review outcome

- Did the review assess regression confidence using relevant test evidence?
- Did it identify specific, material coverage gaps without treating coverage percentage as a proxy for quality?
- Did it recommend focused regression tests where warranted?
- Did it leave a handoff-ready Markdown report for the next agent?

## Suggested prompt

"Review test confidence for this change. Are tests covering public behavior, high-risk boundaries, and failure paths with meaningful, deterministic assertions? Identify only material gaps, support conclusions with current test evidence, and recommend focused regression coverage in a handoff-ready Markdown report."
