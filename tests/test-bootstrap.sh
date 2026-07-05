#!/usr/bin/env bash
# Bootstrap scripts: syntax-check + dry-run install against a temp CLAUDE_DIR.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0

for s in check.sh install.sh verify.sh uninstall.sh doctor.sh lib/common.sh; do
  bash -n "$KIT/bootstrap/$s" && echo "syntax ok: $s" || { echo "SYNTAX FAIL: $s"; STATUS=1; }
done

TMP="$(mktemp -d)"
mkdir -p "$TMP/.claude"
CLAUDE_DIR="$TMP/.claude" HOME="$TMP" bash "$KIT/bootstrap/install.sh" > "$TMP/out.txt" 2>&1
grep -q "DRY RUN" "$TMP/out.txt" && echo "install defaults to dry-run" || { echo "FAIL: install did not default to dry-run"; STATUS=1; }
# dry run must not create skills
[ ! -d "$TMP/.claude/skills/gsd-lite" ] && echo "dry-run made no writes" || { echo "FAIL: dry-run wrote files"; STATUS=1; }
rm -rf "$TMP"
exit $STATUS
