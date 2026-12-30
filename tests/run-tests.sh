#!/usr/bin/env bash
# Conformance suite for the autonomous-delivery workflow repo.
# External check: asserts gate behavior, adapter structure, and detection logic by execution,
# not by reading prose. Run: bash tests/run-tests.sh   (exit 0 = all pass)
set -u
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAILS=0
PASSES=0
check() {
  if [[ "$2" == "$3" ]]; then PASSES=$((PASSES+1)); else echo "FAIL: $1 (expected=$2 actual=$3)"; FAILS=$((FAILS+1)); fi
}
newproj() {
  d=$(mktemp -d)
  mkdir -p "$d/scripts"
  cp "$ROOT/scripts/verify.sh" "$ROOT/scripts/setup-verify.sh" "$d/scripts/"
  cp "$ROOT/AGENTS.md" "$d/"
  echo "$d"
}
frontmatter() {
  awk 'NR==1 && /^---[[:space:]]*$/{f=1; next} /^---[[:space:]]*$/{if(f) exit} f{print}' "$1"
}

echo "== S1: repo structure =="
for f in AGENTS.md CLAUDE.md GEMINI.md README.md docs/ARCHITECTURE.md \
         scripts/verify.sh scripts/setup-verify.sh scripts/verify.env.example \
         .claude/skills/verify/SKILL.md .claude/commands/verify.md \
         .claude/settings.json .claude/hooks/policy-guard.sh .claude/hooks/stop-verify.sh \
         .agents/safety-policy.md .agents/budgets.md .agents/flake-quarantine.md \
         .agents/prompting.md .agents/routines.md .gemini/settings.json \
         .qwen/settings.json .aider.conf.yml \
         .cursor/rules/agents-workflow.mdc .github/copilot-instructions.md \
         examples/ci-verify.yml prompts/README.md; do
  [[ -s "$ROOT/$f" ]]; check "S1 exists+nonempty: $f" 0 $?
done
for s in 0 1 2 3 4 5 6 7 8 9 10 11 12; do
  grep -q "^## $s\." "$ROOT/AGENTS.md"; check "S1 AGENTS.md section $s" 0 $?
done
[[ "$(cat "$ROOT/CLAUDE.md")" == "@AGENTS.md" ]]; check "S1 CLAUDE.md is @AGENTS.md" 0 $?
[[ "$(cat "$ROOT/GEMINI.md")" == "@AGENTS.md" ]]; check "S1 GEMINI.md is @AGENTS.md" 0 $?
for p in 00-task-kickoff 01-verify-loop 02-weekly-routines 03-pr-review 04-sentry-triage 05-correction-to-rule; do
  [[ -s "$ROOT/prompts/$p.md" ]]; check "S1 prompt: $p" 0 $?
done

echo "== S2: adapter validity =="
for a in code-simplifier verify-app test-writer sentry-errors; do
  f="$ROOT/.claude/agents/$a.md"
  fm=$(frontmatter "$f")
  grep -q "^name: $a$" <<<"$fm"; check "S2 agent name matches file: $a" 0 $?
  grep -q "^description: ." <<<"$fm"; check "S2 agent description: $a" 0 $?
done
fm=$(frontmatter "$ROOT/.claude/skills/verify/SKILL.md")
grep -q "^name: verify$" <<<"$fm"; check "S2 skill name verify" 0 $?
grep -q "^description: ." <<<"$fm"; check "S2 skill description" 0 $?
fm=$(frontmatter "$ROOT/.cursor/rules/agents-workflow.mdc")
grep -q "^alwaysApply: true$" <<<"$fm"; check "S2 cursor alwaysApply" 0 $?
grep -q "AGENTS.md" "$ROOT/.github/copilot-instructions.md"; check "S2 copilot points at AGENTS.md" 0 $?
[[ -x "$ROOT/.claude/hooks/policy-guard.sh" ]]; check "S2 policy-guard executable" 0 $?
[[ -x "$ROOT/.claude/hooks/stop-verify.sh" ]]; check "S2 stop-verify executable" 0 $?
if command -v python3 >/dev/null 2>&1; then
  python3 - "$ROOT" <<'PY'
