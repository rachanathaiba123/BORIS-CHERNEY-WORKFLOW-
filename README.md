# Autonomous Delivery Workflow — complete repo

Reusable workflow system.

A portable, enforceable implementation of the Boris Cherny-style autonomous delivery workflow:
one canonical `AGENTS.md` that any coding agent obeys, per-tool adapters, master prompts you can
recall by name, and a verification gate an agent cannot talk its way past.

**Core rule: no task is "done" until `scripts/verify.sh` actually passes.**

Status: **v2 applied** (depth-pass proposal approved 2026-12-30). Completion and safety are now
harness-enforced where the tool supports it: a `Stop` hook blocks finishing while the gate is
red, a `PreToolUse` policy hook denies destructive commands, and the gate can emit
machine-checkable evidence. See `docs/ARCHITECTURE.md` §4 for the enforcement map.

## Quick start

```bash
chmod +x scripts/*.sh .claude/hooks/*.sh tests/run-tests.sh   # after cloning (API pushes drop the exec bit)
bash scripts/setup-verify.sh     # detect commands, write scripts/verify.env, fill AGENTS.md placeholders
# review detected commands; fill every [MISSING] value — especially E2E_CMD (write one if none exists)
bash scripts/verify.sh --check   # config sanity
bash scripts/verify.sh           # the gate, on a clean checkout
bash tests/run-tests.sh          # conformance suite for this repo itself
git add -A && git commit         # then push to your remote
```

The gate refuses to run (exit 2) while any command is empty or a `<PLACEHOLDER>` — an unfilled
verification section can never produce a fake "verified" result.

## Recall the master prompts

Full index: `prompts/README.md`. One-line recalls:

| Name | Prompt file | Say |
|---|---|---|
| `kickoff` | `prompts/00-task-kickoff.md` | "Follow AGENTS.md. Goal: <X>. Constraints: <Y>. Acceptance: verify.sh green + <Z>." |
| `verify` | `prompts/01-verify-loop.md` | "Run bash scripts/verify.sh; loop per §4.1; quote §5 when green." |
| `weekly` | `prompts/02-weekly-routines.md` | "Run the <dead-code\|fuzz\|flaky\|docs> routine; §5 applies." |
| `review` | `prompts/03-pr-review.md` | "Review this PR per prompts/03; verify evidence, scope, §9 rules." |
| `sentry` | `prompts/04-sentry-triage.md` | "Use sentry-errors per prompts/04; one PR per error class." |
| `rule` | `prompts/05-correction-to-rule.md` | "Append one §9 rule for this correction per §7: <correction>." |

## Layout

```
AGENTS.md                  canonical agent rules (§0–§11) + human setup (§12)
CLAUDE.md / GEMINI.md      one-line @AGENTS.md imports
docs/ARCHITECTURE.md       system architecture, trust boundaries, adapter matrix
prompts/                   recallable master prompts + index
scripts/verify.sh          the gate: tests → typecheck → lint → build → E2E (--evidence for artifacts)
scripts/setup-verify.sh    command auto-detection + placeholder fill
scripts/verify.env.example config template
tests/run-tests.sh         conformance suite (gate, adapters, detection, hooks, evidence)
.claude/                   verify skill, 4 sub-agents, /verify command, settings.json hooks
.claude/hooks/             policy-guard.sh (PreToolUse deny) + stop-verify.sh (Stop gate)
.agents/                   safety-policy, budgets, flake-quarantine, prompting, routines
.gemini/settings.json      Gemini CLI context.fileName → AGENTS.md
.qwen/settings.json        Qwen Code context.fileName → AGENTS.md
.aider.conf.yml            Aider read: AGENTS.md
.cursor/rules/             Cursor adapter (alwaysApply)
.github/copilot-instructions.md  Copilot adapter
examples/ci-verify.yml     CI template running the same gate
```

## The gate

| Exit | Meaning | Agent must |
|---|---|---|
| 0 | all commands passed | quote the §5 checklist, report done |
| 1 | a command failed (stops at first failure) | root-cause, fix, re-run (§4.1) |
| 2 | unconfigured (missing/empty/placeholder) | stop; ask the human for the real command |

`scripts/verify.env` is the single source of truth; `AGENTS.md` mirrors it for the agent.
`--evidence` additionally writes per-step logs and a machine-readable `summary.json` under
`.verify-artifacts/<timestamp>/` (gitignored) — link it in the report; exit codes alone are not
evidence.

## Harness enforcement (Claude Code)

- `.claude/settings.json` registers two hooks: `PreToolUse` → `policy-guard.sh` (denies
  force-push, history rewrite, root deletes, pipe-to-shell, prod drops; fail-closed on bad input)
  and `Stop` → `stop-verify.sh` (blocks completion while the gate is red; `stop_hook_active`
  loop guard; unconfigured → escalate to the human).
- `.agents/safety-policy.md` defines the deny categories and approval path; the sandbox is the
  real boundary, the deny list is a floor. `.agents/budgets.md` sets the circuit breaker.
- Other tools: the same gate runs as a CI required status check + branch protection/ruleset.
- Hooks are exercised by simulated-stdin tests (`tests/run-tests.sh` S6); live verification
  requires a Claude Code session.

## Rollout loop

1. Run one small task; check the agent quotes the §5 checklist. If not, use the `rule` prompt.
2. Every correction → one line in §9 (append-only, never rewrite).
3. After a month, §9 is tuned to your repo. Move long detail to `.agents/` files referenced by
   path to keep the root within its per-turn token budget.

## Pushing this repo

This repo is committed locally on `main`. To push (repo link + account access required):

```bash
git remote add origin <YOUR_REPO_URL>
git push -u origin main
```

Commits use a placeholder local identity; amend or set `git config user.name/email` before pushing
if you want your own authorship.

## Notes

- Cloud execution, Auto Mode, Slack @Tag, Routines are operator setup (§12) — an agent cannot
  configure them for you.
- Auto-approval needs a review policy for destructive commands; the gate verifies correctness,
  not safety. The v2 proposal adds a harness-enforced safety policy.
- `sentry-errors` requires a human-configured Sentry integration; it stops and reports if absent.
- Worktree isolation uses the documented `isolation: worktree` subagent frontmatter field, with
  `maxTurns` budgets; settings-level hooks apply inside sub-agents too.
- Universal across harnesses: Codex/opencode read AGENTS.md natively; Gemini CLI and Qwen Code
  via `settings.json` `context.fileName`; Aider via `.aider.conf.yml`. Chat-only UIs need the
  file pasted/attached and cannot run the gate (no shell). The universal enforcement floor is
  `verify.sh` + the CI required check + the ruleset — hooks are Claude Code enhancements.
