#!/usr/bin/env bash
# test-docs-check.sh: docs pointing at code that moved or vanished get caught.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
DC="$KIT/scripts/docs-check.sh"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }
bash -n "$DC" && pass "syntax" || bad "syntax"

R="$(mktemp -d)"; git -C "$R" init -q -b main; git -C "$R" config user.name t; git -C "$R" config user.email t@t; git -C "$R" config core.autocrlf false
cp -r "$KIT/tests/fixtures/app/." "$R/"
printf 'graphify-out/\n' > "$R/.gitignore"
mkdir -p "$R/docs/adr"
cat > "$R/docs/adr/0001-lists.md" <<'EOF'
# ADR 0001: Todos are listed oldest first
Affects: `src/todo/service.ts::TodoService::list`, contract in `src/contracts/todo.ts`.
Generated output goes to `graphify-out/GRAPH_REPORT.md`; modules look like `src/<module>.ts`.
The `TodoService` keeps todos in memory, like any todo app.
```bash
cat src/does/not/exist.ts   # fenced code is ignored
```
EOF
cat > "$R/README.md" <<'EOF'
# App
Start at `src/todo/service.ts`. The bare name `TodoService` isn't checked outside ADRs.
ADRs will go in `docs/decisions/` (not created yet).
EOF
printf 'Decisions: see `adr/0001-lists.md`.\n' > "$R/docs/guide.md"
git -C "$R" add -A; git -C "$R" commit -qm init
run() { (cd "$R" && bash "$DC" "$@" 2>&1); }

G=""; command -v graphify >/dev/null 2>&1 && G=graphify
[ -z "$G" ] && { python -m graphify --version >/dev/null 2>&1 || python3 -m graphify --version >/dev/null 2>&1; } && G=yes
if [ -n "$G" ]; then
  out="$(run)"; rc=$?
  [ $rc -eq 0 ] && echo "$out" | grep -q "0 FAIL" && pass "accurate docs pass (graph built automatically)" || bad "clean docs failed: $out"
  echo "$out" | grep -q "ADR.*\`TodoService\`.*unqualified\|0001-lists.md:4 \`TodoService\`: unqualified" && pass "strict docs: bare code name gets a 'qualify it' warning" || bad "no bare-name warning: $out"
  ! echo "$out" | grep -q "README.md.*TodoService" && pass "non-strict docs: bare names aren't nagged" || bad "README nagged"
  echo "$out" | grep -q "^WARN  README.md:3 \`docs/decisions/\`" && pass "non-strict docs: a missing path only WARNs" || bad "README path not a warning: $out"
  ! echo "$out" | grep -q "adr/0001-lists.md\`" && pass "paths relative to the doc's folder resolve" || bad "doc-relative path: $out"
  ! echo "$out" | grep -qE "does/not/exist|<module>|graphify-out" && pass "fenced code, placeholders and gitignored paths are skipped" || bad "false positive: $out"

  # The code changes; the docs don't.
  sed -i.bak 's/  list()/  listAll()/' "$R/src/todo/service.ts" && rm -f "$R/src/todo/service.ts.bak"
  git -C "$R" commit -qam "rename list"
  out="$(run)"; rc=$?
  [ $rc -eq 1 ] && echo "$out" | grep -q "no symbol 'list' in src/todo/service.ts" && pass "renamed method: the ADR that names it FAILs (graph refreshed for the new commit)" || bad "rename not caught: $out"
else
  echo "skip - graphify not installed: symbol checks not run"
fi

git -C "$R" mv src/contracts/todo.ts src/contracts/types.ts; git -C "$R" commit -qm "move contract"
out="$(run --no-update)"; rc=$?
[ $rc -eq 1 ] && echo "$out" | grep -q "src/contracts/todo.ts\`: path doesn't exist" && pass "moved file: the doc's path FAILs" || bad "move not caught: $out"
echo "Old notes: \`src/contracts/todo.ts\` <!-- docs-check: ignore -->" > "$R/docs/notes.md"
out="$(run --files docs/notes.md --no-update)"; [ $? -eq 0 ] && pass "'docs-check: ignore' skips a line" || bad "ignore marker: $out"
out="$(run --files docs/adr/0001-lists.md --quiet --no-update)"; [ -z "$(echo "$out" | grep "^WARN")" ] && pass "--quiet shows FAILs only" || bad "quiet showed warnings"
rm -rf "$R"
exit $STATUS
