#!/usr/bin/env bash
# build-gate.sh: PreToolUse hook on Workflow|Agent. It enforces the readiness gate.
#
# Gated:      every Workflow run; Agent spawns of subagent_type "ralph" or with
#             isolation "worktree" (by kit convention, implementers run in worktrees).
#             Codex: spawn_agent with agent_type "worker" or "ralph". Codex has no
#             per-agent worktree flag, so the agent type marks a builder (D19).
# Not gated:  research, explore and other agents.
# Pass:       the call names .scratch/<slug> (or "slug": "<slug>") and
#             ready-check.sh <slug> succeeds.
# Override:   the call contains "GATE_OVERRIDE: <reason>" (10+ chars). The override
#             is logged. In team mode only the LEAD from CLAUDE.md may override.
# Block:      exit 2, with the reason and the fix on stderr (Claude reads it).
# No jq needed: it greps the raw hook JSON.
set -u
input="$(cat)"
SCRIPTS="${AGENTIC_KIT_SCRIPTS:-$HOME/.claude/scripts}"
PROJ="${CLAUDE_PROJECT_DIR:-$PWD}"
LOG="$HOME/.claude/logs/agentic-kit.log"

tool="$(printf '%s' "$input" | grep -oE '"tool_name"[[:space:]]*:[[:space:]]*"[^"]+"' | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"
case "$tool" in
  Workflow) ;;
  Agent)
    printf '%s' "$input" | grep -qE '"subagent_type"[[:space:]]*:[[:space:]]*"ralph"|"isolation"[[:space:]]*:[[:space:]]*"worktree"' || exit 0 ;;
  spawn_agent)
    printf '%s' "$input" | grep -qE '"agent_type"[[:space:]]*:[[:space:]]*"(worker|ralph)"' || exit 0 ;;
  *) exit 0 ;;
esac

cd "$PROJ" 2>/dev/null || exit 0
git rev-parse --git-dir >/dev/null 2>&1 || exit 0   # not a repo, nothing to gate
ROOT="$(git rev-parse --show-toplevel)"
logblock() { mkdir -p "$(dirname "$LOG")"; echo "$(date '+%F %T') BLOCK $tool in $ROOT: $1" >> "$LOG"; }

# --- override ---
reason="$(printf '%s' "$input" | grep -oE 'GATE_OVERRIDE:[^"\\]*' | head -1 | sed -E 's/^GATE_OVERRIDE:[[:space:]]*//; s/[[:space:]]+$//')"
if [ -n "$reason" ]; then
  if [ "${#reason}" -lt 10 ]; then
    echo "build-gate: GATE_OVERRIDE needs a real reason. fix: write 10+ characters, e.g. 'GATE_OVERRIDE: demo in 20 min, throwaway spike'." >&2
    exit 2
  fi
  who="$(git config user.name 2>/dev/null || echo unknown)"
  mode="$(grep -iE '^MODE:' "$ROOT/CLAUDE.md" 2>/dev/null | head -1 | sed -E 's/^[^:]+:[[:space:]]*//' | tr -d '\r ' | tr 'A-Z' 'a-z')"
  if [ "$mode" = team ]; then
    lead="$(grep -iE '^LEAD:' "$ROOT/CLAUDE.md" | head -1 | sed -E 's/^[^:]+:[[:space:]]*//; s/[[:space:]]+$//' | tr -d '\r')"
    if [ -z "$lead" ] || [ "$(echo "$who" | tr 'A-Z' 'a-z')" != "$(echo "$lead" | tr 'A-Z' 'a-z')" ]; then
      echo "build-gate: team mode, so only the lead (${lead:-none set in CLAUDE.md}) can override the gate. You are '$who'. fix: ask the lead, or get the spec READY with the readiness-gate skill." >&2
      exit 2
    fi
  fi
  line="$(date '+%F %T') OVERRIDE by $who ($tool) in $ROOT: $reason"
  mkdir -p "$(dirname "$LOG")" "$ROOT/.scratch"
  echo "$line" >> "$LOG"; echo "$line" >> "$ROOT/.scratch/overrides.log"
  exit 0
fi

# --- find the spec ---
slug="$(printf '%s' "$input" | grep -oE '\.scratch[/\\]+[A-Za-z0-9._-]+' | head -1 | sed -E 's/^\.scratch[\/\\]+//')"
[ -z "$slug" ] && slug="$(printf '%s' "$input" | grep -oE '"slug"[[:space:]]*:[[:space:]]*"[A-Za-z0-9._-]+"' | head -1 | sed -E 's/.*"([^"]+)"$/\1/')"
if [ -z "$slug" ]; then
  cat >&2 <<EOF
build-gate: this $tool call starts a multi-agent build, but it doesn't name a READY spec.
Fix: run the readiness-gate skill, then name the spec in the call (".scratch/<slug>",
or args {"slug": "<slug>"}). If this isn't a build (research or a one-off), add
"GATE_OVERRIDE: <reason>".
EOF
  logblock "no spec named"
  exit 2
fi

if out="$(bash "$SCRIPTS/ready-check.sh" "$slug" --quiet --no-write 2>&1)"; then
  exit 0
fi
{
  echo "build-gate: spec '$slug' is NOT READY, so this $tool call is blocked."
  echo "$out" | grep -E '^(FAIL|      fix:)' | head -12
  echo "Fix these (the readiness-gate skill walks through them), or add GATE_OVERRIDE: <reason>."
} >&2
logblock "spec $slug not ready"
exit 2
