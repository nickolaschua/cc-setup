#!/usr/bin/env bash
# test-implement-spec.sh: replays Matt Pocock's /implement-spec git choreography with
# ticket.sh (integration branch, one worktree per implementer, claim -> work -> done ->
# merge, then integration -> main) for every tracker setup, plus kit-init's tracker docs.
# It checks the git and ticket mechanics, not whether a model follows the tracker doc.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
T="$KIT/scripts/ticket.sh"
STATUS=0
pass() { echo "ok   - $1"; }
bad()  { echo "FAIL - $1"; STATUS=1; }
PY=python; python3 -c "" >/dev/null 2>&1 && PY=python3
native() { if command -v cygpath >/dev/null 2>&1; then cygpath -m "$1"; else printf '%s' "$1"; fi; }
cfg() { git -C "$1" config user.name "$2"; git -C "$1" config user.email "$2@x"; git -C "$1" config core.autocrlf false; }
tk() { local d="$1"; shift; (cd "$d" && bash "$T" "$@" 2>&1); }
field() { grep -E "^\*\*$2:\*\*" "$1"/.scratch/due-dates/issues/$3-*.md | sed -E 's/^\*\*[^*]+:\*\* //'; }
W="$(mktemp -d)"

# implement <repo> <NN> <agent>: one implementer, in its own worktree off 'integ', as /implement-spec runs it.
implement() {
  local r="$1" nn="$2" who="$3" wt="$W/wt-$1-$2"
  git -C "$W/$r" worktree add -q -b "t$nn" "$wt" integ || return 1
  tk "$wt" claim due-dates "$nn" --as "$who" >/dev/null || return 1
  echo "$nn" > "$wt/work-$nn.txt"
  tk "$wt" done due-dates "$nn" --as "$who" --note "npm test: ok" >/dev/null || return 1
  git -C "$wt" add -A && git -C "$wt" commit -qm "feat(due-dates-$nn): work" || return 1
  git -C "$W/$r" merge -q --no-edit "t$nn" >/dev/null 2>&1   # the merger subagent, on integ
}

# ---- 1. local tracker, shared remote
git init -q --bare -b main "$W/o.git"
git clone -q "$W/o.git" "$W/lead" 2>/dev/null; cfg "$W/lead" lead
printf 'MODE: team\nLEAD: lead\nTRACKER: local\n' > "$W/lead/CLAUDE.md"
mkdir -p "$W/lead/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$W/lead/.scratch/"
git -C "$W/lead" add -A; git -C "$W/lead" commit -qm spec; git -C "$W/lead" push -q origin main
git clone -q "$W/o.git" "$W/bob" 2>/dev/null; cfg "$W/bob" bob
git -C "$W/lead" switch -qc integ

implement lead 01 "impl-a (lead)" && pass "local: implementer claims, finishes and merges 01 from a worktree" || bad "local: implementer 01"
out="$(tk "$W/bob" claim due-dates 01)"; [ $? -eq 1 ] && echo "$out" | grep -q "already claimed by 'impl-a (lead)'" \
  && pass "local: a second run can't take a claimed ticket" || bad "local: second run took 01: $out"
git -C "$W/lead" worktree add -q --detach "$W/stale" integ; git -C "$W/stale" checkout -q integ~1 2>/dev/null
out="$(tk "$W/stale" done due-dates 01 --as intruder --note "x: y")"; [ $? -eq 1 ] && echo "$out" | grep -q "owned by 'impl-a (lead)'" \
  && pass "local: done checks the owner on origin, not the worktree's stale copy" || bad "local: intruder closed 01: $out"
tk "$W/lead" frontier due-dates | grep -q '^02' && pass "local: frontier on integ opens 02 once 01 is merged" || bad "local: frontier on integ"
implement lead 02 "impl-b (lead)" && pass "local: 02 is claimable while 01's done is only on integ" || bad "local: implementer 02"
git -C "$W/lead" switch -q main; git -C "$W/lead" pull -q
git -C "$W/lead" merge -q --no-edit integ >/dev/null 2>&1 && pass "local: integ merges into main with no ticket conflicts" \
  || { bad "local: integ -> main conflicted: $(git -C "$W/lead" diff --name-only --diff-filter=U | tr '\n' ' ')"; git -C "$W/lead" merge --abort; }
[ "$(field "$W/lead" Owner 01)" = "impl-a (lead)" ] && [ "$(field "$W/lead" Status 01)" = done ] && [ "$(field "$W/lead" Status 02)" = done ] \
  && pass "local: main ends with each ticket owned and done" || bad "local: final state 01=$(field "$W/lead" Owner 01)/$(field "$W/lead" Status 01)"

