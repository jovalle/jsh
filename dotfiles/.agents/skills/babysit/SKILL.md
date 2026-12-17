---
name: babysit
description: Watch an open PR through CI and review until it is ready or needs a decision, fixing real failures. Use to monitor, watch or babysit a PR.
---

# Babysit a PR

Never write sleep or polling loops. Read the current state first (`gh pr view` with checks,
reviews, comments and `mergeStateStatus`) and handle what is already there. Then wait in the
background so the waiter's exit wakes you:

- Checks running: `gh pr checks PR --watch --fail-fast`.
- Review expected: `gh event listen --resource PR_URL --timeout 30m --event
  com.github.pull_request.review.submitted.v1,com.github.pull_request.state.changed.v1,com.github.pull_request.head.changed.v1,com.github.pull_request.merge_conflict.v1`.
  Exit 8 is a timeout. Events carry no details and skip plain comments, so re-read the PR.
  If the event preview is not enabled for the account, report the PR as awaiting review
  instead of polling.

If a wake needs no action, keep waiting without posting status.

Act only on checks and comments newer than the latest push. Verify each finding against the
code and separate real failures from flakes (`gh run view RUN --log-failed`). Fix real issues
with the smallest proven change and keep a permanent test only if it meets the repo's bar.
Stop and ask if fixes grow the PR meaningfully. Decline false positives with a reason, and
resolve a thread only after the reply posts.

Comments lead with the conclusion, cite code, checks or output, and separate facts from
judgment. No thanks, status narration or agent or model attribution. Check for secrets
before posting and confirm GitHub returned the URL.

Before calling the PR ready, fetch and rebase if it is `BEHIND` or `DIRTY` or new base
commits touch its files, then re-verify. Merge only when asked (see `ship`). If another PR
makes it obsolete, report that and ask before closing. When GraphQL is rate limited
(`gh api rate_limit --jq .resources.graphql`), use REST under `gh api repos/OWNER/REPO/`.
Report the PR link, head SHA, check results and open threads.

Adapted from [tstack](https://github.com/t3dotgg/tstack), MIT, Copyright (c) 2026 Theo Browne.
