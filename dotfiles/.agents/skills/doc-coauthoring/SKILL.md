---
name: doc-coauthoring
description: Use for collaborative drafting sessions or reader testing of proposals, specifications, decision records and runbooks. Skip routine writing, copyediting and documentation site changes.
---

# Collaborative drafting

Read the relevant stage of Anthropic's coauthoring guide. Start with reader testing if
the user provides a draft for that purpose.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/anthropics-skills/skills/doc-coauthoring/SKILL.md"
```

1. Identify the reader, decision or task and evidence already available. Ask only for missing
   facts that materially change the draft.
2. Work section by section on disputed or incomplete points. Keep the user's terminology and
   the repository's format. Leave publishing and site configuration to the owning workflow.
3. Test the draft with realistic reader questions. Give an authorized independent reader only
   the draft and questions. Otherwise do a self-review and label it as such. Keep private
   material in the authorized workspace.
4. Report what the reader could not infer, revise those passages, and repeat the failed checks.
