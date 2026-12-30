# Master prompt: autonomous task kickoff (`kickoff`)

Use: start any task you want executed end-to-end without babysitting. Fill the four brackets;
do not write the procedure (AGENTS.md §8).

```text
You are operating under AGENTS.md at the repo root. Follow it literally.

Goal: <the observable end state — e.g. "all checkout tests pass and stay passing">
Constraints: <files/APIs/behaviours that must not change>
Acceptance criteria: `bash scripts/verify.sh` passes, plus <any extra observable check>
Scope boundary: <what you will explicitly NOT touch>
Budget: escalate after 3 consecutive verification cycles failing on the same root cause,
or after <time/token budget>. Do not retry-until-green.

Restate intake (§1). If non-trivial, plan (§2) and get approval. Execute end to end (§3).
Verify by running commands (§4) — never by reasoning about code. Report only when the §5
Definition-of-Done checklist is fully satisfied, quoting it with each item marked.
If blocked, name the exact missing thing.
```

Expected output: intake restatement → (plan) → the change → gate output → §5 checklist quoted.
Failure signal: a completion claim without gate output or without the quoted checklist — respond
with the `rule` prompt to append a §9 rule.
