#!/usr/bin/env bash
# questionnaire.sh: the mechanical half of the questionnaire skill (D22).
#
#   questionnaire.sh build   <slug>              check data.json, write the one-file questionnaire.html
#   questionnaire.sh answers <slug> [file...]    merge saved answer files into decisions.md
#   questionnaire.sh mark    <slug> <P-id> <ticket>   write '> Ticketed: <ticket>' into the problem's note
#
# Everything lives in .scratch/<slug>/questionnaire/:
#   data.json            the cards (the skill writes it; 'build' lists what's wrong with it)
#   img/                 screenshots, embedded into the page by 'build'
#   questionnaire.html   one file, no network: send it to the team
#   answers/*.json       what each person saved from the page ('answers' reads these by default)
#   decisions.md         Decided / Disagreement / None of these / Not a problem / Later / Unanswered
# Only Decided problems become tickets. A note that's already ticketed can't be asked again.
# Needs python. AGENTIC_KIT_HOME overrides where templates/questionnaire.html is read from.
# Exit codes: 0 ok, 1 refused/failed, 2 usage error.
set -u
usage() { sed -n '4,6p' "$0" | sed 's/^# //' >&2; exit 2; }
[ $# -ge 2 ] || usage
CMD="$1"; SLUG="$2"; shift 2
case "$CMD" in build|answers) ;; mark) [ $# -eq 2 ] || usage ;; *) usage ;; esac
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "questionnaire: not in a git repo. fix: cd into the repo, then re-run" >&2; exit 2; }
cd "$ROOT"
KIT="${AGENTIC_KIT_HOME:-$HOME/.claude/agentic-kit}"
SCALES="$(bash "$(dirname "$0")/ticket.sh" scales 2>/dev/null)"
[ -n "$SCALES" ] || { echo "questionnaire: can't read the Urgency and Complexity scales from ticket.sh. fix: re-run the kit's install.sh --apply" >&2; exit 2; }
export KIT_SCALES="$SCALES"
py() { if python3 -c '' >/dev/null 2>&1; then python3 "$@"; else python "$@"; fi; }

py - "$CMD" "$SLUG" "$KIT/templates/questionnaire.html" "$@" <<'PY'
import base64, datetime, glob, hashlib, json, os, re, subprocess, sys
cmd, slug, tpl_path = sys.argv[1:4]; rest = sys.argv[4:]
for _s in (sys.stdout, sys.stderr): _s.reconfigure(encoding="utf-8", newline="\n")   # no \r\n on Windows
Q = ".scratch/" + slug + "/questionnaire"
NATURES = ["math-error", "wrong-assumption", "misconception", "unrealistic", "logic-bug", "data-issue", "missing-feature", "other"]
OTHER = {"none": "None of these", "not-a-problem": "Not a problem", "later": "Later"}
SCALES = {}
for _l in os.environ["KIT_SCALES"].splitlines():
    _c, _w, _m = _l.split("|", 2); SCALES.setdefault(_c, []).append((_w, _m))
def words(cname): return ", ".join(w for w, _ in SCALES[cname])
def scale_word(cname, v):
    v = str(v if v is not None else "").strip().split(" ")[0].lower()
    return next((w for n, (w, _) in enumerate(SCALES[cname], 1) if v in (w.lower(), str(n))), None)
MIME = {".png": "image/png", ".jpg": "image/jpeg", ".jpeg": "image/jpeg", ".webp": "image/webp", ".gif": "image/gif", ".svg": "image/svg+xml"}

def die(msg, code=1):
    print("questionnaire: " + msg, file=sys.stderr); sys.exit(code)

def load():
    p = os.path.join(Q, "data.json").replace("\\", "/")
    if not os.path.isfile(p):
        die(f"no {p}. fix: write the cards there first (the questionnaire skill does it), then re-run")
    try:
        d = json.load(open(p, encoding="utf-8"))
    except ValueError as e:
        die(f"{p} isn't valid JSON ({e}). fix: correct it, then re-run")
    if not isinstance(d, dict) or not isinstance(d.get("problems"), list) or not d["problems"]:
        die(f"{p} has no problems. fix: add a 'problems' list with one card per note")
    return d

def text(x):
    return isinstance(x, str) and x.strip() != ""

