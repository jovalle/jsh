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

The benchmark host had 10 custom agents and 77 shared skills. Counts below describe
that host, including its optional local projects.

| Source in the inventory | Count | Owner and update behavior                                                                                                                      |
| ----------------------- | ----: | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| `sync`                  |    10 | Edit custom `*.agent.md` files in the synced VS Code prompts folder. The role links Copilot to that folder and does not recreate agent bodies. |
| `adapter`               |    43 | Edit the short entry in [the checkout](../../../dotfiles/.agents/skills). Its detailed guides, examples or tools come from vendor clones.      |
| `bundled`               |     5 | The checkout owns the skill and its local material. Four were condensed. The decision-log skill stayed unchanged.                              |
| `vendor`                |    25 | The installed directory links directly to an upstream package. Updates can replace its entry and resources.                                    |
| `local`                 |     2 | A machine-local list links a separate project. Its own checkout controls its content.                                                          |
| `installer`             |     2 | [The installer helper](files/rea.sh) manages Graphify and reverse-engineer-anything separately.                                                |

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
4. Check the installed target and the relevant upstream files after updates.
   The role reports missing directories, missing `SKILL.md` files and missing
   frontmatter descriptions. A valid entry can still refer to a renamed guide
   or a changed CLI. Recheck the affected benchmark cases when that happens.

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
