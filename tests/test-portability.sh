#!/usr/bin/env bash
# test-portability.sh: required files exist, scripts parse, no v1 leftovers, no bash-4-only syntax.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }

for p in README.md CHEATSHEET.md LICENSE docs/HOW_WE_WORK.md docs/DESIGN_DECISIONS.md \
  claude/global/CLAUDE.md.template claude/project/CLAUDE.md.template \
  templates/spec.md templates/context.md templates/ticket.md templates/CHARTER.md templates/CODEOWNERS \
  workflows/ralph.workflow.js bootstrap/lib/hooks.py; do
  [ -e "$KIT/$p" ] || bad "missing: $p"
done
pass "required files present"

for s in "$KIT"/scripts/*.sh "$KIT"/hooks/scripts/*.sh "$KIT"/bootstrap/*.sh; do
  bash -n "$s" || bad "syntax: $s"
  # mac ships bash 3.2: no associative arrays, mapfile/readarray, or ${var,,}
  grep -nE 'declare -A|mapfile|readarray|\$\{[A-Za-z_]+,,\}|\$\{[A-Za-z_]+\^\^\}' "$s" && bad "bash-4-only syntax in $s"
done
pass "shell scripts parse and avoid bash-4-only syntax"

if command -v node >/dev/null 2>&1; then
  # Workflow scripts use top-level await/return, so wrap them in an async function to syntax-check.
  for w in "$KIT"/workflows/*.workflow.js; do
    tmp="$(mktemp).mjs"
    { echo "const args={},agent=async()=>({}),phase=()=>{},log=()=>{},parallel=async()=>[],pipeline=async()=>[];"
      echo "export async function __wf(){"; sed 's/^export const meta/const meta/' "$w"; echo "}"; } > "$tmp"
    node --check "$tmp" 2>/dev/null && pass "workflow parses: $(basename "$w")" || bad "workflow syntax: $(basename "$w")"
    rm -f "$tmp"
  done
fi

left="$(grep -rlniE 'gsd|\.planning/|STATE\.md|opus-supervisor|sonnet-implementer|obsidian' "$KIT" --exclude-dir=.git --exclude-dir=tests --exclude-dir=graphify-out \
  --exclude=CHANGELOG.md --exclude=README.md --exclude=V2_PLAN.md --exclude=DESIGN_DECISIONS.md --exclude=common.sh --exclude=install.sh --exclude=uninstall.sh --exclude=doctor.sh 2>/dev/null)"
[ -z "$left" ] && pass "no v1 (GSD / model-role / Obsidian) references outside history files" || { bad "v1 references in:"; echo "$left" | sed 's/^/      /'; }
exit $STATUS
