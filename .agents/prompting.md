# Prompting style (moved from AGENTS.md §8 to keep the root lean)

**For humans — the prompting style this workflow assumes:**

Write the goal, the constraints, and the acceptance criteria. Do not write the procedure.

Good:
> "Find the root cause of all flaky tests and fix them. Use CI data to locate the problem. The investigation must be thorough. This will run weekly."

Bad:
> "Open each test file, check for `sleep`, run each test 5 times, record results, then fix each one."

Ready-to-recall master prompts live in `prompts/` (index: `prompts/README.md`).
