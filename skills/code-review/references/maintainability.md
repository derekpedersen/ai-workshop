# Maintainability review

Assess whether the change preserves clarity, cohesive responsibilities, and economical future modification.

## Guidelines

- Do not edit files, run fix actions, or change Git state.
- Do establish relevant conventions and responsibility boundaries from the surrounding code and project guidance.
- Do report evidence-based maintainability risks with source locations, likely cost or impact, and a minimal improvement.
- Do use P0/P1/P2/P3/P4, `[P0|P1|P2|P3|P4] Short title — path/to/file:line`, **Impact**, and **Proposed solution**:
  - P0 (critical): not applicable.
  - P1 (high): architectural boundaries or responsibility splits that create high change risk.
  - P2 (medium): repetition, avoidable complexity, inconsistent patterns.
  - P3 (low): formatting, syntax, minor conventions.
  - P4 (trivial): documentation and optional refinements.
- Do write findings into the combined `.ai-workshop/reviews/` report and keep the chat response concise.

## Review questions

- Are names and abstractions clear and intention-revealing?
- Are responsibilities cohesive, with boundaries consistent with the surrounding design?
- Are duplication, branching, nesting, and indirection justified by the problem?
- Are conventions and error-handling patterns applied consistently?
- Are significant decisions documented, and does the change reduce or increase future maintenance cost?

## Review outcome

- Did the review identify material maintenance risks rather than stylistic preferences?
- Did it cite evidence and explain the likely cost or impact?
- Did it recommend a minimal improvement without overengineering?
- Did it leave a handoff-ready Markdown report for the next agent?

## Suggested prompt

"Review maintainability. Are names, abstractions, and responsibility boundaries clear? Are complexity and duplication justified? Are local conventions followed and important decisions documented? Report only material, evidence-based risks with likely impact and minimal improvements in a handoff-ready Markdown report."
