#!/usr/bin/env bash
# test-ready-check.sh: behaviour tests for scripts/ready-check.sh using the due-dates fixture.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
RC="$KIT/scripts/ready-check.sh"
FIX="$KIT/tests/fixtures/due-dates"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }

# expect <exit code> <name> [grep pattern for output]: runs ready-check in $R
expect() {
  local want="$1" name="$2" pat="${3:-}"; shift 3 2>/dev/null || shift 2
  out="$(cd "$R" && bash "$RC" due-dates "$@" 2>&1)"; rc=$?
  if [ "$rc" != "$want" ]; then bad "$name (exit $rc, wanted $want)"; echo "$out" | sed 's/^/      /'; return; fi
  if [ -n "$pat" ] && ! echo "$out" | grep -qiE "$pat"; then bad "$name (output lacks /$pat/)"; echo "$out" | sed 's/^/      /'; return; fi
  pass "$name"
}

coldread() { # coldread <NN> <verdict>
  local t; t="$(ls "$R/.scratch/due-dates/issues/$1"-*.md)"
  printf 'verdict: %s\nticket: %s\nticket-sha256: %s\n\n## What I would build\nok\n' \
    "$2" "$(basename "$t")" "$(bash "$RC" --hash "$t")" > "$R/.scratch/due-dates/cold-read/$1.md"
}

# Fresh temp repo: a contracts commit on main, then the fixture, then cold reads.
setup() {
  R="$(mktemp -d)"
  git -C "$R" init -q -b main && git -C "$R" config core.autocrlf false && git -C "$R" config user.email t@t && git -C "$R" config user.name tester
  mkdir -p "$R/src/contracts" && echo "export type Todo = { dueDate?: string }" > "$R/src/contracts/todo.ts"
  git -C "$R" add -A && git -C "$R" commit -qm "contracts" && SHA="$(git -C "$R" rev-parse --short HEAD)"
  cp -r "$KIT/tests/fixtures/app/." "$R/"; mkdir -p "$R/.scratch" && cp -r "$FIX" "$R/.scratch/due-dates"
  mkdir -p "$R/.scratch/due-dates/cold-read"  # git keeps no empty dirs, so the fixture can't carry it
  sed -i.bak "s/CONTRACT_SHA/$SHA/" "$R/.scratch/due-dates/spec.md" && rm -f "$R/.scratch/due-dates/spec.md.bak"
  coldread 01 pass; coldread 02 pass
}
teardown() { rm -rf "$R"; }
ed() { sed -i.bak "$1" "$2" && rm -f "$2.bak"; }

bash -n "$RC" && pass "syntax" || bad "syntax"

setup
expect 0 "complete full spec is READY" "^READY"
[ -f "$R/.scratch/due-dates/READY" ] && pass "READY file written" || bad "READY file written"
grep -q '^level: full' "$R/.scratch/due-dates/READY" && pass "READY records level" || bad "READY records level"
expect 0 "--no-write still passes" "^READY" --no-write
teardown

setup; printf 'MODE: team\nLEAD: tester\n' > "$R/CLAUDE.md"
expect 0 "team mode: contracts commit on main passes" "is on main"
git -C "$R" switch -qc side && echo x > "$R/x" && git -C "$R" add x && git -C "$R" commit -qm side
SIDE="$(git -C "$R" rev-parse --short HEAD)"; git -C "$R" switch -q main
ed "s/Contracts commit: [0-9a-f]*/Contracts commit: $SIDE/" "$R/.scratch/due-dates/spec.md"
expect 1 "team mode: contracts not on main fails" "not on main"
ed "s/Contracts commit: [0-9a-f]*/Contracts commit: /" "$R/.scratch/due-dates/spec.md"
expect 1 "team mode: missing contracts commit fails" "no contracts commit"
teardown

