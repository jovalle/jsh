---
name: verification-before-completion
description: Verify success claims with fresh command evidence before reporting completion, committing or opening a PR.
---

# Verify the claim

Before any success claim, next task, commit or PR, identify the full command that
proves the claim and run it afresh. Inspect complete output, exit status and failure
count. Cite evidence only for the scope actually covered. If blocked or failing,
report actual status and gaps. A previous green run, a partial check, a worker's
summary or lint alone cannot establish the build, tests or acceptance criteria.

Inspect delegated diffs and verify independently. Map requirements to observable
outcomes. For regressions demonstrate failure without the fix and success with it
in isolation, restoring only your change. Never disturb unrelated work.

For examples and edge cases consult the relevant section of the upstream guide at
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/verification-before-completion/SKILL.md`.
Resolve its resources from that directory.
