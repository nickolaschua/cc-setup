#!/usr/bin/env bash
# ready-check.sh: the readiness gate check for cc-setup v2. It is deterministic
# and calls no LLM.
#
#   ready-check.sh <slug> [--level lite|full] [--team|--solo] [--no-write] [--quiet] [--offline]
#   ready-check.sh --hash <ticket.md>     print a ticket's content hash
#
# Checks .scratch/<slug>/ in the current git repo. It is READY when all of these hold:
#   spec.md     has the required sections and an empty "Open Questions"
#   context.md  has at least one verified command with proof, and every code path or
#               path::Symbol it names exists (docs-check.sh)
#   issues/     every ticket has acceptance criteria and Blocked by / Owner
#               (plus Mode / Risk at the full level)
#   cold-read/  required tickets have a passing cold read whose hash matches the ticket
#   team mode   the spec names a contracts commit that is on the main branch
#
# TRACKER: github (project CLAUDE.md): it first refreshes issues/ from GitHub with
# 'ticket.sh pull'; --offline skips that and checks the last pulled copy.
# On success it writes .scratch/<slug>/READY (unless --no-write).
# Exit codes: 0 ready, 1 not ready, 2 usage error.
# Every failure prints the check that failed and how to fix it.
set -u

die_usage() { echo "usage: ready-check.sh <slug> [--level lite|full] [--team|--solo] [--no-write] [--quiet] [--offline] | --hash <file>" >&2; exit 2; }

sha256() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum | cut -d' ' -f1
  else shasum -a 256 | cut -d' ' -f1; fi
}

# A ticket's hash ignores Owner and Status lines and checkbox state. Claiming or
# ticking a ticket must not invalidate its cold read; editing what it asks for must.
ticket_hash() {
  tr -d '\r' < "$1" \
    | grep -vE '^\*\*(Owner|Status|Urgency|Nature|Complexity):\*\*' \
    | sed -E 's/^([[:space:]]*)- \[[xX ]\]/\1- [ ]/' \
    | sha256
}

# Drop HTML comments (single- and multi-line) and CRLF line endings.
strip() {
  tr -d '\r' < "$1" | awk '
    { line=$0; out="" }
    { while (1) {
        if (inc) { e=index(line,"-->"); if (!e) { line=""; break } line=substr(line,e+3); inc=0 }
        s=index(line,"<!--"); if (!s) { out=out line; break }
        out=out substr(line,1,s-1); line=substr(line,s+4); inc=1
      } print out }'
}

# Print the body of a "## <title>" section (title matched as a prefix, case-insensitive).
section() {
  strip "$1" | awk -v t="$2" '
    BEGIN { t=tolower(t) }
    /^## / { h=tolower(substr($0,4)); sub(/[[:space:]]+\[.*$/,"",h); insec=(index(h,t)==1); next }
    insec { print }'
}
has_section() { strip "$1" | grep -qiE "^## $2"; }
field() { strip "$1" | grep -iE "^\*\*$2:\*\*" | head -1 | sed -E "s/^\*\*[^*]+:\*\*[[:space:]]*//; s/[[:space:]]+$//"; }

[ $# -ge 1 ] || die_usage
if [ "$1" = "--hash" ]; then [ -f "${2:-}" ] || die_usage; ticket_hash "$2"; exit 0; fi

SLUG=""; LEVEL=""; MODE=""; WRITE=1; QUIET=0; OFFLINE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --level) LEVEL="${2:-}"; shift ;;
    --team) MODE=team ;; --solo) MODE=solo ;;
    --no-write) WRITE=0 ;; --quiet) QUIET=1 ;; --offline) OFFLINE=1 ;;
    -*) die_usage ;;
    *) [ -z "$SLUG" ] && SLUG="$1" || die_usage ;;
  esac; shift
done
[ -n "$SLUG" ] || die_usage

ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
D="$ROOT/.scratch/$SLUG"
SPEC="$D/spec.md"; CTX="$D/context.md"; ISSUES="$D/issues"; CR="$D/cold-read"
PROJ="$ROOT/CLAUDE.md"

FAILS=0
fail() { FAILS=$((FAILS+1)); echo "FAIL  $1"; echo "      fix: $2"; }
ok()   { [ "$QUIET" = 1 ] || echo "ok    $1"; }

if [ ! -d "$D" ]; then
  fail "no spec folder at .scratch/$SLUG" "run the readiness-gate skill for '$SLUG', or check the slug"
  echo "NOT READY ($FAILS problem)"; exit 1
fi

