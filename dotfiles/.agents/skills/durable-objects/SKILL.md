---
name: durable-objects
description: Build or review Cloudflare Durable Objects for per-entity coordination, SQLite, RPC, WebSockets, alarms and tests.
---

# Durable Objects

Choose a coordination unit such as one room per object. Use deterministic
getByName routing. Keep stateless or independent high fan-out work in Workers.
Check bindings, compatibility date and append-only new_sqlite_classes migrations.
Use blockConcurrencyWhile for constructor schema setup. Prefer RPC on supported
dates. Commit durable state before updating memory. Account for eviction and
interleaving. setAlarm replaces the one alarm per object. Persist multiple jobs
and reschedule the earliest with idempotent handling.

Check current authorization guidance and Worker scope for access. Use
references/rules.md for concurrency, storage and alarms, testing.md for Vitest
and workers.md for handlers. Test isolation, recovery, retries and event order.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/durable-objects/SKILL.md`.
Resolve its resources from that directory.
