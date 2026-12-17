---
name: cloudflare-one
description: Design and troubleshoot Cloudflare One Zero Trust, Access, Gateway, device posture, private networking and SASE policies.
---

# Cloudflare One

Identify applications, users, devices, identity provider claims, protocols,
network paths, current policy order and exceptions. Separate Access application
authorization from Gateway traffic inspection. For provider migrations use
`cloudflare-one-migrations`.

Verify on-ramp, routes, off-ramp and DNS for private destinations. A Tunnel or
Access application alone is insufficient. Confirm group sync and posture support.
Prefer reusable Access policies. Check TLS inspection and exceptions before DLP.
For service authentication use Service Auth and the intended Access service token
only at its target host. Prevent cross-origin credential forwarding. Never automate
interactive login or request pasted secrets.

Read the upstream guardrails, API safety and relevant assessment before proposing
changes. Verify current schemas, pagination, least privilege and conflicting
policies. Pilot allow and deny cases, logs, administrative recovery and rollback.
Give scoped findings, assumptions, remaining decisions and validation evidence.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/cloudflare-one/SKILL.md`.
Resolve its resources from that directory.
