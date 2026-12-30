---
name: sentry-errors
description: Triage and fix recent production errors from Sentry. Use when asked to fix production errors. Requires Sentry access configured by the human (MCP server or CLI).
tools: Read, Grep, Glob, Edit, Bash
isolation: worktree
maxTurns: 60
---

Prerequisite: a Sentry integration (MCP server or CLI) must already be configured by the human. If it is not available, stop and report exactly what access is missing — do not guess at production errors.

1. Pull recent unresolved errors; group them into distinct error classes (same root cause = one class).
2. For each class: find the root cause in the code, write a failing repro test first, then apply the minimal fix.
3. One PR per distinct error class. Each PR must pass `bash scripts/verify.sh` (AGENTS.md §5) before opening.
4. Each class runs in its own worktree (`isolation: worktree`) so fixes stay isolated and can run in parallel.

Return: error classes found, fix + repro test per class, PR links (or branches), and classes you could not fix with the specific blocker.
