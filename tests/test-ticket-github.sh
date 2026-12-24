#!/usr/bin/env bash
# test-ticket-github.sh: TRACKER: github end to end, against a fake gh (offline, deterministic).
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
T="$KIT/scripts/ticket.sh"; RC="$KIT/scripts/ready-check.sh"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }
PY=python; python3 -c "" >/dev/null 2>&1 && PY=python3
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

W="$(mktemp -d)"; R="$W/repo"
export FAKE_GH_DB="$(native "$W/gh.json")"
export AGENTIC_KIT_GH="$PY $(native "$KIT/tests/fake_gh.py")"
git init -q -b main "$R"; git -C "$R" config user.name alice; git -C "$R" config user.email a@x; git -C "$R" config core.autocrlf false
printf 'MODE: solo\nTRACKER: github\nGATE_DEFAULT: full\n' > "$R/CLAUDE.md"
cp -r "$KIT/tests/fixtures/app/." "$R/"; mkdir -p "$R/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$R/.scratch/"
rm -rf "$R/.scratch/due-dates/cold-read"
# ticket 02 is an old draft, written when the scales were numbers
sed -i.bak 's/^\*\*Urgency:\*\* Normal/**Urgency:** 3/; s/^\*\*Complexity:\*\* Small/**Complexity:** 4/' "$R/.scratch/due-dates/issues/02-overdue-first.md" && rm -f "$R/.scratch/due-dates/issues/"*.bak
git -C "$R" add -A; git -C "$R" commit -qm init
D="$R/.scratch/due-dates"; I="$D/issues"
db() { $PY -c "import json,sys;d=json.load(open(sys.argv[1]));print(eval(sys.argv[2]))" "$FAKE_GH_DB" "$1"; }
as() { local who="$1"; shift; (cd "$R" && bash "$T" "$@" --as "$who" 2>&1); }

out="$(cd "$R" && bash "$RC" due-dates --no-write 2>&1)"
echo "$out" | grep -q "not on GitHub yet" && echo "$out" | grep -q "ticket.sh push due-dates" && pass "drafts not pushed: the gate says to push them" || bad "draft detection: $out"

out="$(cd "$R" && bash "$T" push due-dates 2>&1)"; rc=$?
[ $rc -eq 0 ] && [ "$(db 'len(d["issues"])')" = 2 ] && pass "push creates one issue per draft ticket" || bad "push: $out"
[ -f "$I/1-set-and-clear-a-due-date.md" ] && [ -f "$I/2-overdue-todos-listed-first.md" ] && [ -z "$(ls "$I"/0*.md 2>/dev/null)" ] \
  && pass "drafts are replaced by pulled copies named by issue number" || { bad "pulled files"; ls "$I"; }
[ "$(db 'd["issues"][1]["body"].splitlines()[0]')" = "**Blocked by:** #1" ] && pass "blockers are rewritten to issue numbers" || bad "blocker mapping: $(db 'd["issues"][1]["body"][:80]')"
[ "$(db 'd["issues"][1]["blockedBy"]')" = "[1]" ] && pass "native GitHub dependency is set too" || bad "native dependency"
[ "$(db 'sorted(d["issues"][0]["labels"])')" = "['complexity:moderate', 'nature:missing-feature', 'ready-for-agent', 'risk:high', 'spec:due-dates', 'urgency:urgent']" ] && pass "Mode, Risk, Urgency, Nature and Complexity become lowercase word labels" || bad "labels: $(db 'd["issues"][0]["labels"]')"
[ "$(db 'sorted(l for l in d["issues"][1]["labels"] if l[:3] in ("urg", "com"))')" = "['complexity:small', 'urgency:normal']" ] && grep -q '^\*\*Urgency:\*\* Normal$' "$I/2-overdue-todos-listed-first.md" \
  && pass "an old draft with Urgency: 3 and Complexity: 4 is pushed as urgency:normal and complexity:small" || bad "old draft labels: $(db 'd["issues"][1]["labels"]')"
grep -q '^\*\*Owner:\*\* unclaimed' "$I/1-set-and-clear-a-due-date.md" && grep -q '^\*\*Risk:\*\* high' "$I/1-set-and-clear-a-due-date.md" \
  && grep -q '^\*\*Blocked by:\*\* #1' "$I/2-overdue-todos-listed-first.md" && pass "pulled tickets use the same fields as local ones" || bad "rendered fields"
