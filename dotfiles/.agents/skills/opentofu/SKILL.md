---
name: opentofu
description: Design or review OpenTofu HCL, modules, state migrations, imports and sanitized plans.
---

# OpenTofu

Identify the owning module, workspace, providers and resource addresses. Distinguish
an address change from a replacement. Check the proposed plan for unexpected creates,
deletes and permission changes. Never request raw state, credentials or a saved plan.
Prefer offline validation. A review grants no permission to apply or change state.

For detailed syntax or a migration, use the relevant file under references/ next to the
Oakoss guide. Follow the repository's OpenTofu version and backend conventions.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/oakoss/skills/opentofu/SKILL.md"
```
