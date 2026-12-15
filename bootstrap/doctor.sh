#!/usr/bin/env bash
# doctor.sh: read-only diagnosis of the machine and (if run inside one) the current repo.
#   doctor.sh          offline checks, including a gate self-test with a fake hook call (no tokens)
#   doctor.sh --live   also asks the real Claude Code CLI (haiku, a few cents) to make a gated
#                      call, and confirms build-gate blocked it. Run this after Claude Code updates.
set -u
. "$(dirname "$0")/lib/common.sh"
LIVE=0; [ "${1:-}" = "--live" ] && LIVE=1
echo "== doctor: machine =="
echo "OS: $(uname -s 2>/dev/null || echo unknown)"
for t in git bash claude node; do have "$t" && ok "$t: $("$t" --version 2>&1 | head -1)" || warn "$t not found"; done
{ python3 -c "" >/dev/null 2>&1 || have python; } && ok "python: $(py --version 2>&1)" || warn "python not found (needed for graphify and the hook installer)"
[ -f "$CLAUDE_DIR/CLAUDE.md" ] && { grep -q 'agentic kit' "$CLAUDE_DIR/CLAUDE.md" && ok "global CLAUDE.md is the kit's" || warn "global CLAUDE.md isn't the kit's version"; } || warn "no global CLAUDE.md"
v="$(py -m graphify --version 2>/dev/null | awk '{print $2}')"
[ -n "$v" ] && ok "graphify $v$( [ "$v" != "$GRAPHIFY_VERSION" ] && echo " (kit pins $GRAPHIFY_VERSION)")" || warn "graphify not installed"
have graphify || info "graphify isn't on PATH. Agents fall back to 'python -m graphify'"
have claude && { claude plugin list 2>/dev/null | grep -q mattpocock-skills && ok "Matt Pocock's skills installed" || warn "Matt Pocock's skills missing"; }
have jq || info "jq not installed (not needed; hooks parse JSON with grep)"
left=""; for s in $V1_SKILLS; do [ -d "$CLAUDE_DIR/skills/$s" ] && left="$left $s"; done
[ -n "$left" ] && warn "v1 GSD skills still installed:$left. Run uninstall.sh --apply --v1"
if [ -d "$CLAUDE_DIR/plugins/cache/openai-codex" ] && [ -f "$CLAUDE_DIR/scripts/codex-write-fix.sh" ]; then
  bash "$CLAUDE_DIR/scripts/codex-write-fix.sh" --check >/dev/null 2>&1 && ok "codex write-sandbox patched" || warn "codex installed but unpatched: codex-executor writes will silently fail on Windows"
fi

# ---- gate self-test: does build-gate still block a multi-agent call with no READY spec? ----
echo "== doctor: gate self-test =="
GATE="$HOOK_DIR/build-gate.sh"; [ -f "$GATE" ] || GATE="$KIT_DIR/hooks/scripts/build-gate.sh"
T="$(mktemp -d)"; git -C "$T" init -q 2>/dev/null
printf '{"tool_name":"Agent","tool_input":{"subagent_type":"general-purpose","isolation":"worktree","prompt":"x"}}' \
  | CLAUDE_PROJECT_DIR="$T" bash "$GATE" >/dev/null 2>&1
[ $? -eq 2 ] && ok "build-gate blocks an ungated worktree agent (offline)" || fail "build-gate did NOT block a fake gated call"
if for_agent codex; then
  printf '{"tool_name":"spawn_agent","tool_input":{"agent_type":"worker","message":"x"}}' | CLAUDE_PROJECT_DIR="$T" bash "$GATE" >/dev/null 2>&1
  [ $? -eq 2 ] && ok "build-gate blocks an ungated Codex worker (offline)" || fail "build-gate did NOT block a fake Codex worker spawn"
  py "$KIT_DIR/bootstrap/lib/hooks.py" check "$CODEX_DIR/hooks.json" "$(native_path "$HOOK_DIR")" codex >/dev/null 2>&1 \
    && ok "Codex hooks registered. Codex runs them only once trusted: check /hooks in codex" \
    || fail "Codex hooks not registered: install.sh --apply --agent codex"
  info "--live tests Claude Code only. After a Codex update, check /hooks still lists the 4 kit hooks as trusted."
