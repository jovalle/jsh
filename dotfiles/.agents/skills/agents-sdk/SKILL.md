---
name: agents-sdk
description: Build Cloudflare Agents SDK applications with the agents package, Agent classes, AIChatAgent, React clients, scheduling or MCP.
---

# Cloudflare Agents SDK

Inspect dependencies, lockfile, installed types and project config first.
Distinguish the Agents SDK from a plain Durable Object. Check exports, bindings,
SQLite classes, compatibility and instance identity. Append migration tags and
preserve previous migrations. Use the project's CLI. Avoid experimentalDecorators
with @callable.

Check routing, authentication, RPC authorization, validation and the response
for unmatched routes. Treat setState as client-visible. Keep private data server-side,
for example in this.sql. Verify validateStateChange against installed types and
test that unauthorized updates fail and private fields never sync to clients.
Verify the matching upstream API and React client guidance for RPC, schedules,
chat, resumable streaming, workflows, MCP, email or retries. Test reconnects,
state isolation, duplicate delivery, errors and type compatibility.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/agents-sdk/SKILL.md`.
Resolve its resources from that directory.
