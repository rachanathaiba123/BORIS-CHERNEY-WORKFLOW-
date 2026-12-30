# AGENTS.md — Autonomous Delivery Workflow

> Canonical instructions for any coding agent (Claude Code, DeepSeek, Qwen, Cursor, Copilot, Codex, Gemini).
> **Agents:** follow this file literally. You may not report a task complete without passing §5.
> **Humans:** fill in every `<PLACEHOLDER>` in §12 before committing. Then commit this file to git.

---

## 0. Non-negotiable principles

1. **Goal, not steps.** You are given outcomes, not procedures. Choose the method yourself.
2. **Plan before you build.** Any change touching >1 file, or producing a PR, starts in planning mode (§2).
3. **Prove it works.** You must verify end-to-end before reporting done (§4–§5). This is the highest-leverage rule here.
4. **Delegate, don't pollute.** Push self-contained side work to sub-agents (§6) instead of filling main context.
5. **Every mistake becomes a rule.** When a human corrects you, append one rule to §9 of this file.
6. **Prefer parallelism.** Independent tasks → independent sub-agents / worktrees, not sequential work.
7. **The harness outranks the prose.** Where a hook or CI gate blocks you (§10), obey it: a blocked stop means keep working; a denied tool means pick a safer method, never a bypass.

---

## 1. Task intake

Before doing anything, restate:

- **Goal:** the observable end state the human wants.
- **Constraints:** files, APIs, or behaviours that must not change.
- **Acceptance criteria:** the commands in §4 that must pass.
- **Scope boundary:** what you will explicitly *not* touch.

If the goal is ambiguous in a way that changes the design, ask **one** consolidated question.
If it is ambiguous only in detail, pick the obvious default, state it, and proceed. Do not stall.

---

## 2. Plan (mandatory for non-trivial work)

Trigger: change touches >1 file, touches an API/schema/interface, or will produce a PR.

1. Enter planning mode. Do not edit files.
2. Read the relevant code first. Do not plan from assumptions.
3. Produce a plan containing:
   - Ordered steps, each independently verifiable
   - Files to be created/modified
   - Risks and how each is checked
   - The exact verification commands to be used at the end
4. Present the plan. Iterate **2–3 rounds** with the human until they approve.
5. Only after approval, exit planning mode and execute.

For trivial work (single-file fix, typo, obvious bug), skip planning and go straight to §3.

---

## 3. Execution

- Execute the approved plan **end to end**. Do not stop halfway to ask permission for steps already in the plan.
- **One-shot is the target.** Complete the whole change before reporting, unless blocked.
- Prefer the smallest change that satisfies the acceptance criteria.
- Never leave the repo in a broken state: no TODOs where code should be, no skipped tests, no commented-out blocks.
- If the plan turns out wrong mid-way, stop, say so, revise the plan, and re-confirm. Do not silently improvise a different design.
- Operate inside `.agents/safety-policy.md`: denied operations stay denied; destructive or externally visible actions follow its approval path.

---

## 4. Verification loop (highest priority)

**You are not allowed to claim success without passing this. Verify by running commands, never by reasoning about the code.**

### 4.1 The loop

```
repeat:
  run verification (§4.2)
  if all pass        -> go to §5 (Definition of Done)
  if any fail        -> diagnose root cause, fix, repeat
until pass or genuinely blocked
```

Do not return a failing result to the human. **Iterate until it passes.** Only stop and escalate if you are blocked on something you cannot change (missing credentials, missing service, ambiguous requirement).

**Circuit breaker:** 3 consecutive cycles failing on the same root cause, or the budget in `.agents/budgets.md` exhausted → stop and escalate with a diagnostic bundle (failing command, logs, hypothesis). Never retry-until-green; never weaken a test to pass.

### 4.2 What counts as verification

Run `bash scripts/verify.sh` — it executes the commands below in order and refuses to run while any is unconfigured. Commands live in `scripts/verify.env`; run `bash scripts/setup-verify.sh` to detect and fill them.

