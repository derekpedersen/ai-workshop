# Correctness review

Verify conformance to stated requirements, acceptance criteria, behavioral contracts, and relevant project conventions.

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
