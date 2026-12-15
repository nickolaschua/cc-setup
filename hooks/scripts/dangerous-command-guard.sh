#!/usr/bin/env bash
# dangerous-command-guard.sh: PreToolUse guard, on Bash and on file edits.
# - Bash: a destructive command pattern. MODE=warn prints a warning (exit 0); MODE=block
#   denies the call (exit 2).
# - Edit/Write/MultiEdit/NotebookEdit (Claude) and apply_patch (Codex): a file under a path
#   listed in the project CLAUDE.md's '## No-touch zones' (in backticks). It warns, and it
#   BLOCKS when AGENTIC_KIT_AFK=1 (set by the Ralph launchers), because nobody is there to ask.
# Reads the hook JSON from stdin (Claude Code and Codex share the shape). No jq needed.
MODE="warn"
LOG="$HOME/.claude/logs/agentic-kit.log"
mkdir -p "$(dirname "$LOG")"

input=$(cat)
tool="$(printf '%s' "$input" | grep -oE '"tool_name"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"

case "$tool" in
Edit|Write|MultiEdit|NotebookEdit|apply_patch)
  ROOT="$(cd "${CLAUDE_PROJECT_DIR:-$PWD}" 2>/dev/null && git rev-parse --show-toplevel 2>/dev/null)" || exit 0
  [ -f "$ROOT/CLAUDE.md" ] || exit 0
  zones="$(tr -d '\r' < "$ROOT/CLAUDE.md" | awk '/^## /{z=($0 ~ /^## No-touch zones/); next} z' \
    | grep -oE '`[^`<>*]+`' | tr -d '`')"
  [ -n "$zones" ] || exit 0
  # Paths: Claude's file_path / notebook_path, or the file headers in a Codex patch.
  paths="$(printf '%s' "$input" | grep -oE '"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"[^"]+"' | sed -E 's/.*"([^"]+)"$/\1/'
           printf '%s' "$input" | grep -oE '\*\*\* (Update|Add|Delete) File: [^\\"]+' | sed -E 's/^\*\*\* [A-Za-z]+ File: //')"
  rootfw="$(printf '%s' "$ROOT" | sed 's#\\#/#g')"
  hit=""
  while IFS= read -r p; do
    [ -n "$p" ] || continue
    rel="$(printf '%s' "$p" | sed 's#\\\\#/#g; s#\\#/#g')"
    case "$rel" in "$rootfw"/*) rel="${rel#"$rootfw"/}" ;; /*|?:/*) rel="$(printf '%s' "$rel" | sed -E 's#^/([a-zA-Z])/#\1:/#')"; rel="${rel#"$rootfw"/}" ;; esac
    while IFS= read -r z; do
      z="${z#./}"; [ -n "$z" ] || continue
      case "$rel" in "$z"|"${z%/}"/*) hit="$rel (no-touch zone: $z)"; break 2 ;; esac
    done <<< "$zones"
  done <<< "$paths"
  [ -n "$hit" ] || exit 0
  echo "$(date '+%F %T') GUARD(no-touch${AGENTIC_KIT_AFK:+, afk}): $hit" >> "$LOG"
  if [ "${AGENTIC_KIT_AFK:-0}" = 1 ]; then
    echo "Blocked by dangerous-command-guard: $hit is a no-touch zone and this is an unattended run. fix: stop and mark the ticket blocked (ticket.sh block <slug> <NN> --note \"needs a change in $hit\")." >&2
    exit 2
  fi
  echo "WARNING (dangerous-command-guard): $hit is a no-touch zone in CLAUDE.md. Stop and ask before changing it."
  exit 0 ;;
""|Bash) ;;
*) exit 0 ;;
esac

# Bash: extract the command string without requiring jq (fallback to raw input).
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
    echo "Blocked by dangerous-command-guard: matches a destructive pattern. fix: get the person's explicit approval first, or use a safer command." >&2
    exit 2
  fi
  echo "WARNING (dangerous-command-guard): this command matches a destructive pattern. Confirm it is explicitly approved."
fi
exit 0
