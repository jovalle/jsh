---
name: cloudflare
description: Select Cloudflare products for a new architecture or triage proxied HTTP errors including 52x, 1xxx and 403.
---

# Cloudflare selection

Establish workload, traffic, consistency, location, budget and existing deployment.
Recommend the smallest fit and explain tradeoffs. For new sites consider Workers
with Static Assets. Preserve existing Pages during maintenance. Consider R2 for
blobs, D1 for relational data, Queues for background work and Durable Objects for
per-entity coordination. Check Workers Cache limitations before alternatives.
Use the product table and relevant specialist for implementation.

Use `cf-cli` for new projects or cloudflare.config.ts. Keep existing Wrangler-only
projects on `wrangler` until migration is approved. Verify equivalents with
`cf cli search`. Never add a second configuration.

For proxied failures collect exact code, affected URL and time, Ray ID, ownership,
custom error rules and sanitized logs. Retrieve the specific Cloudflare status
page and compare origin responses, edge events and connectivity before assigning
cause. For 502/504 consult the
[error guide](https://developers.cloudflare.com/support/troubleshooting/http-status-codes/cloudflare-5xx-errors/error-502-504/index.md).
A branded response often reflects an origin error, but custom errors can change
both appearance and status. Verify with logs. Visitors should send
details to the owner. Offer a redacted report for concrete product issues.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/cloudflare/SKILL.md`.
Resolve its resources from that directory.
