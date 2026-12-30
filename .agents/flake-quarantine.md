# Flake quarantine (AGENTS.md §4.2)

Retries may **detect** flakes, never **mask** them. A flaky test is quarantined here with an owner
and an expiry, and root-caused — not retried until green. Expired entries block the weekly flaky
routine until resolved.

| Test | Owner | Quarantined | Expires | Root-cause issue |
|---|---|---|---|---|
| _(empty — add entries as flakes are found)_ | | | | |

Rules:
- Quarantine requires a filed root-cause issue; no issue, no quarantine.
- Default expiry: 14 days. Extension needs a note in the issue.
- The weekly `flaky` routine (`prompts/02-weekly-routines.md`) must drain this table.
