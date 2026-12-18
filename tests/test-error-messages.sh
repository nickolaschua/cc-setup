#!/usr/bin/env bash
# test-error-messages.sh: every error a kit script or hook prints names its fix (D3, D20).
# An error is anything written to stderr (>&2, or die(...) in the embedded Python). Each one
# must contain "fix:" (or "Fix:"), or be a usage line. Progress notes to stderr say "note:".
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
PY=python; python3 -c "" >/dev/null 2>&1 && PY=python3
# The heredoc lives in a function: macOS bash 3.2 mis-parses quotes in a heredoc inside $(...).
scan() {
$PY - "$@" <<'PY'
import re, sys
bad = []
for path in sys.argv[1:]:
    lines = open(path, encoding="utf-8").read().splitlines()
    i = 0
    while i < len(lines):
        l = lines[i]; s = l.strip()
        if s.startswith("#") or s.startswith("def die"):
            i += 1; continue
        stmt = None
        if re.search(r"<<-?'?(\w+)'?", l) and ">&2" in l:          # cat >&2 <<EOF ... EOF
            end = re.search(r"<<-?'?(\w+)'?", l).group(1); j = i + 1
            while j < len(lines) and lines[j].strip() != end: j += 1
            stmt = "\n".join(lines[i:j + 1])
        elif re.match(r"^\s*\}\s*>&2", l):                         # { echo ...; } >&2 block
            j = i
            while j > 0 and not re.match(r"^\s*\{\s*$", lines[j]): j -= 1
            stmt = "\n".join(lines[j:i + 1])
        elif ">&2" in l or re.search(r"\bdie\(", l):
            stmt = l; j = i
            while stmt.count("(") > stmt.count(")") and j + 1 < len(lines):   # die(... continues
                j += 1; stmt += "\n" + lines[j]
        if stmt is not None and not re.search(r"fix:|usage|note:", stmt, re.I):
            bad.append(f"{path.split('/')[-1]}:{i + 1}: {s[:110]}")
        i += 1
print("\n".join(bad))
PY
}
out="$(scan "$KIT"/scripts/*.sh "$KIT"/hooks/scripts/*.sh)"
if [ -z "$out" ]; then echo "ok   - every error message names its fix"; exit 0; fi
echo "FAIL - error messages without a fix (add 'fix: <what to do>'):"; echo "$out" | sed 's/^/      /'
exit 1