def check_visual(v, what, errs, need):
    """v holds optional 'pics' [{label, src}] and optional 'html' (a mockup)."""
    pics = v.get("pics") or []
    for p in pics:
        src = p.get("src", "") if isinstance(p, dict) else ""
        if not text(src) or not os.path.isfile(os.path.join(Q, src)):
            errs.append(f"{what}: picture '{src}' isn't in {Q}. fix: save the screenshot there, or drop it from 'pics'")
        elif os.path.splitext(src)[1].lower() not in MIME:
            errs.append(f"{what}: picture '{src}' isn't png, jpg, webp, gif or svg. fix: save it as one of those")
    h = v.get("html")
    if h is not None:
        if not text(h):
            errs.append(f"{what}: 'html' is empty. fix: write the mockup, or remove the field")
        elif re.search(r"<script|\bon\w+\s*=|javascript:|https?://", h, re.I):
            errs.append(f"{what}: the mockup has a script, an event handler or a link to the network. fix: plain HTML and inline CSS only, so the page stays one safe file")
    if need and not pics and h is None:
        errs.append(need)

def check(d, building=False):
    errs, seen, ids = [], set(), [p.get("id") for p in d["problems"] if isinstance(p, dict)]
    if not text(d.get("title")): errs.append("data.json: no 'title'. fix: name the questionnaire")
    if not text(d.get("commit")): errs.append("data.json: no 'commit'. fix: set it to the commit the cards describe (git rev-parse HEAD)")
    for p in d["problems"]:
        pid = p.get("id") if isinstance(p, dict) else None
        if not (isinstance(pid, str) and re.match(r"^P-\d+$", pid)):
            errs.append(f"a problem has id '{pid}'. fix: use P-01, P-02, ..."); continue
        if pid in seen: errs.append(f"{pid} is there twice. fix: give each problem its own id")
        seen.add(pid)
        for k in ("title", "summary"):
            if not text(p.get(k)): errs.append(f"{pid}: no '{k}'. fix: add it")
        note = p.get("note", "")
        if not text(note) or not os.path.isfile(note):
            errs.append(f"{pid}: note '{note}' doesn't exist. fix: set 'note' to the problem's .md file, from the repo root")
        elif building and re.search(r"^> Ticketed:", open(note, encoding="utf-8", errors="replace").read(), re.M):
            errs.append(f"{pid}: {note} is already ticketed. fix: take {pid} out of data.json, or delete the note's '> Ticketed:' line to ask again")
        if p.get("nature") not in NATURES:
            errs.append(f"{pid}: nature must be one of: {', '.join(NATURES)}. fix: pick the direction to tackle it from")
        ui = bool(p.get("ui"))
        today = p.get("today") if isinstance(p.get("today"), dict) else {}
        if not text(today.get("text")): errs.append(f"{pid}: no today.text. fix: say how it works today, from the code")
        check_visual(today, f"{pid} today", errs, f"{pid}: a UI problem needs a picture of today. fix: add today.pics (a screenshot) or today.html (a sketch)" if ui else "")
        opts = p.get("options") if isinstance(p.get("options"), list) else []
        if not 3 <= len(opts) <= 4: errs.append(f"{pid}: needs 3 or 4 options, has {len(opts)}. fix: write the options")
        keys = []
        for o in opts:
            k = o.get("key") if isinstance(o, dict) else None
            if not (isinstance(k, str) and re.match(r"^[A-D]$", k)) or k in keys:
                errs.append(f"{pid}: option key '{k}' is wrong or repeated. fix: use A, B, C (and D)"); continue
            keys.append(k)
            for f in ("name", "sentence", "effect"):
                if not text(o.get(f)): errs.append(f"{pid} option {k}: no '{f}'. fix: add it ('sentence' = what changes, 'effect' = what it does to the app)")
            if not scale_word("complexity", o.get("complexity")):
                errs.append(f"{pid} option {k}: complexity must be one of: {words('complexity')}. fix: pick how deep the option goes, Fundamental = deepest")
            check_visual(o, f"{pid} option {k}", errs, f"{pid} option {k}: a UI problem needs a mockup on every option. fix: add 'html' (a mockup) or 'pics'" if ui else "")
        if p.get("recommended") not in keys:
            errs.append(f"{pid}: recommended '{p.get('recommended')}' isn't one of its options. fix: set it to {' or '.join(keys) or 'an option key'}")
        if not text(p.get("why")): errs.append(f"{pid}: no 'why'. fix: say in one line why that option is recommended")
        for r in p.get("related") or []:
            if r not in ids or r == pid: errs.append(f"{pid}: related '{r}' isn't another problem here. fix: use an id from this file")
    if errs:
        print(f"questionnaire: data.json has {len(errs)} problem(s):", file=sys.stderr)
        for e in errs: print("  FAIL  " + e, file=sys.stderr)
        sys.exit(1)

