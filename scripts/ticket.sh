#!/usr/bin/env bash
# ticket.sh: the one ticket CLI. Works the same whatever tracker the repo uses.
#
#   ticket.sh claim    <slug> <NN> [--as <name>]   take a ticket (refuses owned or blocked ones)
#   ticket.sh release  <slug> <NN> [--as <name>]   give it back (owner only)
#   ticket.sh done     <slug> <NN> [--as <name>] --note "<command>: <key output>"   evidence required
#   ticket.sh block    <slug> <NN> [--as <name>] --note <why>   park it for a human
#   ticket.sh frontier <slug> [--as <name>] [--afk] startable tickets: not done, unowned (or yours), blockers done
#   ticket.sh push     <slug>                       publish draft tickets to the tracker (github)
#   ticket.sh pull     <slug> [--quiet]             refresh the local copy of the tickets (github)
#
# Tracker: 'TRACKER: local|github' in the project CLAUDE.md (default local).
#   local   tickets are .scratch/<slug>/issues/NN-*.md in the repo. Claims are pushed to
#           origin's default branch from a temp worktree (first push wins); 'done' edits
#           the file in place so it rides along with the work commit.
#   github  tickets are GitHub issues labelled spec:<slug>. 'pull' renders them into
#           .scratch/<slug>/issues/<number>-*.md in the same format, so ready-check, cold
#           reads and Ralph work unchanged. Claims are comments ('claim: <name>'); the
#           earliest claim after the owner's last release wins, because GitHub comment
#           ids only go up. Needs the gh CLI (logged in) and python.
#           AGENTIC_KIT_GH overrides the gh command (used by tests).
# Exit codes: 0 ok, 1 refused/failed, 2 usage error.
set -u
SCALES='urgency|Critical|drop other work; the output is wrong or misleading today
urgency|Urgent|do it next
urgency|Normal|do it in the usual order
urgency|Low|do it when convenient
urgency|Someday|fine to leave until someone needs it
complexity|Fundamental|a basic assumption, changes across many layers
complexity|Deep|changes several connected parts
complexity|Moderate|contained, but touches more than one place
complexity|Small|one area
complexity|Superficial|a local fix, such as wording'
[ "${1:-}" = scales ] && { printf '%s\n' "$SCALES"; exit 0; }
export KIT_SCALES="$SCALES"
usage() { sed -n '3,10p' "$0" | sed 's/^# //' >&2; exit 2; }
[ $# -ge 2 ] || usage
CMD="$1"; SLUG="$2"; shift 2
NN=""; case "$CMD" in claim|release|done|block) [ $# -ge 1 ] || usage; NN="${1#\#}"; shift ;; frontier|push|pull) ;; *) usage ;; esac
ME=""; NOTE=""; AFK=0; QUIET=0
while [ $# -gt 0 ]; do
  case "$1" in --as) ME="${2:-}"; shift ;; --note) NOTE="${2:-}"; shift ;; --afk) AFK=1 ;; --quiet) QUIET=1 ;; *) usage ;; esac; shift
done
case "$CMD" in done|block) [ -n "$NOTE" ] || {
  [ "$CMD" = done ] && echo "ticket: done needs its evidence. fix: add --note \"<command>: <key output>\" (the check you ran and what it printed)" >&2 \
    || echo "ticket: block needs a reason. fix: add --note \"<why>\"" >&2; exit 2; } ;; esac
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "ticket: not in a git repo. fix: cd into the repo, then re-run" >&2; exit 2; }
cd "$ROOT"
ME="${ME:-$(git config user.name)}"
[ -n "$ME" ] || { echo "ticket: no name to claim as. fix: git config user.name <you>, or pass --as <name>" >&2; exit 2; }
TRACKER="$(grep -iE '^TRACKER:' CLAUDE.md 2>/dev/null | head -1 | sed -E 's/^[^:]+:[[:space:]]*//' | tr -d '\r ' | tr 'A-Z' 'a-z')"
TRACKER="${TRACKER:-local}"
case "$TRACKER" in local|github) ;; *) echo "ticket: unknown TRACKER '$TRACKER' in CLAUDE.md. fix: set TRACKER: local or TRACKER: github" >&2; exit 2 ;; esac

# The Python that actually runs (on Windows "python3" can be a Store stub).
py() { if python3 -c '' >/dev/null 2>&1; then python3 "$@"; else python "$@"; fi; }

