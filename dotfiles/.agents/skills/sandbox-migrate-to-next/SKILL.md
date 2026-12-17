---
name: sandbox-migrate-to-next
description: Port a stable Cloudflare Sandbox application to @next preview, including package, image, API and rollout changes.
---

# Sandbox preview migration

Use only for an explicit stable-to-preview port. Follow the upstream hard rules,
replacement map, audit, clarification, upgrade and validation sections in order.
Inventory commands, sessions, streams, terminals, Git, interpreter, retries, Python
image and bridge usage. Clarify uncertain sites and cutover before proceeding.

Upgrade Worker package and container image together. Keep self-deployed bridges
stable. Use argv, explicit shells for shell syntax and per-launch cwd/env.
Awaiting exec means started. Collect output or exit separately. Use terminals
for input. Cancelling a wait leaves the process running. Classify errors before
retrying. Verify installed preview types, build, completion, failures and cleanup.

Incompatible protocols preclude gradual rollout. Plan immediate container rollout,
interruption of active jobs, matched rollback and explicit production approval.
Verify --containers-rollout=immediate and rollout_active_grace_period of zero
against the target release. Old process and terminal IDs expire. Separate bridge
workloads first or defer the port.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/sandbox-migrate-to-next/SKILL.md`.
Resolve its resources from that directory.
