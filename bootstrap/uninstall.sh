#!/usr/bin/env bash
# uninstall.sh: removes ONLY files this kit installs, by exact name.
#   uninstall.sh                     dry run
#   uninstall.sh --apply [--yes]     remove v2 files + the kit's hook entries
#   uninstall.sh --apply --v1        also remove v1 (GSD) kit files
# Never touches CLAUDE.md, your other settings, Matt's plugin or graphify (it prints the commands for those).
set -u
. "$(dirname "$0")/lib/common.sh"
DRY=1; ASSUME_YES=0; V1=0
for a in "$@"; do case "$a" in --apply) DRY=0 ;; --yes) ASSUME_YES=1 ;; --v1) V1=1 ;; *) echo "usage: uninstall.sh [--apply] [--yes] [--v1]"; exit 2 ;; esac; done
export ASSUME_YES

rmpath() {
  [ -e "$1" ] || return 0
  if [ "$DRY" = 1 ]; then info "[dry-run] would remove $1"; else rm -rf "$1" && ok "removed ${1#"$CLAUDE_DIR"/}"; fi
}
for s in $KIT_SKILLS; do rmpath "$CLAUDE_DIR/skills/$s"; done
for a in $KIT_AGENTS; do rmpath "$CLAUDE_DIR/agents/$a.md"; done
for f in $KIT_SCRIPTS claim.sh; do rmpath "$CLAUDE_DIR/scripts/$f"; done   # claim.sh: 2.0.x name
for f in $KIT_WORKFLOWS; do rmpath "$CLAUDE_DIR/workflows/$f"; done
for s in $KIT_SKILLS; do rmpath "$AGENTS_SKILLS/$s"; done          # Codex
for a in $KIT_AGENTS; do rmpath "$CODEX_DIR/agents/$a.toml"; done
rmpath "$HOOK_DIR"; rmpath "$KIT_HOME"
if [ "$V1" = 1 ]; then
  for s in $V1_SKILLS; do rmpath "$CLAUDE_DIR/skills/$s"; done
  for a in $V1_AGENTS; do rmpath "$CLAUDE_DIR/agents/$a.md"; done
fi

S="$CLAUDE_DIR/settings.json"
if [ -f "$S" ] && grep -q "hooks/agentic-kit" "$S"; then
  if [ "$DRY" = 1 ]; then info "[dry-run] would ASK to remove the kit's hook entries from settings.json"
  elif confirm "Remove the kit's hook entries from ~/.claude/settings.json (backup kept)?"; then
    mkdir -p "$BACKUP_DIR"; cp "$S" "$BACKUP_DIR/settings.json"
    py "$KIT_DIR/bootstrap/lib/hooks.py" remove "$S" "hooks/agentic-kit" && ok "hook entries removed"
  fi
fi
CH="$CODEX_DIR/hooks.json"
if [ -f "$CH" ] && grep -q "hooks/agentic-kit" "$CH"; then
  if [ "$DRY" = 1 ]; then info "[dry-run] would ASK to remove the kit's hook entries from ~/.codex/hooks.json"
  elif confirm "Remove the kit's hook entries from ~/.codex/hooks.json (backup kept)?"; then
    mkdir -p "$BACKUP_DIR"; cp "$CH" "$BACKUP_DIR/codex-hooks.json"
    py "$KIT_DIR/bootstrap/lib/hooks.py" remove "$CH" "hooks/agentic-kit" && ok "Codex hook entries removed"
  fi
fi
info "Not touched: ~/.codex/AGENTS.md (restore from ~/.claude/backups/ if you like)."
info "Not touched: ~/.claude/CLAUDE.md (restore from ~/.claude/backups/ if you like)."
info "To remove the dependencies too: claude plugin uninstall $MATT_PLUGIN ; python -m pip uninstall $GRAPHIFY_PKG"
echo "== uninstall $( [ "$DRY" = 1 ] && echo 'dry-run' || echo 'apply' ) complete =="
