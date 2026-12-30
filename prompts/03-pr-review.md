# Master prompt: PR review (`review`)

Use: AI review pass before merge (the Anthropic-style pre-merge review loop).

```text
Review this PR against AGENTS.md. Check, in order:
1. Scope: diff matches the task's §1 boundary; no unrequested refactors (§9).
2. Verification evidence: `bash scripts/verify.sh` output is attached/linked and green;
   E2E actually exercised the changed surface (§4.2). No skipped/xfail'd/deleted tests.
3. Correctness risks: edge cases, error paths, concurrency, data migrations (rollback path?).
4. Repo rules: every applicable §9 rule is respected; list any violation with file:line.
5. Hygiene: no debug logging, dead code, or commented-out blocks; commit message explains why.
Output: APPROVE or REQUEST_CHANGES with a numbered list of concrete, file-referenced findings.
If verification evidence is missing, that alone is REQUEST_CHANGES. Do not approve on prose.
```
