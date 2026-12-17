---
name: mintlify
description: Build, migrate, configure, preview or publish Mintlify sites. Use for Mintlify MDX, docs.json navigation, themes and API integration.
---

# Mintlify

Inspect the site's docs.json, version, neighboring pages and local tooling. Preserve
the active theme. Follow the upstream guide for setup, migrations, upgrades and release
steps. For a focused edit read the matching topic in its adjacent reference directory.

```sh
site="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/mintlify/agent-context/context/skills/mintlify"
```

Use `$site/SKILL.md` for the index. Under `$site/reference/`, check `writing.md` for new
pages, `product-context.md` for substantial work, `navigation.md` for structure,
`configuration.md` for redirects and settings, `components.md` for MDX, `api-docs.md`
for API sources and `cli.md` for commands. Resolve further paths from the package.

Add visible pages to docs.json navigation by extensionless path. Use root-relative
internal links without extensions. Preserve old URLs and anchors when migrating.
From the site root use available project checks, typically `mint validate`,
`mint broken-links` and `mint dev` for preview. Report unverified results. Publication,
dependency changes and external transfers require appropriate authorization.
