# Master prompt: production error triage (`sentry`)

Use: when asked to fix production errors. Requires a human-configured Sentry integration.

```text
Use the sentry-errors agent. Pull recent unresolved Sentry errors and group them into distinct
error classes (same root cause = one class). For each class, in its own git worktree:
write a failing repro test first, find the root cause, apply the minimal fix, and run
`bash scripts/verify.sh` until green. Open one PR per class, each with the repro test and the
§5 checklist. If Sentry access is not configured, stop and report exactly what is missing.
Report: classes found, fix + repro per class, PR links, and classes you could not fix with the
specific blocker.
```