setup; printf -- '- Which date format?\n' >> "$R/.scratch/due-dates/spec.md"
# The appended line lands under "## Further Notes", so add a real open question instead:
ed '/^## Open Questions/a\
- Should overdue be computed in UTC?' "$R/.scratch/due-dates/spec.md"
expect 1 "open question blocks the gate" "open questions"
teardown

setup; ed '/^## Open Questions/a\
<!-- this comment is fine -->' "$R/.scratch/due-dates/spec.md"
expect 0 "HTML comments under Open Questions are ignored" "^READY"
teardown

setup; ed 's/^quality: production/quality: /' "$R/.scratch/due-dates/spec.md"
expect 1 "missing quality bar fails" "quality bar"
teardown

setup; ed '/^## User Stories/,/^## Implementation/{/^1\./d;/^2\./d;/^3\./d;}' "$R/.scratch/due-dates/spec.md"
expect 1 "full: empty User Stories fails" "User Stories' is empty"
expect 0 "lite: User Stories not required" "^READY" --level lite
teardown

setup; echo "- [ ] TODO decide error format" >> "$R/.scratch/due-dates/issues/02-overdue-first.md"
expect 1 "TODO in a ticket fails" "TODO"
teardown

setup; ed '/^\*\*Blocked by:\*\*/d' "$R/.scratch/due-dates/issues/02-overdue-first.md"; coldread 02 pass
expect 1 "missing Blocked by fails" "Blocked by"
teardown

setup; ed 's/^\*\*Blocked by:\*\* 01/**Blocked by:** 03/' "$R/.scratch/due-dates/issues/02-overdue-first.md"; coldread 02 pass
expect 1 "Blocked by a missing ticket fails" "doesn't exist"
teardown

setup; ed 's/^\*\*Mode:\*\* AFK/**Mode:** sometimes/' "$R/.scratch/due-dates/issues/02-overdue-first.md"; coldread 02 pass
expect 1 "full: bad Mode fails" "Mode must be"
expect 0 "lite: Mode not checked" "^READY" --level lite
teardown

setup; ed 's/date returns 400/date returns 422/' "$R/.scratch/due-dates/issues/01-set-due-date.md"
grep -q 'returns 422' "$R/.scratch/due-dates/issues/01-set-due-date.md" || { echo "FAIL - test setup: ticket edit didn't apply (fixture wording changed?)"; STATUS=1; }
expect 1 "editing a ticket makes its cold read stale" "stale"
teardown

setup
ed 's/^\*\*Owner:\*\* unclaimed/**Owner:** alice/; s/^\*\*Status:\*\* ready-for-agent/**Status:** in-progress/; 0,/- \[ \]/s/- \[ \]/- [x]/' \
  "$R/.scratch/due-dates/issues/01-set-due-date.md"
expect 0 "claiming and ticking a ticket keeps its cold read valid" "^READY"
teardown

setup; coldread 01 fail
expect 1 "failed cold read blocks the gate" "verdict is 'fail'"
teardown

