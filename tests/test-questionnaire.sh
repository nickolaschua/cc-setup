#!/usr/bin/env bash
# test-questionnaire.sh: questionnaire.sh builds the one-file page from data.json, refuses
# bad cards with a fix, merges answer files into decisions.md, and marks notes as ticketed.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
C="$KIT/scripts/questionnaire.sh"
export AGENTIC_KIT_HOME="$KIT"
PY=python; python3 -c "" >/dev/null 2>&1 && PY=python3
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }
bash -n "$C" && pass "syntax" || bad "syntax"

R="$(mktemp -d)"; git -C "$R" init -q -b main; git -C "$R" config core.autocrlf false
git -C "$R" config user.name t; git -C "$R" config user.email t@t
Q="$R/.scratch/fixes/questionnaire"; mkdir -p "$Q/img" "$Q/answers" "$R/notes" "$R/src"
echo "The position cards confuse traders." > "$R/notes/cards.md"
echo "Totals are off by the fee." > "$R/notes/totals.md"
echo "export const fee = 1" > "$R/src/totals.ts"
git -C "$R" add -A; git -C "$R" commit -qm base
SHA="$(git -C "$R" rev-parse HEAD)"
# a 1x1 png
$PY -c "import base64,sys; open(sys.argv[1],'wb').write(base64.b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg=='))" "$Q/img/cards-today.png"

# write_data <python that edits d>: writes the good fixture, then applies the edit
write_data() {
$PY - "$Q/data.json" "$SHA" "$1" <<'PY'
import json, sys
path, sha, edit = sys.argv[1:4]
def opts(ui):
    o = []
    for k, c in (("A", "Superficial"), ("B", "small"), ("C", 2)):   # C: an old card, written with a number
        x = {"key": k, "name": "Option " + k, "sentence": "It changes " + k + ".", "effect": "It affects " + k + ".", "complexity": c}
        if ui: x["html"] = "<div style='padding:8px'>mock " + k + "</div>"
        o.append(x)
    return o
d = {"title": "Fixes", "commit": sha, "problems": [
  {"id": "P-01", "title": "Only the picked card is explained", "note": "notes/cards.md", "nature": "misconception", "ui": True,
   "summary": "A trader can't compare the cards.", "details": "Four cards.\n\nOne sentence.", "where": "Deal > Position",
   "files": ["src/cards.ts"], "today": {"text": "Only one card has a sentence.", "pics": [{"label": "Live app", "src": "img/cards-today.png"}]},
   "options": opts(True), "recommended": "A", "why": "Cheapest and clearest.", "related": ["P-02"]},
  {"id": "P-02", "title": "Totals ignore the fee", "note": "notes/totals.md", "nature": "math-error",
   "summary": "The total is wrong.", "files": ["src/totals.ts"], "today": {"text": "sum() skips the fee."},
   "options": opts(False), "recommended": "B", "why": "Fixes the source."}]}
exec(edit)
json.dump(d, open(path, "w", encoding="utf-8"), indent=1)
PY
}
run() { (cd "$R" && bash "$C" "$@" 2>&1); }
# refused <name> <edit> <text the error must contain>
refused() { write_data "$2"; out="$(run build fixes)"; rc=$?
  [ $rc -eq 1 ] && echo "$out" | grep -q "$3" && echo "$out" | grep -q "fix:" && pass "$1" || bad "$1: rc=$rc $out"; }

write_data "pass"
out="$(run build fixes)"; rc=$?
H="$Q/questionnaire.html"
[ $rc -eq 0 ] && [ -s "$H" ] && pass "build writes questionnaire.html" || bad "build: rc=$rc $out"
grep -q '"P-01"' "$H" && grep -q 'data:image/png;base64,' "$H" && ! grep -q '__QUESTIONNAIRE_DATA__' "$H" \
  && pass "the page carries the cards and its pictures in one file" || bad "page content"
! grep -qE 'src="https?://|href="https?://' "$H" && pass "the page loads nothing from the network" || bad "page has external links"
grep -q 'Critical' "$H" && grep -q 'Someday' "$H" && grep -q '"complexity": "Superficial"' "$H" && grep -q '"complexity": "Small"' "$H" && grep -q '"complexity": "Deep"' "$H" \
  && pass "the page carries the Urgency words, and shows Complexity as a word (old number 2 = Deep)" || bad "page scales"
KEY="$(echo "$out" | sed -n 's/^key: //p')"; [ -n "$KEY" ] && pass "build prints the key answers must carry" || bad "no key: $out"

rm "$Q/data.json"; out="$(run build fixes)"; [ $? -eq 1 ] && echo "$out" | grep -q "fix:" && pass "no data.json is refused, naming the fix" || bad "missing data: $out"
refused "fewer than 3 options is refused" "d['problems'][1]['options'].pop()" "3 or 4 options"
refused "unknown Nature is refused and lists the values" "d['problems'][0]['nature']='typo'" "math-error"
refused "Complexity 0 is refused, listing the five words" "d['problems'][0]['options'][0]['complexity']=0" "Fundamental, Deep, Moderate, Small, Superficial"
refused "Complexity banana is refused, listing the five words" "d['problems'][0]['options'][0]['complexity']='banana'" "Fundamental, Deep, Moderate, Small, Superficial"
refused "a recommendation that isn't an option is refused" "d['problems'][0]['recommended']='Z'" "recommended"
refused "a UI problem needs a picture of today" "d['problems'][0]['today'].pop('pics')" "today"
refused "a UI problem needs a mockup on every option" "d['problems'][0]['options'][1].pop('html')" "mockup"
refused "a missing picture file is refused" "d['problems'][0]['today']['pics'][0]['src']='img/none.png'" "img/none.png"
refused "a mockup with a script is refused" "d['problems'][0]['options'][0]['html']='<script>x</script>'" "script"
refused "a missing note is refused" "d['problems'][1]['note']='notes/gone.md'" "notes/gone.md"
refused "a duplicate id is refused" "d['problems'][1]['id']='P-01'" "twice"