# ---- level and mode: flag > spec frontmatter > project CLAUDE.md > default ----
if [ -z "$LEVEL" ] && [ -f "$SPEC" ]; then
  LEVEL="$(tr -d '\r' < "$SPEC" | awk 'NR==1&&/^---$/{f=1;next} f&&/^---$/{exit} f&&/^gate:/{sub(/^gate:[[:space:]]*/,"");sub(/[[:space:]#].*$/,"");print}')"
fi
[ -z "$LEVEL" ] && [ -f "$PROJ" ] && LEVEL="$(grep -iE '^GATE_DEFAULT:' "$PROJ" | head -1 | sed -E 's/^[^:]+:[[:space:]]*//' | tr -d '\r ' )"
LEVEL="$(echo "${LEVEL:-lite}" | tr 'A-Z' 'a-z')"
case "$LEVEL" in lite|full) ;; *) fail "unknown gate level '$LEVEL'" "use 'gate: lite' or 'gate: full' in spec.md frontmatter"; LEVEL=lite ;; esac
if [ -z "$MODE" ]; then
  MODE="$( [ -f "$PROJ" ] && grep -iE '^MODE:' "$PROJ" | head -1 | sed -E 's/^[^:]+:[[:space:]]*//' | tr -d '\r ' | tr 'A-Z' 'a-z')"
  MODE="${MODE:-solo}"
fi
TRACKER="$( [ -f "$PROJ" ] && grep -iE '^TRACKER:' "$PROJ" | head -1 | sed -E 's/^[^:]+:[[:space:]]*//' | tr -d '\r ' | tr 'A-Z' 'a-z')"
TRACKER="${TRACKER:-local}"
[ "$QUIET" = 1 ] || echo "== ready-check: $SLUG (level: $LEVEL, mode: $MODE, tracker: $TRACKER) =="
if [ "$TRACKER" != local ] && [ "$OFFLINE" = 0 ]; then
  if out="$(cd "$ROOT" && bash "$(dirname "$0")/ticket.sh" pull "$SLUG" --quiet 2>&1)"; then ok "tickets refreshed from $TRACKER"
  else fail "couldn't refresh tickets from $TRACKER: $(echo "$out" | head -1 | sed 's/^ticket: //')" \
    "$(echo "$out" | grep -m1 'fix:' | sed 's/^[[:space:]]*fix:[[:space:]]*//')${out:+ (or check the last pulled copy with --offline)}"; fi
fi

# ---- spec.md ----
if [ ! -f "$SPEC" ]; then
  fail "spec.md missing" "write .scratch/$SLUG/spec.md from templates/spec.md"
else
  req="Problem Statement|Solution|Out of Scope|Open Questions"
  [ "$LEVEL" = full ] && req="$req|User Stories|Implementation Decisions|Testing Decisions"
  [ "$MODE" = team ] && req="$req|Contracts"
  IFS='|'; for s in $req; do
    if ! has_section "$SPEC" "$s"; then fail "spec.md has no '## $s' section" "add it (see templates/spec.md)"
    elif [ "$s" != "Open Questions" ] && [ -z "$(section "$SPEC" "$s" | tr -d '[:space:]')" ]; then
      fail "spec.md section '$s' is empty" "fill it in"
    fi
  done; unset IFS
  oq="$(section "$SPEC" "Open Questions" | grep -vE '^[[:space:]]*(-|\*)?[[:space:]]*(none\.?)?[[:space:]]*$')"
  if [ -n "$oq" ]; then
    fail "spec.md still has open questions: $(echo "$oq" | head -1 | cut -c1-80)" "answer them (grill again), or move them to Out of Scope"
  else ok "spec.md sections present, no open questions"; fi
  q="$(tr -d '\r' < "$SPEC" | awk 'NR==1&&/^---$/{f=1;next} f&&/^---$/{exit} f&&/^quality:/{sub(/^quality:[[:space:]]*/,"");sub(/[[:space:]#].*$/,"");print}')"
  case "$q" in prototype|production|library) ok "quality bar: $q" ;;
    *) fail "spec.md has no quality bar" "set 'quality: prototype|production|library' in the frontmatter" ;; esac

  if [ "$MODE" = team ]; then
    sha="$(section "$SPEC" "Contracts" | grep -ioE 'contracts commit:[[:space:]]*[0-9a-f]{7,40}' | head -1 | grep -oE '[0-9a-f]{7,40}$')"
    if [ -z "$sha" ]; then
      fail "team mode: no contracts commit in spec.md" "the lead commits the API shapes, types, schema and stubs to main, then adds 'Contracts commit: <sha>' under ## Contracts"
    elif ! git -C "$ROOT" cat-file -e "$sha^{commit}" 2>/dev/null; then
      fail "contracts commit $sha does not exist here" "git fetch, or fix the sha"
    else
      main=""
      for b in origin/main origin/master main master; do git -C "$ROOT" rev-parse -q --verify "$b" >/dev/null && { main="$b"; break; }; done
      if [ -n "$main" ] && ! git -C "$ROOT" merge-base --is-ancestor "$sha" "$main"; then
        fail "contracts commit $sha is not on $main yet" "merge the contracts to main before anyone builds in parallel"
      else ok "contracts commit $sha is on ${main:-HEAD}"; fi
    fi
  fi
