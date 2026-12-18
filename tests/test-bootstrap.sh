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
grep -q 'build-gate.sh' "$T/.claude/settings.json" && grep -q 'Workflow|Agent' "$T/.claude/settings.json" && grep -q 'Edit|Write|MultiEdit' "$T/.claude/settings.json" && pass "kit hooks registered (guard on Bash and on edits)" || bad "hooks not registered"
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
# --- Codex: --agent codex registers the same hook scripts in ~/.codex/hooks.json ---
C="$(mktemp -d)"; mkdir -p "$C/.claude" "$C/.codex"
crun() { HOME="$C" CLAUDE_DIR="$C/.claude" CODEX_HOME="$C/.codex" SKIP_DEPS=1 bash "$KIT/bootstrap/$@" < /dev/null 2>&1; }
printf '{"hooks":{"PreToolUse":[{"matcher":"Bash","hooks":[{"type":"command","command":"echo mine"}]}]}}\n' > "$C/.codex/hooks.json"
out="$(crun install.sh --apply --yes --agent codex)"
H="$C/.codex/hooks.json"
grep -q 'build-gate.sh' "$H" && grep -q 'Agent|spawn_agent' "$H" && grep -q 'apply_patch|Edit|Write' "$H" && grep -q 'dangerous-command-guard.sh' "$H" && grep -q 'echo mine' "$H" \
  && pass "codex: kit hooks merged into ~/.codex/hooks.json, user hooks kept" || bad "codex hooks.json: $(cat "$H")"
echo "$out" | grep -q "/hooks" && pass "codex: install says to trust the hooks with /hooks" || bad "codex: no /hooks trust hint"
[ -f "$C/.claude/scripts/ready-check.sh" ] && [ -f "$C/.claude/hooks/agentic-kit/build-gate.sh" ] && pass "codex: scripts and hook scripts installed in the kit home" || bad "codex: kit home"
[ ! -f "$C/.claude/settings.json" ] && [ ! -f "$C/.claude/CLAUDE.md" ] && pass "codex only: Claude's settings.json and CLAUDE.md untouched" || bad "codex only touched Claude config"
[ -f "$C/.agents/skills/readiness-gate/SKILL.md" ] && pass "codex: kit skills in ~/.agents/skills" || bad "codex skills"
A="$C/.codex/agents/ralph.toml"
[ -f "$A" ] && $PY - "$A" <<'PYT' && pass "codex: agents become ~/.codex/agents/*.toml (name, description, developer_instructions)" || bad "codex agent toml: $(head -c 300 "$A" 2>/dev/null)"
import sys
try: import tomllib
except ImportError: sys.exit(0)   # python < 3.11: file exists, can't parse here
d = tomllib.load(open(sys.argv[1], "rb"))
assert d["name"] == "ralph" and d["description"] and "ticket" in d["developer_instructions"].lower()
PYT
grep -q 'agentic kit' "$C/.codex/AGENTS.md" && grep -q 'worker' "$C/.codex/AGENTS.md" && pass "codex: global ~/.codex/AGENTS.md written, with the spawn rule" || bad "codex AGENTS.md"
crun install.sh --apply --yes --agent codex >/dev/null
[ "$(grep -c '"command": .*build-gate.sh' "$H")" = 1 ] && pass "codex: re-install is idempotent" || bad "codex duplicate hooks"
out="$(crun verify.sh)"; [ $? -eq 0 ] && echo "$out" | grep -q "codex" && pass "codex: verify checks ~/.codex/hooks.json" || { bad "codex verify"; echo "$out" | grep -E 'FAIL|codex' | sed 's/^/      /'; }
out="$(crun uninstall.sh --apply --yes)"
grep -q 'echo mine' "$H" && ! grep -q 'agentic-kit' "$H" && [ ! -d "$C/.agents/skills/readiness-gate" ] && [ ! -f "$A" ] \
  && pass "codex: uninstall removes only the kit's hooks, skills and agents" || bad "codex uninstall"
rm -rf "$C"
rm -rf "$T"
exit $STATUS
