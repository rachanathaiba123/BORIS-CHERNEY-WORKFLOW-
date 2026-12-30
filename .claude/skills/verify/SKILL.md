---
name: verify
description: Run the repository verification gate (AGENTS.md §4–§5) before claiming any task complete. Use after every code change and before opening a PR.
---

# Verify

1. Run `bash scripts/verify.sh` from the repo root.
2. Exit 2 (unconfigured): stop. Tell the human exactly which commands are missing from `scripts/verify.env`. Do not invent commands; do not report done.
3. Exit 1 (failure): diagnose the root cause, fix it, re-run. Loop until everything passes or you are genuinely blocked on something you cannot change (AGENTS.md §4.1).
4. End-to-end must exercise the real surface — browser, simulator, full service, or realistic dataset — per AGENTS.md §4.2. If no E2E exists for the surface you changed, write one first, wire it into `E2E_CMD`, then re-run.
5. On pass, quote the AGENTS.md §5 Definition-of-Done checklist with every item marked, using the reporting format in §5.

Never report success based on reading code. Only on executed commands.
