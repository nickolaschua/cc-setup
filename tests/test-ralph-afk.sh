#!/usr/bin/env bash
# test-ralph-afk.sh: tests the bash launcher (always) and the PowerShell one (when available).
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
L="$DIR/../scripts/ralph-afk.sh"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }

bash -n "$L" && pass "syntax: ralph-afk.sh" || bad "syntax"
# shellcheck source=/dev/null
. "$L"
limit_hit 'Claude usage limit reached. resets at 7pm' && pass "detects a limit message" || bad "limit detect"
limit_hit 'All 42 tests passed' && bad "false positive" || pass "no false positive"
[ "$(reset_epoch '{"resetsAt": 1751234567}')" = 1751234567 ] && pass "parses epoch resetsAt" || bad "epoch"
[ "$(reset_epoch 'resetsAt: 1751234567000')" = 1751234567 ] && pass "parses millisecond epoch" || bad "ms epoch"
[ -z "$(reset_epoch 'try again later')" ] && pass "unparseable reset is empty" || bad "unparseable"
[ "$(ralph_status "work
RALPH_STATUS: COMPLETE")" = COMPLETE ] && pass "parses COMPLETE" || bad "status"
[ -z "$(ralph_status 'nothing')" ] && pass "missing sentinel is empty" || bad "missing sentinel"

# Integration: the stub hits the limit once (reset 2 s away), then completes.
T="$(mktemp -d)"; git -C "$T" init -q; mkdir -p "$T/.scratch/demo"
git -C "$T" -c user.name=t -c user.email=t@t commit -q --allow-empty -m init
printf 'echo READY; exit 0\n' > "$T/ready-ok.sh"; printf "echo 'FAIL  stale'; exit 1\n" > "$T/ready-no.sh"
cat > "$T/claude" <<EOF
#!/usr/bin/env bash
if [ ! -f "$T/calls" ]; then touch "$T/calls"; echo "Claude usage limit reached. resetsAt: \$(( \$(date +%s) + 2 ))"; exit 1; fi
echo "RALPH_STATUS: COMPLETE"
EOF
chmod +x "$T/claude"
printf '.scratch/demo/ralph.log\nready-*.sh\nclaude\ncalls\n' > "$T/.git/info/exclude"
bash "$L" --project "$T" --slug demo --ready-check "$T/ready-ok.sh" --claude "$T/claude" --skip-guard-check --grace 1 --max-iterations 3 >/dev/null 2>&1; rc=$?
log="$(cat "$T/.scratch/demo/ralph.log" 2>/dev/null)"
[ $rc -eq 0 ] && pass "integration: exits 0 on COMPLETE" || bad "integration exit $rc"
echo "$log" | grep -q "LIMIT HIT" && echo "$log" | grep -q "relaunching iteration 1" && pass "integration: sleeps through the limit and reruns" || bad "limit flow"
rm -f "$T/calls"
bash "$L" --project "$T" --slug demo --ready-check "$T/ready-no.sh" --claude "$T/claude" --skip-guard-check >/dev/null 2>&1
[ $? -eq 2 ] && [ ! -f "$T/calls" ] && pass "refuses a NOT READY spec without calling claude" || bad "not-ready refusal"
bash "$L" --project "$T" --claude "$T/claude" --skip-guard-check >/dev/null 2>&1
[ $? -eq 2 ] && pass "refuses without --slug" || bad "no slug"
# Codex: the same loop through 'codex exec' (prompt on stdin), against a stub.
cat > "$T/codex" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$T/codex-args"; cat > "$T/codex-stdin"; echo "afk=\$AGENTIC_KIT_AFK" > "$T/codex-env"
if [ ! -f "$T/calls" ]; then touch "$T/calls"; echo "You've hit your usage limit. resetsAt: \$(( \$(date +%s) + 2 ))"; exit 1; fi
echo "RALPH_STATUS: COMPLETE"
EOF
chmod +x "$T/codex"; printf 'codex\ncodex-*\n' >> "$T/.git/info/exclude"; rm -f "$T/calls" "$T/.scratch/demo/ralph.log"
bash "$L" --project "$T" --slug demo --agent codex --cli "$T/codex" --ready-check "$T/ready-ok.sh" --skip-guard-check --grace 1 --max-iterations 3 >/dev/null 2>&1; rc=$?
[ $rc -eq 0 ] && grep -q "LIMIT HIT" "$T/.scratch/demo/ralph.log" && pass "codex: limit, rerun, COMPLETE" || bad "codex integration exit $rc"
head -1 "$T/codex-args" | grep -q '^exec ' && head -1 "$T/codex-args" | grep -q -- '--sandbox workspace-write' && head -1 "$T/codex-args" | grep -qE ' -$' \
  && grep -q 'RALPH_STATUS' "$T/codex-stdin" && grep -q 'afk=1' "$T/codex-env" && pass "codex: runs 'codex exec --sandbox workspace-write -' with the prompt on stdin, AGENTIC_KIT_AFK=1" || bad "codex args: $(head -1 "$T/codex-args")"
out="$(HOME="$T" CODEX_HOME="$T/nocodex" bash "$L" --project "$T" --slug demo --agent codex --cli "$T/codex" --ready-check "$T/ready-ok.sh" 2>&1)"
[ $? -eq 2 ] && echo "$out" | grep -q "hooks.json" && pass "codex: refuses to run unattended without the guard in ~/.codex/hooks.json" || bad "codex guard preflight: $out"
rm -rf "$T"

PS=""
command -v pwsh >/dev/null 2>&1 && PS=pwsh
[ -z "$PS" ] && command -v powershell.exe >/dev/null 2>&1 && PS=powershell.exe
if [ -n "$PS" ]; then "$PS" -NoProfile -ExecutionPolicy Bypass -File "$DIR/test-ralph-afk.ps1" | grep -E '^(ok|FAIL|===)' || STATUS=1
else echo "SKIP ralph-afk.ps1 tests (no PowerShell)"; fi
exit $STATUS
