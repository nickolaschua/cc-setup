#!/usr/bin/env bash
# ralph-afk.sh: limit-aware Ralph AFK launcher for mac/linux (and Git Bash).
# It is the twin of ralph-afk.ps1.
#
# Runs bounded headless Ralph iterations (claude -p) over the AFK tickets of a READY
# spec in .scratch/<slug>/. It refuses to start unless ready-check.sh passes.
# On a usage limit it sleeps until the reset (an epoch "resetsAt" in the output),
# or probes every N minutes, then reruns the same iteration from scratch. The
# tickets and progress.md are the only memory between iterations.
#
#   ralph-afk.sh --slug <slug> [--project DIR] [--max-iterations 10] [--max-turns 80]
#                [--max-hours 12] [--grace 120] [--probe-minutes 15]
#   Detached:  nohup ralph-afk.sh --slug my-feature >/dev/null 2>&1 &
#   Watch:     tail -f .scratch/<slug>/ralph.log
#
# Exit codes: 0 complete or budget done · 1 repeated failures · 2 preflight failed
#             3 wall-clock cap · 4 all tickets blocked
set -u

limit_hit()   { printf '%s' "$1" | grep -qiE 'usage limit|rate limit|limit reached|limit will reset|resets? at|resetsAt'; }
reset_epoch() { # prints epoch seconds or nothing
  local e; e="$(printf '%s' "$1" | grep -oiE 'resets?At"?[[:space:]]*[:=][[:space:]]*[0-9]{10,13}' | grep -oE '[0-9]{10,13}' | head -1)"
  [ -z "$e" ] && return 0
  [ "${#e}" -eq 13 ] && e=$((e/1000)); echo "$e"
}
ralph_status() {
  local s; s="$(printf '%s' "$1" | grep -oE 'RALPH_STATUS:[[:space:]]*(CONTINUE|COMPLETE|BLOCKED)' | tail -1 | awk '{print $2}')"
  [ -z "$s" ] && printf '%s' "$1" | grep -q 'RALPH RUN COMPLETE' && s=COMPLETE
  echo "$s"
}

# Sourced by tests: stop here, with only the functions loaded.
[ "${BASH_SOURCE[0]}" != "$0" ] && return 0

PROJECT="."; SLUG=""; MAXI=10; TURNS=80; HOURS=12; GRACE=120; PROBE=15
CLAUDE="claude"; READY="$HOME/.claude/scripts/ready-check.sh"; SKIPGUARD=0
while [ $# -gt 0 ]; do
  case "$1" in
    --project) PROJECT="$2"; shift ;; --slug) SLUG="$2"; shift ;;
    --max-iterations) MAXI="$2"; shift ;; --max-turns) TURNS="$2"; shift ;;
    --max-hours) HOURS="$2"; shift ;; --grace) GRACE="$2"; shift ;;
    --probe-minutes) PROBE="$2"; shift ;; --claude) CLAUDE="$2"; shift ;;
    --ready-check) READY="$2"; shift ;; --skip-guard-check) SKIPGUARD=1 ;;
    *) echo "unknown option: $1" >&2; exit 2 ;;
  esac; shift
done

cd "$PROJECT" || exit 2
SPEC=".scratch/$SLUG"; LOG=""
[ -n "$SLUG" ] && [ -d "$SPEC" ] && LOG="$SPEC/ralph.log"
say() { local l; l="[$(date '+%F %T')] $*"; echo "$l"; [ -n "$LOG" ] && echo "$l" >> "$LOG"; }

fail=0
pf() { say "PREFLIGHT FAIL: $*"; fail=1; }
if [ -z "$SLUG" ]; then pf "--slug is required (the .scratch/<slug> spec to build)"
elif [ ! -d "$SPEC" ]; then pf "$SPEC not found - run the readiness-gate skill first"
elif ! rc="$(bash "$READY" "$SLUG" --no-write --quiet 2>&1)"; then pf "spec '$SLUG' is NOT READY - Ralph only builds READY specs: $rc"; fi
git rev-parse --git-dir >/dev/null 2>&1 || pf "not a git repository"
command -v "$CLAUDE" >/dev/null 2>&1 || [ -x "$CLAUDE" ] || pf "claude not found ($CLAUDE)"
[ -n "$(git status --porcelain 2>/dev/null | grep -v "^?? $SPEC/ralph.log")" ] && pf "uncommitted changes - commit or stash before an AFK run"
if [ "$SKIPGUARD" = 0 ] && ! grep -q 'dangerous-command-guard' "$HOME/.claude/settings.json" 2>/dev/null; then
  pf "dangerous-command-guard hook not registered in ~/.claude/settings.json - refusing --dangerously-skip-permissions without it (run bootstrap/install.sh --apply)"
