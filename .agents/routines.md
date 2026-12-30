# Scheduled maintenance detail (moved from AGENTS.md §11)

Recurring tasks run automatically without human involvement. Each one specifies **what to do,
what counts as done, and how often.** When running a scheduled task, the agent **must** still
satisfy AGENTS.md §5. Ready-to-run prompts: `prompts/02-weekly-routines.md`.

| Cadence | Task | Done when |
|---|---|---|
| Weekly | Remove dead code and unused exports | Build + tests pass, diff contains no behaviour change |
| Weekly | Fuzz the application to surface crashes | Every crash found has a repro test and a fix or a filed issue |
| Weekly | Fix flaky tests | Each flaky test is root-caused, not retried; quarantine table drained |
| Weekly | Update documentation | Docs match current behaviour, build passes |
