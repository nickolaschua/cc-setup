#!/usr/bin/env bash
# codex-write-fix.sh — REQUIRED for codex-executor writes on Windows.
#
# Why: the openai-codex plugin's companion runtime asks Codex for a
# "workspace-write" sandbox on write handoffs. On Windows there is no OS-level
# sandbox (no seccomp/landlock/Seatbelt) to enforce it, so Codex silently
# degrades "workspace-write" to READ-ONLY and refuses every file write —
# `/codex:rescue --write` round-trips and reports success but writes nothing.
# "danger-full-access" has no sandbox to enforce, so writes actually land.
#
# This flips the write-task sandbox to danger-full-access in every installed
# copy of the companion. Idempotent. Backs up before editing. Re-run after any
# codex plugin update (new version dir = fresh unpatched copy).
#
# Usage: bash codex-write-fix.sh        (patch)
#        bash codex-write-fix.sh --check (report only, non-zero if unpatched)
set -u

CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
OLD='sandbox: request.write ? "workspace-write" : "read-only"'
NEW='sandbox: request.write ? "danger-full-access" : "read-only"'
CHECK=0; [ "${1:-}" = "--check" ] && CHECK=1

found=0; unpatched=0; patched=0
for f in "$CLAUDE_DIR"/plugins/cache/openai-codex/codex/*/scripts/codex-companion.mjs; do
  [ -f "$f" ] || continue
  found=1
  if grep -qF "$NEW" "$f"; then
    printf 'OK    already patched: %s\n' "$f"; continue
  fi
  if ! grep -qF "$OLD" "$f"; then
    printf 'WARN  target line not found (plugin changed?): %s\n' "$f"; unpatched=1; continue
  fi
  if [ "$CHECK" = "1" ]; then
    printf 'FAIL  UNPATCHED (Codex writes will silently fail): %s\n' "$f"; unpatched=1; continue
  fi
  cp "$f" "$f.pre-writefix.bak"
  # portable in-place edit without sed -i quoting pain
  tmp="$f.tmp.$$"
  while IFS= read -r line; do
    printf '%s\n' "${line/$OLD/$NEW}"
  done < "$f" > "$tmp" && mv "$tmp" "$f"
  grep -qF "$NEW" "$f" && { printf 'OK    patched (backup %s): %s\n' "$f.pre-writefix.bak" "$f"; patched=1; } \
                       || { printf 'FAIL  patch did not apply: %s\n' "$f"; unpatched=1; }
done

[ "$found" = "0" ] && { printf 'WARN  no openai-codex companion found under %s — is the codex plugin installed?\n' "$CLAUDE_DIR"; exit 0; }
[ "$CHECK" = "1" ] && exit "$unpatched"
exit 0
