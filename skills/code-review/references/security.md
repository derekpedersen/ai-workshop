# Security review

Assess whether changes expose assets or users to exploitable trust-boundary, access-control, data-handling, or configuration risks.

## Guidelines

- Do not edit files, run fix actions, or change Git state.
- Do establish expected behavior and trust boundaries from requirements, contracts, configuration, and project conventions.
- Do report evidence-based security risks with source locations, plausible impact, and a minimal mitigation.
- Do use P1/P2/P3, `[P1|P2|P3] Short title — path/to/file:line`, **Impact**, and **Proposed solution**.
- Do write findings into the combined `.ai-workshop/reviews/` report and keep the chat response concise.

## Review questions

- Are untrusted inputs validated or safely encoded before use in queries, commands, paths, URLs, and parsers?
- Are authentication, authorization, and other trust boundaries enforced on every sensitive operation?
- Are secrets and sensitive data protected from storage, logs, and error-message disclosure?
- Are cryptography, permissions, dependencies, and defaults appropriately secure?
- Are failures handled without exposing data or bypassing controls?

## Review outcome

- Did the review identify a concrete attack surface and plausible impact?
- Did it cite evidence for each reported risk?
- Did it recommend a minimal mitigation without overengineering?
- Did it leave a handoff-ready Markdown report for the next agent?

## Suggested prompt

"Review security for this change. Are untrusted inputs, trust boundaries, access controls, secrets, sensitive data, dependencies, and defaults handled safely? Report only evidence-based risks with plausible impact and minimal mitigation in a handoff-ready Markdown report."