# answers
write_data "pass"; run build fixes >/dev/null
ans() { # ans <file> <by> <P-01 choice> <P-01 urgency> <P-02 choice> [key]
  $PY - "$Q/answers/$1" "$2" "$3" "$4" "$5" "${6:-$KEY}" <<'PY'
import json, sys
f, by, c1, u1, c2, key = sys.argv[1:7]
json.dump({"questionnaire": key, "by": by, "saved": "2026-12-18T10:00:00Z",
  "answers": {"P-01": {"choice": c1, "urgency": json.loads(u1), "comment": "from " + by}, "P-02": {"choice": c2, "urgency": None, "comment": ""}}}, open(f, "w"))
PY
}
ans ole.json Ole A '"Low"' B; ans nick.json Nick A '"urgent"' C
out="$(run answers fixes)"; rc=$?
D="$Q/decisions.md"
sec() { awk -v s="$1" '/^## /{on=index($0,"## " s)==1} on' "$D"; }
[ $rc -eq 0 ] && [ -s "$D" ] && pass "answers writes decisions.md" || bad "answers: rc=$rc $out"
sec Decided | grep -q "^### P-01" && sec Decided | grep -q "Choice: A" && ! sec Decided | grep -q "^### P-02" \
  && pass "an agreed problem is Decided" || bad "decided: $(cat "$D")"
sec Decided | grep -q "Urgency: Urgent (" && sec Decided | grep -q "Ole Low" && sec Decided | grep -q "Nature: misconception" && sec Decided | grep -q "Complexity: Superficial" \
  && pass "Decided carries the most urgent Urgency given (Urgent before Low, not alphabetical), Nature and the option's Complexity, as words" || bad "classification: $(sec Decided)"
sec Decided | grep -q "notes/cards.md" && sec Decided | grep -q "from Ole" && pass "Decided links the note and keeps the comments" || bad "note/comments"
sec Disagreement | grep -q "^### P-02" && sec Disagreement | grep -q "Ole: B" && sec Disagreement | grep -q "Nick: C" \
  && pass "different picks are a Disagreement, with who chose what" || bad "disagreement: $(cat "$D")"

echo "export const fee = 2" > "$R/src/totals.ts"; ans nick.json Nick A 2 B; ans ole.json Ole A 4 B     # answers saved before the words
run answers fixes >/dev/null
sec Decided | grep -q "Urgency: Urgent (Nick Urgent, Ole Low)" && sec Decided | grep -q "Complexity: Small" \
  && pass "old saved answers (urgency 2 and 4) are read and shown as Urgent and Low" || bad "old answers: $(sec Decided)"
sec Decided | grep -q "^### P-02" && sec Decided | grep -q "changed since" && pass "code changed since the build is flagged on the decision" || bad "stale: $(sec Decided)"
git -C "$R" checkout -q -- src/totals.ts

ans nick.json Nick later 2 none; ans ole.json Ole later 3 none; run answers fixes >/dev/null
sec Later | grep -q "^### P-01" && sec "None of these" | grep -q "^### P-02" && pass "Later and None of these get their own sections" || bad "later/none: $(cat "$D")"

ans old.json Old A 1 A other-key; out="$(run answers fixes)"
[ $? -eq 1 ] && echo "$out" | grep -q "old.json" && echo "$out" | grep -q "fix:" && pass "answers from another build are refused, naming the fix" || bad "key mismatch: $out"
rm "$Q/answers/old.json"
ans bad.json Bad A '"banana"' A; out="$(run answers fixes)"
[ $? -eq 1 ] && echo "$out" | grep -q "Critical, Urgent, Normal, Low, Someday" && echo "$out" | grep -q "fix:" && pass "urgency banana in an answers file is refused, listing the five words" || bad "bad urgency: $out"
ans bad.json Bad Q 1 A; out="$(run answers fixes)"
[ $? -eq 1 ] && echo "$out" | grep -q "fix:" && pass "an unknown choice is refused" || bad "bad choice: $out"
rm "$Q/answers"/*.json; out="$(run answers fixes)"
[ $? -eq 1 ] && echo "$out" | grep -q "fix:" && pass "no answer files is refused, naming the fix" || bad "no answers: $out"

# mark
out="$(run mark fixes P-01 '#12')"
[ $? -eq 0 ] && grep -q '^> Ticketed: #12' "$R/notes/cards.md" && pass "mark writes the ticket into the note" || bad "mark: $out"
run mark fixes P-01 '#12' >/dev/null; [ "$(grep -c '^> Ticketed:' "$R/notes/cards.md")" = 1 ] && pass "marking twice writes one line" || bad "mark twice"
out="$(run build fixes)"; [ $? -eq 1 ] && echo "$out" | grep -q "already ticketed" && echo "$out" | grep -q "fix:" \
  && pass "a ticketed note can't go into a new questionnaire" || bad "ticketed rebuild: $out"
out="$(run nope fixes)"; [ $? -eq 2 ] && pass "unknown command is a usage error" || bad "usage: $out"
exit $STATUS