# ---------------------------------------------------------------- python part
# frontier (both trackers) and the whole github backend.
run_py() {
  py - "$@" <<'PY'
import json, os, re, shlex, subprocess, sys, tempfile
cmd, root, slug, nn, me, note, afk, quiet, tracker = sys.argv[1:10]
D = os.path.join(root, ".scratch", slug); ISS = os.path.join(D, "issues")
GH = shlex.split(os.environ.get("AGENTIC_KIT_GH", "gh"))

def die(msg, code=1):
    print("ticket: " + msg, file=sys.stderr); sys.exit(code)

def field(text, name):
    m = re.search(r"^\*\*" + re.escape(name) + r":\*\*[ \t]*(.*?)[ \t]*$", text, re.M | re.I)
    return m.group(1) if m else ""

def refs(s):
    # '#12' anywhere, or a bare 2-3 digit ticket number ('01', '02').
    return [r.lstrip("#").lstrip("0") or "0" for r in re.findall(r"#\d+|(?<!\d)\d{2,3}(?!\d)", s)]

def ticket_files():
    if not os.path.isdir(ISS): return []
    return sorted((f for f in os.listdir(ISS) if re.match(r"\d+-.*\.md$", f)), key=lambda f: int(f.split("-")[0]))

def read(f):
    with open(os.path.join(ISS, f), encoding="utf-8") as h: return h.read().replace("\r", "")

# ---- frontier: works on local files or the pulled github copy
if cmd == "frontier":
    tickets = {f.split("-")[0].lstrip("0") or "0": (f, read(f)) for f in ticket_files()}
    status = {k: field(t, "Status").lower() for k, (f, t) in tickets.items()}
    for k, (f, t) in tickets.items():
        owner = field(t, "Owner")
        if status[k] in ("done", "blocked") or owner not in ("", "unclaimed", me): continue
        if afk == "1" and field(t, "Mode").upper().startswith("HITL"): continue   # lite tickets have no Mode
        if any(status.get(r) != "done" for r in refs(field(t, "Blocked by"))): continue
        title = next((l[2:] for l in t.splitlines() if l.startswith("# ")), f)
        print(f"{f.split('-')[0]}\t{field(t, 'Risk') or '-'}\t{title}")
    sys.exit(0)

# ---- github backend
def gh(*args, check=True):
    try:
        p = subprocess.run(GH + list(args), capture_output=True, text=True, encoding="utf-8")
    except FileNotFoundError:
        die("the gh CLI isn't installed. fix: install it from https://cli.github.com and run gh auth login, or set TRACKER: local")
    if check and p.returncode != 0:
        die(f"gh {' '.join(args[:2])} failed: {(p.stderr or p.stdout).strip()[:300]}\n"
            "      fix: check your network and 'gh auth status', or work offline with TRACKER: local")
    return p.stdout

FIELDS = "number,title,body,labels,state,comments,url"
def issues():
    return json.loads(gh("issue", "list", "--label", f"spec:{slug}", "--state", "all", "--limit", "500", "--json", FIELDS) or "[]")
def issue(n):
    return json.loads(gh("issue", "view", str(n), "--json", FIELDS))

def cid(c):
    m = re.search(r"issuecomment-(\d+)", c.get("url", "")); return int(m.group(1)) if m else 0
def owner_of(i):
    """The earliest 'claim: X' since the owner's last 'release: X' wins."""
    owner = None
    for c in sorted(i.get("comments", []), key=cid):
        first = (c.get("body") or "").strip().splitlines()[:1]
        m = re.match(r"(claim|release):\s*(.+?)\s*$", first[0]) if first else None
        if not m: continue
        if m.group(1) == "claim" and owner is None: owner = m.group(2)
        elif m.group(1) == "release" and owner == m.group(2): owner = None
    return owner
def labels(i): return [l["name"] for l in i.get("labels", [])]
def closed(i): return i.get("state", "").upper() == "CLOSED"

CLASSES = ("urgency", "nature", "complexity")
SCALES = {}
for _l in os.environ["KIT_SCALES"].splitlines():
    _c, _w, _m = _l.split("|", 2); SCALES.setdefault(_c, []).append((_w, _m))
def words(cname): return ", ".join(w for w, _ in SCALES[cname])
def scale_word(cname, v):
    v = str(v if v is not None else "").strip().split(" ")[0].lower()
    return next((w for n, (w, _) in enumerate(SCALES[cname], 1) if v in (w.lower(), str(n))), None)
BLOCK_LINE = re.compile(r"^\*\*Blocked by:\*\*.*$", re.M)
def render(i):
    body = (i.get("body") or "").replace("\r", "")
    m = BLOCK_LINE.search(body)
    blocked = m.group(0).split(":**", 1)[1].strip() if m else "None (can start immediately)"
    body = BLOCK_LINE.sub("", body).strip("\n")
    L = labels(i); o = owner_of(i)
    mode = "HITL" if "ready-for-human" in L else ("AFK" if "ready-for-agent" in L else "")
    risk = "high" if "risk:high" in L else ("low" if "risk:low" in L else "")
    cls = {k: next((l.split(":", 1)[1] for l in L if l.startswith(k + ":")), "") for k in CLASSES}
    for k in SCALES: cls[k] = scale_word(k, cls[k]) or cls[k]
    status = "done" if closed(i) else ("blocked" if "blocked" in L else ("in-progress" if o else "ready-for-agent"))
    return (f"# #{i['number']}: {i['title']}\n\n**Issue:** {i['url']}\n\n**Blocked by:** {blocked}\n\n"
            f"**Owner:** {o or 'unclaimed'}\n\n**Mode:** {mode}\n\n**Risk:** {risk}\n\n"
            f"**Urgency:** {cls['urgency']}\n\n**Nature:** {cls['nature']}\n\n**Complexity:** {cls['complexity']}\n\n"
            f"**Status:** {status}\n\n{body}\n")

def fname(i):
    s = re.sub(r"[^a-z0-9]+", "-", i["title"].lower()).strip("-")[:40] or "ticket"
    return f"{i['number']}-{s}.md"

def drafts():
    return [f for f in ticket_files() if not field(read(f), "Issue")]

def pull(all_issues=None):
    d = drafts()
    if d: die(f"{len(d)} draft ticket(s) not on GitHub yet ({', '.join(d)})\n      fix: ticket.sh push {slug}")
    all_issues = issues() if all_issues is None else all_issues
    os.makedirs(ISS, exist_ok=True)
    for f in ticket_files(): os.remove(os.path.join(ISS, f))
    for i in all_issues:
        with open(os.path.join(ISS, fname(i)), "w", encoding="utf-8", newline="\n") as h: h.write(render(i))
    if quiet != "1": print(f"pulled {len(all_issues)} ticket(s) for {slug} from GitHub")
    return all_issues

if cmd == "pull":
    pull(); sys.exit(0)

if cmd == "push":
    todo = drafts()
    if not todo: die(f"no draft tickets in .scratch/{slug}/issues/ (nothing to push). fix: write drafts from templates/ticket.md first")
    mapf = os.path.join(D, "pushed.json")
    mapping = json.load(open(mapf, encoding="utf-8")) if os.path.exists(mapf) else {}
    gh("label", "create", f"spec:{slug}", "--force", "--description", f"tickets for spec {slug}", check=False)
    for lab in ("ready-for-agent", "ready-for-human", "risk:high", "risk:low", "in-progress", "blocked"):
        gh("label", "create", lab, "--force", check=False)
    for f in todo:
        for c in SCALES:
            v = field(read(f), c)
            if v and not scale_word(c, v):
                die(f"{f}: {c.capitalize()} '{v.split(' ')[0]}' isn't on the scale. fix: use one of: {words(c)}")
    for f in todo:
        k = f.split("-")[0].lstrip("0") or "0"
        if k in mapping: continue
        t = read(f)
        title = next((l[2:] for l in t.splitlines() if l.startswith("# ")), f)
        title = re.sub(r"^\d+:\s*", "", title)
        blockers = [f"#{mapping[r]}" if r in mapping else None for r in refs(field(t, "Blocked by"))]
        if None in blockers: die(f"{f}: blocked by a ticket that isn't pushed yet; fix: number tickets blockers-first")
        body = "\n".join(l for l in t.splitlines()
                         if not l.startswith("# ") and not re.match(r"^\*\*(Owner|Status|Mode|Risk|Urgency|Nature|Complexity|Blocked by|Issue):\*\*", l, re.I))
        body = re.sub(r"\n{3,}", "\n\n", body).strip("\n")
        body = f"**Blocked by:** {', '.join(blockers) if blockers else 'None (can start immediately)'}\n\n{body}\n"
        args = ["issue", "create", "--title", title, "--label", f"spec:{slug}"]
        args += ["--label", "ready-for-human" if field(t, "Mode").upper().startswith("HITL") else "ready-for-agent"]
        risk = field(t, "Risk").lower().split(" ")[0] if field(t, "Risk") else ""
        if risk in ("high", "low"): args += ["--label", f"risk:{risk}"]
        for cname in CLASSES:
            v = field(t, cname).lower().split(" ")[0] if field(t, cname) else ""
            if not v: continue
            desc = "the direction to tackle it from"
            if cname in SCALES:
                v = scale_word(cname, v); desc = dict(SCALES[cname])[v]; v = v.lower()
            gh("label", "create", f"{cname}:{v}", "--force", "--description", desc, check=False)
            args += ["--label", f"{cname}:{v}"]
        with tempfile.NamedTemporaryFile("w", suffix=".md", delete=False, encoding="utf-8") as tmp:
            tmp.write(body)
        out = gh(*args, "--body-file", tmp.name); os.unlink(tmp.name)
        n = int(re.search(r"(\d+)\s*$", out.strip()).group(1))
        mapping[k] = n
        json.dump(mapping, open(mapf, "w", encoding="utf-8"))   # resumable if a later create fails
        for b in blockers:   # GitHub's native dependency, for the UI (needs gh 2.94+; best effort)
            gh("issue", "edit", str(n), "--add-blocked-by", b.lstrip("#"), check=False)
        print(f"pushed {f} -> #{n}")
    for f in todo: os.remove(os.path.join(ISS, f))
    os.remove(mapf)
    pull(); sys.exit(0)

# claim / release / done
all_issues = issues()
byn = {str(i["number"]): i for i in all_issues}
i = byn.get(nn.lstrip("0"))
if not i: die(f"no issue #{nn} labelled spec:{slug} fix: ticket.sh pull {slug}, then check the number")
o = owner_of(i)
if cmd == "claim":
    if closed(i): die(f"#{nn} is already done. fix: pick another ticket with ticket.sh frontier {slug}")
    if o and o != me: die(f"ticket {nn} is already claimed by '{o}'. fix: pick another ticket with ticket.sh frontier {slug}")
    body = (i.get("body") or "")
    m = BLOCK_LINE.search(body)
    for r in refs(m.group(0).split(":**", 1)[1] if m else ""):
        b = byn.get(r)
        if not b or not closed(b): die(f"ticket {nn} is blocked by #{r}, which isn't done yet. fix: pick another ticket with ticket.sh frontier {slug}")
    if o != me:
        gh("issue", "comment", str(i["number"]), "--body", f"claim: {me}")
        o = owner_of(issue(i["number"]))
        if o != me: die(f"ticket {nn} is already claimed by '{o}' (they got there first). fix: pick another ticket with ticket.sh frontier {slug}")
    gh("issue", "edit", str(i["number"]), "--add-label", "in-progress", "--add-assignee", "@me", check=False)
    print(f"claimed #{i['number']} for {me} on GitHub")
elif cmd == "release":
    if o != me: die(f"ticket {nn} is owned by '{o or 'nobody'}', not you. fix: ask them to release it, or pass --as <owner> if you are the owner")
    gh("issue", "comment", str(i["number"]), "--body", f"release: {me}")
    gh("issue", "edit", str(i["number"]), "--remove-label", "in-progress", "--remove-assignee", "@me", check=False)
    print(f"released #{i['number']}")
elif cmd == "block":
    if o not in (None, me): die(f"ticket {nn} is owned by '{o}', not you. fix: pass --as '{o}' if that's you, or leave it to them")
    gh("issue", "comment", str(i["number"]), "--body", f"blocked: {me}" + (f"\n\n{note}" if note else ""))
    gh("issue", "edit", str(i["number"]), "--add-label", "blocked", check=False)
    print(f"marked #{i['number']} blocked")
elif cmd == "done":
    if o not in (None, me): die(f"ticket {nn} is owned by '{o}', not you. fix: pass --as '{o}' if that's you, or leave it to them")
    gh("issue", "comment", str(i["number"]), "--body", f"done: {me}" + (f"\n\n{note}" if note else ""))
    gh("issue", "close", str(i["number"]))
    gh("issue", "edit", str(i["number"]), "--remove-label", "in-progress", check=False)
    print(f"closed #{i['number']}")
pull()
PY
}

