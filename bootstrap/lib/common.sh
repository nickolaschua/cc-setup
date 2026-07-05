#!/usr/bin/env bash
# common.sh — shared helpers for bootstrap scripts. Bash (Git Bash on Windows works).
set -u

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$CLAUDE_DIR/backups/gsd-kit-$STAMP"

info()  { printf '  %s\n' "$*"; }
ok()    { printf 'OK    %s\n' "$*"; }
warn()  { printf 'WARN  %s\n' "$*"; }
fail()  { printf 'FAIL  %s\n' "$*"; }

have() { command -v "$1" >/dev/null 2>&1; }

# backup_then_copy <src> <dest> <dryrun:0|1>
# Backs up dest if it exists, then copies src over it. Never deletes.
backup_then_copy() {
  local src="$1" dest="$2" dry="$3"
  if [ "$dry" = "1" ]; then
    if [ -e "$dest" ]; then info "[dry-run] would back up + replace: $dest"; else info "[dry-run] would create: $dest"; fi
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ]; then
    mkdir -p "$BACKUP_DIR/$(dirname "${dest#"$HOME"/}")"
    cp -r "$dest" "$BACKUP_DIR/${dest#"$HOME"/}"
  fi
  cp -r "$src" "$dest"
  ok "installed: $dest"
}

# confirm <question> — returns 0 on yes. Auto-no when non-interactive.
confirm() {
  if [ ! -t 0 ]; then warn "non-interactive: skipping '$1'"; return 1; fi
  printf '%s [y/N] ' "$1"
  read -r ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ]
}
