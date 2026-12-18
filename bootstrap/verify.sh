#!/usr/bin/env bash
# verify.sh: read-only check that the kit is installed and working. Exits 1 on any FAIL.
set -u
. "$(dirname "$0")/lib/common.sh"
STATUS=0
bad() { fail "$*"; STATUS=1; }
echo "== verify =="

echo "installed for: $(kit_agents)"
for_agent claude && for s in $KIT_SKILLS; do
  f="$CLAUDE_DIR/skills/$s/SKILL.md"
  [ -f "$f" ] && head -1 "$f" | grep -q '^---' && grep -q '^description:' "$f" && ok "skill: $s" || bad "skill missing or bad frontmatter: $s"
done
for_agent claude && for a in $KIT_AGENTS; do
  f="$CLAUDE_DIR/agents/$a.md"
  [ -f "$f" ] && grep -q '^name:' "$f" && grep -q '^model:' "$f" && ok "agent: $a" || bad "agent missing or bad frontmatter: $a"
done
if for_agent codex; then
  for s in $KIT_SKILLS; do [ -f "$AGENTS_SKILLS/$s/SKILL.md" ] && ok "codex skill: $s" || bad "codex skill missing: $AGENTS_SKILLS/$s"; done
  for a in $KIT_AGENTS; do grep -qs '^developer_instructions' "$CODEX_DIR/agents/$a.toml" && ok "codex agent: $a" || bad "codex agent missing: $CODEX_DIR/agents/$a.toml"; done
  grep -qs 'agentic kit' "$CODEX_DIR/AGENTS.md" && ok "codex: ~/.codex/AGENTS.md" || warn "codex: ~/.codex/AGENTS.md isn't the kit's (merge it by hand)"
  py "$KIT_DIR/bootstrap/lib/hooks.py" check "$CODEX_DIR/hooks.json" "$(native_path "$HOOK_DIR")" codex >/dev/null 2>&1 \
    && ok "codex hooks registered in hooks.json (trust them once with /hooks in codex)" \
    || bad "codex hooks not registered in $CODEX_DIR/hooks.json. Re-run install.sh --apply --agent codex"
fi
for f in $KIT_SCRIPTS; do [ -f "$CLAUDE_DIR/scripts/$f" ] && ok "script: $f" || bad "script missing: $f"; done
for f in $KIT_HOOKS; do [ -f "$HOOK_DIR/$f" ] && ok "hook file: $f" || bad "hook file missing: $f"; done
[ -d "$KIT_HOME/templates" ] && [ -f "$KIT_HOME/HOW_WE_WORK.md" ] && ok "kit home: templates + HOW_WE_WORK" || bad "kit home incomplete: $KIT_HOME"

S="$CLAUDE_DIR/settings.json"
if for_agent claude && py -c "" >/dev/null 2>&1; then
  if [ -f "$S" ]; then py -c "import json,sys;json.load(open(sys.argv[1],encoding='utf-8'))" "$S" && ok "settings.json is valid JSON" || bad "settings.json is INVALID JSON"; fi
  py "$KIT_DIR/bootstrap/lib/hooks.py" check "$S" "$(native_path "$HOOK_DIR")" >/dev/null 2>&1 \
    && ok "hooks registered (build-gate, spend-warn, dangerous-command-guard, session-log)" \
    || bad "hooks not registered in settings.json. Re-run install.sh --apply"
fi

# The gate script works end to end on the bundled example.
T="$(mktemp -d)"; git -C "$T" init -q 2>/dev/null; mkdir -p "$T/.scratch"; cp -r "$KIT_DIR/tests/fixtures/due-dates" "$T/.scratch/"
(cd "$T" && bash "$CLAUDE_DIR/scripts/ready-check.sh" due-dates --no-write --quiet --solo >/dev/null 2>&1); rc=$?
[ "$rc" = 1 ] && ok "ready-check.sh runs (example spec is correctly NOT READY without cold reads)" || bad "ready-check.sh unexpected exit $rc"
rm -rf "$T"

hits=$(grep -rlE 'sk-ant-|ghp_[A-Za-z0-9]{20,}|Bearer [A-Za-z0-9._-]{16,}' "$CLAUDE_DIR/skills" "$CLAUDE_DIR/agents" "$CLAUDE_DIR/scripts" 2>/dev/null | head -3)
[ -z "$hits" ] && ok "no secrets in kit-managed files" || bad "possible secrets in: $hits"

if [ "${SKIP_DEPS:-0}" != 1 ]; then
  have claude && { claude plugin list 2>/dev/null | grep -q "mattpocock-skills" && ok "Matt Pocock's skills installed" || bad "Matt Pocock's skills missing"; }
  v="$(py -m graphify --version 2>/dev/null | awk '{print $2}')"
  [ "$v" = "$GRAPHIFY_VERSION" ] && ok "graphify $v" || { [ -n "$v" ] && warn "graphify $v (kit pins $GRAPHIFY_VERSION)" || bad "graphify not installed"; }
fi
echo "== verify done (status $STATUS) =="
exit $STATUS
