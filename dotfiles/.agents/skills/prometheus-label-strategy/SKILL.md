---
name: prometheus-label-strategy
description: Design or audit Prometheus instrumentation and scrape labels for bounded cardinality and series uniqueness. Use promql for queries.
---

# Prometheus labels

Identify which dimensions are bounded, which grow with traffic and which distinguish
independent time series. Estimate the series budget across targets and histogram buckets.
Fix unbounded labels at instrumentation time. Retain useful identifiers in redacted logs
or traces. Never drop a distinguishing label at scrape time to merge counters.

For a full audit, use Grafana's label evaluation framework and the relevant Kubernetes
or instrumentation section.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/grafana/skills/grafana-cloud/prometheus-label-strategy/SKILL.md"
```