if [ "$CMD" = frontier ] || [ "$TRACKER" = github ]; then
  run_py "$CMD" "$(pwd)" "$SLUG" "$NN" "$ME" "$NOTE" "$AFK" "$QUIET" "$TRACKER"; exit $?
fi

# ---------------------------------------------------------------- local backend
# claim and release only touch the Owner line; done and block only the Status line. So a
# claim pushed to main and a 'done' committed on a work branch (e.g. /implement-spec's
# integration branch) touch different lines and merge without conflicts.
case "$CMD" in push|pull) [ "$QUIET" = 1 ] || echo "ticket: TRACKER is local, so tickets already live in .scratch/$SLUG/issues/ (nothing to $CMD)"; exit 0 ;; esac
ME_SED="$(printf '%s' "$ME" | sed 's/[\/&]/\\&/g')"
fieldof() { tr -d '\r' | grep -E "^\*\*$1:\*\*" | head -1 | sed -E "s/^\*\*[^*]+:\*\*[[:space:]]*//; s/[[:space:]]+$//"; }
field() { fieldof "$2" < "$1"; }
refs() { grep -oE '#[0-9]+|(^|[^0-9])[0-9]{2,3}([^0-9]|$)' | grep -oE '[0-9]+'; }
REMOTE=0; git remote get-url origin >/dev/null 2>&1 && REMOTE=1
DEF="$(git symbolic-ref -q --short refs/remotes/origin/HEAD 2>/dev/null | sed 's#^origin/##')"; DEF="${DEF:-main}"
LOCK="refs/tickets/$SLUG/$NN"   # no remote: every worktree shares refs, so this ref is the claim lock

