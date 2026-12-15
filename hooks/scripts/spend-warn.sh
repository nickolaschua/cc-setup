#!/usr/bin/env bash
# spend-warn.sh: PreToolUse hook on Agent|Workflow (Codex: spawn_agent). It WARNS and never blocks (always exits 0).
# It warns on:
#  - more than 4 agent spawns in this session in the last 15 minutes
#  - an Explore/lookup agent asked to run on a top-tier model (opus/fable)
#  - more than 4 git worktrees, i.e. more parallel work than one person can review
# The warning goes to the person via {"systemMessage": ...}.
set -u
input="$(cat)"
LIMIT="${AGENTIC_KIT_WIP_LIMIT:-4}"
STATE="$HOME/.claude/logs/agentic-kit-spawns"
msgs=""
add() { msgs="${msgs:+$msgs | }$1"; }

sid="$(printf '%s' "$input" | grep -oE '"session_id"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"
sid="${sid:-unknown}"; sid="$(printf '%s' "$sid" | tr -cd 'A-Za-z0-9_-')"
now="$(date +%s)"
mkdir -p "$STATE"
f="$STATE/$sid"
echo "$now" >> "$f"
recent="$(awk -v n="$now" '$1 > n-900' "$f" | wc -l | tr -d ' ')"
awk -v n="$now" '$1 > n-3600' "$f" > "$f.tmp" 2>/dev/null && mv "$f.tmp" "$f"
[ "$recent" -gt "$LIMIT" ] && add "$recent agents spawned in 15 min (limit $LIMIT). Can you review all of it? Batch or wait."

if printf '%s' "$input" | grep -qE '"(subagent_type|agent_type)"[[:space:]]*:[[:space:]]*"(Explore|explore|explorer|claude-code-guide|web-fetch)"' \
  && printf '%s' "$input" | grep -qiE '"model"[[:space:]]*:[[:space:]]*"(opus|fable)'; then
  add "a lookup agent is set to a top-tier model. Use haiku or sonnet for search and reading."
fi

cd "${CLAUDE_PROJECT_DIR:-$PWD}" 2>/dev/null && git rev-parse --git-dir >/dev/null 2>&1 && {
  wt=$(( $(git worktree list 2>/dev/null | wc -l) - 1 ))
  [ "$wt" -gt "$LIMIT" ] && add "$wt worktrees open (limit $LIMIT). Merge or clean up before starting more."
}

[ -n "$msgs" ] && printf '{"systemMessage": "spend/WIP warning: %s"}\n' "$(printf '%s' "$msgs" | tr -d '"\\')"
exit 0