grep -q '^\*\*Urgency:\*\* Urgent$' "$I/1-set-and-clear-a-due-date.md" && grep -q '^\*\*Nature:\*\* missing-feature$' "$I/1-set-and-clear-a-due-date.md" \
  && grep -q '^\*\*Complexity:\*\* Moderate$' "$I/1-set-and-clear-a-due-date.md" && [ "$(grep -c '^\*\*Urgency:' "$I/1-set-and-clear-a-due-date.md")" = 1 ] \
  && pass "classification labels come back as fields, once" || bad "classification not rendered: $(grep -E 'Urgency|Nature|Complexity' "$I"/1-*.md)"

out="$(cd "$R" && bash "$RC" due-dates --no-write 2>&1)"
echo "$out" | grep -q "tickets refreshed from github" && echo "$out" | grep -q "needs a passing cold read" && ! echo "$out" | grep -qE "Blocked by|Mode must|Risk must|doesn't exist" \
  && pass "gate refreshes from GitHub; only cold reads are missing" || bad "gate after push: $out"

mkdir -p "$D/cold-read"
for f in "$I"/*.md; do n="$(basename "$f" | cut -d- -f1)"; printf 'verdict: pass\nticket-sha256: %s\n' "$(bash "$RC" --hash "$f")" > "$D/cold-read/$n.md"; done
(cd "$R" && bash "$RC" due-dates --no-write --quiet >/dev/null 2>&1) && pass "with cold reads it's READY" || bad "not READY with cold reads"

as alice claim due-dates 1 >/dev/null; [ $? -eq 0 ] && grep -q '^\*\*Owner:\*\* alice' "$I/1-set-and-clear-a-due-date.md" && pass "alice claims #1 (a claim comment)" || bad "alice claim"
(cd "$R" && bash "$RC" due-dates --no-write --quiet >/dev/null 2>&1) && pass "claiming doesn't make the cold read stale" || bad "claim invalidated the cold read"
$AGENTIC_KIT_GH issue edit 1 --add-label urgency:critical --remove-label urgency:urgent >/dev/null   # someone re-triages on GitHub
(cd "$R" && bash "$RC" due-dates --no-write --quiet >/dev/null 2>&1) && grep -q '^\*\*Urgency:\*\* Critical$' "$I/1-set-and-clear-a-due-date.md" \
  && pass "relabelling on GitHub flows back and keeps the cold read valid" || bad "relabel: $(grep Urgency "$I"/1-*.md)"
$AGENTIC_KIT_GH issue edit 1 --add-label urgency:4 --remove-label urgency:critical >/dev/null    # an issue labelled before the words
$AGENTIC_KIT_GH issue edit 1 --add-label complexity:5 --remove-label complexity:moderate >/dev/null
(cd "$R" && bash "$RC" due-dates --no-write --quiet >/dev/null 2>&1) && grep -q '^\*\*Urgency:\*\* Low$' "$I/1-set-and-clear-a-due-date.md" \
  && grep -q '^\*\*Complexity:\*\* Superficial$' "$I/1-set-and-clear-a-due-date.md" \
  && pass "old number labels (urgency:4, complexity:5) are shown as Low and Superficial, and the gate still passes" || bad "old labels: $(grep -E 'Urgency|Complexity' "$I"/1-*.md)"
[ "$(db 'sorted(l for l in d["issues"][0]["labels"] if l[:3] in ("urg", "com"))')" = "['complexity:5', 'urgency:4']" ] && pass "pull leaves the old labels on the issue alone" || bad "pull edited labels"
$AGENTIC_KIT_GH issue edit 1 --add-label urgency:urgent --remove-label urgency:4 >/dev/null
$AGENTIC_KIT_GH issue edit 1 --add-label complexity:moderate --remove-label complexity:5 >/dev/null
out="$(as bob claim due-dates 1)"; [ $? -eq 1 ] && echo "$out" | grep -q "already claimed by 'alice'" && pass "bob can't take alice's ticket" || bad "bob stole #1: $out"
out="$(as bob claim due-dates 2)"; [ $? -eq 1 ] && echo "$out" | grep -q "blocked by #1" && pass "bob can't claim #2 while #1 is open" || bad "blocked claim: $out"
out="$(as bob release due-dates 1)"; [ $? -eq 1 ] && pass "only the owner can release" || bad "bob released alice's ticket"
as alice release due-dates 1 >/dev/null && grep -q '^\*\*Owner:\*\* unclaimed' "$I/1-set-and-clear-a-due-date.md" && pass "alice releases #1" || bad "release"

# The race: both post a claim comment at once; exactly one wins.
(as alice claim due-dates 1 > "$W/a.txt"; echo "rc=$?" >> "$W/a.txt") &
(as bob claim due-dates 1 > "$W/b.txt"; echo "rc=$?" >> "$W/b.txt") &
wait
wins="$(cat "$W/a.txt" "$W/b.txt" | grep -c '^rc=0')"
[ "$wins" = 1 ] && pass "simultaneous claims: exactly one wins" || { bad "race produced $wins winners"; cat "$W/a.txt" "$W/b.txt"; }
winner="$(grep -l '^rc=0' "$W/a.txt" >/dev/null && echo alice || echo bob)"

out="$(cd "$R" && bash "$T" frontier due-dates --as "$winner" 2>&1)"
echo "$out" | grep -q '^1' && ! echo "$out" | grep -q '^2' && pass "frontier: #1 (yours), not #2 (blocked)" || bad "frontier: $out"
as "$winner" done due-dates 1 --note "verified: npm test" >/dev/null && [ "$(db 'd["issues"][0]["state"]')" = CLOSED ] \
  && grep -q '^\*\*Status:\*\* done' "$I/1-set-and-clear-a-due-date.md" && pass "done closes the issue with a comment" || bad "done"
as bob claim due-dates 2 >/dev/null && pass "#2 is claimable once #1 is closed" || bad "unblocked claim"
as bob block due-dates 2 --note "needs a schema change" >/dev/null && grep -q '^\*\*Status:\*\* blocked' "$I/2-overdue-todos-listed-first.md" \
  && [ -z "$(cd "$R" && bash "$T" frontier due-dates --as bob)" ] && pass "block labels the issue and drops it from the frontier" || bad "github block"

$PY - "$FAKE_GH_DB" <<'EOF'
import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["issues"][1]["body"]=d["issues"][1]["body"].replace("Ordering","Sorting"); json.dump(d,open(p,"w"))
EOF
out="$(cd "$R" && bash "$RC" due-dates --no-write 2>&1)"
echo "$out" | grep -q "cold read 2 is stale" && pass "someone edits an issue on GitHub: its cold read goes stale" || bad "edit not detected: $out"

out="$(cd "$R" && FAKE_GH_FAIL=1 bash "$RC" due-dates --no-write 2>&1)"; rc=$?
[ $rc -eq 1 ] && echo "$out" | grep -q "couldn't refresh tickets from github" && echo "$out" | grep -q -- "--offline" && pass "no network: the gate fails closed, with a fix" || bad "offline failure: $out"
out="$(cd "$R" && FAKE_GH_FAIL=1 bash "$RC" due-dates --no-write --offline 2>&1)"
! echo "$out" | grep -q "couldn't refresh" && pass "--offline checks the last pulled copy" || bad "--offline still pulled"
# A draft with a value outside the scale is refused before anything is created.
printf '# 03: Bad scale\n\n**Blocked by:** None (can start immediately)\n\n**Owner:** unclaimed\n\n**Urgency:** banana\n\n**Nature:** other\n\n**Complexity:** Small\n\n**Status:** ready-for-agent\n\n- [ ] x\n' > "$I/03-bad-scale.md"
out="$(cd "$R" && bash "$T" push due-dates 2>&1)"; rc=$?
[ $rc -eq 1 ] && echo "$out" | grep -q "Critical, Urgent, Normal, Low, Someday" && echo "$out" | grep -q "fix:" && [ "$(db 'len(d["issues"])')" = 2 ] \
  && pass "push refuses Urgency: banana, lists the five words and creates nothing" || bad "bad scale push: rc=$rc $out"
rm -rf "$W"
exit $STATUS
