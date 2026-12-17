---
name: loki
description: Write LogQL queries or diagnose Grafana Loki ingestion, stream labels and log pipelines.
---

# Loki

Start with indexed labels and cheap line filters. Parse only needed fields, check for
label collisions, and exclude pipeline errors after the stage that produces them. For
metric queries, check range selection, grouping and the difference between log counts
and rates. Use sanitized examples unless live access is authorized.

Consult Grafana's relevant LogQL, shipping or architecture section for advanced cases.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/grafana/skills/grafana-lgtm/loki/SKILL.md"
```
