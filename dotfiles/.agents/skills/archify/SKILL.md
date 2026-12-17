---
name: archify
description: Create validated interactive HTML diagrams, Mermaid conversions, stories and one-page explainers with Archify, or analyze repository coupling.
license: Apache-2.0
metadata:
  version: "3.3"
  author: tt-a1i
---

# Archify

Use the upstream package and its matching authoring and delivery sections.

```sh
root="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/archify/archify"
```

Invoke "$root/bin/archify.mjs" with Node from the working directory. Resolve
schemas, examples and references under $root. Keep each new request in its own
.archify/<type>-<slug>-<timestamp>/ unless directed otherwise. Reuse for repairs.

- For frozen candidates run finalize first. Check the receipt and any recommended
  visual review. Follow the repair loop for failures.
- For native diagrams read Native diagram authoring and Type router in
  $root/SKILL.md. Use the matched schema, example and authoring defaults.
  Use references/authoring-defaults.md and the type-specific schema. For services
  check schemas/architecture.schema.json and examples/web-app.architecture.json.
  Preserve supplied layout. For new architecture use `"layout": {"mode": "auto"}`.
  Keep candidate.json with meta.output relative to the working directory.
  A passing receipt covers validate, deliver, strict check and browser-check.
  It creates no screenshots. Inspect visualReview and visualReviewRecommendation.
  For repository diagrams read references/repository-authoring.md and trace
  evidence. Use the Mermaid input rules for conversions.
- Follow Code Analysis for coupling and cycles. Use references/story-authoring.md
  for walkthroughs and exports, pr-review.md for explicit change visualizations
  and explainer-authoring.md for one-page answers. Respect explainer mode and
  exclusions. Default to offering once for eligible complex answers. Never make
  an unsolicited page in offer mode.

Follow upstream Delivery, Update awareness, Output and fallback instructions.
Validate via finalize for native diagrams and finalize explainer for pages.
Distinguish automated gates from visual review. Link verified output by absolute
path. For explainers lead with the conclusion and place the link last.
