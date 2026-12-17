---
name: dispatching-parallel-agents
description: Coordinate concurrent work on independent problems with separate state and no ordering dependencies.
---

# Independent work

Group failures by cause and file ownership. Investigate together when relationships
are unknown, fixes may resolve several symptoms, or workers would share state or
files. Respect delegation limits.

For independent groups, dispatch one worker per domain concurrently with isolated
context. Supply only relevant evidence, failing cases, expected behavior, allowed
files, constraints and requested summary. Keep session history private. Require
root cause, changes and verification. Avoid unrelated refactors and timeout inflation.

Review every summary and diff. Resolve conflicts, spot-check assumptions and run
the full suite together. Report remaining failures or gaps.

For examples and edge cases consult the relevant section of the upstream guide at
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/dispatching-parallel-agents/SKILL.md`.
Resolve its resources from that directory.
