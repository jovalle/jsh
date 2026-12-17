---
name: unslop
description: Teach, calibrate or mimic a saved voice profile, propose individually reviewable edits, or run report-only and strict prose audits.
---

# Unslop

Use the upstream package as the base for every command, preset, script and reference.

```sh
root="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/unslop"
```

Read the matching file in `$root/references/commands/`. Use `teach.md` for samples and
calibration, `mimic.md` for a voice card, refinement and voice checks, `cleanup.md` for
proposals or reports, `rewrite.md` for explicit rewrites or bare invocation, and
`contribute.md` for a new pattern. For a missing profile, ask for the card or representative samples. Offer pasted text first.
Before collection confirm sources, dates and exclusions. Keep sparse profiles provisional.

For editing or audits follow `references/core-contract.md`. Before writing use the selected
preset in `presets/` (default crisp, or warm, expert, story). Preserve protected spans.
For rewrites return the cleaned text. With `--report`, leave the source intact and give
**Issues Found** with span, category, severity and reason, then **Assessment** separating
defects from judgment calls.

For strict or requested analysis return **Transformed Text** and **Validation**. Include
preservation, pattern counts before and after, structure, readability, sentence variance,
percentage changed and rubric score. Use `references/rubric.md`. Strict fails below 32/40.
Report directly observable checks separately from unrun ones. Never invent scores.