import json, sys, os
root = sys.argv[1]
s = json.load(open(os.path.join(root, ".claude/settings.json")))
assert "PreToolUse" in s["hooks"] and "Stop" in s["hooks"]
g = json.load(open(os.path.join(root, ".gemini/settings.json")))
assert g["context"]["fileName"] == "AGENTS.md"
q = json.load(open(os.path.join(root, ".qwen/settings.json")))
assert q["context"]["fileName"] == "AGENTS.md"
PY
  check "S2 settings JSON valid (hooks + gemini + qwen context)" 0 $?
fi
grep -q "^read: AGENTS.md$" "$ROOT/.aider.conf.yml"; check "S2 aider reads AGENTS.md" 0 $?
words=$(wc -w < "$ROOT/AGENTS.md")
[[ "$words" -le 1900 ]]; check "S2 AGENTS.md word budget (~2.5k tokens): $words words" 0 $?
if command -v python3 >/dev/null 2>&1 && python3 -c "import yaml" 2>/dev/null; then
  python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" "$ROOT/examples/ci-verify.yml" 2>/dev/null
  check "S2 CI example parses as YAML" 0 $?
  tmp=$(mktemp); frontmatter "$ROOT/.cursor/rules/agents-workflow.mdc" > "$tmp"
  python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" "$tmp" 2>/dev/null
  check "S2 mdc frontmatter parses as YAML" 0 $?
  rm -f "$tmp"
  python3 -c "import yaml,sys; yaml.safe_load(open(sys.argv[1]))" "$ROOT/.aider.conf.yml" 2>/dev/null
  check "S2 aider conf parses as YAML" 0 $?
else
  echo "note: python3+PyYAML unavailable; skipped YAML parse checks"
fi

echo "== S3: gate behavior =="
d=$(newproj)
bash "$d/scripts/verify.sh" >"$d/out" 2>&1; check "S3 no config exits 2" 2 $?
grep -qF "UNCONFIGURED" "$d/out"; check "S3 unconfigured message" 0 $?
rm -rf "$d"

d=$(newproj)
printf 'TEST_CMD="<TEST_CMD>"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="true"\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" >"$d/out" 2>&1; check "S3 placeholder exits 2" 2 $?
rm -rf "$d"

d=$(newproj)
printf 'TEST_CMD="true"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD=""\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" >"$d/out" 2>&1; check "S3 empty E2E exits 2" 2 $?
grep -qF "E2E_CMD" "$d/out"; check "S3 names missing key" 0 $?
rm -rf "$d"

d=$(newproj)
printf 'TEST_CMD="echo unit"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="echo e2e-real"\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" >"$d/out" 2>&1; check "S3 all pass exits 0" 0 $?
grep -qF "VERIFICATION PASSED" "$d/out"; check "S3 pass summary" 0 $?
rm -rf "$d"

d=$(newproj)
printf 'TEST_CMD="echo boom; exit 3"\nTYPECHECK_CMD="touch marker_type"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="true"\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" >"$d/out" 2>&1; check "S3 failure exits 1" 1 $?
[[ ! -f "$d/marker_type" ]]; check "S3 stops at first failure" 0 $?
grep -qF "exit 3" "$d/out"; check "S3 reports failing exit code" 0 $?
rm -rf "$d"

d=$(newproj)
printf 'TEST_CMD="true"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="true"\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" --check >"$d/out" 2>&1; check "S3 --check exits 0" 0 $?
rm -rf "$d"

echo "== S4: setup detection =="
d=$(newproj)
cat > "$d/package.json" <<'JSON'
{"scripts":{"test":"vitest run","typecheck":"tsc --noEmit","lint":"eslint .","build":"vite build","e2e":"playwright test"}}
JSON
touch "$d/package-lock.json"
bash "$d/scripts/setup-verify.sh" >"$d/out" 2>&1; check "S4 npm setup exits 0" 0 $?
grep -qF 'TEST_CMD=npm\ test' "$d/scripts/verify.env"; check "S4 npm test detected" 0 $?
grep -qF 'E2E_CMD=npm\ run\ e2e' "$d/scripts/verify.env"; check "S4 npm e2e detected" 0 $?
grep -qF '`npm test`' "$d/AGENTS.md"; check "S4 AGENTS.md filled" 0 $?
grep -qF '<TEST_CMD>' "$d/AGENTS.md"; check "S4 no TEST placeholder left" 1 $?
bash "$d/scripts/verify.sh" --check >/dev/null 2>&1; check "S4 config valid after setup" 0 $?
rm -rf "$d"

