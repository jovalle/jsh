---
name: github-actions-hardening
description: Author or audit GitHub Actions workflows for trigger trust, script injection, runner isolation, token permissions, action pins and secrets.
---

# GitHub Actions hardening

Review workflow YAML in this order. Present fixes for review without applying them.

1. Map each trigger, actor, checkout, runner, token and secret boundary with
   `references/triggers-and-privilege.md`. Check actual repository settings.
   Ordinary fork pull requests typically run read-only without secrets.
   Running contributor code there alone does not justify a critical finding.
   Check base-context pull_request_target, workflow_run, issues and issue_comment
   carefully. Include self-hosted runner exposure on public repositories.
2. Trace contributor-controlled titles, bodies, refs, commits and event fields
   through expressions into run scripts, github-script and action inputs. Use
   `references/injection.md`. Pass text through environment variables and quote
   shell expansions. Keep data out of generated code.
3. Flag privileged checkout and execution of fork code, including installation hooks,
   as critical. Separate unprivileged pull_request builds from privileged result
   processing. Validate artifact provenance and content. Never execute untrusted
   artifacts or restore untrusted caches into privileged jobs.
4. Use `references/permissions-and-tokens.md`. Flag inherited defaults, write-all
   and unused writes. Default to no permissions or contents read. Grant specific
   scopes only to jobs that need them. Prefer scoped OIDC to long-lived credentials.
5. Check every uses entry against `references/supply-chain.md`. Require full
   40-character verified commit SHAs for third parties. Recommend them for actions
   and github namespaces. Keep a version comment. Flag branch references as high.
   Check update automation. Never invent a pin.
6. Keep secrets out of logs, tracing, untrusted code and untrusted actions.
   Disable checkout credential persistence before untrusted steps. Write untrusted
   multiline GITHUB_ENV and GITHUB_OUTPUT values with a unique random delimiter.
7. Follow `references/report-format.md`. Start with severity counts in a table.
   Group by issue type. Cite file, line and exact offending YAML with secrets
   redacted. Explain impact and give before/after fixes, including corrected YAML
   for every critical or high finding. For clean reviews list checks performed.

Critical covers external code execution or secret theft with privileges. High
includes mutable third-party refs, broad writes and issue_comment injection.
Medium covers missing permissions and conditional exposure. Low covers first-party
pinning and ordinary persisted credentials. Missing version comments are informational.
