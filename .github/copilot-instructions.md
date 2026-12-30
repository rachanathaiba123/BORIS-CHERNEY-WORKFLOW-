# Copilot instructions

The canonical agent instructions for this repository are in `AGENTS.md` at the repo root. Read it and follow it literally. Non-negotiables:

- Plan before any change touching more than one file, an API/schema/interface, or a PR (AGENTS.md §2).
- Never claim a task complete without running `bash scripts/verify.sh` and having it pass (AGENTS.md §4–§5). Verify by executing commands, never by reasoning about code.
- Quote the AGENTS.md §5 Definition-of-Done checklist in the final report.
- No unrequested refactors; keep the diff scoped to the task (AGENTS.md §9).
- When corrected, append one rule to AGENTS.md §9.
