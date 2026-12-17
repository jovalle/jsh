---
name: quality-gates
description: Review a finished diff for correctness, unnecessary code, structural regressions and user-facing behavior. Report gate results.
---

# Quality gates

Review only unless fixes were requested. Read instructions and diff. Run focused
syntax, lint and test checks. Look for dead code, speculative abstractions, needless
comments, unsafe types, duplicate tests, unrelated edits, dependency cycles, boundary
violations, extra indirection and obscured control flow.

Use the project's verification skill to exercise the real workflow. For UI changes
check the rendered layout at relevant viewports, responsiveness, keyboard, focus,
semantics and visual regressions within your access limits.

Order findings by severity with file and line evidence, then list passing commands.
Explain blocked checks and mark them unverified. A clean verdict requires evidence
for every applicable gate and no material findings.
