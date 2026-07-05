#!/usr/bin/env bash
# graphify-budget-guard.sh — PreToolUse(Bash) guard enforcing GRAPHIFY_BUDGET_CONTRACT.
# Blocks full graphify builds unless an approval marker file exists.
# Approve one run: touch .graphify-approved (consumed by the run).
LOG="$HOME/.claude/logs/gsd-kit-hooks.log"
mkdir -p "$(dirname "$LOG")"

input=$(cat)
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
else
  cmd="$input"
fi
[ -z "$cmd" ] && exit 0

# Match graphify build/extract invocations; queries and report reads stay free.
if printf '%s' "$cmd" | grep -Eiq 'graphify +(build|extract|ingest|run|all)|graphify\.py'; then
  if [ -f ".graphify-approved" ]; then
    rm -f ".graphify-approved"
    echo "$(date '+%F %T') GRAPHIFY: approved run consumed marker: $cmd" >> "$LOG"
    exit 0
  fi
  echo "$(date '+%F %T') GRAPHIFY-BLOCKED: $cmd" >> "$LOG"
  echo "Blocked: full graphify runs are manual + milestone-gated (GRAPHIFY_BUDGET_CONTRACT). If the user approved this run, create the marker: touch .graphify-approved — then retry." >&2
  exit 2
fi
exit 0
