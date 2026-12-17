---
name: sandbox-stable
description: Maintain existing stable @cloudflare/sandbox apps, sessions and self-deployed bridges without a preview port.
---

# Stable Sandbox

Check dependency, lockfile and image together. Stop on mixed lines. Keep bridge
on stable. Use `sandbox-next` for preview or new projects and
`sandbox-migrate-to-next` only for requested ports. Stable deprecation cleanup
stays on stable. Verify signatures against installed stable types and main docs.

`await sandbox.exec(command)` takes a string and returns buffered stdout, stderr
and exitCode on completion. Use startProcess or execStream for long work, createSession or
enableDefaultSession for directory and environment continuity, and sandbox.terminal(request) for
interactive use. Prefer RPC for tunnels or binary streams. Keep credentials in
the Worker, use outbound handlers and check wildcard DNS for preview URLs.
Verify build, image pairing, lifecycle, failure paths and cleanup.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/sandbox-stable/SKILL.md`.
Resolve its resources from that directory.
