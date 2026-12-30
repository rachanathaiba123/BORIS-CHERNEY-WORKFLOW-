# System Architecture — Autonomous Delivery Workflow

Status: **v2 applied** (depth-pass proposal approved 2026-12-30). Enforcement now lives in the
harness and the platform wherever the tool supports it, not only in prose.

## 1. Design principles

1. **One canonical source.** `AGENTS.md` is the only place agent rules live. Every tool-specific
   file is a thin pointer or adapter, never a second copy of the rules.
2. **Enforcement over exhortation.** The harness outranks the prose (§0.7): a `Stop` hook blocks
   completion while the gate is red; a `PreToolUse` hook denies destructive commands; CI and
   branch protection enforce the same gate platform-side.
3. **Human/agent boundary.** Cloud setup, auto-approval, sandbox, routines scheduling (§12) are
   operator actions. The agent-obeyed sections never ask the agent to configure its own harness.
4. **Append-only memory.** §9 grows by one-line rules; detail lives in `.agents/` files so the
   root stays within its per-turn token budget (~2.4k tokens).
5. **Evidence over self-report.** The gate emits machine-checkable artifacts; reports link them.
6. **Universal floor, local enhancements.** The gate + CI required check + ruleset enforce for
   any shell-capable harness; hooks and subagent frontmatter are Claude Code enhancements,
   emulated elsewhere (§10). Chat-only UIs degrade to prose and cannot run the gate.

## 2. Layer diagram

```mermaid
flowchart TD
    H[Human operator] -->|goal + constraints + acceptance| A[AGENTS.md canonical rules]
    H -->|one-time setup §12| CFG[scripts/verify.env + sandbox/cloud/auto-mode/routines]
    A --> AD1[CLAUDE.md @import]
    A --> AD2[GEMINI.md + .gemini/settings.json]
    A --> AD3[.cursor/rules pointer]
    A --> AD4[.github/copilot-instructions.md pointer]
    AD1 --> CC[Claude Code]
    CC --> PG[PreToolUse hook: policy-guard.sh]
    CC --> SV[Stop hook: stop-verify.sh]
    CC --> SK[.claude/skills/verify]
    CC --> SA[.claude/agents/* — isolation: worktree, maxTurns]
    SV --> GATE[scripts/verify.sh --evidence]
    SK --> GATE
    SA --> GATE
    GATE -->|reads| CFG
    GATE -->|exit 0/1/2| CC
    GATE --> EV[.verify-artifacts/summary.json + logs]
    GATE --> CI[CI required check: same gate]
    CI --> RS[GitHub ruleset: verify required, force-push blocked]
    H -->|corrections| A9[§9 append-only rules]
    A9 --> A
```

ASCII fallback:

```
 Human ──goal/constraints/acceptance──▶ AGENTS.md (canonical)
   │                                      │ pointers
   │ §12 setup                            ▼
   ▼                          Claude / Cursor / Copilot / Gemini
 verify.env ◀── setup-verify.sh            │
   │                          PreToolUse ──▶ policy-guard.sh (deny list)
   │                          Stop ────────▶ stop-verify.sh (block while red)
   └────────────▶ scripts/verify.sh --evidence ◀── skill / sub-agents
                     │  exit 0 pass · 1 fail · 2 unconfigured
                     ├──▶ .verify-artifacts/summary.json (evidence)
                     └──▶ CI required check ──▶ ruleset (platform gate)
```

## 3. Task lifecycle

```mermaid
sequenceDiagram
    participant H as Human
    participant M as Main agent
    participant S as Sub-agents
    participant G as verify.sh
    H->>M: Goal + constraints + acceptance (§1)
    M->>M: Plan if non-trivial (§2), approval
    M->>S: Delegate in parallel (§6, worktree-isolated)
    S-->>M: changed / verified / blocked
    loop §4.1 until green, blocked, or circuit breaker
        M->>G: run gate (--evidence)
        G-->>M: 0 pass | 1 fail (fix, repeat) | 2 unconfigured (escalate)
    end
    M->>M: Stop hook checks gate before completion allowed
    M->>H: §5 checklist quoted + evidence linked
    H->>M: correction → one §9 rule (§7)
```

