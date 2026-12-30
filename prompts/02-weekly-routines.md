# Master prompts: weekly maintenance routines (`weekly`)

Use: schedule each as a Routine (Claude) or CI cron job running the same prompt. Every routine
must still satisfy AGENTS.md §5. Pick one block per run.

## dead-code

```text
Remove dead code and unused exports across the repo. Done when: build + tests pass
(`bash scripts/verify.sh` green) and the diff contains no behaviour change. Prove no behaviour
change: the existing suite passes unmodified. No unrequested refactors (§9). Quote §5.
```

## fuzz

```text
Fuzz the application's input surfaces to surface crashes. Done when: every crash found has a
regression test that reproduces it, plus either a fix (gate green) or a filed issue with the
repro attached. Use the repo's fuzz harness; if none exists, add one for the riskiest surface
first and note it. Quote §5.
```

## flaky

```text
Find the root cause of all flaky tests and fix them. Use CI history to locate them. Done when:
each flaky test is root-caused and fixed — not retried, not skipped. The investigation must be
thorough. Gate green. Quote §5.
```

## docs

```text
Update documentation to match current behaviour. Done when: every doc claim that can be checked
against the code is checked, docs build passes, and `bash scripts/verify.sh` is green. Quote §5.
```