def key_of(d):
    """Changes when the choices change meaning, not when a card's wording does."""
    shape = [[p["id"], [[o["key"], o["name"]] for o in p["options"]]] for p in d["problems"]]
    return slug + "-" + hashlib.sha1(json.dumps(shape).encode()).hexdigest()[:8]

def build():
    d = load(); check(d, building=True)
    if not os.path.isfile(tpl_path):
        die(f"no page template at {tpl_path}. fix: re-run the kit's install.sh --apply, or set AGENTIC_KIT_HOME to the kit")
    def embed(v):
        for p in v.get("pics") or []:
            raw = open(os.path.join(Q, p["src"]), "rb").read()
            p["data"] = "data:" + MIME[os.path.splitext(p["src"])[1].lower()] + ";base64," + base64.b64encode(raw).decode()
    for p in d["problems"]:
        embed(p["today"])
        for o in p["options"]:
            embed(o); o["complexity"] = scale_word("complexity", o["complexity"])
    d["scales"] = {c: [list(x) for x in v] for c, v in SCALES.items()}
    d["key"] = key_of(d); d["slug"] = slug; d["natures"] = NATURES
    d["built"] = datetime.datetime.now().strftime("%d %b %Y, %H:%M")
    page = open(tpl_path, encoding="utf-8").read().replace("__QUESTIONNAIRE_DATA__", json.dumps(d).replace("</", "<\\/"))
    out = os.path.join(Q, "questionnaire.html").replace("\\", "/")
    open(out, "w", encoding="utf-8", newline="\n").write(page)
    print(f"ok    {out} ({len(d['problems'])} problems, {os.path.getsize(out) // 1024} KB)")
    print(f"key: {d['key']}")
    print(f"next: send that file to the team; put what they save into {Q}/answers/, then run: questionnaire.sh answers {slug}")

def changed_since(commit, files):
    if not files: return []
    r = subprocess.run(["git", "diff", "--name-only", commit, "--"] + files, capture_output=True, text=True)
    if r.returncode != 0: return ["(can't compare with commit " + commit[:8] + ")"]
    return [l for l in r.stdout.splitlines() if l.strip()]

