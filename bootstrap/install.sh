#!/usr/bin/env bash
# install.sh — installs portable assets into ~/.claude. SAFE BY DEFAULT:
#   ./install.sh            -> DRY RUN (prints what it would do)
#   ./install.sh --apply    -> actually install (backs up anything it replaces)
# Never overwrites without backup. Never edits settings.json or CLAUDE.md silently —
# those are ASK steps. Never touches the Obsidian vault without asking.
set -u
. "$(dirname "$0")/lib/common.sh"

DRY=1
[ "${1:-}" = "--apply" ] && DRY=0
[ "$DRY" = "1" ] && echo "== DRY RUN (use --apply to install) ==" || echo "== APPLY (backups -> $BACKUP_DIR) =="

# 1) Skills (safe: additive, namespaced dirs)
for s in "$KIT_DIR"/skills/*/; do
  name="$(basename "$s")"
  backup_then_copy "$s" "$CLAUDE_DIR/skills/$name" "$DRY"
done

# 2) Agents (safe: additive)
for a in "$KIT_DIR"/agents/*.md; do
  [ "$(basename "$a")" = "README.md" ] && continue
  backup_then_copy "$a" "$CLAUDE_DIR/agents/$(basename "$a")" "$DRY"
done

# 2b) Scripts (safe: additive) — e.g. ralph-afk.ps1 limit-aware launcher
for sc in "$KIT_DIR"/scripts/*; do
  [ -e "$sc" ] || continue
  backup_then_copy "$sc" "$CLAUDE_DIR/scripts/$(basename "$sc")" "$DRY"
done

# 3) Global CLAUDE.md — ASK (it replaces user instructions)
if [ "$DRY" = "1" ]; then
  info "[dry-run] would OFFER to replace $CLAUDE_DIR/CLAUDE.md with claude/global/CLAUDE.md.template"
else
  if confirm "Replace ~/.claude/CLAUDE.md with the kit template (backup kept)?"; then
    backup_then_copy "$KIT_DIR/claude/global/CLAUDE.md.template" "$CLAUDE_DIR/CLAUDE.md" 0
    warn "Review the installed CLAUDE.md and re-add machine-specific lines (e.g. graphify trigger, @RTK.md) if you use them."
  else
    info "skipped CLAUDE.md (merge manually from claude/global/CLAUDE.md.template)"
  fi
fi

# 4) settings.json — NEVER auto-edited. Print instructions only.
info "settings.json is never auto-edited. Merge what you need from:"
info "  - claude/global/settings.json.template (model/effort/env/rtk hook)"
info "  - hooks/settings.example.json (optional guard hooks)"

# 5) Obsidian scaffold — ASK
OBS="${OBSIDIAN_VAULT:-$HOME/Documents/Obsidian Vault}"
if [ -d "$OBS" ]; then
  if [ "$DRY" = "1" ]; then
    info "[dry-run] would OFFER to create curated folder skeleton: $OBS/Claude/"
  elif confirm "Create curated Claude/ folder skeleton in vault '$OBS'?"; then
    mkdir -p "$OBS/Claude/Projects" "$OBS/Claude/Cross Project"
    [ -f "$OBS/Claude/Index.md" ] || printf '# Claude — curated knowledge\n\nWrites here are template-gated (see gsd-kit OBSIDIAN_MEMORY_CONTRACT).\n' > "$OBS/Claude/Index.md"
    ok "vault skeleton created (Claude/ only — nothing else touched)"
  fi
fi

# 6) GSD presence check (never auto-installs)
[ -d "$CLAUDE_DIR/commands/gsd" ] || warn "GSD missing — install manually: npx @opengsd/gsd-core@latest"

echo "== install $( [ "$DRY" = "1" ] && echo 'dry-run' || echo 'apply' ) complete. Next: ./bootstrap/verify.sh =="
