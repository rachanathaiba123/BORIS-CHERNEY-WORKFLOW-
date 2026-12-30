---
description: Run the AGENTS.md §4 verification loop until it passes, then report with the §5 checklist
---

Run `bash scripts/verify.sh`. If it exits 2, report which commands are unconfigured and stop — do not invent commands. If anything fails, diagnose the root cause, fix it, and re-run until everything passes or you are genuinely blocked. Then quote the AGENTS.md §5 Definition-of-Done checklist with each item marked.