def answers():
    d = load(); check(d); key = key_of(d)
    files = rest or sorted(glob.glob(os.path.join(Q, "answers", "*.json")))
    if not files:
        die(f"no answer files. fix: save answers from the page into {Q}/answers/ (or pass the files), then re-run")
    probs = {p["id"]: p for p in d["problems"]}
    people = {}                                   # name -> {saved, answers}; a person's latest file wins
    for f in files:
        name = os.path.basename(f)
        try:
            a = json.load(open(f, encoding="utf-8-sig"))
        except (OSError, ValueError) as e:
            die(f"{name} can't be read as JSON ({e}). fix: save it again from the page with 'Save answers'")
        if a.get("questionnaire") != key:
            die(f"{name} was answered on another build of the questionnaire ({a.get('questionnaire')}, this one is {key}). fix: have them answer the current questionnaire.html, or put back the data.json their answers were given on")
        by = a.get("by")
        if not text(by): die(f"{name} has no name in 'by'. fix: have them fill in 'Your name' on the page and save again")
        for pid, x in (a.get("answers") or {}).items():
            if pid not in probs: die(f"{name} answers {pid}, which isn't in data.json. fix: use the answers saved from the current page")
            ok = [o["key"] for o in probs[pid]["options"]] + list(OTHER) + ["", None]
            if x.get("choice") not in ok: die(f"{name}: {pid} has choice '{x.get('choice')}'. fix: it must be one of {', '.join(k for k in ok if k)}")
            if x.get("urgency") not in (None, "") and not scale_word("urgency", x["urgency"]):
                die(f"{name}: {pid} has urgency '{x.get('urgency')}'. fix: it must be one of: {words('urgency')}")
        if by not in people or str(a.get("saved", "")) >= str(people[by]["saved"]):
            people[by] = {"saved": str(a.get("saved", "")), "answers": a.get("answers") or {}}

    groups = {k: [] for k in ("Decided", "Disagreement", "None of these", "Not a problem", "Later", "Unanswered")}
    for pid, p in probs.items():
        given = {by: v["answers"].get(pid, {}) for by, v in people.items()}
        picks = {by: x.get("choice") for by, x in given.items() if x.get("choice")}
        firm = {by: c for by, c in picks.items() if c != "later"}
        kinds = set(firm.values())
        if not firm: g = "Later" if picks else "Unanswered"
        elif len(kinds) > 1: g = "Disagreement"
        else:
            c = kinds.pop(); g = {"none": "None of these", "not-a-problem": "Not a problem"}.get(c, "Decided")
        opt = {o["key"]: o for o in p["options"]}
        L = [f"### {pid} {p['title']}"]
        label = lambda c: f"{c}, {opt[c]['name']}" if c in opt else OTHER.get(c, c)
        if g == "Decided":
            c = next(iter(firm.values())); o = opt[c]
            L += [f"- Choice: {label(c)} ({', '.join(firm)}). Recommended was {p['recommended']}.",
                  f"- What changes: {o['sentence']}", f"- Effect on the app: {o['effect']}"]
            urg = {by: scale_word("urgency", x["urgency"]) for by, x in given.items() if x.get("urgency")}
            order = [w for w, _ in SCALES["urgency"]]
            u = f"{min(urg.values(), key=order.index)} ({', '.join(f'{b} {w}' for b, w in urg.items())})" if urg else "not given: ask the person"
            L.append(f"- Urgency: {u} | Nature: {p['nature']} | Complexity: {scale_word('complexity', o['complexity'])}")
        else:
            L += [f"- {by}: {label(c)}" for by, c in picks.items()]
        L.append(f"- Note: {p['note']}" + (f" | Where: {p['where']}" if text(p.get("where")) else ""))
        if p.get("files"): L.append(f"- Files: {', '.join(p['files'])}")
        stale = changed_since(d["commit"], p.get("files") or [])
        if stale: L.append(f"- STALE: {', '.join(stale)} changed since the questionnaire was built ({d['commit'][:8]}). Re-read the code before writing the ticket.")
        if p.get("related"): L.append(f"- Related: {', '.join(p['related'])} (check the choices don't conflict)")
        for by, x in given.items():
            if text(x.get("comment")): L.append(f"- Comment, {by}: {x['comment'].strip()}")
        groups[g].append("\n".join(L))

    what = {"Decided": "make tickets from these", "Disagreement": "the person settles these; no ticket yet",
            "None of these": "write new options from the comments, then ask again", "Not a problem": "no ticket; say so in the note",
            "Later": "no ticket yet", "Unanswered": "no ticket yet"}
    out = [f"# Decisions: {d['title']}", "",
           f"Questionnaire {key}, built from commit {d['commit'][:8]}. Answers from: {', '.join(people)}.",
           "Written by `questionnaire.sh answers`. Don't edit it: change the answers and run it again.", ""]
    for g, items in groups.items():
        out += [f"## {g} ({len(items)}): {what[g]}", ""] + [i + "\n" for i in items]
    path = os.path.join(Q, "decisions.md").replace("\\", "/")
    open(path, "w", encoding="utf-8", newline="\n").write("\n".join(out))
    print(f"ok    {path}: " + ", ".join(f"{len(v)} {g.lower()}" for g, v in groups.items() if v))

def mark():
    pid, ticket = rest
    p = next((x for x in load()["problems"] if x.get("id") == pid), None)
    if not p or not os.path.isfile(p.get("note", "")):
        die(f"{pid} or its note isn't in data.json. fix: use an id from {Q}/data.json")
    line = f"> Ticketed: {ticket} ({slug} {pid})"
    body = open(p["note"], encoding="utf-8", errors="replace").read()
    if line not in body:
        open(p["note"], "w", encoding="utf-8", newline="\n").write(body.rstrip("\n") + "\n\n" + line + "\n")
    print(f"ok    {p['note']}: {line}")

{"build": build, "answers": answers, "mark": mark}[cmd]()
PY
