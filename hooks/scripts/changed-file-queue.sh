#!/usr/bin/env bash
# changed-file-queue.sh — PostToolUse(Edit|Write). Queues changed paths into
# .graphify-queue (dedup'd) so a milestone-time decision can judge whether a
# graph refresh is warranted. Never triggers any processing itself.
input=$(cat)
if command -v jq >/dev/null 2>&1; then
  f=$(printf '%s' "$input" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
else
  f=""
fi
[ -z "$f" ] && exit 0
q=".graphify-queue"
grep -qxF "$f" "$q" 2>/dev/null || echo "$f" >> "$q"
exit 0
