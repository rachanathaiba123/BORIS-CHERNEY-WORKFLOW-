#!/usr/bin/env bash
# PreToolUse policy gate (AGENTS.md §0.7, §3; .agents/safety-policy.md).
# Input: hook JSON on stdin. Exit 2 = deny the tool call; stderr is fed back to the agent.
# The deny list is a floor, not the boundary — the sandbox is the boundary.
set -u
INPUT=$(cat)
COMMAND=$(printf '%s' "$INPUT" | jq -er '.tool_input.command // ""') || {
  echo "Blocked: policy hook could not read its input" >&2
  exit 2
}
DENY_PATTERNS=(
  'rm -rf /'
  'rm -rf ~'
  'git push --force'
  'git push -f'
  'git filter-branch'
  'git filter-repo'
  'curl[^|]*\| *(ba)?sh'
  'wget[^|]*\| *(ba)?sh'
  'DROP (DATABASE|TABLE)'
  'mkfs'
  'dd if='
)
for p in "${DENY_PATTERNS[@]}"; do
  if printf '%s' "$COMMAND" | grep -Eqi "$p"; then
    echo "Blocked by .agents/safety-policy.md: matches denied pattern '$p'. Use a safer method or ask the human." >&2
    exit 2
  fi
done
exit 0
