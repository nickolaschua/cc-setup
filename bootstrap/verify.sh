#!/usr/bin/env bash
# verify.sh — read-only verification of an installed kit. Exit 1 on any FAIL.
set -u
. "$(dirname "$0")/lib/common.sh"
STATUS=0

echo "== verify =="

# Skills installed + frontmatter sane
for s in gsd-universal-operating-contract gsd-lite gsd-codex-executor ralph-afk-gsd-loop \
         plugin-budget-router claude-obsidian-project-memory graphify-budgeted-knowledge-graph \
         headroom-token-hygiene setup-maintenance-audit good-shippable-code opus-sonnet-handoff; do
  f="$CLAUDE_DIR/skills/$s/SKILL.md"
  if [ -f "$f" ] && head -1 "$f" | grep -q '^---$' && grep -q '^description:' "$f"; then
    ok "skill: $s"
  else
    fail "skill missing/bad frontmatter: $s"; STATUS=1
  fi
done

# Agents installed + frontmatter sane
for a in ralph opus-supervisor sonnet-implementer verifier setup-auditor obsidian-memory-curator; do
  f="$CLAUDE_DIR/agents/$a.md"
  if [ -f "$f" ] && grep -q '^name:' "$f" && grep -q '^model:' "$f"; then
    ok "agent: $a"
  else
    fail "agent missing/bad frontmatter: $a"; STATUS=1
  fi
done

# settings.json valid JSON
if [ -f "$CLAUDE_DIR/settings.json" ]; then
  if have python; then
    python -c "import json,sys;json.load(open(sys.argv[1],encoding='utf-8'))" "$CLAUDE_DIR/settings.json" \
      && ok "settings.json: valid JSON" || { fail "settings.json: INVALID JSON"; STATUS=1; }
  else
    warn "python absent — skipped JSON validation"
  fi
fi

# Budget rule: graphify must not appear in any hook config
if grep -qi graphify "$CLAUDE_DIR/settings.json" 2>/dev/null; then
  fail "graphify referenced in settings.json hooks — violates GRAPHIFY_BUDGET_CONTRACT"; STATUS=1
else
  ok "graphify not wired to hooks"
fi

# Secrets scan of kit-managed files (locations only)
hits=$(grep -rlE 'sk-ant-|sk-[A-Za-z0-9]{20,}|ghp_[A-Za-z0-9]{20,}|Bearer [A-Za-z0-9._-]{16,}' \
  "$CLAUDE_DIR/skills" "$CLAUDE_DIR/agents" 2>/dev/null | head -5)
if [ -n "$hits" ]; then fail "possible secrets in kit-managed files: $hits"; STATUS=1; else ok "no secrets in kit-managed files"; fi

# GSD available
[ -d "$CLAUDE_DIR/commands/gsd" ] && ok "GSD commands available" || { warn "GSD not installed"; }

# Ralph + Opus/Sonnet prompt pack present in the kit itself
for p in prompts/opus/OPUS_SYSTEM_PROMPT.md prompts/sonnet/SONNET_SYSTEM_PROMPT.md prompts/shared/RALPH_AFK_CONTRACT.md; do
  [ -f "$KIT_DIR/$p" ] && ok "kit: $p" || { fail "kit missing: $p"; STATUS=1; }
done

echo "== verify done (status $STATUS) =="
exit $STATUS
