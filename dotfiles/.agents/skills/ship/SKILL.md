---
name: ship
description: File a problem-first PR, and on "ship" or "full send" prove it and carry it to ready or merged. Use when asked to file, open or create a PR.
---

# Ship

- **File** (open or file a PR): stop once it is filed.
- **Ship** ("ship", "ship it"): carry it to ready. Never merge, enable auto-merge or queue it.
- **Full send** ("full send"): carry it to merged unattended.

Ship and full send authorize committing, pushing and `--force-with-lease` on this task's branch,
and running any proof the change needs without asking. Full send also authorizes merging. None
authorize `--admin`, pushing to the default branch, or production and data changes.

1. Branch off the default branch if on it. Make the smallest change that meets the goal.
2. Prove every change directly: reproduction before and after, repo checks or running the app.
   Delete temporary tests unless they meet the repo's bar.
3. Reuse the branch's PR if one exists. Rebase onto the fetched base and check the diff matches
   the goal.
4. Follow the repo's title convention and say why it matters: `perf(server): cut websocket
   frames by 70%`, not `negotiate permessage-deflate`. Open the body with the problem in plain
   words, then the fix in a sentence or two, then `## Verification` with the proof
   (`Tests kept: none` is fine). No change inventory and no model, agent or tool attribution.
   Check text and attachments for secrets.
5. Open a real PR, not a draft. If GraphQL is rate limited, use
   `gh api repos/OWNER/REPO/pulls -f title=... -f head=... -f base=... -F body=@FILE`.
6. Ship and full send continue with `babysit`.

Ready means, on the latest commit: proof covers the diff, required checks (all checks when none
are required) are green, findings are fixed or dismissed with a reason, no requested changes
remain, and the branch is current and mergeable. Full send then merges with the repo's usual
method and `--match-head-commit SHA`, and waits until GitHub shows it merged. In ship mode,
pushback on an open PR returns it to draft (`gh pr ready --undo`) until resolved.

Ask only when blocked: no proof is possible, the gate cannot pass, the goal is ambiguous, the PR
is obsolete or a step exceeds these permissions. Give the PR link, blocker and options,
recommendation first. Report the PR link, head or merge SHA, proof, review outcome and decisions.

Adapted from [tstack](https://github.com/t3dotgg/tstack), MIT, Copyright (c) 2026 Theo Browne.
