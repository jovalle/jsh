# Agent and skill maintenance

Running `agentics` from a checkout that contains the optimized skills and their
[mappings](defaults/main.yml) keeps those skills linked to the checkout.
An update can still change the upstream material they use. Custom agent prompts
have a separate lifecycle in VS Code Settings Sync.

See the [benchmark methods and results](benchmarks.md) and
[per-entry token counts](entries.csv) for the December 2026 tuning work.

## What a run changes

| Action                                    | Effect on skills                                                                                                       |
| ----------------------------------------- | ---------------------------------------------------------------------------------------------------------------------- |
| `scripts/configure.sh agentics`           | With updates off, clone missing repositories, reuse existing clones and reconcile links.                               |
| `jsh update agentics`                     | Refresh vendor clones and reconcile the same links. The launcher also runs shell and package updates beyond this role. |
| `scripts/configure.sh --dry-run agentics` | Preview the role. A preview cannot validate future upstream changes or prove an editor loaded the intended skill.      |

The [launcher](../../../bin/jsh) passes `--update` to the
[configuration script](../../../scripts/configure.sh). `JSH_UPDATE=1` enables
`jsh_update`. The [skill tasks](tasks/skills/main.yml) use it as the Git module's
`update` flag. The role follows upstream default branches with shallow clones
and `force: true`. An update can discard local edits inside those clones.
The [bootstrap](../../../install.sh) skips `dotfiles/.agents/skills/` when linking dotfiles.

## Where to make changes

The benchmark host had 10 custom agents and 77 shared skills. Four bundled PR workflow skills
were added afterward. Counts below describe that host with those four, including its optional
local projects.

| Source in the inventory | Count | Owner and update behavior                                                                                                                      |
| ----------------------- | ----: | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| `sync`                  |    10 | Edit custom `*.agent.md` files in the synced VS Code prompts folder. The role links Copilot to that folder and does not recreate agent bodies. |
| `adapter`               |    43 | Edit the short entry in [the checkout](../../../dotfiles/.agents/skills). Its detailed guides, examples or tools come from vendor clones.      |
| `bundled`               |     9 | The checkout owns the skill and its local material. Four were condensed. The decision-log skill stayed unchanged.                              |
| `vendor`                |    25 | The installed directory links directly to an upstream package. Updates can replace its entry and resources.                                    |
| `local`                 |     2 | A machine-local list links a separate project. Its own checkout controls its content.                                                          |
| `installer`             |     2 | [The installer helper](files/rea.sh) manages Graphify and reverse-engineer-anything separately.                                                |

The four later bundled skills, `babysit`, `council`, `modernize` and `ship`, adapt
[tstack](https://github.com/t3dotgg/tstack) PR workflows. They have no vendor clone, so
upstream changes need a manual review. They drop its model attribution and T3 Code tools.

Both `adapter` and `bundled` use `agentics_skills_bundled`. For example,
`~/.agents/skills/promql` points to `dotfiles/.agents/skills/promql` in this
checkout. Updating the Grafana clone can change the reference guide that
[the local entry](../../../dotfiles/.agents/skills/promql/SKILL.md) consults.
The clone and the local entry are different files.

The [agent tasks](tasks/instructions/main.yml) use `agentics_vscode_prompts`
when the Copilot and prompts directories exist. A real `~/.copilot/agents`
directory is left alone. Settings Sync conflicts, a missing profile or a new
machine without those prompts can change which agents are available. The role
cannot recover their contents. For global rules edit
[instructions.md](files/instructions.md). The role rewrites the installed copies.

## Keep an optimization through updates

1. Keep the local `SKILL.md`, any local resources and the matching role defaults
   together in version control. An untracked file only exists in that working
   tree. Another checkout can restore an older link target or lack the entry.
2. For an upstream-backed local entry, keep the repository in
   `agentics_skills_repos`, list the name once in `agentics_skills_bundled`
   and omit it from `agentics_skills_links`. Resolve upstream material under
   `${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills`.
   Check scripts and relative references before moving a direct link. Files
   beside the old vendor entry may no longer exist at the installed path.
3. Avoid duplicate destinations in the first available local list,
   `${XDG_CONFIG_HOME:-$HOME/.config}/jsh/skills.tsv` or `local/skills.tsv`.
   The role processes vendor, local and bundled links in that order. The
   [link role](../link/tasks/main.yml) backs up replaced files or links and
   refuses to replace real directories. A backup of a link preserves its target
   path, not the contents of that target.
4. Review any reference notices after updates. When upstream instructions or
   command behavior change, repeat the affected [benchmark cases](benchmarks.md).

## Upstream reference checks

After the clone and link steps, the role checks installed entries and runs a
[read-only check](../../plugins/filter/references.py) against the current vendor
tree. The 43 adapters use 44 guides because the architecture adapter also reads
`codebase-design`. Each guide must have the expected frontmatter name and a
nonempty description. The role also checks 54 companion paths listed under
`agentics_skills_resources` in [the defaults](defaults/main.yml).

Run `scripts/configure.sh --dry-run agentics` to check existing clones. A preview
skips repositories that have yet to be cloned. A real update checks the files
after Git refreshes them. A broken reference produces a nonfatal notice with
the skill and vendor-relative path and suppresses the all-clear message.
The check never executes examples, repairs files or compares guide contents
with a pinned revision. A command can still change behavior at the same path.

If a guide moves, update the adapter's `SKILL.md`. Keep its vendor path inline
in backticks or use the literal double-quoted assignments shown in
[PromQL](../../../dotfiles/.agents/skills/promql/SKILL.md) and
[Mintlify](../../../dotfiles/.agents/skills/mintlify/SKILL.md). When adding or
moving a companion, update both the adapter and its resource list. Paths are
relative to the upstream guide's directory. End directory paths with `/`.
Rerun the preview and verify the affected workflow.

## Inspect an installed skill

From the checkout root, this read-only check verifies one local entry and
shows where it looks for further guidance.

```sh
readlink "$HOME/.agents/skills/promql"
test "$HOME/.agents/skills/promql/SKILL.md" -ef dotfiles/.agents/skills/promql/SKILL.md
grep JSH_VENDOR dotfiles/.agents/skills/promql/SKILL.md
```

Gemini and Claude mirrors point back to the shared skill directory when the
corresponding client is present. Check a client's own directory if its behavior
differs. An existing real skill directory there takes precedence over a mirror.
