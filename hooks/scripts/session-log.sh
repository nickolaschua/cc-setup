#!/usr/bin/env bash
# session-log.sh: Stop hook. Appends one line per turn to a local run log (timestamps and cwd
# only, no content, so it's secret-safe), and WARNS (never blocks) when the branch's diff is
# big but no spec is READY: a tripwire for big work done without the gate (D20). It warns
# again only when the diff has doubled since the last warning.
#   AGENTIC_KIT_BIG_FILES (default 10) and AGENTIC_KIT_BIG_LINES (default 400) set "big".
LOG="$HOME/.claude/logs/agentic-kit-sessions.log"
STATE="$HOME/.claude/logs/agentic-kit-bigdiff"
mkdir -p "$(dirname "$LOG")"
echo "$(date '+%F %T') turn-complete cwd=$PWD" >> "$LOG"

cd "${CLAUDE_PROJECT_DIR:-$PWD}" 2>/dev/null || exit 0
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || exit 0
cd "$ROOT"
ls .scratch/*/READY >/dev/null 2>&1 && exit 0
base=""
for r in origin/HEAD origin/main origin/master main master; do
  git rev-parse -q --verify "$r^{commit}" >/dev/null 2>&1 || continue
  [ "$(git rev-parse HEAD)" = "$(git rev-parse "$r")" ] && { base="$r"; break; }
  base="$(git merge-base HEAD "$r" 2>/dev/null)" && break
done
[ -n "$base" ] || exit 0
stat="$(MSYS_NO_PATHCONV=1 git diff --shortstat "$base" -- . ':(exclude).scratch' ':(exclude)graphify-out' 2>/dev/null)"
files="$(printf '%s' "$stat" | grep -oE '[0-9]+ file' | grep -oE '[0-9]+')"; files="${files:-0}"
lines=$(( $(printf '%s' "$stat" | grep -oE '[0-9]+ insertion' | grep -oE '[0-9]+' || echo 0) + $(printf '%s' "$stat" | grep -oE '[0-9]+ deletion' | grep -oE '[0-9]+' || echo 0) ))
[ "$files" -gt "${AGENTIC_KIT_BIG_FILES:-10}" ] || [ "$lines" -gt "${AGENTIC_KIT_BIG_LINES:-400}" ] || exit 0
key="$ROOT|$(git rev-parse --abbrev-ref HEAD)"
last="$(grep -F "$key|" "$STATE" 2>/dev/null | tail -1 | awk -F'|' '{print $NF}')"
[ -n "$last" ] && [ "$files" -lt $(( last * 2 )) ] && exit 0
echo "$key|$files" >> "$STATE"
printf '{"systemMessage": "size check: this branch changes %s files (%s lines) and no spec is READY. If this is big work (more than one agent or context window), run the readiness-gate skill; if it is still one small change, carry on."}\n' "$files" "$lines"
exit 0
