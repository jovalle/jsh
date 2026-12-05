---
name: quality-gates
description: Run an evidence-based post-change review covering correctness, code slop, structure, and user-facing behavior.
---

# Quality gates

Use this skill after an implementation or refactor, preferably in a separate review pass.

## Review order

1. Read the diff and the project instructions.
2. Run the narrowest relevant syntax, lint, and test commands.
3. Check for code slop: dead code, speculative abstractions, needless comments, unsafe types,
   duplicated tests, and unrelated edits.
4. Check structural slop: new dependency cycles, boundary violations, excessive indirection, and
   changes that make the main flow harder to follow.
5. For UI changes, inspect the real rendered surface at the relevant viewport and check keyboard,
   focus, semantics, responsive behavior, and obvious visual regressions.
6. Use the project's verification skill, if present, to exercise the feature like a user.
7. Report findings by severity with file and line evidence, followed by the commands that passed.

## Decision rule

Do not edit while reviewing unless the user asks for fixes. If a gate cannot run, state why and mark
the result unverified. A clean review means no material findings remain and every applicable gate has
concrete evidence.
