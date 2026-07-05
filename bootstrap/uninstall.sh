#!/usr/bin/env bash
# uninstall.sh — removes ONLY files this kit installs (skills/agents by exact name).
# Restores nothing automatically; backups live in ~/.claude/backups/gsd-kit-*.
#   ./uninstall.sh          -> dry run
#   ./uninstall.sh --apply  -> remove, with per-item confirmation
set -u
. "$(dirname "$0")/lib/common.sh"
DRY=1; [ "${1:-}" = "--apply" ] && DRY=0

KIT_SKILLS="gsd-universal-operating-contract gsd-lite gsd-codex-executor ralph-afk-gsd-loop plugin-budget-router claude-obsidian-project-memory graphify-budgeted-knowledge-graph headroom-token-hygiene setup-maintenance-audit good-shippable-code opus-sonnet-handoff"
KIT_AGENTS="ralph opus-supervisor sonnet-implementer verifier setup-auditor obsidian-memory-curator"

for s in $KIT_SKILLS; do
  d="$CLAUDE_DIR/skills/$s"
  [ -d "$d" ] || continue
  if [ "$DRY" = "1" ]; then info "[dry-run] would remove $d"; elif confirm "Remove skill $s?"; then rm -r "$d" && ok "removed $d"; fi
done
for a in $KIT_AGENTS; do
  f="$CLAUDE_DIR/agents/$a.md"
  [ -f "$f" ] || continue
  if [ "$DRY" = "1" ]; then info "[dry-run] would remove $f"; elif confirm "Remove agent $a?"; then rm "$f" && ok "removed $f"; fi
done

info "CLAUDE.md and settings.json are NOT touched — restore manually from ~/.claude/backups/ if needed."
info "Obsidian Claude/ folder is NOT touched — user content is never deleted."
echo "== uninstall $( [ "$DRY" = "1" ] && echo 'dry-run' || echo 'apply' ) complete =="
