# Safety policy (AGENTS.md §3, §0.7)

The PreToolUse hook (`.claude/hooks/policy-guard.sh`) enforces the deny list below for Bash calls.
The list is a floor, not the boundary: **auto mode must run inside a sandbox** (container/VM or
Claude Code sandboxing) with least-privilege, short-lived credentials. Deny rules alone cannot
cover every path to a file or the network.

## Denied without explicit human approval (per action)

- Destructive filesystem operations: recursive deletes on absolute paths (`rm -rf /…`), home
  directories, `mkfs`, raw `dd` writes.
- Git history rewrite / force-push: `push --force`/`-f`, `filter-branch`, `filter-repo`.
- Production data writes: schema drops, prod database mutations, prod deploys.
- Secret access/exfiltration: reading `.env`/credential stores into logs, diffs, or outbound
  requests; committing secrets.
- Pipe-to-shell: `curl … | sh`, `wget … | sh`.
- External publication: uploads, releases, messages, anything third parties can see — treated as
  publication; requires explicit approval each time.

## Approval path

1. Agent proposes the exact command and its blast radius.
2. Human approves that specific action (not a blanket grant).
3. Agent executes once, reports the outcome, and records any new constraint in AGENTS.md §9.

## Credentials and data

- Least-privilege, short-lived tokens scoped to the task; never in logs, diffs, or prompts.
- E2E runs against synthetic/anonymized data and isolated services — never production.
- Local execution is reserved for tasks that must touch the operator's machine (§12).
