---
name: modernize
description: Rebase a stale PR or branch and decide whether to modernize, rework or close it. Use for "modernize" or bringing an old PR up to date.
---

# Modernize

A clean rebase does not prove the change still belongs. Use a disposable worktree when the
checkout is dirty or in use. Fetch the base and head, record the pre-rebase head SHA, and read
the goal, reviews and full diff.

Check base commits and PRs since divergence. Was the problem solved or replaced? Did APIs, types,
schemas or ownership change? Was the touched code deleted, moved or simplified? Would landing
restore old behavior or add a second way to do the same thing?

Choose one disposition before pushing:

- **MODERNIZE**: goal and shape still fit. Rebase, resolve conflicts toward the intent and newer
  invariants, inspect `git range-diff` and the final diff, run focused checks, then push with
  `--force-with-lease=BRANCH:PRE_SHA`.
- **REWORK**: the goal holds but the design no longer fits. Describe the smallest rewrite and
  stop unless rework was requested.
- **CLOSE**: superseded or not worth the cost. Cite evidence and stop.

The request authorizes rebasing and force-pushing this branch only. Never merge, close, retarget
or comment unasked. Lead the report with the disposition and reason, then the PR link, relevant
base changes, check results and the remaining decision.

Adapted from [tstack](https://github.com/t3dotgg/tstack), MIT, Copyright (c) 2026 Theo Browne.