Escalation path: exit 2 (unconfigured), genuine blocker, or circuit breaker (3 same-cause
failures / budget exhausted) → stop, name the exact missing thing, deliver a diagnostic bundle.
Never invent a command; never report done on a failing gate; never retry-until-green.

## 4. Trust and enforcement boundaries

| Mechanism | Kind | Status |
|---|---|---|
| `scripts/verify.sh` exit codes | Enforced (script) | v1, tested (S3) |
| `--evidence` → `summary.json` + per-step logs | Enforced artifact contract | v2, tested (S7) |
| `PreToolUse` policy hook (deny list, fail-closed) | Enforced (harness) | v2, tested via simulated stdin (S6); live run needs Claude Code |
| `Stop` hook blocking completion until green | Enforced (harness) | v2, tested (S6); `stop_hook_active` loop guard |
| CI running the same gate | Enforced (CI) | template `examples/ci-verify.yml`; required-check is operator setup |
| GitHub ruleset: `verify` required, force-push blocked | Enforced (platform) | operator/plugin step after repo link (`create_repository_ruleset`, read back to verify) |
| Sandbox + least-privilege credentials for auto mode | Enforced (environment) | operator setup (§12); deny list is a floor, sandbox is the boundary |
| AGENTS.md prose (§0–§8) | Honor-system (model obeys) | backstopped by the hooks above where supported |
| §5 checklist quoting | Self-report | backstopped by evidence artifacts + Stop hook |

Primary sources: hooks reference (https://code.claude.com/docs/en/hooks), hooks guide
(https://code.claude.com/docs/en/hooks-guide), subagents
(https://code.claude.com/docs/en/sub-agents — `isolation`, `maxTurns`, `hooks`, `permissionMode`
are documented frontmatter fields), AGENTS.md standard (https://agents.md/ — Gemini CLI
integration via `.gemini/settings.json` `context.fileName`).

## 5. Adapter matrix

| Tool | Entry point | Mechanism |
|---|---|---|
| Claude Code | `CLAUDE.md` → `@AGENTS.md` | native import; skills/agents/commands/hooks in `.claude/` |
| Gemini CLI | `GEMINI.md` + `.gemini/settings.json` | `context.fileName: AGENTS.md` (documented) |
| Qwen Code | `.qwen/settings.json` | `context.fileName: AGENTS.md` (QwenLM/qwen-code#504) |
| Aider | `.aider.conf.yml` | `read: AGENTS.md` (agents.md FAQ) |
| Cursor | `.cursor/rules/agents-workflow.mdc` | `alwaysApply` pointer; reads AGENTS.md natively too |
| Copilot | `.github/copilot-instructions.md` | pointer + key rules (no import support) |
| Codex / opencode / goose / Amp / Devin / Zed / Aider / Windsurf / Junie / … | `AGENTS.md` | native per agents.md ecosystem list |
| Any tool without a capability | scripts + files | emulate and note the substitution (§10) |

## 6. Failure modes and mitigations

| Failure | Mitigation |
|---|---|
| Agent claims done without running checks | Stop hook blocks completion while red; gate exit codes |
| Unfilled placeholders → invented test command | Gate exits 2 on any empty/`<PLACEHOLDER>` value; Stop hook escalates |
| Retry-until-green / weakened tests | Circuit breaker (`.agents/budgets.md`), flake quarantine, §5 prohibitions |
| Verification tuned to implementation | Red-first acceptance tests (§4.2) |
| Green suite that asserts nothing | Evidence artifacts; mutation testing recommended per repo (Stryker/mutmut) |
| Auto mode runs destructive command | PreToolUse deny hook + sandbox + safety policy approval path |
| Rule file bloat / contradictions | `.agents/` detail files; §9 dedupe rule (§7.4); word-budget test (S2) |
| Sub-agent pollutes main context / runs forever | §6 delegation; `maxTurns`; worktree isolation |

## 7. Extension points

- New recurring side work → new `.claude/agents/<name>.md` + a row in §6.
- New correction → one line in §9 (never rewrite).
- New surface to verify → extend `E2E_CMD` and the §4.2 surface table.
- Scheduled maintenance → Routines (Claude) or CI cron running `prompts/02-weekly-routines.md`.
- Next depth layer (not yet in scope): rollback policy per risky change; fleet metrics
  (first-pass-green rate, intervention rate, escape defects); mutation-score threshold in CI.
