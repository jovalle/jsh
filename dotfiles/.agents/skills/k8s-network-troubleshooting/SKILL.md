---
name: k8s-network-troubleshooting
description: Diagnose Kubernetes Service connectivity, DNS, endpoints, routing and NetworkPolicy failures for running workloads.
---

# Kubernetes networking

Trace the first failing hop from the client's namespace through DNS, Service,
EndpointSlices, readiness and the actual listener. Resolve named ports per backend.
Compare affected and healthy clients before attributing failures to policy or ingress.
For unhealthy pods use k8s-workload-troubleshooting.

Use supplied evidence first. For further investigation, consult the relevant section
of the k8s-servant guide. Confirm authorized context and namespace before live reads.
Never read Secrets. Ask before container execution and leave proposed fixes unapplied.

```sh
skills="${JSH_VENDOR:-${XDG_DATA_HOME:-$HOME/.local/share}/jsh/vendor}/skills"
guide="$skills/kubernetes/skills/k8s-network-troubleshooting/SKILL.md"
```
