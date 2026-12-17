---
name: k8s-workload-troubleshooting
description: Diagnose observed pod failures, restarts, scheduling problems, failed probes, stuck rollouts or Jobs. Skip pre-deployment reviews.
---

# Kubernetes workloads

Trace controller conditions to pod events and the previous container termination.
Distinguish image, scheduling, probe and process failures. Correlate exit status with
reason, signals, node pressure and resource history before recommending changes.
Follow volume events to k8s-storage-troubleshooting.

Use supplied evidence first. For further investigation, consult the relevant section
of the k8s-servant guide. Confirm authorized context and namespace before live reads.
Never read Secrets. Ask before container execution and leave proposed fixes unapplied.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/kubernetes/skills/k8s-workload-troubleshooting/SKILL.md"
```