# owner_now: who owns the ticket now. The lock (no remote), else origin's copy, else this checkout's.
owner_now() {
  local t o
  if [ "$REMOTE" = 0 ]; then o="$(git cat-file -p "$LOCK" 2>/dev/null)" && { printf '%s' "$o"; return; }; fi
  t="$(ls "$ROOT/.scratch/$SLUG/issues/$NN"-*.md 2>/dev/null | head -1)"
  if [ "$REMOTE" = 1 ] && [ -n "$t" ]; then
    git fetch -q origin "$DEF" 2>/dev/null
    o="$(MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL="*" git show "origin/$DEF:${t#$ROOT/}" 2>/dev/null)" && { printf '%s\n' "$o" | fieldof Owner; return; }
  fi
  [ -n "$t" ] && field "$t" Owner
}

# edit_in <dir>: apply CMD to the ticket inside <dir>. Prints the ticket path; returns 1 if refused.
# The owner check uses $OWNER when set (see owner_now), else the copy in <dir>.
edit_in() {
  local dir="$1" t owner ref b
  t="$(ls "$dir/.scratch/$SLUG/issues/$NN"-*.md 2>/dev/null | head -1)"
  if [ -z "$t" ]; then
    [ "$dir" = "$ROOT" ] && echo "ticket: no ticket $NN in .scratch/$SLUG/issues/. fix: check the number with ticket.sh frontier $SLUG" >&2 \
      || echo "ticket: no ticket $NN in .scratch/$SLUG/issues/ on origin/$DEF. Fix: commit and push .scratch/$SLUG to origin/$DEF first" >&2
    return 1
  fi
  owner="${OWNER-$(field "$t" Owner)}"
  case "$CMD" in
    release)
      [ "$owner" = "$ME" ] || { echo "ticket: ticket $NN is owned by '${owner:-nobody}', not you. fix: ask them to release it, or pass --as <owner> if you are the owner" >&2; return 1; }
      sed -i.bak -E 's/^\*\*Owner:\*\*.*/**Owner:** unclaimed/' "$t" ;;
    block|done)
      case "$owner" in ""|unclaimed|"$ME") ;; *) echo "ticket: ticket $NN is owned by '$owner', not you. fix: pass --as '$owner' if that's you, or leave it to them" >&2; return 1 ;; esac
      sed -i.bak -E "s/^\*\*Status:\*\*.*/**Status:** $( [ "$CMD" = done ] && echo done || echo blocked )/" "$t" ;;
    claim)
      case "$owner" in ""|unclaimed|"$ME") ;; *) echo "ticket: ticket $NN is already claimed by '$owner'. fix: pick another ticket with ticket.sh frontier $SLUG" >&2; return 1 ;; esac
      [ "$(field "$t" Status)" = done ] && { echo "ticket: ticket $NN is already done. fix: pick another ticket with ticket.sh frontier $SLUG" >&2; return 1; }
      for ref in $(field "$t" 'Blocked by' | refs); do   # done here, or in your checkout (e.g. an integration branch)
        b=0
        for d in "$dir" "$ROOT"; do
          f="$(ls "$d/.scratch/$SLUG/issues/$ref"-*.md 2>/dev/null | head -1)"
          [ -n "$f" ] && [ "$(field "$f" Status)" = done ] && b=1
        done
        [ "$b" = 1 ] || { echo "ticket: ticket $NN is blocked by $ref, which isn't done yet. fix: pick another ticket with ticket.sh frontier $SLUG" >&2; return 1; }
      done
      sed -i.bak -E "s/^\*\*Owner:\*\*.*/**Owner:** $ME_SED/" "$t" ;;
  esac
  rm -f "$t.bak"
  echo "$t"
}

