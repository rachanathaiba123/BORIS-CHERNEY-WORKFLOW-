#!/usr/bin/env bash
# Stop hook (AGENTS.md §4): refuses to let the agent finish while the gate is red.
# Exit 2 blocks the stop; stderr is fed back to the agent. Loop-guarded by stop_hook_active.
set -u
INPUT=$(cat)
ACTIVE=$(printf '%s' "$INPUT" | jq -r '.stop_hook_active // false') || {
  echo "Blocked: stop hook could not read its input" >&2
  exit 2
}
if [[ "$ACTIVE" == "true" ]]; then
  exit 0
fi
ROOT="${CLAUDE_PROJECT_DIR:-$(pwd)}"
if OUT=$(bash "$ROOT/scripts/verify.sh" 2>&1); then
  exit 0
else
  rc=$?
  if [[ $rc -eq 2 ]]; then
    echo "Verification is unconfigured. Ask the human for the missing commands in scripts/verify.env; do not claim done." >&2
  else
    echo "Verification is not green — keep working (AGENTS.md §4.1):" >&2
    printf '%s\n' "$OUT" | tail -20 >&2
  fi
  exit 2
fi