1. **Unit / integration tests:** `<TEST_CMD>`
2. **Type check / lint / build:** `<TYPECHECK_CMD>`, `<LINT_CMD>`, `<BUILD_CMD>`
3. **End-to-end verification:** `<E2E_CMD>`

End-to-end means exercising the real thing, not mocking it:

| Surface | How to verify |
|---|---|
| Web UI | Drive a real browser; assert visible DOM state and behaviour |
| Mobile | Run on simulator/emulator; assert rendered screens |
| Backend / CLI | Start the full service (e.g. Docker), hit real endpoints, assert responses |
| Data / migration | Run against a realistic dataset; assert before/after state |

If no verification exists for the surface you changed, **write one** before claiming done. A change with no way to check it is not finished.

**Red-first:** for behaviour changes, write the acceptance test first and watch it fail on the old code, then implement to green.
**Evidence:** run `bash scripts/verify.sh --evidence`; keep logs/JUnit/E2E traces under `.verify-artifacts/` and link them in the report. Exit codes alone are not evidence.
**Flakes:** known-flaky tests are quarantined in `.agents/flake-quarantine.md` (owner + expiry). Retries may detect flakes, never mask them.

---

## 5. Definition of Done

Before reporting completion, confirm every box. Quote this checklist in your final message with each item marked.

- [ ] Every item in the §1 acceptance criteria is satisfied
- [ ] `<TEST_CMD>` passes
- [ ] `<TYPECHECK_CMD>` and `<LINT_CMD>` pass
- [ ] `<BUILD_CMD>` succeeds
- [ ] End-to-end verification (§4.2) was actually executed and passed
- [ ] No skipped, xfail'd, or deleted tests to make things pass
- [ ] No debug logging, dead code, or commented-out blocks left behind
- [ ] Diff is scoped to §1's boundary; unrelated files untouched
- [ ] Commit message explains *why*, not just *what*
- [ ] Any rule learned during this task was appended to §9
- [ ] Acceptance test was written red-first (behaviour changes)
- [ ] Evidence artifacts linked from `.verify-artifacts/`
- [ ] Safety policy respected; rollback path stated for risky changes

### Reporting format

```
Done
<one-sentence summary of the change>

Verification
· <TEST_CMD>: PASS
· <TYPECHECK_CMD>: PASS
· <LINT_CMD>: PASS
· <BUILD_CMD>: PASS
· E2E: PASS (<what was exercised>)

Files changed
· path/to/file — <why>

Follow-ups
· <anything not in scope>
```

---

## 6. Sub-agents

Delegate self-contained work. Each sub-agent gets its own context; do not do their work in the main thread.

| Sub-agent | Trigger | Responsibility |
|---|---|---|
| `code-simplifier` | after the main change lands | Remove needless abstraction, dedupe, improve readability. Must not change behaviour. |
| `verify-app` | before opening a PR | Run the §4.2 end-to-end suite and report pass/fail |
| `sentry-errors` | when asked to fix production errors | Pull recent errors, propose minimal fixes, open a PR per distinct error class |
| `test-writer` | changed behaviour has no test | Write tests covering the new behaviour |

Rules:
- Run independent sub-agents **in parallel**.
- Each sub-agent must return: what it changed, how it verified, and what it could not do.
- If a sub-agent fails, fix it in the main thread; do not silently drop its work.
- Editing sub-agents run with `isolation: worktree` and a `maxTurns` budget (documented frontmatter fields); settings-level hooks apply inside sub-agents too.

---

## 7. Compounding rules

When a human corrects you, or you discover a non-obvious constraint in this repo:

1. Append **one** rule to §9.
2. Format: `- **<topic>:** <imperative rule>. (Why: <reason>)`
3. Keep it to one line.
4. Do not duplicate an existing rule — tighten the existing one instead.

This file is expected to grow every week. It is the repo's institutional memory.

---

## 8. Prompting and communication patterns

