---
name: finishing-a-development-branch
description: Choose how to integrate completed branch work after testing, including PR, local merge and safe worktree retention.
---

# Finish a branch

Announce the workflow. Run the full project suite. Report failures and stop if
it fails. Record workspace path, worktree ownership, branch or detached state and
base. Confirm uncertain merge targets. Use the exact upstream menu for the
environment and wait for a choice.

Named branches allow local merge, push and PR, or keeping the branch. For detached
HEAD offer only pushing a new branch and PR, or retaining it. Never offer discard.
Keep the workspace for PRs and retention. Write the PR with `ship` in file mode and carry
deferred findings into it.

Before execution follow upstream Steps 5 and 6 for the chosen path. Verify merged
results before any cleanup. Respect external or user-managed workspaces. Preserve
uncommitted and untracked files. List and ask about them specifically. Silence
means keep. Never force cleanup or stash work. Discard requires an explicit request,
a list of branch, commits and workspace at risk and exact typed confirmation
`discard`. Honor all additional repository permissions.

For examples and edge cases consult the relevant section of the upstream guide at
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/finishing-a-development-branch/SKILL.md`.
Resolve its resources from that directory.
