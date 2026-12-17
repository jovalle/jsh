---
name: test-driven-development
description: Use red-green-refactor for new features, behavior changes, refactoring and bug fixes before writing production code.
---

# Test-driven development

Ask before exceptions for prototypes, generated code or configuration. If you wrote
the implementation first, restart from tests. Discard only your own premature work
with required authorization. Never keep it as a template or discard user changes.

1. Write one minimal, behaviorally named test of the desired public API using
   realistic data and exact expectations. Prefer real behavior and minimal mocking.
2. Run it. Observe failure for the intended missing behavior. Repair setup errors,
   typos and tests already passing until the right failure is visible.
3. Implement only enough to pass. Run the focused test and suite. Fix the code
   on failure. Resolve regressions and unexpected warnings or errors.
4. Refactor only while green. Remove duplication, improve names and rerun tests.
   Repeat for each behavior, error and boundary.

For bugs, reproduce the reported symptom first. If testing is hard, simplify the
interface, isolate dependencies or extract fixtures. Check each new function has
coverage you saw fail. Use the upstream writing-good-tests.md for test doubles.

For examples and edge cases consult the relevant section of the upstream guide at
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/test-driven-development/SKILL.md`.
Resolve its resources from that directory.
