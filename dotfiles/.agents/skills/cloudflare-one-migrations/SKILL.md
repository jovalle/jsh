---
name: cloudflare-one-migrations
description: Assess a VPN, SWG or SASE provider migration to Cloudflare One. Map controls and plan staged cutover.
---

# Cloudflare One migration

Identify the source products and versions, scope, business owners, critical paths
and rollback constraints. Request sanitized exports of identities, apps, posture,
policy order, defaults, routes, DNS, TLS exceptions, logging and dependencies.
Separate facts, unknowns, unsupported features and assumptions. Never request secrets.

Use the upstream mapping heuristics, source-specific traps and assessment template.
Map intent, effective precedence and exceptions per control. Mark gaps and partial
equivalence, with owner and validation. Check overlapping ranges, client coexistence,
certificates and private resolution. Use `cloudflare-one` for target configuration.

Pilot representative cohorts with success criteria, allowed and denied paths,
log parity, support and break-glass access. Stage cutover with abort and rollback
gates. Retire the old path only after verified parity and approval.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/cloudflare-one-migrations/SKILL.md`.
Resolve its resources from that directory.