# Classification (D21, D23): every level, every ticket; relabelling keeps the cold read.
T2rel=".scratch/due-dates/issues/02-overdue-first.md"
UW="Urgency must be one of: Critical, Urgent, Normal, Low, Someday"
CW="Complexity must be one of: Fundamental, Deep, Moderate, Small, Superficial"
setup; ed '/^\*\*Urgency:\*\*/d' "$R/$T2rel"
expect 1 "lite: missing Urgency fails, listing the five words" "$UW" --level lite
teardown
setup; ed 's/^\*\*Urgency:\*\* Normal/**Urgency:** Low/; s/^\*\*Complexity:\*\* Small/**Complexity:** Superficial/' "$R/$T2rel"
expect 0 "Urgency: Low and Complexity: Superficial pass" "^READY"
teardown
setup; ed 's/^\*\*Urgency:\*\* Normal/**Urgency:** 4/; s/^\*\*Complexity:\*\* Small/**Complexity:** 5/' "$R/$T2rel"
expect 0 "an old ticket with Urgency: 4 and Complexity: 5 still passes" "^READY"
teardown
setup; ed 's/^\*\*Urgency:\*\* Normal/**Urgency:** sOmEdAy   <!-- note -->/; s/^\*\*Complexity:\*\* Small/**Complexity:** DEEP/' "$R/$T2rel"
expect 0 "the words are accepted in any letter case" "^READY"
teardown
setup; ed 's/^\*\*Urgency:\*\* Normal/**Urgency:** banana/' "$R/$T2rel"
expect 1 "Urgency: banana fails, listing the five words" "$UW"
teardown
setup; ed 's/^\*\*Urgency:\*\* Normal/**Urgency:** 6/' "$R/$T2rel"
expect 1 "Urgency: 6 fails (only the old numbers 1 to 5 are kept)" "$UW"
teardown
setup; ed 's/^\*\*Complexity:\*\* Small/**Complexity:** 0/' "$R/$T2rel"
expect 1 "Complexity: 0 fails, listing the five words" "$CW"
teardown
setup; T2="$R/.scratch/due-dates/issues/02-overdue-first.md"; ed 's/^\*\*Nature:\*\* missing-feature/**Nature:** vibes/' "$T2"
expect 1 "unknown Nature fails and lists the values" "Nature must be one of: math-error, wrong-assumption"
teardown
setup; T2="$R/.scratch/due-dates/issues/02-overdue-first.md"; ed 's/^\*\*Nature:\*\* missing-feature/**Nature:** Wrong-Assumption/' "$T2"
expect 0 "Nature is case-insensitive" "^READY"
teardown
setup; ed 's/^\*\*Urgency:\*\* Urgent/**Urgency:** Critical/; s/^\*\*Complexity:\*\* Moderate/**Complexity:** 1/' "$R/.scratch/due-dates/issues/01-set-due-date.md"
expect 0 "relabelling Urgency and Complexity keeps the cold read valid" "^READY"
teardown

setup; rm "$R/.scratch/due-dates/cold-read/02.md"
expect 1 "full, <=5 tickets: every ticket needs a cold read" "ticket 02 needs a passing cold read"
expect 0 "lite: only the high-risk ticket needs one" "^READY" --level lite
teardown

setup; rm "$R/.scratch/due-dates/cold-read/01.md"
expect 1 "lite: high-risk ticket without a cold read fails" "ticket 01 needs" --level lite
teardown

setup; ed '/^| test /d; /^| typecheck /d' "$R/.scratch/due-dates/context.md"
expect 1 "no verified commands fails" "no verified command"
teardown

setup; ed 's/^| test | `npm test` | `Tests: 14 passed, 14 total` |/| test | `npm test` | |/; /^| typecheck /d' "$R/.scratch/due-dates/context.md"
expect 1 "a command without proof doesn't count" "no verified command"
teardown

setup; ed 's#src/todo/service.ts::TodoService::list#src/todo/store.ts::TodoStore::list#' "$R/.scratch/due-dates/context.md"
expect 1 "context.md naming code that doesn't exist fails" "points at code that doesn't exist"
teardown

setup; ed 's/^gate: full/gate: lite/' "$R/.scratch/due-dates/spec.md"; rm "$R/.scratch/due-dates/cold-read/02.md"
expect 0 "level comes from spec frontmatter" "level: lite"
teardown

setup; ed '/^gate: full/d' "$R/.scratch/due-dates/spec.md"; echo "GATE_DEFAULT: lite" > "$R/CLAUDE.md"
expect 0 "level falls back to GATE_DEFAULT in CLAUDE.md" "level: lite"
teardown

R="$(mktemp -d)"; git -C "$R" init -q
out="$(cd "$R" && bash "$RC" nope 2>&1)"; [ $? -eq 1 ] && echo "$out" | grep -q "no spec folder" && pass "missing spec folder fails with a fix" || bad "missing spec folder"
(cd "$R" && bash "$RC" >/dev/null 2>&1); [ $? -eq 2 ] && pass "no args is a usage error (exit 2)" || bad "usage error"
teardown

exit $STATUS
