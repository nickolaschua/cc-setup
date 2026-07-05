#!/usr/bin/env bash
# dangerous-command-guard.sh — PreToolUse(Bash) guard.
# MODE=warn prints a warning (exit 0). MODE=block denies the call (exit 2).
# Reads Claude Code hook JSON from stdin; inspects .tool_input.command.
MODE="warn"
LOG="$HOME/.claude/logs/gsd-kit-hooks.log"
mkdir -p "$(dirname "$LOG")"

input=$(cat)
# Extract the command string without requiring jq (fallback to raw input).
if command -v jq >/dev/null 2>&1; then
  cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // empty' 2>/dev/null)
else
  cmd="$input"
fi
[ -z "$cmd" ] && exit 0

patterns='rm -rf /|rm -rf ~|git reset --hard|git clean -fd|git push --force|git push -f |chmod -R 777|mkfs|:\(\)\{ :\|:& \};:'
if printf '%s' "$cmd" | grep -Eq "$patterns"; then
  echo "$(date '+%F %T') GUARD($MODE): $cmd" >> "$LOG"
  if [ "$MODE" = "block" ]; then
    echo "Blocked by dangerous-command-guard: matches destructive pattern. Get explicit user approval." >&2
    exit 2
  fi
  echo "WARNING (dangerous-command-guard): this command matches a destructive pattern. Confirm it is explicitly approved."
fi
exit 0
