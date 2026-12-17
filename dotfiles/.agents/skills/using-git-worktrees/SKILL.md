---
name: using-git-worktrees
description: Prepare isolated Git workspaces for feature development or plan execution, checking existing worktrees, base and baseline.
---

# Git worktree isolation

Announce isolation setup. Resolve git-dir and git-common-dir to physical paths.
Record branch and starting HEAD or unborn status. Check for a superproject to
avoid mistaking a submodule for a linked worktree. Reuse an existing linked
worktree, reporting its path, branch or detached state. Respect external ownership.
For both reused and newly created worktrees, verify the base first, then run setup and baseline
tests there as authorized. Report failures and ask whether to investigate or proceed.

Follow declared preferences. Otherwise ask before creating isolation. If declined,
work in place. Use host-required creation and linking conventions, preferring native
worktree tools where available. For manual Git honor specified paths, then existing
.worktrees or worktrees, then .worktrees. Verify project-local directories with
git check-ignore first. Resolve missing ignores within permissions before creation.

Use the new path for all subsequent work. Verify the recorded base unless unborn.
Follow the upstream ancestry checks. Fast-forward only if safe and permitted.
Stop on divergence or failed fast-forward. Never reset blindly. Disclose blocked
isolation before any permitted fallback.

Before creating a workspace consult the exact command sequence and fallback rules in
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/using-git-worktrees/SKILL.md`.
Resolve its resources from that directory.
