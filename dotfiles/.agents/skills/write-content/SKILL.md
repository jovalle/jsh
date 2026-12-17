---
name: write-content
description: Author or review Ansible YAML tasks, handlers, roles, inventories and Jinja templates. Use write-module for Python modules.
---

# Ansible content

Follow the nearest role's variable and tag conventions. Prefer a purpose-built module over
a command. Express desired state, quote file modes, and notify handlers only on changes.
Check drift, an unchanged second run, and check mode without touching live hosts.

For scaffolding or a detailed review, read the relevant content template or improvement
checklist in the Ansible Community guide.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/forge/ansible-content-development/module/skills/write-content/SKILL.md"
```
