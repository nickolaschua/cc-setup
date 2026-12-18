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
# --- --diff <base>: the change itself can't weaken tests, add deps silently, or use banned APIs
D="$(mktemp -d)"; git -C "$D" init -q -b main; git -C "$D" config user.name t; git -C "$D" config user.email t@t; git -C "$D" config core.autocrlf false
mkdir -p "$D/src" "$D/tests"
printf '# App\n\n## Banned\n- `moment\\(` => use `src/dates.ts` (date-fns wrappers) instead\n- `console\\.log` => use `src/log.ts`\n' > "$D/CLAUDE.md"
printf 'test("a", () => {});\n' > "$D/tests/a.test.ts"; printf 'test("b", () => {});\n' > "$D/tests/b.test.ts"
printf '{}\n' > "$D/package-lock.json"; printf 'export const x = 1;\n' > "$D/src/app.ts"
git -C "$D" add -A; git -C "$D" commit -qm base; BASE="$(git -C "$D" rev-parse HEAD)"
dd() { (cd "$D" && bash "$DC" --diff "$BASE" 2>&1); }
out="$(dd)"; [ $? -eq 0 ] && pass "--diff: no changes, no complaints" || bad "--diff clean: $out"
git -C "$D" rm -q tests/b.test.ts
out="$(dd)"; [ $? -eq 1 ] && echo "$out" | grep -q 'tests/b.test.ts' && echo "$out" | grep -q 'fix:' && pass "--diff: a deleted test file FAILs, with a fix" || bad "--diff deleted test: $out"
git -C "$D" checkout -q HEAD -- tests/b.test.ts
printf 'test.skip("a", () => {});\n' > "$D/tests/a.test.ts"
out="$(dd)"; [ $? -eq 1 ] && echo "$out" | grep -q 'skip' && pass "--diff: an added skip marker FAILs" || bad "--diff skip: $out"
git -C "$D" checkout -q -- tests/a.test.ts
printf '{"lockfileVersion": 3}\n' > "$D/package-lock.json"
out="$(dd)"; [ $? -eq 1 ] && echo "$out" | grep -q 'package-lock.json' && echo "$out" | grep -q 'dep:' && pass "--diff: a lockfile change without a dep: reason FAILs" || bad "--diff dep: $out"
mkdir -p "$D/.scratch/x"; printf -- '- dep: date-fns, because moment is deprecated\n' > "$D/.scratch/x/progress.md"
out="$(dd)"; [ $? -eq 0 ] && pass "--diff: a dep: line in the change records the reason" || bad "--diff dep reason: $out"
printf 'import m from "moment";\nexport const d = moment(1);\nconsole.log(d); // kit-allow: debug build only, remove by 2027-01\n' > "$D/src/app.ts"
out="$(dd)"; [ $? -eq 1 ] && echo "$out" | grep -q 'src/app.ts:2' && echo "$out" | grep -q 'use `src/dates.ts`' && ! echo "$out" | grep -q 'src/app.ts:3' \
  && pass "--diff: a banned API FAILs naming the replacement; kit-allow exempts a line" || bad "--diff banned: $out"
git -C "$D" add -A; git -C "$D" commit -qm "more"; out="$(dd)"
echo "$out" | grep -q 'src/app.ts:2' && pass "--diff: committed changes since <base> count too" || bad "--diff committed: $out"
rm -rf "$D"
exit $STATUS