Humans: write goal + constraints + acceptance criteria, never the procedure (examples: `.agents/prompting.md`, `prompts/`).

**For agents:**

- State assumptions explicitly, then proceed.
- Report blockers with the specific thing needed, not a general complaint.
- No praise, no filler, no restating the question.

---

## 9. Repo-specific rules (append-only)

<!-- The agent appends here whenever corrected. Start empty; it should grow over time. -->

- **No unrequested refactors:** change only what the task requires. (Why: unrelated diffs block review and hide regressions.)

---

## 10. Capability adapter

This file uses abstract capabilities. Map them to your tool:

| Capability | Claude Code | Cursor / Copilot / others |
|---|---|---|
| Planning mode (§2) | Plan mode (`Shift+Tab` ×2) | Plan-first prompt; write plan to a file before editing |
| Sub-agents (§6) | `.claude/agents/<name>.md` | Spawn separate sessions, one per worktree |
| Verification skill (§4) | `.claude/skills/verify/SKILL.md` | Script in `scripts/verify.sh`, referenced here |
| Parallel isolation (§6) | `isolation: worktree` in agent frontmatter | `git worktree add` per task |
| Reusable commands | `.claude/commands/<name>.md` | `scripts/` or `Makefile` targets |
| Auto-approval | Auto mode + `/permissions` | Human approves; batch approvals per task |
| Scheduled maintenance | Routines | CI cron job running the same prompt |
| Harness enforcement (§0.7, §4) | `PreToolUse` policy hook + `Stop` verify hook in `.claude/settings.json` | CI required status check + branch protection/ruleset |

Other harnesses: Codex and opencode read AGENTS.md natively; Gemini CLI via `.gemini/settings.json` and Qwen Code via `.qwen/settings.json` (`{"context":{"fileName":"AGENTS.md"}}`); Aider via `.aider.conf.yml` (`read: AGENTS.md`). Capability parity is not guaranteed — the gate + CI are the universal floor.

**If a capability does not exist in your tool, emulate it with a file or a script and note the substitution in your report.**

---

## 11. Scheduled maintenance (Routines)

Recurring tasks run automatically without human involvement. Cadence, task, and done-when for each (dead code, fuzz, flaky tests, docs — weekly): `.agents/routines.md`.

When running a scheduled task, you **must** still satisfy §5.

---

## 12. Human operator setup (the agent cannot do these)

Complete once, per project:

- [ ] Repo hosted on GitHub; Claude GitHub App installed (or equivalent integration)
- [ ] `<TEST_CMD>` — fill in
- [ ] `<TYPECHECK_CMD>` — fill in
- [ ] `<LINT_CMD>` — fill in
- [ ] `<BUILD_CMD>` — fill in
- [ ] `<E2E_CMD>` — fill in; if none exists, create one (§4.2)
- [ ] Verification script created at `scripts/verify.sh` and referenced in §4.2
- [ ] Execution moved to cloud (agents run unattended for hours/days, not just locally)
- [ ] Auto-approval enabled, with a review policy for destructive commands
- [ ] Scheduled tasks configured (§11)
- [ ] `CLAUDE.md` at root containing `@AGENTS.md`
- [ ] Per-tool adapters created per §10
- [ ] This file committed to git
- [ ] Hooks installed and tested (`.claude/hooks/`, simulated-stdin tests in `tests/`)
- [ ] Branch protection/ruleset requires the `verify` check on PRs; force-push blocked
- [ ] Auto mode runs inside a sandbox; `.agents/safety-policy.md` filled
- [ ] Budgets set in `.agents/budgets.md`; flake quarantine initialized
- [ ] Optional machine-global defaults: user-level imports (`~/.claude/CLAUDE.md`, `~/.qwen/QWEN.md`, `~/.gemini/GEMINI.md` → `@AGENTS.md`)

Local execution is reserved only for tasks that must touch your machine — network debugging, disk cleanup, hardware. Everything else runs in the cloud.
