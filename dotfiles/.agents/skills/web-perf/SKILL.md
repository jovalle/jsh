---
name: web-perf
description: Diagnose website load and interaction performance with Chrome DevTools traces, Core Web Vitals and network evidence.
---

# Web performance

Confirm authorized access and Chrome DevTools MCP availability. If unavailable
request an exported trace or explain setup. Get approval before configuration.
Record a representative navigation and interaction with device, cache and
network conditions. For empty traces verify page load. Use returned insight IDs.

Assess LCP, INP and CLS with timing breakdowns and shift culprits. Distinguish
lab from field measurements and TBT from INP. Trace render blockers, dependency
chains, fonts, bytes and long tasks. Check accessibility snapshots, names,
focus and contrast where observable. Flag missing evidence.

With source access inspect bundler, unused code, lazy loading, tree shaking,
polyfills, compression and minification. Follow upstream thresholds and output
format. Prioritize measured bottlenecks with precise resource, action and
comparable retest. Acknowledge already good results.

Use the upstream guide's matching sections before implementation. Check linked
official docs and installed versions. Keep secrets private. Require authorization
for live changes and feedback submission.

For task-specific guidance and feedback procedures see
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/cloudflare-skills/skills/web-perf/SKILL.md`.
Resolve its resources from that directory.
