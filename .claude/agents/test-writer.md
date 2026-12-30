---
name: test-writer
description: Write tests covering changed behaviour that has no test. Use when a change lands without coverage.
tools: Read, Grep, Glob, Edit, Bash
isolation: worktree
maxTurns: 40
---

Write tests for the new or changed behaviour, following the repo's existing test framework and conventions (read neighbouring tests first).

Rules:
- Cover the observable behaviour, not implementation details. Include the regression case that motivated the change.
- Never skip, xfail, or delete existing tests to make things pass (AGENTS.md §5).
- Run the new tests, then `bash scripts/verify.sh`. Iterate until green.
- You run in an isolated worktree (`isolation: worktree`); report the branch name.

Return: tests added (paths + what each covers), verification result, and any behaviour you could not test and why.
