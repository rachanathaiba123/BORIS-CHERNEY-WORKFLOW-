# Master prompt: verification loop (`verify`)

Use: any time an agent is about to claim done, or after a fix that must be proven.

```text
Run `bash scripts/verify.sh --evidence` from the repo root.
- Exit 2 (unconfigured): stop. Report exactly which commands are missing from
  scripts/verify.env. Do not invent commands; do not claim done.
- Exit 1 (failure): diagnose the root cause, fix it, re-run. Repeat until green or
  genuinely blocked (AGENTS.md §4.1), within the circuit breaker in .agents/budgets.md.
  Never skip/xfail/delete a test to pass; never retry-until-green.
- Exit 0: quote the AGENTS.md §5 Definition-of-Done checklist, each item marked,
  using the §5 reporting format. State what the E2E step actually exercised and link
  the evidence summary under .verify-artifacts/.
```

Expected output: gate transcript + §5 checklist. Self-assessment without executed commands is
not verification.
