#!/usr/bin/env bash
# check.sh — read-only environment detection. Makes NO writes.
set -u
. "$(dirname "$0")/lib/common.sh"

echo "== claude-gsd-agentic-productivity-kit: environment check =="
echo "OS: $(uname -s 2>/dev/null || echo unknown)  Shell: ${SHELL:-unknown}"

for tool in git node npm claude python; do
  if have "$tool"; then ok "$tool: $("$tool" --version 2>&1 | head -1)"; else warn "$tool: not found"; fi
done

# Claude Code surfaces
[ -d "$CLAUDE_DIR" ] && ok "~/.claude exists" || fail "~/.claude missing (run claude once first)"
[ -f "$CLAUDE_DIR/CLAUDE.md" ] && ok "global CLAUDE.md present ($(wc -l < "$CLAUDE_DIR/CLAUDE.md") lines)" || warn "no global CLAUDE.md"
[ -f "$CLAUDE_DIR/settings.json" ] && ok "settings.json present" || warn "no settings.json"
[ -d "$CLAUDE_DIR/agents" ] && ok "agents dir present" || info "agents dir absent (install will create)"
[ -d "$CLAUDE_DIR/skills" ] && ok "skills dir present" || info "skills dir absent (install will create)"

# GSD
if [ -d "$CLAUDE_DIR/commands/gsd" ]; then
  ok "GSD commands present ($(ls "$CLAUDE_DIR/commands/gsd" | wc -l) commands)"
else
  warn "GSD not installed — install with: npx @opengsd/gsd-core@latest"
fi
[ -d "$CLAUDE_DIR/get-shit-done" ] && ok "GSD templates present" || info "GSD templates absent"

# Optional token layers
if [ -x "$HOME/.headroom/bin/rtk.exe" ] || have rtk; then ok "RTK present"; else info "RTK absent (optional)"; fi
if have headroom; then ok "headroom CLI present ($(headroom --version 2>&1 | head -1))"; else info "headroom absent (optional)"; fi

# Optional integrations
[ -f "$CLAUDE_DIR/skills/graphify/SKILL.md" ] && ok "graphify skill present" || info "graphify absent (optional)"
OBS="${OBSIDIAN_VAULT:-$HOME/Documents/Obsidian Vault}"
[ -d "$OBS" ] && ok "Obsidian vault found: $OBS" || info "no Obsidian vault at default path (set OBSIDIAN_VAULT in ~/.claude/gsd-kit.env)"

echo "== check complete (no writes made) =="