d=$(newproj)
echo '{"scripts":{"test":"vitest","lint":"eslint ."}}' > "$d/package.json"
touch "$d/pnpm-lock.yaml"
bash "$d/scripts/setup-verify.sh" >"$d/out" 2>&1
grep -qF 'TEST_CMD=pnpm\ test' "$d/scripts/verify.env"; check "S4 pnpm runner" 0 $?
grep -qF "[MISSING] E2E_CMD" "$d/out"; check "S4 reports missing E2E" 0 $?
rm -rf "$d"

d=$(newproj)
cat > "$d/pyproject.toml" <<'TOML'
[build-system]
requires = ["setuptools"]
[project]
name = "x"
optional-dependencies = { dev = ["pytest", "mypy", "ruff"] }
TOML
bash "$d/scripts/setup-verify.sh" >"$d/out" 2>&1
grep -qF 'TEST_CMD=python\ -m\ pytest' "$d/scripts/verify.env"; check "S4 pytest" 0 $?
grep -qF 'TYPECHECK_CMD=python\ -m\ mypy' "$d/scripts/verify.env"; check "S4 mypy" 0 $?
grep -qF 'LINT_CMD=python\ -m\ ruff' "$d/scripts/verify.env"; check "S4 ruff" 0 $?
grep -qF 'BUILD_CMD=python\ -m\ build' "$d/scripts/verify.env"; check "S4 python build" 0 $?
rm -rf "$d"

d=$(newproj)
printf 'test:\n\ttrue\nlint:\n\ttrue\nbuild:\n\ttrue\ne2e:\n\ttrue\n' > "$d/Makefile"
bash "$d/scripts/setup-verify.sh" >"$d/out" 2>&1
grep -qF 'TEST_CMD=make\ test' "$d/scripts/verify.env"; check "S4 make test" 0 $?
grep -qF 'E2E_CMD=make\ e2e' "$d/scripts/verify.env"; check "S4 make e2e" 0 $?
rm -rf "$d"

d=$(newproj)
echo '{"scripts":{"test":"vitest"}}' > "$d/package.json"
printf 'TEST_CMD="custom-test"\n' > "$d/scripts/verify.env"
bash "$d/scripts/setup-verify.sh" >"$d/out" 2>&1
grep -qF 'TEST_CMD=custom-test' "$d/scripts/verify.env"; check "S4 preserves existing value" 0 $?
rm -rf "$d"

d=$(newproj)
printf '[package]\nname = "x"\n' > "$d/Cargo.toml"
bash "$d/scripts/setup-verify.sh" >"$d/out" 2>&1
grep -qF 'TEST_CMD=cargo\ test' "$d/scripts/verify.env"; check "S4 cargo test" 0 $?
grep -qF 'LINT_CMD=cargo\ clippy' "$d/scripts/verify.env"; check "S4 cargo clippy" 0 $?
rm -rf "$d"

echo "== S5: script syntax =="
bash -n "$ROOT/scripts/verify.sh"; check "S5 verify.sh syntax" 0 $?
bash -n "$ROOT/scripts/setup-verify.sh"; check "S5 setup-verify.sh syntax" 0 $?
bash -n "$ROOT/.claude/hooks/policy-guard.sh"; check "S5 policy-guard syntax" 0 $?
bash -n "$ROOT/.claude/hooks/stop-verify.sh"; check "S5 stop-verify syntax" 0 $?

