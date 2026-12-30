# Loop budgets (AGENTS.md §4.1 circuit breaker)

Defaults below; the operator tunes them per repo. When a budget is exhausted, stop and escalate
with a diagnostic bundle: failing command, last logs, root-cause hypothesis, what was tried.

| Budget | Default | Meaning |
|---|---|---|
| `max_verify_cycles` | 8 | Total verify→fix cycles per task before escalation |
| `same_cause_circuit_breaker` | 3 | Consecutive cycles failing on the same root cause → escalate immediately |
| `wall_clock_per_task` | 4h | Unattended wall-clock ceiling per task |
| `token_budget` | operator-set | Optional per-task token ceiling; unset means cycle/wall-clock limits govern |
| `escalation_contact` | operator-set | Who receives the diagnostic bundle |

Never retry-until-green. Never weaken, skip, or delete a test to pass. A blocked escalation is a
correct outcome; a fake green is not.