fi

# ---- TODO / TBD anywhere in the gate artifacts ----
for f in "$SPEC" "$CTX" "$ISSUES"/*.md; do
  [ -f "$f" ] || continue
  if strip "$f" | grep -qwE 'TODO|TBD|FIXME'; then fail "${f#$ROOT/} contains TODO/TBD" "resolve it or move it to Out of Scope"; fi
done

# ---- context.md ----
if [ ! -f "$CTX" ]; then
  fail "context.md missing" "write .scratch/$SLUG/context.md from templates/context.md"
else
  rows="$(section "$CTX" "Verified Commands" | grep -E '^\|' | grep -vE '^\|[[:space:]:-]+\|' | tail -n +2 \
    | awk -F'|' '{c=$3; p=$4; gsub(/[[:space:]`]/,"",c); gsub(/[[:space:]`]/,"",p); if (c!="" && p!="") n++} END{print n+0}')"
  if [ "$rows" -lt 1 ]; then
    fail "context.md has no verified command with proof" "run the test/build commands and record command + trimmed output in the Verified Commands table"
  else ok "context.md: $rows verified command(s)"; fi
  if dc="$(cd "$ROOT" && bash "$(dirname "$0")/docs-check.sh" --files "${CTX#$ROOT/}" --quiet --no-update 2>&1)"; then
    ok "context.md: its code references exist"
  else
    fail "context.md points at code that doesn't exist: $(echo "$dc" | grep -m1 '^FAIL' | sed -E 's/^FAIL[[:space:]]+[^ ]+ //')" \
      "update the Code Map / No-touch Zones to match the code (all of them: docs-check.sh --files ${CTX#$ROOT/}; just changed code? graphify update .)"
  fi
  if [ "$LEVEL" = full ]; then
    for s in "Glossary and ADRs" "No-touch Zones"; do
      has_section "$CTX" "$s" && [ -n "$(section "$CTX" "$s" | tr -d '[:space:]')" ] \
        || fail "context.md has no filled '## $s' section (full gate)" "fill it in (see templates/context.md)"
    done
  fi
fi

# ---- tickets ----
TICKETS=""; N=0; HIGH=""
SCALES="$(bash "$(dirname "$0")/ticket.sh" scales 2>/dev/null)"
[ -n "$SCALES" ] || { echo "ready-check: can't read the Urgency and Complexity scales from ticket.sh. fix: re-run the kit's install.sh --apply" >&2; exit 2; }
words() { printf '%s\n' "$SCALES" | awk -F'|' -v c="$1" '$1==c{printf "%s%s", s, $2; s=", "}'; }
on_scale() { printf '%s\n' "$SCALES" | awk -F'|' -v c="$1" -v v="$(printf '%s' "$2" | cut -d' ' -f1 | tr 'A-Z' 'a-z')" '$1==c{n++; if (v==tolower($2) || v==n"") ok=1} END{exit !ok}'; }
NATURES="math-error|wrong-assumption|misconception|unrealistic|logic-bug|data-issue|missing-feature|other"   # templates/ticket.md lists them too
if [ ! -d "$ISSUES" ] || [ -z "$(ls "$ISSUES"/[0-9]*.md 2>/dev/null)" ]; then
  fail "no tickets in .scratch/$SLUG/issues/" "split the spec into NN-<name>.md tracer-bullet tickets (templates/ticket.md)"
else
  for t in "$ISSUES"/[0-9]*.md; do
    N=$((N+1)); b="$(basename "$t")"; nn="${b%%-*}"; TICKETS="$TICKETS $nn"
    [ -n "$(field "$t" 'Blocked by')" ] || fail "$b: no '**Blocked by:**'" "list blocking tickets, or 'None (can start immediately)'"
    grep -qE '^\*\*Owner:\*\*' "$t" || fail "$b: no '**Owner:**' line" "add '**Owner:** unclaimed'"
    grep -qE '^[[:space:]]*- \[[ xX]\]' "$t" || fail "$b: no acceptance criteria" "add '- [ ] ...' checkboxes"
    on_scale urgency "$(field "$t" Urgency)" || fail "$b: Urgency must be one of: $(words urgency)" "set '**Urgency:** <one of them>', Critical = most urgent (github: label urgency:<word>)"
    on_scale complexity "$(field "$t" Complexity)" || fail "$b: Complexity must be one of: $(words complexity)" "set '**Complexity:** <one of them>', Fundamental = deepest (github: label complexity:<word>)"
    case "|$NATURES|" in *"|$(field "$t" Nature | cut -d' ' -f1 | tr 'A-Z' 'a-z')|"*) ;; *) fail "$b: Nature must be one of: ${NATURES//|/, }" "set '**Nature:** <one of them>', the direction to tackle it from (github: label nature:<value>)" ;; esac
    if [ "$LEVEL" = full ]; then
      case "$(field "$t" Mode | cut -d' ' -f1 | tr 'a-z' 'A-Z')" in AFK|HITL) ;; *) fail "$b: Mode must be AFK or HITL" "set '**Mode:** AFK' or HITL (github: label ready-for-agent or ready-for-human)" ;; esac
      case "$(field "$t" Risk | cut -d' ' -f1 | tr 'A-Z' 'a-z')" in low|high) ;; *) fail "$b: Risk must be low or high" "set '**Risk:** low' or high (github: label risk:low or risk:high)" ;; esac
    fi
    [ "$(field "$t" Risk | cut -d' ' -f1 | tr 'A-Z' 'a-z')" = high ] && HIGH="$HIGH $nn"
    # Every ticket number named in "Blocked by" must exist.
    for ref in $(field "$t" 'Blocked by' | grep -oE '#[0-9]+|(^|[^0-9#])[0-9]{2,3}([^0-9]|$)' | grep -oE '[0-9]+'); do
      ls "$ISSUES/$ref"-*.md >/dev/null 2>&1 || fail "$b: blocked by $ref, which doesn't exist" "fix the Blocked by line"
    done
  done
  ok "$N ticket(s) checked"
fi

# ---- cold reads ----
PASSED=""; NPASS=0
if [ "$N" -gt 0 ]; then
  for t in "$ISSUES"/[0-9]*.md; do
    b="$(basename "$t")"; nn="${b%%-*}"; c="$CR/$nn.md"
    [ -f "$c" ] || continue
    v="$(tr -d '\r' < "$c" | grep -iE '^verdict:' | head -1 | sed -E 's/^[^:]+:[[:space:]]*//' | tr 'A-Z' 'a-z')"
    h="$(tr -d '\r' < "$c" | grep -iE '^ticket-sha256:' | head -1 | sed -E 's/^[^:]+:[[:space:]]*//')"
    if [ "$h" != "$(ticket_hash "$t")" ]; then fail "cold read $nn is stale (ticket edited after it was read)" "re-run the cold reader on $b"
    elif [ "$v" != pass ]; then fail "cold read $nn verdict is '${v:-missing}'" "answer its blocking questions in the ticket/spec, then re-run the cold reader"
    else PASSED="$PASSED $nn"; NPASS=$((NPASS+1)); fi
  done
  need=""
  for nn in $HIGH; do need="$need $nn"; done
  if [ "$LEVEL" = full ] && [ "$N" -le 5 ]; then need="$TICKETS"; fi
  for nn in $need; do
    case " $PASSED " in *" $nn "*) ;; *) fail "ticket $nn needs a passing cold read" "run the cold-reader agent on ticket $nn" ;; esac
  done
  min=1
  if [ "$LEVEL" = full ] && [ "$N" -gt 5 ]; then min=$(( (N+2)/3 )); [ "$min" -lt 3 ] && min=3; fi
  if [ "$NPASS" -lt "$min" ]; then fail "only $NPASS passing cold read(s); need at least $min" "cold-read the riskiest tickets first"
  else ok "$NPASS passing cold read(s)"; fi
fi

if [ "$FAILS" -gt 0 ]; then
  rm -f "$D/READY"
  echo "NOT READY ($FAILS problem$( [ "$FAILS" -gt 1 ] && echo s ))"
  exit 1
fi

if [ "$WRITE" = 1 ]; then
  {
    echo "ready: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
    echo "level: $LEVEL"; echo "mode: $MODE"
    echo "commit: $(git -C "$ROOT" rev-parse --short HEAD 2>/dev/null || echo none)"
    echo "spec-sha256: $(tr -d '\r' < "$SPEC" | sha256)"
    for t in "$ISSUES"/[0-9]*.md; do echo "ticket $(basename "$t"): $(ticket_hash "$t")"; done
  } > "$D/READY"
fi
echo "READY"
exit 0
