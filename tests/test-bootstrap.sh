#!/usr/bin/env bash
# test-bootstrap.sh: install / verify / uninstall against a throwaway ~/.claude.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }

for s in install.sh verify.sh uninstall.sh doctor.sh lib/common.sh; do
  bash -n "$KIT/bootstrap/$s" && pass "syntax: $s" || bad "syntax: $s"
done
PY=python; python3 -c "" >/dev/null 2>&1 && PY=python3
$PY -m py_compile "$KIT/bootstrap/lib/hooks.py" && pass "syntax: hooks.py" || bad "syntax: hooks.py"

T="$(mktemp -d)"; mkdir -p "$T/.claude"
run() { HOME="$T" CLAUDE_DIR="$T/.claude" SKIP_DEPS=1 bash "$KIT/bootstrap/$@" < /dev/null 2>&1; }

out="$(run install.sh)"
echo "$out" | grep -q "DRY RUN" && pass "install defaults to a dry run" || bad "no dry-run default"
[ ! -d "$T/.claude/skills/readiness-gate" ] && pass "dry run writes nothing" || bad "dry run wrote files"

# An existing settings.json with the user's own hook must survive the merge.
printf '{"model":"opus","hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echo mine"}]}]}}\n' > "$T/.claude/settings.json"
printf '# my own global rules\n' > "$T/.claude/CLAUDE.md"
out="$(run install.sh --apply --yes)"
[ -f "$T/.claude/skills/readiness-gate/SKILL.md" ] && [ -f "$T/.claude/agents/cold-reader.md" ] && [ -f "$T/.claude/scripts/ready-check.sh" ] \
  && [ -f "$T/.claude/hooks/agentic-kit/build-gate.sh" ] && [ -f "$T/.claude/agentic-kit/templates/spec.md" ] && pass "apply installs skills, agents, scripts, hooks, templates" || bad "apply incomplete"
grep -q 'agentic kit' "$T/.claude/CLAUDE.md" && ls "$T/.claude/backups/"agentic-kit-*/CLAUDE.md >/dev/null 2>&1 && pass "--yes replaces CLAUDE.md and keeps a backup" || bad "CLAUDE.md replace/backup"
grep -q 'echo mine' "$T/.claude/settings.json" && grep -q '"model": "opus"' "$T/.claude/settings.json" && pass "settings.json merge keeps the user's own settings and hooks" || bad "merge clobbered settings"
grep -q 'build-gate.sh' "$T/.claude/settings.json" && grep -q 'Workflow|Agent' "$T/.claude/settings.json" && pass "kit hooks registered" || bad "hooks not registered"
run install.sh --apply --yes >/dev/null
[ "$(grep -c 'build-gate.sh' "$T/.claude/settings.json")" = 1 ] && pass "re-install is idempotent (no duplicate hooks)" || bad "duplicate hooks after re-install"

out="$(run verify.sh)"; rc=$?
[ $rc -eq 0 ] && pass "verify passes after install" || { bad "verify failed"; echo "$out" | grep -E 'FAIL' | sed 's/^/      /'; }

# Non-interactive without --yes must not touch CLAUDE.md or settings.
T2="$(mktemp -d)"; mkdir -p "$T2/.claude"; printf '# mine\n' > "$T2/.claude/CLAUDE.md"
HOME="$T2" CLAUDE_DIR="$T2/.claude" SKIP_DEPS=1 bash "$KIT/bootstrap/install.sh" --apply < /dev/null >/dev/null 2>&1
grep -q '^# mine' "$T2/.claude/CLAUDE.md" && [ ! -f "$T2/.claude/settings.json" ] && pass "without --yes, non-interactive leaves CLAUDE.md and settings alone" || bad "touched files without consent"
rm -rf "$T2"

out="$(run uninstall.sh --apply --yes)"
[ ! -d "$T/.claude/skills/readiness-gate" ] && [ ! -d "$T/.claude/hooks/agentic-kit" ] && pass "uninstall removes kit files" || bad "uninstall left files"
grep -q 'echo mine' "$T/.claude/settings.json" && ! grep -q 'agentic-kit' "$T/.claude/settings.json" && pass "uninstall removes only the kit's hooks" || bad "uninstall hook removal"
rm -rf "$T"
exit $STATUS
