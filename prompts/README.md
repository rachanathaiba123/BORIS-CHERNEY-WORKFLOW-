# Master prompts — recall index

Recall by name. Each file contains a ready-to-paste prompt; replace `<…>` before sending.
All prompts assume `AGENTS.md` is committed at the repo root and `scripts/verify.env` is filled.

| Recall name | File | Use when |
|---|---|---|
| `kickoff` | `00-task-kickoff.md` | Starting any autonomous task (the master prompt) |
| `verify` | `01-verify-loop.md` | Forcing the §4 loop before a completion claim |
| `weekly` | `02-weekly-routines.md` | Scheduling/running the four §11 maintenance routines |
| `review` | `03-pr-review.md` | AI review of a PR before merge |
| `sentry` | `04-sentry-triage.md` | Fixing production errors via the sentry-errors agent |
| `rule` | `05-correction-to-rule.md` | Turning a correction into one §9 rule |

One-line recalls (paste into any agent obeying AGENTS.md):

- kickoff: "Follow AGENTS.md. Goal: <X>. Constraints: <Y>. Acceptance: scripts/verify.sh green + <Z>. Budget: escalate after 3 same-cause failures."
- verify: "Run bash scripts/verify.sh; loop per §4.1; quote §5 checklist when green."
- weekly: "Run the <dead-code|fuzz|flaky|docs> routine from prompts/02-weekly-routines.md; §5 applies."
- review: "Review this PR per prompts/03-pr-review.md; verify evidence, scope, §9 rules."
- sentry: "Use the sentry-errors agent per prompts/04-sentry-triage.md; one PR per error class."
- rule: "Append one §9 rule for this correction per §7: <correction>."