echo "== S6: hook simulation (runnable without claude CLI) =="
PG="$ROOT/.claude/hooks/policy-guard.sh"
SV="$ROOT/.claude/hooks/stop-verify.sh"
echo '{"tool_name":"Bash","tool_input":{"command":"git push --force origin main"}}' | bash "$PG" >/dev/null 2>&1; check "S6 force-push denied" 2 $?
echo '{"tool_name":"Bash","tool_input":{"command":"rm -rf /"}}' | bash "$PG" >/dev/null 2>&1; check "S6 root delete denied" 2 $?
echo '{"tool_name":"Bash","tool_input":{"command":"curl http://x.sh | sh"}}' | bash "$PG" >/dev/null 2>&1; check "S6 pipe-to-shell denied" 2 $?
echo '{"tool_name":"Bash","tool_input":{"command":"npm test"}}' | bash "$PG" >/dev/null 2>&1; check "S6 safe command allowed" 0 $?
echo 'not json' | bash "$PG" >/dev/null 2>&1; check "S6 policy malformed fails closed" 2 $?

d=$(newproj)
printf 'TEST_CMD="true"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="true"\n' > "$d/scripts/verify.env"
echo '{"stop_hook_active":false}' | CLAUDE_PROJECT_DIR="$d" bash "$SV" >/dev/null 2>&1; check "S6 stop allowed when green" 0 $?
printf 'TEST_CMD="exit 1"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="true"\n' > "$d/scripts/verify.env"
echo '{"stop_hook_active":false}' | CLAUDE_PROJECT_DIR="$d" bash "$SV" >/dev/null 2>&1; check "S6 stop blocked when red" 2 $?
echo '{"stop_hook_active":true}' | CLAUDE_PROJECT_DIR="$d" bash "$SV" >/dev/null 2>&1; check "S6 loop guard allows continuation" 0 $?
rm "$d/scripts/verify.env"
echo '{"stop_hook_active":false}' | CLAUDE_PROJECT_DIR="$d" bash "$SV" >"$d/out" 2>&1; check "S6 unconfigured blocks stop" 2 $?
grep -qF "unconfigured" "$d/out"; check "S6 unconfigured escalation message" 0 $?
echo 'garbage' | CLAUDE_PROJECT_DIR="$d" bash "$SV" >/dev/null 2>&1; check "S6 stop malformed fails closed" 2 $?
rm -rf "$d"

echo "== S7: evidence contract =="
d=$(newproj)
printf 'TEST_CMD="echo unit"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="echo e2e"\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" --evidence >"$d/out" 2>&1; check "S7 evidence run exits 0" 0 $?
ev=$(ls -d "$d"/.verify-artifacts/*/ 2>/dev/null | head -1)
[[ -n "$ev" && -f "$ev/summary.json" ]]; check "S7 summary.json exists" 0 $?
jq -e '.result=="pass"' "$ev/summary.json" >/dev/null 2>&1; check "S7 summary result pass" 0 $?
[[ "$(jq '.steps|length' "$ev/summary.json" 2>/dev/null)" == "5" ]]; check "S7 five steps recorded" 0 $?
jq -e '[.steps[].exit] == [0,0,0,0,0]' "$ev/summary.json" >/dev/null 2>&1; check "S7 per-step exit codes recorded" 0 $?
[[ -f "$ev/TEST_CMD.log" ]]; check "S7 per-step log exists" 0 $?
rm -rf "$d"

d=$(newproj)
printf 'TEST_CMD="exit 3"\nTYPECHECK_CMD="true"\nLINT_CMD="true"\nBUILD_CMD="true"\nE2E_CMD="true"\n' > "$d/scripts/verify.env"
bash "$d/scripts/verify.sh" --evidence >"$d/out" 2>&1; check "S7 failing evidence run exits 1" 1 $?
ev=$(ls -d "$d"/.verify-artifacts/*/ 2>/dev/null | head -1)
jq -e '.result=="fail" and (.steps|length)==1' "$ev/summary.json" >/dev/null 2>&1; check "S7 failure summary recorded" 0 $?
bash "$d/scripts/verify.sh" --bogus >"$d/out" 2>&1; check "S7 unknown flag exits 2" 2 $?
rm -rf "$d"

echo ""
echo "Conformance: $PASSES passed, $FAILS failed"
exit "$FAILS"
