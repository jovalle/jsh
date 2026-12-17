---
name: council
description: Run a bounded review loop on a diff with reviewers on other models until they approve. Use for "council", "sol loop" or a review by another model.
---

# Council

Address known review comments and run the relevant checks first. Take the base from
`git merge-base HEAD origin/BASE` after a fetch, or `HEAD` for uncommitted work. Keep unrelated
changes out and ask if they overlap.

Seats: "sol loop" is one GPT Sol reviewer. "council" is the latest Claude Opus and GPT Sol, plus
Gemini Pro where the harness offers it. Models the user names replace these; either request
names the models. Run seats in parallel as read-only reviewer subagents at high reasoning effort
(in Copilot, `task` with `agent_type: code-review` and `model`), without nested subagents.

Brief each seat: repo path, base SHA and diff command plus untracked files, intent in one or two
sentences, out of scope, and check results. Ask for real bugs, broken callers, intent mismatches,
unneeded code and low-value tests; no style unless it hides a bug; tests only for a named,
realistic regression that current checks miss. Reply as `VERDICT: APPROVE|CHANGES`, then
`ID [blocker|should|nit] file:line issue. Fix: ...`, plus a score out of 10 for `council N`.

Wait for every seat, then verify each finding. Rare edge cases and bare test requests are nits.
Fix agreed blockers and shoulds with the smallest proven change, preferring to delete or narrow
code. Dispute with file:line evidence. Note declined nits as follow-ups.

Repeat only while a blocker or should is open or behavior changed. Send the brief, fixes, disputes
and new diff, and ask for each old ID as resolved or still open. Stop after 3 rounds, or 5 for
security, auth, data loss or concurrency; the limit is not approval. Stop and ask if review fixes
grow `git diff --shortstat` meaningfully.

Report rounds, each seat's verdict or score (`no score` if omitted), diff size before and after,
changes and declined findings in the conversation only. Never record the review or models in PRs,
commits or comments. Do not push unless asked.

Adapted from [tstack](https://github.com/t3dotgg/tstack), MIT, Copyright (c) 2026 Theo Browne.
