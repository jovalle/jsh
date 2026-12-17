---
name: error-discovery
description: Plan or run interactive human review of LLM traces to discover recurring failures. Use write-code-eval for known objective checks.
---

# Trace review

Use redacted samples. Separate diverse examples for discovery from a representative
sample for estimating prevalence. Capture evidence, uncertainty and disagreements.
For planning requests, stop before building an interface.

For an interactive session, use the evals course guide's relevant phases for sampling,
interface design and annotation. Its adjacent review-loop.md covers the feedback loop.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/evals/skills/error-discovery/SKILL.md"
```
