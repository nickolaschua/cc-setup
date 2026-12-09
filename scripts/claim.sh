#!/usr/bin/env bash
# claim.sh: claim a ticket so nobody else, human or agent, works on it.
#
#   claim.sh <slug> <NN> [--as <name>]     claim (sets Owner + Status: in-progress)
#   claim.sh <slug> <NN> --release         give it back (Owner: unclaimed)
#
# With an 'origin' remote (team mode), the claim is a commit pushed straight to the
# default branch from a temporary worktree, so your current branch is untouched.
# The first push wins: if the push is rejected, it re-fetches and re-checks.
# Without a remote (solo), it edits and commits in place.
# It refuses tickets that someone else owns, and tickets whose blockers aren't done.
# Exit codes: 0 claimed/released, 1 refused, 2 usage error.
set -u
usage() { echo "usage: claim.sh <slug> <NN> [--as <name>] [--release]" >&2; exit 2; }
[ $# -ge 2 ] || usage
SLUG="$1"; NN="$2"; shift 2
ME=""; RELEASE=0
while [ $# -gt 0 ]; do
  case "$1" in --as) ME="${2:-}"; shift ;; --release) RELEASE=1 ;; *) usage ;; esac; shift
done
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "claim: not in a git repo" >&2; exit 2; }
cd "$ROOT"
ME="${ME:-$(git config user.name)}"
[ -n "$ME" ] || { echo "claim: set git user.name or pass --as <name>" >&2; exit 2; }
ME_SED="$(printf '%s' "$ME" | sed 's/[\/&]/\\&/g')"

field() { tr -d '\r' < "$1" | grep -E "^\*\*$2:\*\*" | head -1 | sed -E "s/^\*\*[^*]+:\*\*[[:space:]]*//; s/[[:space:]]+$//"; }

# claim_in <dir>: edit the ticket inside <dir>. Prints the ticket path; returns 1 if refused.
claim_in() {
  local dir="$1" t owner st ref b
  t="$(ls "$dir/.scratch/$SLUG/issues/$NN"-*.md 2>/dev/null | head -1)"
  [ -n "$t" ] || { echo "claim: no ticket $NN in .scratch/$SLUG/issues/" >&2; return 1; }
  owner="$(field "$t" Owner)"
  if [ "$RELEASE" = 1 ]; then
    [ "$owner" = "$ME" ] || { echo "claim: ticket $NN is owned by '${owner:-nobody}', not you; only the owner releases it" >&2; return 1; }
    sed -i.bak -E 's/^\*\*Owner:\*\*.*/**Owner:** unclaimed/; s/^\*\*Status:\*\*.*/**Status:** ready-for-agent/' "$t"
  else
    case "$owner" in ""|unclaimed|"$ME") ;; *) echo "claim: ticket $NN is already claimed by '$owner'. Pick another ticket on the frontier." >&2; return 1 ;; esac
    st="$(field "$t" Status)"
    [ "$st" = done ] && { echo "claim: ticket $NN is already done" >&2; return 1; }
    for ref in $(field "$t" 'Blocked by' | grep -oE '(^|[^0-9])[0-9]{2,3}([^0-9]|$)' | grep -oE '[0-9]+'); do
      b="$(ls "$dir/.scratch/$SLUG/issues/$ref"-*.md 2>/dev/null | head -1)"
      [ -n "$b" ] && [ "$(field "$b" Status)" = done ] || { echo "claim: ticket $NN is blocked by $ref, which isn't done yet" >&2; return 1; }
    done
    sed -i.bak -E "s/^\*\*Owner:\*\*.*/**Owner:** $ME_SED/; s/^\*\*Status:\*\*.*/**Status:** in-progress/" "$t"
  fi
  rm -f "$t.bak"
  echo "$t"
}

verb="claim"; [ "$RELEASE" = 1 ] && verb="release"
MSG="chore($SLUG-$NN): $verb for $ME"

if ! git remote get-url origin >/dev/null 2>&1; then
  t="$(claim_in "$ROOT")" || exit 1
  git add "$t" && git commit -qm "$MSG" -- "$t" && echo "${verb}ed $SLUG-$NN for $ME (local commit, no remote)"
  exit 0
fi

DEF="$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"
DEF="${DEF:-main}"
for attempt in 1 2 3; do
  git fetch -q origin "$DEF" || { echo "claim: git fetch failed" >&2; exit 1; }
  TMP="$(mktemp -d)"; rmdir "$TMP"
  git worktree add -q --detach "$TMP" "origin/$DEF" || { echo "claim: couldn't create a temp worktree" >&2; exit 1; }
  if ! t="$(claim_in "$TMP")"; then git worktree remove --force "$TMP"; exit 1; fi
  git -C "$TMP" add "$t" && git -C "$TMP" commit -qm "$MSG"
  if git -C "$TMP" push -q origin "HEAD:$DEF" 2>/dev/null; then
    git worktree remove --force "$TMP"
    echo "${verb}ed $SLUG-$NN for $ME (pushed to origin/$DEF; pull to see it)"
    exit 0
  fi
  git worktree remove --force "$TMP"
  echo "claim: someone pushed first, re-checking ($attempt/3)..." >&2
done
echo "claim: gave up after 3 rejected pushes. Pull and try again." >&2
exit 1
