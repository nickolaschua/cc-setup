#!/usr/bin/env bash
# test-hooks.sh: syntax + behaviour tests for every hook. No jq needed.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
H="$KIT/hooks/scripts"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }

for s in "$H"/*.sh; do bash -n "$s" && pass "syntax: $(basename "$s")" || bad "syntax: $s"; done

export HOME="$(mktemp -d)"
export AGENTIC_KIT_SCRIPTS="$KIT/scripts"

# --- dangerous-command-guard (warn mode) ---
out=$(printf '{"tool_input":{"command":"git reset --hard HEAD~3"}}' | bash "$H/dangerous-command-guard.sh"); rc=$?
[ $rc -eq 0 ] && echo "$out" | grep -q WARNING && pass "guard warns on destructive git" || bad "guard warn"
out=$(printf '{"tool_input":{"command":"git status"}}' | bash "$H/dangerous-command-guard.sh"); rc=$?
[ $rc -eq 0 ] && [ -z "$out" ] && pass "guard silent on benign command" || bad "guard false positive"

# --- guard: no-touch zones from the project CLAUDE.md (warn interactively, block when AFK) ---
Z="$(mktemp -d)"; git -C "$Z" init -q; printf '# App\n\n## No-touch zones\n- Contracts: `src/contracts/`\n- Generated code: `<path>`\n\n## Invariants\n- `src/free/`\n' > "$Z/CLAUDE.md"
ng() { printf '%s' "$1" | CLAUDE_PROJECT_DIR="$Z" bash "$H/dangerous-command-guard.sh" 2>"$HOME/err"; }
ZN="$(cd "$Z" && git rev-parse --show-toplevel)"
out="$(ng "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$ZN/src/contracts/todo.ts\",\"old_string\":\"a\"}}")"; rc=$?
[ $rc -eq 0 ] && echo "$out" | grep -q "no-touch zone" && pass "guard warns on an edit in a no-touch zone" || bad "no-touch warn: rc=$rc $out"
out="$(ng "{\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$ZN/src/free/a.ts\",\"content\":\"git reset --hard\"}}")"
[ -z "$out" ] && pass "guard: edits elsewhere are silent (and file content isn't read as a command)" || bad "no-touch false positive: $out"
AGENTIC_KIT_AFK=1 ng "{\"tool_name\":\"Edit\",\"tool_input\":{\"file_path\":\"$ZN/src/contracts/todo.ts\"}}" >/dev/null
[ $? -eq 2 ] && grep -q "ticket.sh block" "$HOME/err" && pass "guard blocks a no-touch edit in an unattended run, naming the fix" || bad "no-touch afk block"
AGENTIC_KIT_AFK=1 ng '{"tool_name":"apply_patch","tool_input":{"command":"*** Begin Patch\n*** Update File: src/contracts/todo.ts\n@@\n-a\n+b\n*** End Patch"}}' >/dev/null
[ $? -eq 2 ] && pass "codex: guard reads apply_patch file headers" || bad "codex apply_patch no-touch"
rm -rf "$Z"

# --- build-gate ---
R="$(mktemp -d)"
git -C "$R" init -q -b main; git -C "$R" config core.autocrlf false
git -C "$R" config user.email t@t; git -C "$R" config user.name alice
echo x > "$R/a"; git -C "$R" add -A; git -C "$R" commit -qm init; SHA="$(git -C "$R" rev-parse --short HEAD)"
cp -r "$KIT/tests/fixtures/app/." "$R/"; mkdir -p "$R/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$R/.scratch/due-dates"
mkdir -p "$R/.scratch/due-dates/cold-read"  # git keeps no empty dirs, so the fixture can't carry it
sed -i.bak "s/CONTRACT_SHA/$SHA/" "$R/.scratch/due-dates/spec.md"; rm -f "$R/.scratch/due-dates/spec.md.bak"
for nn in 01 02; do
  t="$(ls "$R/.scratch/due-dates/issues/$nn"-*.md)"
  printf 'verdict: pass\nticket-sha256: %s\n' "$(bash "$KIT/scripts/ready-check.sh" --hash "$t")" > "$R/.scratch/due-dates/cold-read/$nn.md"
done
export CLAUDE_PROJECT_DIR="$R"
gate() { printf '%s' "$1" | bash "$H/build-gate.sh" 2>"$HOME/err"; }

gate '{"tool_name":"Agent","tool_input":{"subagent_type":"Explore","prompt":"find the auth code"}}'
[ $? -eq 0 ] && pass "research agents are not gated" || bad "research agent was gated"
gate '{"tool_name":"Bash","tool_input":{"command":"ls"}}'
[ $? -eq 0 ] && pass "other tools are not gated" || bad "other tool gated"
gate '{"tool_name":"Workflow","tool_input":{"script":"build everything"}}'
[ $? -eq 2 ] && grep -q "doesn't name a READY spec" "$HOME/err" && pass "workflow with no spec is blocked, with a fix" || bad "workflow without spec"
gate '{"tool_name":"Workflow","tool_input":{"script":"...","args":{"slug":"due-dates"}}}'
[ $? -eq 0 ] && pass "workflow naming a READY spec (args.slug) passes" || { bad "ready workflow"; cat "$HOME/err"; }
gate '{"tool_name":"Agent","tool_input":{"subagent_type":"general-purpose","isolation":"worktree","prompt":"implement .scratch/due-dates/issues/01"}}'
[ $? -eq 0 ] && pass "worktree implementer on a READY spec passes" || { bad "ready implementer"; cat "$HOME/err"; }
# Codex: spawn_agent (tool_name on stdin; "Agent" is only a matcher alias). No worktree flag
# exists there, so agent_type worker/ralph marks a builder; explorer and default never gate.
gate '{"tool_name":"spawn_agent","tool_input":{"agent_type":"explorer","message":"find the auth code"}}'
[ $? -eq 0 ] && pass "codex: explorer spawns are not gated" || bad "codex explorer gated"
gate '{"tool_name":"spawn_agent","tool_input":{"message":"summarise the README"}}'
[ $? -eq 0 ] && pass "codex: default spawns are not gated" || bad "codex default gated"
gate '{"tool_name":"spawn_agent","tool_input":{"agent_type":"worker","message":"implement the feature"}}'
[ $? -eq 2 ] && grep -q "doesn't name a READY spec" "$HOME/err" && pass "codex: a worker with no spec is blocked, with a fix" || bad "codex worker without spec"
gate '{"tool_name":"spawn_agent","tool_input":{"agent_type":"worker","message":"implement .scratch/due-dates/issues/01"}}'
[ $? -eq 0 ] && pass "codex: a worker on a READY spec passes" || { bad "codex ready worker"; cat "$HOME/err"; }
gate '{"tool_name":"spawn_agent","tool_input":{"agent_type": "ralph","message":"run it"}}'
[ $? -eq 2 ] && pass "codex: a ralph spawn is gated" || bad "codex ralph not gated"
sed -i.bak 's/returns 400/returns 422/' "$R/.scratch/due-dates/issues/01-set-due-date.md"
gate '{"tool_name":"Agent","tool_input":{"subagent_type":"ralph","prompt":"run .scratch/due-dates"}}'
[ $? -eq 2 ] && grep -q "NOT READY" "$HOME/err" && grep -q "stale" "$HOME/err" && pass "ralph on a stale spec is blocked, naming the failure" || { bad "stale spec"; cat "$HOME/err"; }
gate '{"tool_name":"Agent","tool_input":{"subagent_type":"ralph","prompt":"GATE_OVERRIDE: x"}}'
[ $? -eq 2 ] && grep -q "real reason" "$HOME/err" && pass "a too-short override reason is refused" || bad "short override"
gate '{"tool_name":"Agent","tool_input":{"subagent_type":"ralph","prompt":"GATE_OVERRIDE: demo in 20 minutes, throwaway spike"}}'
[ $? -eq 0 ] && grep -q "OVERRIDE by alice" "$R/.scratch/overrides.log" && grep -q "OVERRIDE" "$HOME/.claude/logs/agentic-kit.log" \
  && pass "solo override allowed and logged to repo + user log" || bad "solo override"
printf 'MODE: team\nLEAD: bob\n' > "$R/CLAUDE.md"
gate '{"tool_name":"Workflow","tool_input":{"script":"GATE_OVERRIDE: demo in 20 minutes, throwaway spike"}}'
[ $? -eq 2 ] && grep -q "only the lead (bob)" "$HOME/err" && pass "team mode: non-lead override refused" || bad "team non-lead override"
git -C "$R" config user.name Bob
gate '{"tool_name":"Workflow","tool_input":{"script":"GATE_OVERRIDE: demo in 20 minutes, throwaway spike"}}'
[ $? -eq 0 ] && pass "team mode: lead override allowed (name match ignores case)" || bad "team lead override"
rm -rf "$R"

# --- session-log (Stop): warns once when a branch's diff is big and no spec is READY ---
B="$(mktemp -d)"; git -C "$B" init -q -b main; git -C "$B" config user.name t; git -C "$B" config user.email t@t
echo x > "$B/a"; git -C "$B" add -A; git -C "$B" commit -qm init; git -C "$B" switch -qc feat
sl() { (cd "$B" && printf '{"hook_event_name":"Stop"}' | CLAUDE_PROJECT_DIR="$B" bash "$H/session-log.sh" 2>/dev/null); }
for i in 1 2 3; do echo "$i" > "$B/f$i"; done
out="$(sl)"; [ -z "$out" ] && pass "session-log: a small diff is silent" || bad "small diff warned: $out"
for i in $(seq 4 12); do echo "$i" > "$B/f$i"; done; git -C "$B" add -A; git -C "$B" commit -qm big
out="$(sl)"; echo "$out" | grep -q '"systemMessage"' && echo "$out" | grep -q '12 files' && echo "$out" | grep -q 'readiness-gate' \
  && pass "session-log: a big diff with no READY spec warns (12 files), naming the gate" || bad "big diff: $out"
out="$(sl)"; [ -z "$out" ] && pass "session-log: warns once, not every turn" || bad "nagged: $out"
mkdir -p "$B/.scratch/x"; touch "$B/.scratch/x/READY"; for i in $(seq 13 30); do echo "$i" > "$B/f$i"; done
out="$(sl)"; [ -z "$out" ] && pass "session-log: silent when a spec is READY" || bad "warned despite READY: $out"
rm -rf "$B"

# --- spend-warn ---
R="$(mktemp -d)"; git -C "$R" init -q; export CLAUDE_PROJECT_DIR="$R"
ev='{"session_id":"s1","tool_name":"Agent","tool_input":{"subagent_type":"general-purpose"}}'
for i in 1 2 3 4; do out=$(printf '%s' "$ev" | bash "$H/spend-warn.sh"); done
[ -z "$out" ] && pass "4 spawns: no warning" || bad "warned too early: $out"
out=$(printf '%s' "$ev" | bash "$H/spend-warn.sh"); rc=$?
[ $rc -eq 0 ] && echo "$out" | grep -q '"systemMessage"' && echo "$out" | grep -q "5 agents" && pass "5th spawn warns, never blocks" || bad "spawn warn: $out"
out=$(printf '{"session_id":"s2","tool_name":"Agent","tool_input":{"subagent_type":"Explore","model":"opus"}}' | bash "$H/spend-warn.sh")
echo "$out" | grep -q "lookup agent" && pass "warns on top-tier model for lookups" || bad "lookup model warn"
out=$(printf '{"session_id":"s3","tool_name":"Agent","tool_input":{"subagent_type":"Explore","model":"haiku"}}' | bash "$H/spend-warn.sh")
[ -z "$out" ] && pass "cheap lookup agent: silent" || bad "false warning: $out"
out=$(printf '{"session_id":"s4","tool_name":"spawn_agent","tool_input":{"agent_type":"explorer","model":"opus"}}' | bash "$H/spend-warn.sh")
echo "$out" | grep -q "lookup agent" && pass "codex: warns on a top-tier model for an explorer" || bad "codex lookup model warn"
grep -q " BLOCK " "$HOME/.claude/logs/agentic-kit.log" 2>/dev/null && pass "build-gate logs its blocks (doctor --live relies on this)" || bad "no BLOCK lines logged"
rm -rf "$R" "$HOME"
exit $STATUS
