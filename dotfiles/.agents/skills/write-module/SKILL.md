---
name: write-module
description: Author or review Python Ansible modules, argument specs, check mode, diff support and return values.
---

# Ansible modules

Compare normalized current and desired state before any write. Report predicted changes
in check mode and actual changes on apply. Keep no-op runs side-effect free. Check errors,
missing resources, result fields and redaction, including diffs.

Use the Ansible Community guide's module template for new modules or review checklist
for audits. Consult its adjacent reference.md for implementation details.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/forge/ansible-content-development/module/skills/write-module/SKILL.md"
```
