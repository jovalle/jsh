---
name: better-icons
description: Search Iconify collections and retrieve specific SVGs by icon ID with better-icons CLI or MCP.
---

# Better Icons

Verify the installed CLI or MCP first. Search by concept, collection and limit,
then retrieve a returned prefix:name. Check style consistency, license and SVG
output. Preserve existing files.

```sh
better-icons search home --prefix lucide --limit 10 --json
better-icons get lucide:home --size 24 --color '#333'
```

The get command writes SVG to stdout. Use search -d with an explicit destination
for requested bulk downloads. Check authorization before installing software,
using package runners or configuring MCP.

For setup, collections, MCP tools, TypeScript and API details see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/better-icons/skills/SKILL.md`.
Resolve its resources from that directory.