fi
[ "$fail" = 1 ] && exit 2

PROMPT_TPL='You are one iteration of a Ralph AFK run: slug {SLUG}, iteration {ITER} of {MAX}.
Read ~/.claude/agents/ralph.md and follow it exactly (ignore its frontmatter). Build ONE ticket this iteration.
Tickets and .scratch/{SLUG}/progress.md are the only trusted memory; earlier iterations'"'"' claims are not, their commits are.
If this is the final iteration, or the frontier is empty, write the handoff.
End your output with EXACTLY ONE final line, nothing after it:
RALPH_STATUS: CONTINUE | RALPH_STATUS: COMPLETE | RALPH_STATUS: BLOCKED'

deadline=$(( $(date +%s) + ${HOURS%.*} * 3600 ))
iter=1; consec=0
say "RUN START project=$(pwd) slug=$SLUG maxIterations=$MAXI maxTurns=$TURNS maxHours=$HOURS"
while [ "$iter" -le "$MAXI" ]; do
  [ "$(date +%s)" -gt "$deadline" ] && { say "STOP: wall-clock cap ($HOURS h) reached"; exit 3; }
  prompt="${PROMPT_TPL//\{SLUG\}/$SLUG}"; prompt="${prompt//\{ITER\}/$iter}"; prompt="${prompt//\{MAX\}/$MAXI}"
  say "ITER $iter/$MAXI starting"
  out="$("$CLAUDE" -p "$prompt" --dangerously-skip-permissions --max-turns "$TURNS" 2>&1)"; code=$?
  [ -n "$LOG" ] && printf '%s\n' "$out" >> "$LOG"

  if [ "$code" -ne 0 ] && limit_hit "$out"; then
    e="$(reset_epoch "$out")"
    if [ -n "$e" ]; then
      wake=$((e + GRACE)); [ "$wake" -gt "$deadline" ] && wake=$deadline
      say "LIMIT HIT - sleeping $((wake - $(date +%s)))s until the reset"
      s=$((wake - $(date +%s))); [ "$s" -gt 0 ] && sleep "$s"
    else
      say "LIMIT HIT - reset time unknown; probing every $PROBE min"
      while :; do
        sleep $((PROBE * 60))
        [ "$(date +%s)" -gt "$deadline" ] && { say "STOP: wall-clock cap while waiting on the limit"; exit 3; }
        "$CLAUDE" -p "Reply with the single word OK." --max-turns 1 >/dev/null 2>&1 && { say "limit lifted"; break; }
        say "still limited"
      done
    fi
    say "relaunching iteration $iter fresh from the tickets"
    continue
  fi

  if [ "$code" -ne 0 ]; then
    consec=$((consec+1)); say "ITER $iter FAILED (exit $code) - failure $consec/2"
    [ "$consec" -ge 2 ] && { say "STOP: 2 consecutive non-limit failures - see the log"; exit 1; }
    iter=$((iter+1)); continue
  fi
  consec=0
  st="$(ralph_status "$out")"
  [ -z "$st" ] && { st=CONTINUE; say "WARN: no RALPH_STATUS line; assuming CONTINUE"; }
  say "ITER $iter done - status: $st"
  [ "$st" = COMPLETE ] && { say "RUN COMPLETE - read $SPEC/handoff-<date>.md"; exit 0; }
  [ "$st" = BLOCKED ] && { say "RUN BLOCKED - read the handoff for blockers"; exit 4; }
  iter=$((iter+1))
done
say "STOP: iteration budget exhausted ($MAXI) - read $SPEC/progress.md and the latest handoff"
exit 0