# ---- 2. local tracker, no remote: worktrees share refs, so a claim takes a lock there
S="$W/solo"; git init -q -b main "$S"; cfg "$S" solo
printf 'TRACKER: local\n' > "$S/CLAUDE.md"; mkdir -p "$S/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$S/.scratch/"
git -C "$S" add -A; git -C "$S" commit -qm spec; git -C "$S" switch -qc integ
git -C "$S" worktree add -q -b other "$W/solo-b" integ
implement solo 01 "impl-a (solo)" && pass "no remote: implementer claims and finishes 01" || bad "no remote: implementer 01"
out="$(tk "$W/solo-b" claim due-dates 01 --as "impl-b (solo)")"; [ $? -eq 1 ] && echo "$out" | grep -q "already claimed by 'impl-a (solo)'" \
  && pass "no remote: a run in another worktree can't take the same ticket" || bad "no remote: double claim: $out"
tk "$W/solo-b" claim due-dates 01 --as "impl-a (solo)" >/dev/null && pass "no remote: the owner can re-claim" || bad "no remote: owner re-claim"
tk "$S" release due-dates 01 --as "impl-a (solo)" >/dev/null && tk "$W/solo-b" claim due-dates 01 --as "impl-b (solo)" >/dev/null \
  && pass "no remote: release frees the lock" || bad "no remote: release"

# ---- 3. github tracker (fake gh): claims are comments, pulled copies are gitignored
export FAKE_GH_DB="$(native "$W/gh.json")"
export AGENTIC_KIT_GH="$PY $(native "$KIT/tests/fake_gh.py")"
G="$W/gh"; git init -q -b main "$G"; cfg "$G" lead
printf 'TRACKER: github\n' > "$G/CLAUDE.md"; printf '.scratch/*/issues/\n' > "$G/.gitignore"
mkdir -p "$G/.scratch"; cp -r "$KIT/tests/fixtures/due-dates" "$G/.scratch/"
git -C "$G" add -A; git -C "$G" commit -qm spec
tk "$G" push due-dates >/dev/null || bad "github: push"
git -C "$G" switch -qc integ
implement gh 1 "impl-a (lead)" && pass "github: implementer claims and closes #1 from a worktree" || bad "github: implementer 1"
out="$(tk "$G" claim due-dates 1 --as "impl-b (lead)")"; [ $? -eq 1 ] && echo "$out" | grep -qE "already (claimed by|done)" \
  && pass "github: a second run can't take #1" || bad "github: second run took #1: $out"
implement gh 2 "impl-b (lead)" && pass "github: #2 opens once #1 is closed" || bad "github: implementer 2"
[ "$($PY -c "import json,sys;print([i['state'] for i in json.load(open(sys.argv[1]))['issues']])" "$FAKE_GH_DB")" = "['CLOSED', 'CLOSED']" ] \
  && pass "github: every issue is closed" || bad "github: issues not all closed"
git -C "$G" switch -q main; git -C "$G" merge -q --no-edit integ >/dev/null 2>&1 && pass "github: integ merges into main cleanly" || bad "github: integ -> main"

# ---- 4. kit-init writes the tracker docs Matt's skills read, and never overwrites them
init() { (cd "$1" && AGENTIC_KIT_HOME="$KIT" bash "$KIT/scripts/kit-init.sh" "${@:2}" 2>&1); }
for tr in local github; do
  K="$W/init-$tr"; git init -q -b main "$K"; cfg "$K" lead
  init "$K" --tracker "$tr" >/dev/null
  d="$K/docs/agents/issue-tracker.md"
  [ -f "$d" ] && grep -q "ticket.sh claim" "$d" && grep -q '\.scratch/<slug>' "$d" && ! grep -qE '^\[(local|github)\]' "$d" \
    && pass "kit-init --tracker $tr: writes the tracker doc, routed through ticket.sh" || bad "kit-init $tr: tracker doc"
  [ "$tr" = github ] && { grep -q "ticket.sh push" "$d" && ! grep -q "claims land on the default branch" "$d" && pass "kit-init: github doc has only github lines" || bad "kit-init: github lines"; }
  [ "$tr" = local ] && { grep -q "claims land on the default branch" "$d" && ! grep -q "ticket.sh push" "$d" && pass "kit-init: local doc has only local lines" || bad "kit-init: local lines"; }
  [ -f "$K/docs/agents/domain.md" ] && grep -q '::' "$K/docs/agents/domain.md" && pass "kit-init --tracker $tr: writes domain.md" || bad "kit-init $tr: domain.md"
  grep -q '^## Agent skills' "$K/CLAUDE.md" && grep -q 'docs/agents/issue-tracker.md' "$K/CLAUDE.md" && pass "kit-init --tracker $tr: CLAUDE.md has the Agent skills block" || bad "kit-init $tr: Agent skills block"
