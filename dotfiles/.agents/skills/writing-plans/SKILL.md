---
name: writing-plans
description: Turn an accepted specification into a task-by-task implementation plan with file paths, interfaces, tests and handoff.
---

# Implementation planning

Announce planning. Read the specification and inspect existing structure.
Separate independent systems. Name files to create, modify and test, their
responsibilities, shared interfaces and dependency order. Keep each task
independently verifiable and small enough for one implementer.

Use the upstream Plan Document Header, Global Constraints, Review Focus and
Task Structure templates. Default to docs/superpowers/plans/YYYY-MM-DD-<feature-name>.md
unless directed otherwise. Include goal, architecture, stack, spec and execution
guidance. Each checkbox covers one action with a checkable result. Include exact
paths, test assertions, expected failure, signature and behavior, verification
commands and expected success. Respect commit permissions.

Review against every requirement. Check step precision and consistent types
and names. Identify up to five high-risk uncovered failure modes, add tests to
owning tasks and retain review priorities. Resolve placeholders before handoff.

Request review. Honor any chosen method. Otherwise explain the cost and review
tradeoffs of subagent-driven-development versus executing-plans, recommend one
based on risk and coupling and wait for the choice.

For examples and edge cases consult the relevant section of the upstream guide at
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/writing-plans/SKILL.md`.
Resolve its resources from that directory.
