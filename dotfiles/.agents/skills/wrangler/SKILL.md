---
name: wrangler
description: Troubleshoot Wrangler development, bindings, previews and deployments in existing Wrangler-configured projects.
---

# Existing Wrangler projects

Inspect package scripts, local pinned version, config, environment and project root.
Use `cf-cli` for new projects or cloudflare.config.ts. Keep Wrangler-only apps on
their current tool until an approved migration. Verify flags, compatibility,
bindings and types with installed help, schema and current documentation.

Distinguish local emulation, remote bindings, Previews and production. Check
account, access scope, environment and data effects before remote work. Keep
secrets out of source, arguments and logs. Secret put/delete can deploy immediately.
Verify the versions secret workflow for staged changes. Code rollback leaves
connected resources and data unchanged.

Check the upstream Previews or validation section before choosing commands.
Run project and type checks. Use `wrangler deploy --dry-run` with the target
environment where supported. Packaging cannot prove remote behavior. A Preview
URL does not establish binding health. Check the installed local Previews
minimum (4.135.0 in the upstream guide), use consistent --env selection, verify
configuration placement and isolation against the resource matrix, inspect Preview
logs and test the affected route. Preview URLs may be public. Never assume test
writes are isolated from production. Report environment, upgrade needs, verification
gaps and supporting documentation.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/wrangler/SKILL.md`.
Resolve its resources from that directory.
