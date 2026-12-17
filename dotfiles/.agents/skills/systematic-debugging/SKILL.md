---
name: systematic-debugging
description: Find the root cause of unexpected behavior, flaky tests, build failures or regressions before proposing a fix.
---

# Root cause investigation

1. Read complete diagnostics, reproduce reliably, inspect recent changes and
   compare environment and dependencies. For multi-component failures collect
   sanitized inputs, outputs, state and config at each boundary. Trace wrong
   values back to their source before proposing a fix.
2. Find working examples. Read the full reference implementation. Compare even
   small differences and identify dependencies and assumptions.
3. State one specific falsifiable hypothesis and the evidence behind it. Vary
   one factor with a minimal test. Check the result before proceeding. On
   disproof, revise the hypothesis. Identify missing knowledge explicitly.
4. Capture the exact symptom in a failing test using test-driven-development,
   or a reproducible script without a framework. Fix one cause. Rerun the
   reproduction and suite. Avoid unrelated refactors.

If unsuccessful return to evidence. After three failed fixes stop and discuss
the architecture before another patch. If the cause is external after investigation,
document evidence, choose appropriate handling and add observability. Use upstream
root-cause-tracing.md, condition-based-waiting.md and defense-in-depth.md as needed.

For examples and edge cases consult the relevant section of the upstream guide at
`${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills/superpowers/skills/systematic-debugging/SKILL.md`.
Resolve its resources from that directory.
