---
name: k8s-storage-troubleshooting
description: Diagnose Pending PVCs, provisioning, volume attachment, mount failures, expansion and capacity.
---

# Kubernetes storage

Separate scheduling, binding, attachment and mount events. Check the consumer,
binding mode, access mode, node placement and storage topology before assuming
provisioning failed. Preserve data and existing claims. Do not force detach,
delete claims or strip finalizers.

Use supplied evidence first. For further investigation, consult the relevant section
of the k8s-servant guide. Confirm authorized context and namespace before live reads.
Never read Secrets. Ask before container execution and leave proposed fixes unapplied.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/kubernetes/skills/k8s-storage-troubleshooting/SKILL.md"
```
