---
name: promql
description: Write or review PromQL expressions, recording rules, SLO alerts and histogram queries for Prometheus or Mimir.
---

# PromQL

Check the metric type, units, scrape interval and label sets. Apply rate to each counter
before aggregation. For ratios, align labels, distinguish missing numerators from idle
denominators, and test unequal traffic. Keep le when aggregating classic histogram buckets.
State which assumptions remain unverified. Live queries require authorized scope.

For more complex queries, use Grafana's pattern library in references/patterns.md next
to this guide. Use prometheus-label-strategy for instrumentation design.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/grafana/skills/grafana-core/promql/SKILL.md"
```
