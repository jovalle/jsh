---
name: sandbox-next
description: Build new Cloudflare Sandbox apps or work on the existing @next preview SDK, process handles and terminals.
---

# Preview Sandbox

Confirm preview package and matching image together. Stop on a mismatch.
For stable apps and self-deployed bridges use `sandbox-stable`. Requested ports
use `sandbox-migrate-to-next`. Trust preview docs and installed types.

`await sandbox.exec(argv)` returns a handle at startup. Use output() or
waitForExit() for completion and logs() for streams. Shell syntax requires an
explicit shell. Pass cwd and env per launch. Terminals handle interactive input.
Local timeout or AbortSignal stops waiting only. Check process state before
retrying. Use explicit kill or remote timeout to stop execution when authorized.

Process and terminal lookups do not start containers. IDs expire with container
replacement. Persist job definitions. Keep credentials in the Worker, use outbound
handlers, distinguish retryable failures and validate lifecycle and cleanup.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/sandbox-next/SKILL.md`.
Resolve its resources from that directory.