done
K="$W/init-local"; printf '# Issue tracker: GitHub\nmy edits\n' > "$K/docs/agents/issue-tracker.md"   # as /setup-matt-pocock-skills writes it
out="$(init "$K" --tracker github)"
grep -q "my edits" "$K/docs/agents/issue-tracker.md" && echo "$out" | grep -q "docs/agents/issue-tracker.md exists (kept)" && echo "$out" | grep -q "fix: merge in" \
  && pass "kit-init leaves an existing tracker doc alone and says what to merge" || bad "kit-init overwrote the tracker doc: $out"
# Default tracker (D21): github when origin is on GitHub and gh is logged in, else local with a note.
tracker_of() { sed -n 's/^TRACKER: //p' "$1/CLAUDE.md"; }
K="$W/def-noremote"; git init -q -b main "$K"; cfg "$K" lead; out="$(init "$K")"
[ "$(tracker_of "$K")" = local ] && echo "$out" | grep -q "^note: tickets are local files: origin isn't a GitHub repo. fix:" \
  && pass "default tracker: no GitHub remote -> local, and says why" || bad "default no remote: $(tracker_of "$K") / $out"
K="$W/def-gh"; git init -q -b main "$K"; cfg "$K" lead; git -C "$K" remote add origin https://github.com/acme/app.git; out="$(init "$K")"
[ "$(tracker_of "$K")" = github ] && grep -qxF '.scratch/*/issues/' "$K/.gitignore" && grep -q "ticket.sh push" "$K/docs/agents/issue-tracker.md" \
  && pass "default tracker: GitHub remote + gh logged in -> github" || bad "default github: $(tracker_of "$K") / $out"
K="$W/def-nogh"; git init -q -b main "$K"; cfg "$K" lead; git -C "$K" remote add origin git@github.com:acme/app.git; out="$(FAKE_GH_FAIL=1 init "$K")"
[ "$(tracker_of "$K")" = local ] && echo "$out" | grep -q "gh CLI is missing or not logged in. fix:" \
  && pass "default tracker: gh not logged in -> local, and says why" || bad "default no gh: $(tracker_of "$K") / $out"
K="$W/def-forced"; git init -q -b main "$K"; cfg "$K" lead; git -C "$K" remote add origin https://github.com/acme/app.git; init "$K" --tracker local >/dev/null
[ "$(tracker_of "$K")" = local ] && pass "--tracker local wins over the GitHub default" || bad "--tracker local ignored: $(tracker_of "$K")"
K="$W/init-own"; git init -q -b main "$K"; cfg "$K" lead; printf '# Mine\n' > "$K/CLAUDE.md"
out="$(init "$K")"; echo "$out" | grep -q "## Agent skills" && ! grep -q "Agent skills" "$K/CLAUDE.md" \
  && pass "kit-init prints the Agent skills block for an existing CLAUDE.md" || bad "kit-init Agent skills hint: $out"

K="$W/init-codex"; git init -q -b main "$K"; cfg "$K" lead
init "$K" --agent codex >/dev/null
grep -q 'CLAUDE.md' "$K/AGENTS.md" && grep -q 'worker' "$K/AGENTS.md" && grep -q '.scratch/<slug>' "$K/AGENTS.md" \
  && pass "kit-init --agent codex: AGENTS.md points at CLAUDE.md, with the spawn rule" || bad "kit-init AGENTS.md"
printf '# Theirs\n' > "$K/AGENTS.md"; out="$(init "$K" --agent codex)"
grep -q '^# Theirs' "$K/AGENTS.md" && ! grep -q 'CLAUDE.md' "$K/AGENTS.md" && echo "$out" | grep -q "AGENTS.md exists" \
  && pass "kit-init leaves an existing AGENTS.md alone and says what to add" || bad "kit-init AGENTS.md overwrite: $out"
K="$W/init-claude"; git init -q -b main "$K"; cfg "$K" lead; init "$K" >/dev/null
[ ! -f "$K/AGENTS.md" ] && pass "kit-init without --agent writes no AGENTS.md" || bad "kit-init wrote AGENTS.md by default"

K="$W/init-claude"   # commit-msg hook: warns when a ticket's commit isn't {type}(<slug>-<NN>): ...
mkdir -p "$K/.scratch/dd/evidence"; echo "- ok" > "$K/.scratch/dd/evidence/01.md"; git -C "$K" add -A
out="$(git -C "$K" commit -qm "stuff" 2>&1)"; rc=$?
[ $rc -eq 0 ] && echo "$out" | grep -q "dd-01" && echo "$out" | grep -q "fix:" && pass "commit-msg hook warns (never blocks) on an unformatted ticket commit" || bad "commit-msg warn: rc=$rc $out"
echo "- more" >> "$K/.scratch/dd/evidence/01.md"; git -C "$K" add -A
out="$(git -C "$K" commit -qm "feat(dd-01): set a due date" 2>&1)"; ! echo "$out" | grep -q 'commit-msg' && pass "commit-msg hook is silent on {type}(<slug>-<NN>): ..." || bad "commit-msg false warning: $out"

rm -rf "$W" 2>/dev/null
exit $STATUS
