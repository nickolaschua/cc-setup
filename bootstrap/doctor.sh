#!/usr/bin/env bash
# doctor.sh: read-only diagnosis of the machine and (if run inside one) the current repo.
set -u
. "$(dirname "$0")/lib/common.sh"
echo "== doctor: machine =="
echo "OS: $(uname -s 2>/dev/null || echo unknown)"
for t in git bash claude node; do have "$t" && ok "$t: $("$t" --version 2>&1 | head -1)" || warn "$t not found"; done
{ python3 -c "" >/dev/null 2>&1 || have python; } && ok "python: $(py --version 2>&1)" || warn "python not found (needed for graphify and the hook installer)"
[ -f "$CLAUDE_DIR/CLAUDE.md" ] && { grep -q 'agentic kit' "$CLAUDE_DIR/CLAUDE.md" && ok "global CLAUDE.md is the kit's" || warn "global CLAUDE.md isn't the kit's version"; } || warn "no global CLAUDE.md"
v="$(py -m graphify --version 2>/dev/null | awk '{print $2}')"
[ -n "$v" ] && ok "graphify $v$( [ "$v" != "$GRAPHIFY_VERSION" ] && echo " (kit pins $GRAPHIFY_VERSION)")" || warn "graphify not installed"
have graphify || info "graphify isn't on PATH. Agents fall back to 'python -m graphify'"
have claude && { claude plugin list 2>/dev/null | grep -q mattpocock-skills && ok "Matt Pocock's skills installed" || warn "Matt Pocock's skills missing"; }
have jq || info "jq not installed (not needed; hooks parse JSON with grep)"
left=""; for s in $V1_SKILLS; do [ -d "$CLAUDE_DIR/skills/$s" ] && left="$left $s"; done
[ -n "$left" ] && warn "v1 GSD skills still installed:$left. Run uninstall.sh --apply --v1"
if [ -d "$CLAUDE_DIR/plugins/cache/openai-codex" ] && [ -f "$CLAUDE_DIR/scripts/codex-write-fix.sh" ]; then
  bash "$CLAUDE_DIR/scripts/codex-write-fix.sh" --check >/dev/null 2>&1 && ok "codex write-sandbox patched" || warn "codex installed but unpatched: codex-executor writes will silently fail on Windows"
fi

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "== (not in a git repo; skipping repo checks) =="; exit 0; }
echo "== doctor: repo $ROOT =="
if [ -f "$ROOT/CLAUDE.md" ]; then
  m="$(grep -iE '^MODE:' "$ROOT/CLAUDE.md" | head -1)"; l="$(grep -iE '^LEAD:' "$ROOT/CLAUDE.md" | head -1)"
  [ -n "$m" ] && ok "$m ${l:+/ $l}" || warn "CLAUDE.md has no MODE line (run kit-init.sh)"
  echo "$m" | grep -qi team && [ -z "$(echo "$l" | sed 's/^LEAD:[[:space:]]*//')" ] && warn "team mode with no LEAD set: overrides will always be refused"
else warn "no project CLAUDE.md (run kit-init.sh)"; fi
if [ -f "$ROOT/graphify-out/graph.json" ]; then
  built="$(grep -oE '"(built_at_commit|built_from_commit|commit)"[[:space:]]*:[[:space:]]*"[0-9a-f]+' "$ROOT/graphify-out/graph.json" | head -1 | grep -oE '[0-9a-f]{7,}$')"
  head="$(git -C "$ROOT" rev-parse HEAD)"
  case "$head" in "") ;; "${built:-none}"*) ok "graph is current" ;; *) warn "graph may be stale (built ${built:-?}, HEAD ${head:0:8}); run graphify update ." ;; esac
else warn "no graphify-out/ (run kit-init.sh)"; fi
grep -qs graphify "$ROOT/.git/hooks/post-commit" && ok "graphify git hook installed" || warn "graphify git hook missing (run kit-init.sh)"
for d in "$ROOT"/.scratch/*/; do
  [ -d "$d" ] || continue; s="$(basename "$d")"
  (cd "$ROOT" && bash "$CLAUDE_DIR/scripts/ready-check.sh" "$s" --quiet --no-write >/dev/null 2>&1) && ok "spec $s: READY" || info "spec $s: not ready"
done
[ -f "$ROOT/.scratch/overrides.log" ] && info "gate overrides logged: $(wc -l < "$ROOT/.scratch/overrides.log" | tr -d ' ')"
echo "== doctor done =="
