# Correctness review

Verify conformance to stated requirements, acceptance criteria, behavioral contracts, and relevant project conventions.

## Guidelines

- Do not edit files, run fix actions, or change Git state.
- Do establish expected behavior from requirements, acceptance criteria, tests, contracts, and project conventions.
- Do report evidence-based defects or material risks with source locations and plausible impact.
- Do use P0/P1/P2/P3/P4, `[P0|P1|P2|P3|P4] Short title — path/to/file:line`, **Impact**, and **Proposed solution**:
  - P0 (critical): crashes, panics, data loss and corruption. 
  - P1 (high): race conditions, data-state bugs, severe incorrect behavior, critical test gaps.
  - P2 (medium): non-critical test gaps, repetition.
  - P3 (low): formatting, syntax, minor conventions.
  - P4 (trivial): documentation and optional refinements.
- Do write findings into the combined `.ai-workshop/reviews/` report and keep the chat response concise.


## Review questions

- Are all requirements and acceptance criteria demonstrably satisfied?
- Are boundary, invalid, empty, null, and default states handled deliberately?
- Are state transitions invariant-preserving under concurrency and retries?
- Are inputs validated at the correct boundary, and do APIs reject invalid data predictably?
- Are error paths consistent, observable, and diagnosable?
- Are material assumptions explicit and justified?

## Review outcome

- Did the review establish the expected behavior?
- Did it cite the defect, concrete evidence, and likely impact?
- Did it recommend a minimal fix or validation?
- Did it leave a handoff-ready Markdown report that lets the next agent act without repeating the review?

## Suggested prompt

"Review correctness against the requirements and acceptance criteria. Check behavioral contracts, edge and default states, invariant-preserving transitions under concurrency and retries, input boundaries, API rejection behavior, and diagnosable error paths. State material assumptions. Report only evidence-based findings with concrete impact and minimal remediation or validation, in a handoff-ready Markdown report."
