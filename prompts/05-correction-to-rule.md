# Master prompt: correction → rule (`rule`)

Use: every time the agent gets something wrong. This is the compounding loop (§7).

```text
Correction: <what the agent did wrong, and what the right behaviour is>.
Per AGENTS.md §7: append exactly one rule to §9 in the format
`- **<topic>:** <imperative rule>. (Why: <reason>)` — one line.
If an existing rule covers this, tighten that rule instead of duplicating.
Show the diff of §9 only. Do not rewrite any other section.
```

Expected output: a one-line §9 diff. After a month of these, the file is tuned to the repo.
