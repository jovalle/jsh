---
name: cf-cli
description: Discover Cloudflare cf commands, profiles, schemas and resources, scaffold new projects or migrate from Wrangler.
---

# Cloudflare CLI

Check installed cf version, project config, account and intended scope. Use cf for
new projects or cloudflare.config.ts. Use `cf cli search "task description"` as one
argument, `cf schema` for generated API commands, command help for flags and paging,
and `cf docs search` for docs. Preview supported requests with `--dry-run`.
Check stdout JSON separately from stderr and exit status. An aborted delete
reports Aborted on stderr and status 1 without a change. Confirm target,
scope and intent before retrying. Never force it automatically or assume local
support. For example, start with `cf cli search "list D1 databases"`, inspect
the returned command's schema or help and append --dry-run when supported.

Keep Wrangler-only projects on Wrangler for dev, build and deployment pending
migration approval. cf resource commands can coexist. Once approved, preview
`cf migrate --dry-run`, review, then migrate. Resolve TODO(@cloudflare) markers,
update scripts, CI and type generation. Check `cf build` and `cf deploy --dry-run`.
Never add Wrangler config to a cf app. Consult the upstream setup steps before
init, authentication, migration or destructive operations.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/cf-cli/SKILL.md`.
Resolve its resources from that directory.
