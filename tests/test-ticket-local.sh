#!/usr/bin/env bash
# test-ticket-local.sh: TRACKER: local. Two people race for tickets through a shared bare remote.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
C="$KIT/scripts/ticket.sh"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }
bash -n "$C" && pass "syntax" || bad "syntax"

W="$(mktemp -d)"
git init -q --bare -b main "$W/origin.git"
git clone -q -c core.autocrlf=false "$W/origin.git" "$W/seed" 2>/dev/null
git -C "$W/seed" config user.name seed; git -C "$W/seed" config user.email s@s; git -C "$W/seed" config core.autocrlf false
mkdir -p "$W/seed/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$W/seed/.scratch/due-dates"
git -C "$W/seed" add -A; git -C "$W/seed" commit -qm fixture; git -C "$W/seed" push -q origin main
for who in alice bob; do
  git clone -q -c core.autocrlf=false "$W/origin.git" "$W/$who"
  git -C "$W/$who" config user.name "$who"; git -C "$W/$who" config user.email "$who@x"; git -C "$W/$who" config core.autocrlf false
done
owner() { git -C "$W/seed" pull -q; grep -E '^\*\*Owner:' "$W/seed/.scratch/due-dates/issues/$1"-*.md | sed 's/^\*\*Owner:\*\* //'; }

(cd "$W/alice" && bash "$C" claim due-dates 01 >/dev/null 2>&1) && [ "$(owner 01)" = alice ] && pass "alice claims 01; it lands on origin/main" || bad "alice claim"
[ -z "$(git -C "$W/alice" status --porcelain)" ] && pass "claiming leaves alice's working tree untouched" || bad "alice tree dirty"
out="$(cd "$W/bob" && bash "$C" claim due-dates 01 2>&1)"; rc=$?
[ $rc -eq 1 ] && echo "$out" | grep -q "already claimed by 'alice'" && pass "bob can't take alice's ticket" || bad "bob stole 01: $out"
out="$(cd "$W/bob" && bash "$C" claim due-dates 02 2>&1)"; rc=$?
[ $rc -eq 1 ] && echo "$out" | grep -q "blocked by 01" && pass "bob can't claim 02 while 01 isn't done" || bad "blocked claim: $out"
(cd "$W/alice" && bash "$C" claim due-dates 01 >/dev/null 2>&1) && pass "re-claiming your own ticket is fine" || bad "self re-claim"
out="$(cd "$W/bob" && bash "$C" release due-dates 01 2>&1)"; [ $? -eq 1 ] && pass "only the owner can release" || bad "bob released alice's ticket"
(cd "$W/alice" && bash "$C" release due-dates 01 >/dev/null 2>&1) && [ "$(owner 01)" = unclaimed ] && pass "alice releases 01" || bad "release"
(cd "$W/bob" && bash "$C" claim due-dates 01 --as "ralph (bob)" >/dev/null 2>&1) && [ "$(owner 01)" = "ralph (bob)" ] && pass "--as claims for an agent" || bad "--as"

# Solo: no remote, so it commits in place.
S="$(mktemp -d)"; git -C "$S" init -q -b main; git -C "$S" config core.autocrlf false; git -C "$S" config user.name solo; git -C "$S" config user.email s@s
mkdir -p "$S/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$S/.scratch/due-dates"; git -C "$S" add -A; git -C "$S" commit -qm f
(cd "$S" && bash "$C" claim due-dates 01 >/dev/null 2>&1) && grep -q '^\*\*Owner:\*\* solo' "$S/.scratch/due-dates/issues/01-set-due-date.md" \
  && [ -z "$(git -C "$S" status --porcelain)" ] && pass "solo: claim commits in place" || bad "solo claim"
out="$(cd "$S" && bash "$C" frontier due-dates 2>&1)"
echo "$out" | grep -q '^01' && ! echo "$out" | grep -q '^02' && pass "frontier: 01 (yours), not 02 (blocked)" || bad "frontier: $out"
out="$(cd "$S" && bash "$C" done due-dates 01 2>&1)"; [ $? -eq 2 ] && echo "$out" | grep -q 'fix: add --note' && grep -q '^\*\*Status:\*\* ready' "$S/.scratch/due-dates/issues/01-set-due-date.md" \
  && pass "done without --note is refused, naming the fix" || bad "done without evidence: $out"
(cd "$S" && bash "$C" done due-dates 01 --note "npm test: 12 passed" >/dev/null 2>&1) && grep -q '^\*\*Status:\*\* done' "$S/.scratch/due-dates/issues/01-set-due-date.md" \
  && grep -q 'due-dates-01 done by solo: npm test: 12 passed' "$S/.scratch/due-dates/evidence/01.md" \
  && [ -n "$(git -C "$S" status --porcelain)" ] && pass "done edits in place, left for the work commit" || bad "local done"
out="$(cd "$S" && bash "$C" frontier due-dates 2>&1)"; echo "$out" | grep -q '^02' && pass "frontier: 02 opens once 01 is done" || bad "frontier after done: $out"
(cd "$S" && bash "$C" pull due-dates >/dev/null 2>&1) && pass "pull is a harmless no-op in local mode" || bad "local pull"
rm -rf "$W" "$S"
exit $STATUS
