#!/usr/bin/env bash
# Hook scripts: syntax + behavior smoke tests (warn/block/queue logic).
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
H="$KIT/hooks/scripts"
STATUS=0

for s in "$H"/*.sh; do
  bash -n "$s" && echo "syntax ok: $(basename "$s")" || { echo "SYNTAX FAIL: $s"; STATUS=1; }
done

if command -v jq >/dev/null 2>&1; then
  # dangerous-command-guard: warn mode must exit 0 and print a warning
  out=$(printf '{"tool_input":{"command":"git reset --hard HEAD~3"}}' | bash "$H/dangerous-command-guard.sh"); rc=$?
  [ $rc -eq 0 ] && printf '%s' "$out" | grep -q WARNING && echo "guard warns on destructive git" || { echo "FAIL: guard warn behavior"; STATUS=1; }
  # benign command: silent pass
  out=$(printf '{"tool_input":{"command":"git status"}}' | bash "$H/dangerous-command-guard.sh"); rc=$?
  [ $rc -eq 0 ] && [ -z "$out" ] && echo "guard silent on benign command" || { echo "FAIL: guard false positive"; STATUS=1; }
  # graphify guard blocks builds (exit 2) without approval marker
  TMP="$(mktemp -d)"; ( cd "$TMP" && printf '{"tool_input":{"command":"graphify build ."}}' | bash "$H/graphify-budget-guard.sh" >/dev/null 2>&1 ); rc=$?
  [ $rc -eq 2 ] && echo "graphify guard blocks unapproved build" || { echo "FAIL: graphify guard rc=$rc"; STATUS=1; }
  # with marker: allows and consumes
  ( cd "$TMP" && touch .graphify-approved && printf '{"tool_input":{"command":"graphify build ."}}' | bash "$H/graphify-budget-guard.sh" >/dev/null 2>&1 ); rc=$?
  [ $rc -eq 0 ] && [ ! -f "$TMP/.graphify-approved" ] && echo "graphify guard honors + consumes approval" || { echo "FAIL: graphify approval flow"; STATUS=1; }
  rm -rf "$TMP"
else
  echo "jq absent — skipped behavior tests (syntax-only)"
fi
exit $STATUS