# 'done' and 'block' edit in place, uncommitted: they belong in the same commit as the work.
if [ "$CMD" = done ] || [ "$CMD" = block ]; then
  OWNER="$(owner_now)"
  t="$(edit_in "$ROOT")" || exit 1
  # Evidence goes in its own file per ticket: editing the ticket would stale its cold read (D4),
  # and parallel implementers appending to one shared file would conflict at merge.
  mkdir -p "$ROOT/.scratch/$SLUG/evidence"
  printf -- '- %s %s-%s %s by %s: %s\n' "$(date '+%F %H:%M')" "$SLUG" "$NN" "$CMD" "$ME" "$NOTE" >> "$ROOT/.scratch/$SLUG/evidence/$NN.md"
  echo "marked $SLUG-$NN $CMD in ${t#$ROOT/}, evidence in .scratch/$SLUG/evidence/$NN.md (commit both with your work)"; exit 0
fi

MSG="chore($SLUG-$NN): $CMD for $ME"
if [ "$REMOTE" = 0 ]; then
  OWNER="$(owner_now)"; NEW=""
  if [ "$CMD" = claim ] && [ -z "$(git cat-file -t "$LOCK" 2>/dev/null)" ]; then
    NEW="$(printf '%s' "$ME" | git hash-object -w --stdin)"
    if git update-ref "$LOCK" "$NEW" "" 2>/dev/null; then OWNER="$ME"; else NEW=""; OWNER="$(owner_now)"; fi   # lost the race
  fi
  if ! t="$(edit_in "$ROOT")"; then [ -n "$NEW" ] && git update-ref -d "$LOCK" "$NEW"; exit 1; fi
  [ "$CMD" = release ] && git update-ref -d "$LOCK" 2>/dev/null
  git add "$t" && git commit -qm "$MSG" -- "$t" && echo "${CMD}ed $SLUG-$NN for $ME (local commit, no remote)"
  exit 0
fi

for attempt in 1 2 3; do
  git fetch -q origin "$DEF" || { echo "ticket: git fetch failed. fix: check your network and git remote -v, then retry" >&2; exit 1; }
  TMP="$(mktemp -d)"; rmdir "$TMP"
  git worktree add -q --detach "$TMP" "origin/$DEF" || { echo "ticket: couldn't create a temp worktree. fix: git worktree prune, then retry" >&2; exit 1; }
  if ! t="$(edit_in "$TMP")"; then git worktree remove --force "$TMP"; exit 1; fi
  git -C "$TMP" add "$t" && git -C "$TMP" commit -qm "$MSG"
  if git -C "$TMP" push -q origin "HEAD:$DEF" 2>/dev/null; then
    git worktree remove --force "$TMP"
    echo "${CMD}ed $SLUG-$NN for $ME (pushed to origin/$DEF; pull to see it)"
    exit 0
  fi
  git worktree remove --force "$TMP"
  echo "ticket: note: someone pushed first, re-checking ($attempt/3)..." >&2
done
echo "ticket: gave up after 3 rejected pushes. fix: git pull, then run the same command again" >&2
exit 1
