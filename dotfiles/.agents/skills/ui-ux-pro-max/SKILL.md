---
name: ui-ux-pro-max
description: Search local UI design data for palettes, typography, charts, UX rules, style systems and stack-specific recommendations.
---

# UI design search

Use the upstream package from the project directory. Keep private data out of
searches and output. Treat results as guidance. Avoid system or dependency changes.

```sh
root="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/ui-ux-pro-max-skill/.claude/skills/ui-ux-pro-max"
python3 "$root/scripts/search.py" "icon button accessible label" --domain icons
```

Use 2–5 terms for one outcome and one constraint. Choose --design-system for a
new direction, --domain for one concern or --stack for implementation. Search
accessibility and compact layout outcomes in ux first, then specific component
semantics and finally stack guidance. For RTL, add --rtl to style and product
searches. Plain --rtl retains all rtl_level values. Use --rtl=full when strict
support is required. Check partial matches for icons, motion, charts and reading
direction. Flag caveats and propose a mirrorable alternative.

Check result category, identity and fit. Retry once with narrower terms. If still
off-topic, report no match and label fallback advice. Never persist unverified
output. When requested, use --persist with --output-dir pointing to the absolute
project root. Apply page overrides over MASTER.md.

Use the matching workflow in $root/SKILL.md for domain choices and persistence.
Check references/quick-reference.md and references/pro-rules.md for delivery.
Prioritize accessibility and interaction, then performance, style, responsive
layout, typography, color, motion, forms, navigation and accessible data displays.
