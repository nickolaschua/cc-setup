#!/usr/bin/env bash
# docs-check.sh: docs make claims about the code; this checks the claims are true.
# Deterministic, no LLM. Run it in CI, at review, and (on context.md) in ready-check.
#
#   docs-check.sh [--files <f>...] [--quiet] [--no-update]
#
# In `backticks`, a doc can point at code three ways:
#   src/todo.ts::TodoService::list   a qualified  -> the file must exist and graphify's code
#                                       symbol        graph must have every name in it (any doc)
#   src/todo.ts  or  src/generated/  a path       -> must exist, from the repo root or the doc's
#                                                    folder (gitignored paths are skipped)
#   TodoService                      a bare name  -> only checked in strict docs (ADRs,
#                                                    glossary, .scratch/*/context.md): WARN
#                                                    if it matches code (qualify it so it can
#                                                    be checked), WARN if it looks like code
#                                                    but no such symbol exists
# FAIL (exit 1): a qualified symbol that's gone, or a missing path in a strict doc.
# WARN (exit 0): a missing path in other docs (often a convention or an example), and
#                bare names in strict docs. Qualify a reference to make it a hard check.
# Skipped: fenced code blocks, spans with spaces or placeholders (<x>, *, ~, $, URLs),
# lines containing "docs-check: ignore", specs and tickets (they describe code that
# doesn't exist yet), CHANGELOGs, fixtures/ and testdata/ folders.
# The graph is rebuilt first if it was built from an older commit (code-only, free).
set -u
FILES=(); QUIET=0; UPDATE=1
while [ $# -gt 0 ]; do
  case "$1" in
    --files) shift; while [ $# -gt 0 ] && [ "${1#--}" = "$1" ]; do FILES+=("$1"); shift; done; continue ;;
    --quiet) QUIET=1 ;; --no-update) UPDATE=0 ;;
    *) echo "usage: docs-check.sh [--files <f>...] [--quiet] [--no-update]" >&2; exit 2 ;;
  esac; shift
done
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "docs-check: run inside a git repo" >&2; exit 2; }
cd "$ROOT"
py() { if python3 -c '' >/dev/null 2>&1; then python3 "$@"; else python "$@"; fi; }
G=""; command -v graphify >/dev/null 2>&1 && G="graphify"
[ -z "$G" ] && py -m graphify --version >/dev/null 2>&1 && G="py -m graphify"

if [ "$UPDATE" = 1 ] && [ -n "$G" ]; then
  built="$(grep -oE '"built_at_commit"[[:space:]]*:[[:space:]]*"[0-9a-f]+' graphify-out/graph.json 2>/dev/null | grep -oE '[0-9a-f]+$')"
  head="$(git rev-parse HEAD 2>/dev/null)"
  if [ -n "$head" ] && [ "$built" != "$head" ]; then $G update . >/dev/null 2>&1 || true; fi
fi

