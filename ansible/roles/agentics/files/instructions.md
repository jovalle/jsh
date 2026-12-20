# Global agent instructions

jsh writes this file for every installed coding agent from
`ansible/roles/agentics/files/instructions.md` in the jsh checkout. Edit it there; the `agentics`
role replaces the copies.

## Commits

- Never add `Co-authored-by` trailers or any other AI attribution to commit messages. jsh's global
  `commit-msg` hook rejects them.
- Never identify AI tools or agents in branch names, commit messages, pull request titles or
  descriptions, merge messages, or GitHub comments, reviews and replies. Use neutral, task-based
  names instead.

## Private identities

- Keep private account names, aliases, emails, key filenames and links between accounts out of
  other projects, messages, logs, screenshots and public history. Never repeat a private identifier
  when reporting a match. Refer to the private profile by its role.
- Use fictional identities and example domains for tests, docs and configuration examples. Keep
  real mappings in ignored local configuration. Check the staged changes, commit metadata and
  outgoing history for private identifiers before sharing. Stop if the check fails.

## Naming

- Commands read like speech: verb then noun as separate words, e.g. `just set vault`, never
  `just vault-set` or `just set-vault`. This covers just recipes, Make targets, CLI subcommands, npm
  scripts, and shell functions.
- In a justfile, write a verb recipe that takes the noun as a parameter (`set target *args:`
  dispatching on `target`) instead of one hyphenated recipe per pair.
- Shape commands as `<verb> <target> [qualifier]` from the repository root, such as
  `just setup dragoon tivimate` or `just deploy andromeda`. Name each thing once: never prefix the
  subproject or repeat the target (`just dragoon setup dragoon tivimate`). Root verbs route by
  target to the subproject that owns it, and docs show only the root form.
- Keep file and directory names to a single lowercase word when one word stays clear (`amt.yaml`,
  not `amt-power.yaml`). If one word is ambiguous, add context with a directory (`vault/set.sh`)
  before reaching for a hyphen.
- Exceptions: names a tool or ecosystem requires (`package.json`, `.pre-commit-config.yaml`,
  `SKILL.md`, `*.instructions.md`) and existing names you weren't asked to change. Point out
  violations you notice instead of renaming them unprompted.

## Infisical

- Use Infisical for secrets, following the applicable project's existing configuration and tools.
- Fetch only secrets required for the authorized task, and pass them directly to the consuming
  process. Never print secrets, persist plaintext credentials, or weaken access controls.