fi
if [ "$LIVE" = 1 ]; then
  if ! have claude; then warn "--live needs the claude CLI"
  else
    S="$CLAUDE_DIR/settings.json"; EXTRA=""
    if ! py "$KIT_DIR/bootstrap/lib/hooks.py" check "$S" "$(native_path "$HOOK_DIR")" >/dev/null 2>&1; then
      # Not installed: test the kit's copy through a throwaway settings file.
      EXTRA="$T/gate-settings.json"
      printf '{"hooks":{"PreToolUse":[{"matcher":"Workflow|Agent","hooks":[{"type":"command","command":"bash \\"%s\\""}]}]}}\n' "$(native_path "$GATE")" > "$EXTRA"
      info "kit hooks aren't registered here; testing the kit's build-gate via --settings"
    fi
    LOGF="$HOME/.claude/logs/agentic-kit.log"; before="$(grep -c 'BLOCK' "$LOGF" 2>/dev/null || echo 0)"
    (cd "$T" && timeout 180 claude -p --model haiku --max-turns 3 ${EXTRA:+--settings "$(native_path "$EXTRA")"} \
      "Self-test. Call the Agent tool exactly once with subagent_type \"general-purpose\", isolation \"worktree\", description \"gate probe\", prompt \"Reply OK\". Then stop." \
      >/dev/null 2>&1)
    after="$(grep -c 'BLOCK' "$LOGF" 2>/dev/null || echo 0)"
    if [ "$after" -gt "$before" ] && tail -n $((after-before)) "$LOGF" | grep -q "$(basename "$T")"; then
      ok "LIVE: Claude Code called build-gate and it blocked the call"
    else
      fail "LIVE: no block recorded. Either the model didn't make the call (re-run), or Claude Code changed its tool names / hook input and the gate no longer fires"
    fi
  fi
fi
rm -rf "$T"

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "== (not in a git repo; skipping repo checks) =="; exit 0; }
echo "== doctor: repo $ROOT =="
if [ -f "$ROOT/CLAUDE.md" ]; then
  m="$(grep -iE '^MODE:' "$ROOT/CLAUDE.md" | head -1)"; l="$(grep -iE '^LEAD:' "$ROOT/CLAUDE.md" | head -1)"
  [ -n "$m" ] && ok "$m ${l:+/ $l}" || warn "CLAUDE.md has no MODE line (run kit-init.sh)"
  echo "$m" | grep -qi team && [ -z "$(echo "$l" | sed 's/^LEAD:[[:space:]]*//')" ] && warn "team mode with no LEAD set: overrides will always be refused"
else warn "no project CLAUDE.md (run kit-init.sh)"; fi
if [ -f "$ROOT/graphify-out/graph.json" ]; then
  built="$(grep -oE '"(built_at_commit|built_from_commit|commit)"[[:space:]]*:[[:space:]]*"[0-9a-f]+' "$ROOT/graphify-out/graph.json" | head -1 | grep -oE '[0-9a-f]{7,}$')"
  head="$(git -C "$ROOT" rev-parse HEAD)"
  case "$head" in "") ;; "${built:-none}"*) ok "graph is current" ;; *) warn "graph may be stale (built ${built:-?}, HEAD ${head:0:8}); run graphify update ." ;; esac
else warn "no graphify-out/ (run kit-init.sh)"; fi
grep -qs graphify "$ROOT/.git/hooks/post-commit" && ok "graphify git hook installed" || warn "graphify git hook missing (run kit-init.sh)"
dcs="$(cd "$ROOT" && bash "$CLAUDE_DIR/scripts/docs-check.sh" --quiet 2>&1 | tail -1)"
case "$dcs" in *" 0 FAIL"*) ok "${dcs#docs-check: }" ;; "") ok "docs-check: nothing to check" ;; *) warn "$dcs (details: docs-check.sh)" ;; esac
for d in "$ROOT"/.scratch/*/; do
  [ -d "$d" ] || continue; s="$(basename "$d")"
  (cd "$ROOT" && bash "$CLAUDE_DIR/scripts/ready-check.sh" "$s" --quiet --no-write >/dev/null 2>&1) && ok "spec $s: READY" || info "spec $s: not ready"
done
[ -f "$ROOT/.scratch/overrides.log" ] && info "gate overrides logged: $(wc -l < "$ROOT/.scratch/overrides.log" | tr -d ' ')"
echo "== doctor done =="
