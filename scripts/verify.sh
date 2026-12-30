#!/usr/bin/env bash
# Verification gate for AGENTS.md §4–§5.
# Runs the configured commands in order; refuses to run while any is unconfigured.
# Exit codes: 0 = all pass, 1 = a command failed, 2 = unconfigured.
# --check: validate config only. --evidence: per-step logs + summary.json under .verify-artifacts/.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONFIG="$ROOT/scripts/verify.env"
KEYS=(TEST_CMD TYPECHECK_CMD LINT_CMD BUILD_CMD E2E_CMD)

CHECK=0 EVIDENCE=0
for arg in "$@"; do
  case "$arg" in
    --check) CHECK=1 ;;
    --evidence) EVIDENCE=1 ;;
    *) echo "usage: verify.sh [--check] [--evidence]" >&2; exit 2 ;;
  esac
done

if [[ ! -f "$CONFIG" ]]; then
  echo "UNCONFIGURED: $CONFIG not found." >&2
  echo "Run: bash scripts/setup-verify.sh  (or copy scripts/verify.env.example to scripts/verify.env and fill it in)." >&2
  echo "Do not invent commands and do not report the task done (AGENTS.md §4, §12)." >&2
  exit 2
fi

# shellcheck source=/dev/null
source "$CONFIG"

missing=()
for key in "${KEYS[@]}"; do
  val="${!key:-}"
  if [[ -z "$val" || "$val" == *"<"* ]]; then
    missing+=("$key")
  fi
done

if ((${#missing[@]})); then
  echo "UNCONFIGURED in $CONFIG: ${missing[*]}" >&2
  echo "Fill real commands (AGENTS.md §12) before claiming any task done. Do not invent commands." >&2
  exit 2
fi

if ((CHECK)); then
  echo "Config OK ($CONFIG):"
  for key in "${KEYS[@]}"; do
    printf '  %s=%s\n' "$key" "${!key}"
  done
  exit 0
fi

if ((EVIDENCE)); then
  if ! command -v jq >/dev/null 2>&1; then
    echo "UNCONFIGURED: --evidence requires jq on PATH." >&2
    exit 2
  fi
  EV_DIR="$ROOT/.verify-artifacts/$(date -u +%Y%m%dT%H%M%SZ)"
  mkdir -p "$EV_DIR"
  : > "$EV_DIR/steps.jsonl"
fi

cd "$ROOT"
passed=()
overall=0
for key in "${KEYS[@]}"; do
  cmd="${!key}"
  echo ""
  echo "==> $key: $cmd"
  set +e
  if ((EVIDENCE)); then
    bash -c "$cmd" 2>&1 | tee "$EV_DIR/$key.log"
    rc=${PIPESTATUS[0]}
    jq -cn --arg key "$key" --arg cmd "$cmd" --argjson exit "$rc" --arg log "$key.log" \
      '{key:$key, cmd:$cmd, exit:$exit, log:$log}' >> "$EV_DIR/steps.jsonl"
  else
    bash -c "$cmd"
    rc=$?
  fi
  set -e
  if ((rc == 0)); then
    echo "PASS: $key"
    passed+=("$key")
  else
    echo "" >&2
    echo "FAIL: $key (exit $rc)" >&2
    echo "Passed before failure: ${passed[*]:-none}" >&2
    overall=1
    break
  fi
done

if ((EVIDENCE)); then
  result=pass
  if ((overall)); then result=fail; fi
  jq -n --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" --arg result "$result" --slurpfile steps "$EV_DIR/steps.jsonl" \
    '{timestamp:$ts, result:$result, steps:$steps}' > "$EV_DIR/summary.json"
  echo "Evidence: $EV_DIR/summary.json"
fi

if ((overall)); then
  echo "VERIFICATION FAILED — diagnose the root cause, fix, re-run (AGENTS.md §4.1). Do not report done." >&2
  exit 1
fi

echo ""
echo "VERIFICATION PASSED: ${KEYS[*]}"
echo "Now quote the AGENTS.md §5 Definition-of-Done checklist in your final report."
