#!/usr/bin/env bash
# doctor.sh — read-only diagnosis of common setup issues.
set -u
. "$(dirname "$0")/lib/common.sh"

echo "== doctor =="

# Hook binaries resolve?
if [ -f "$CLAUDE_DIR/settings.json" ] && have python; then
  python - "$CLAUDE_DIR/settings.json" <<'PY'
import json, sys
cfg = json.load(open(sys.argv[1], encoding="utf-8"))
for event, groups in (cfg.get("hooks") or {}).items():
    for g in groups:
        for h in g.get("hooks", []):
            print(f"  hook[{event}] matcher={g.get('matcher','*')} timeout={h.get('timeout','NONE')} :: {h.get('command','')[:100]}")
PY
  info "^ check each command's binary exists (full paths on Windows; ~/.headroom/bin is NOT on PATH)"
fi

# GSD state in current project
if [ -d ".planning" ]; then
  ok "GSD project: .planning/ present$( [ -f .planning/STATE.md ] && echo ' (STATE.md ok)' )"
else
  info "no .planning/ here — /gsd:new-project or /gsd:map-codebase to start"
fi

# Token layers
have headroom && headroom doctor 2>&1 | tail -5
RTK="$HOME/.headroom/bin/rtk.exe"
[ -x "$RTK" ] && ok "rtk: $("$RTK" --version 2>&1)" || info "rtk not present"

# Ralph readiness
r=0
[ -f "$CLAUDE_DIR/agents/ralph.md" ] || { warn "ralph agent missing"; r=1; }
[ -d ".planning" ] || { info "Ralph needs a GSD plan in this repo"; r=1; }
[ "$r" = "0" ] && ok "Ralph ready (agent + plan present)"

# Codex executor: on Windows the write handoff silently fails unless patched
if [ -d "$CLAUDE_DIR/plugins/cache/openai-codex" ]; then
  if [ -f "$CLAUDE_DIR/scripts/codex-write-fix.sh" ]; then
    bash "$CLAUDE_DIR/scripts/codex-write-fix.sh" --check >/dev/null 2>&1 \
      && ok "codex executor: companion write-sandbox patched" \
      || fail "codex executor: companion UNPATCHED — Codex writes silently fail. Run ~/.claude/scripts/codex-write-fix.sh"
  else
    warn "codex plugin present but codex-write-fix.sh not installed (run install.sh --apply)"
  fi
fi

# Graphify budget
grep -qi graphify "$CLAUDE_DIR/settings.json" 2>/dev/null \
  && fail "graphify wired into hooks — remove it (budget contract)" \
  || ok "graphify budget respected (not in hooks)"

# Obsidian
OBS="${OBSIDIAN_VAULT:-$HOME/Documents/Obsidian Vault}"
[ -d "$OBS/Claude" ] && ok "vault Claude/ folder exists" || info "vault Claude/ folder not created yet (install.sh offers it)"

echo "== doctor done =="