if [ ${#FILES[@]} -eq 0 ]; then
  while IFS= read -r f; do FILES+=("$f"); done < <(git ls-files --cached --others --exclude-standard -- '*.md' '*.mdx' \
    | grep -vE '(^|/)(CHANGELOG[^/]*|node_modules/.*|vendor/.*|fixtures/.*|testdata/.*)$' \
    | grep -vE '^\.scratch/' ; ls .scratch/*/context.md 2>/dev/null)
fi
[ ${#FILES[@]} -gt 0 ] || { [ "$QUIET" = 1 ] || echo "docs-check: no docs to check"; exit 0; }

py - "$QUIET" "${FILES[@]}" <<'PY'
import json, os, re, subprocess, sys
quiet = sys.argv[1] == "1"; files = sys.argv[2:]
fails = warns = checked = 0
def out(kind, where, msg, fix):
    global fails, warns
    if kind == "FAIL": fails += 1
    else: warns += 1
    if kind == "FAIL" or not quiet:
        print(f"{kind}  {where}: {msg}\n      fix: {fix}")

# ---- the code graph: (file, name) pairs, names normalised (".render()" -> "render")
norm = lambda s: re.sub(r"\(\)$", "", s.strip().lstrip("."))
graph_files, symbols, names = set(), set(), {}
have_graph = os.path.exists("graphify-out/graph.json")
if have_graph:
    g = json.load(open("graphify-out/graph.json", encoding="utf-8"))
    for n in g.get("nodes", []):
        if n.get("file_type") != "code" or not n.get("source_file"): continue
        f = n["source_file"].replace("\\", "/"); graph_files.add(f)
        nm = norm(n.get("label", "")); symbols.add((f, nm)); names.setdefault(nm, set()).add(f)

def resolve(p, doc):
    for c in (p, os.path.normpath(os.path.join(os.path.dirname(doc), p)).replace("\\", "/")):
        if c and os.path.exists(c): return c
    return None

def ignored(p):
    return subprocess.run(["git", "check-ignore", "-q", p], capture_output=True).returncode == 0

SKIP = re.compile(r"[\s<>*?{}$|]|://|^[~/@$-]")
CODEY = re.compile(r"\(\)$|^[a-z]+[A-Z]\w*$|^[A-Z][a-z0-9]+[A-Z]\w*$|^[a-z0-9]+_[a-z0-9_]+$|^\w+\.\w+")
no_graph_warned = False
for doc in files:
    if not os.path.exists(doc): continue
    rel = doc.replace("\\", "/")
    strict = bool(re.search(r"(^|/)docs/adr/|(^|/)GLOSSARY[^/]*\.md$|^\.scratch/[^/]+/context\.md$", rel))
    fence = False
    for ln, line in enumerate(open(doc, encoding="utf-8", errors="replace"), 1):
        if re.match(r"^\s*(```|~~~)", line): fence = not fence; continue
        if fence or "docs-check: ignore" in line: continue
        for span in re.findall(r"`([^`\n]+)`", line):
            s = span.strip()
            if SKIP.search(s): continue
            s = re.sub(r"^\./", "", s)
            where = f"{rel}:{ln} `{s}`"
            if "::" in s:
                path, *syms = s.split("::")
                if not re.search(r"\.\w{1,8}$", path): continue   # e.g. the literal `path::Symbol`
                checked += 1
                path = resolve(path, rel) or path
                if not os.path.isfile(path):
                    out("FAIL", where, f"{path} doesn't exist", "fix the path, or drop the reference if the code is gone"); continue
                if not have_graph or path not in graph_files:
                    if not no_graph_warned:
                        out("WARN", where, "symbols can't be checked: no code graph for this file", "run 'graphify update .' (code-only, free)")
                        no_graph_warned = True
                    continue
                missing = [x for x in syms if (path, norm(x)) not in symbols]
                if missing:
                    near = sorted(names.get(norm(missing[0]), []))
                    out("FAIL", where, f"no symbol '{missing[0]}' in {path}" + (f" (it's in {', '.join(near[:3])})" if near else ""),
                        "update the doc to where the code is now, or remove the reference")
            elif "/" in s and (re.search(r"\.\w{1,8}$", s) or s.endswith("/")):
                checked += 1
                if not resolve(s.rstrip("/"), rel) and not ignored(s.rstrip("/")):
                    out("FAIL" if strict else "WARN", where, "path doesn't exist",
                        "fix the path (renamed? moved?), or remove it" + ("" if strict else "; if it's a convention or an example, add <!-- docs-check: ignore -->"))
            elif strict and re.match(r"^[A-Za-z_][\w.]*(\(\))?$", s) and have_graph:
                last = norm(s.split(".")[-1]); owner = s.split(".")[0] if "." in s else None
                hits = sorted(names.get(norm(s), set()) | names.get(last, set()))
                if hits:
                    q = "::".join([owner, last]) if owner and owner != last else norm(s)
                    out("WARN", where, "unqualified code name, so it can't be checked", f"write `{hits[0]}::{q}`")
                elif CODEY.search(s):
                    out("WARN", where, "looks like code, but no such symbol exists", "renamed? point at the current symbol, or remove it")
if not quiet or fails:
    print(f"docs-check: {len(files)} doc(s), {checked} code reference(s) checked, {fails} FAIL, {warns} WARN" + ("" if have_graph else " (no graph: symbols unchecked)"))
sys.exit(1 if fails else 0)
PY
