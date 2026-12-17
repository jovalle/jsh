---
name: drawio
description: Create or edit native draw.io diagrams when the user requests draw.io, diagrams.net, mxGraph XML, or an editable .drawio file. Leave interactive HTML and general architecture visualization to Archify.
---

# Draw.io

Use the relevant XML, Mermaid, layout or export sections of the upstream draw.io guide.
Resolve its scripts relative to the guide's directory.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/drawio/plugins/codex/drawio/skills/drawio/SKILL.md"
```

- For edits, preserve unrelated pages, IDs, layers and connectors. Match the existing layout.
- Prefer local XML when the desktop CLI is absent. Keep private diagrams local. Use an online
  converter, shared URL or MCP service only when requested.
- Keep the editable source and any supplied Mermaid input, including after export. Return file
  paths and open a viewer only on request.
- Parse the XML, check that edge endpoints resolve within their page, and verify requested
  exports. Say which checks ran and flag any layout you could not inspect.
