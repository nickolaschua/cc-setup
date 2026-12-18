#!/usr/bin/env bash
# install.sh: installs the agentic kit into ~/.claude. SAFE BY DEFAULT.
#   install.sh                   DRY RUN (prints the plan)
#   install.sh --apply           install; asks before CLAUDE.md and settings.json
#   install.sh --apply --yes     install and accept those steps (for onboarding scripts)
#   --agent claude|codex|both    which agent to set up (default claude). Codex gets the same
#                                hook scripts in ~/.codex/hooks.json, the skills in
#                                ~/.agents/skills, agents as ~/.codex/agents/*.toml, and
#                                ~/.codex/AGENTS.md. Scripts always live in ~/.claude/scripts.
# It backs up everything it replaces to ~/.claude/backups/agentic-kit-<stamp>/.
# SKIP_DEPS=1 skips Matt's skills and graphify (used by the tests).
set -u
. "$(dirname "$0")/lib/common.sh"
DRY=1; ASSUME_YES=0; AGENT=claude
while [ $# -gt 0 ]; do case "$1" in --apply) DRY=0 ;; --yes) ASSUME_YES=1 ;; --agent) AGENT="${2:-}"; shift ;;
  *) echo "usage: install.sh [--apply] [--yes] [--agent claude|codex|both]"; exit 2 ;; esac; shift; done
case "$AGENT" in claude|codex|both) ;; *) echo "install: --agent must be claude, codex or both" >&2; exit 2 ;; esac
CLAUDE=0; CODEX=0; [ "$AGENT" != codex ] && CLAUDE=1; [ "$AGENT" != claude ] && CODEX=1
export ASSUME_YES
[ "$DRY" = 1 ] && echo "== DRY RUN (use --apply to install) ==" || echo "== APPLY (backups -> $BACKUP_DIR) =="

# 1) Scripts and hook scripts (both agents use these), then each agent's skills and agents
for f in $KIT_SCRIPTS;   do backup_then_copy "$KIT_DIR/scripts/$f" "$CLAUDE_DIR/scripts/$f" "$DRY"; done
for f in $KIT_HOOKS;     do backup_then_copy "$KIT_DIR/hooks/scripts/$f" "$HOOK_DIR/$f" "$DRY"; done
if [ "$CLAUDE" = 1 ]; then
  for s in $KIT_SKILLS;    do backup_then_copy "$KIT_DIR/skills/$s" "$CLAUDE_DIR/skills/$s" "$DRY"; done
  for a in $KIT_AGENTS;    do backup_then_copy "$KIT_DIR/agents/$a.md" "$CLAUDE_DIR/agents/$a.md" "$DRY"; done
  for f in $KIT_WORKFLOWS; do backup_then_copy "$KIT_DIR/workflows/$f" "$CLAUDE_DIR/workflows/$f" "$DRY"; done
fi
if [ "$CODEX" = 1 ]; then
  for s in $KIT_SKILLS; do backup_then_copy "$KIT_DIR/skills/$s" "$AGENTS_SKILLS/$s" "$DRY"; done
  if [ "$DRY" = 1 ]; then info "[dry-run] would write Codex agents: $CODEX_DIR/agents/{$(echo $KIT_AGENTS | tr ' ' ',')}.toml"
  else py "$KIT_DIR/bootstrap/lib/hooks.py" agents-toml "$KIT_DIR/agents" "$CODEX_DIR/agents" $KIT_AGENTS && ok "Codex agents: $CODEX_DIR/agents/*.toml"; fi
fi

# 2) Kit home: templates and docs that skills and kit-init.sh read
backup_then_copy "$KIT_DIR/templates" "$KIT_HOME/templates" "$DRY"
backup_then_copy "$KIT_DIR/claude" "$KIT_HOME/claude" "$DRY"
backup_then_copy "$KIT_DIR/docs/HOW_WE_WORK.md" "$KIT_HOME/HOW_WE_WORK.md" "$DRY"
backup_then_copy "$KIT_DIR/CHEATSHEET.md" "$KIT_HOME/CHEATSHEET.md" "$DRY"

prev="$(cat "$KIT_HOME/agents" 2>/dev/null)"   # installing the other agent later means both
[ "$DRY" = 1 ] || { [ -n "$prev" ] && [ "$prev" != "$AGENT" ] && echo both || echo "$AGENT"; } > "$KIT_HOME/agents"

# 3) Global rules: CLAUDE.md (Claude) and AGENTS.md (Codex). Created if missing, replaced on a yes.
CODEX_RULES="$(mktemp)"
{ cat "$KIT_DIR/claude/global/CLAUDE.md.template"; cat <<'MD'

## Codex
- Implementers and Ralph spawn with agent_type `worker` or `ralph`, and name `.scratch/<slug>`
  in the message: that's what the build-gate hook checks. Lookups use `explorer`.
- A repo's CLAUDE.md holds its rules (mode, tracker, commands, no-touch zones). Read it.
MD
} > "$CODEX_RULES"
if [ "$CODEX" = 1 ]; then
  GA="$CODEX_DIR/AGENTS.md"
  if [ "$DRY" = 1 ]; then [ -f "$GA" ] && info "[dry-run] would ASK to replace $GA (backup kept)" || info "[dry-run] would create $GA"
  elif [ ! -f "$GA" ] || grep -q 'agentic kit' "$GA" || confirm "Replace ~/.codex/AGENTS.md with the kit's version (backup kept)?"; then
    [ -f "$GA" ] && { mkdir -p "$BACKUP_DIR"; cp "$GA" "$BACKUP_DIR/codex-AGENTS.md"; }
    mkdir -p "$CODEX_DIR"; cp "$CODEX_RULES" "$GA"; ok "installed: $GA"
  else info "kept your ~/.codex/AGENTS.md; merge from claude/global/CLAUDE.md.template by hand"; fi
fi
rm -f "$CODEX_RULES"
G="$CLAUDE_DIR/CLAUDE.md"
if [ "$CLAUDE" = 0 ]; then :
elif [ "$DRY" = 1 ]; then
  [ -f "$G" ] && info "[dry-run] would ASK to replace $G (backup kept)" || info "[dry-run] would create $G"
elif [ ! -f "$G" ]; then
  backup_then_copy "$KIT_DIR/claude/global/CLAUDE.md.template" "$G" 0
elif grep -q 'agentic kit' "$G" || confirm "Replace ~/.claude/CLAUDE.md with the kit's version (backup kept)?"; then
  backup_then_copy "$KIT_DIR/claude/global/CLAUDE.md.template" "$G" 0
else
  info "kept your CLAUDE.md; merge from claude/global/CLAUDE.md.template by hand"
fi

# 4) Hooks in settings.json (Claude) and hooks.json (Codex): merged, never replaced, with a backup
S="$CLAUDE_DIR/settings.json"
HD="$(native_path "$HOOK_DIR")"
if [ "$CODEX" = 1 ]; then
  CH="$CODEX_DIR/hooks.json"
  have cygpath && export KIT_BASH_WINDOWS="$(cygpath -m "$(command -v bash)")"
  if [ "$DRY" = 1 ]; then info "[dry-run] would ASK to register 4 hooks in $CH"
  elif ! py -c "" >/dev/null 2>&1; then warn "python not found: register Codex hooks by hand (see bootstrap/lib/hooks.py)"
  elif py "$KIT_DIR/bootstrap/lib/hooks.py" check "$CH" "$HD" codex >/dev/null 2>&1; then ok "Codex hooks already registered in hooks.json"
  elif confirm "Register the kit's hooks in ~/.codex/hooks.json (merged, backup kept)?"; then
    if [ -f "$CH" ]; then mkdir -p "$BACKUP_DIR"; cp "$CH" "$BACKUP_DIR/codex-hooks.json"; fi
    mkdir -p "$CODEX_DIR"; py "$KIT_DIR/bootstrap/lib/hooks.py" add "$CH" "$HD" codex && ok "hooks registered in ~/.codex/hooks.json"
  else warn "Codex hooks NOT registered. The gate isn't enforced under Codex."; fi
  [ "$DRY" = 1 ] || warn "Codex runs hooks only after you trust them: open codex, run /hooks and trust the 4 agentic-kit hooks (again after each kit upgrade)."
fi
if [ "$CLAUDE" = 0 ]; then :
elif [ "$DRY" = 1 ]; then
  info "[dry-run] would ASK to register 4 hooks in $S (build-gate, spend-warn, dangerous-command-guard, session-log)"
elif ! py -c "" >/dev/null 2>&1; then
  warn "python not found: register hooks by hand (see bootstrap/lib/hooks.py for the entries)"
elif py "$KIT_DIR/bootstrap/lib/hooks.py" check "$S" "$HD" >/dev/null 2>&1; then
  ok "hooks already registered in settings.json"
elif confirm "Register the kit's hooks in ~/.claude/settings.json (merged, backup kept)?"; then
  if [ -f "$S" ]; then mkdir -p "$BACKUP_DIR"; cp "$S" "$BACKUP_DIR/settings.json"; fi
  py "$KIT_DIR/bootstrap/lib/hooks.py" add "$S" "$HD" && ok "hooks registered in settings.json"
else
  warn "hooks NOT registered. The gate isn't enforced and Ralph launchers will refuse to run."
fi

# 5) Pinned dependencies
if [ "${SKIP_DEPS:-0}" = 1 ]; then
  info "SKIP_DEPS=1: skipping Matt Pocock's skills and graphify"
else
  if [ "$DRY" = 1 ]; then
    info "[dry-run] would install Matt Pocock's skills $MATT_SKILLS_REF (claude plugin) and $GRAPHIFY_PKG==$GRAPHIFY_VERSION (pip --user)"
  else
    if have claude; then
      if claude plugin marketplace list 2>/dev/null | grep -q "skills.git@$MATT_SKILLS_REF"; then ok "Matt's marketplace pinned at $MATT_SKILLS_REF"
      else claude plugin marketplace add "$MATT_SKILLS_URL#$MATT_SKILLS_REF" >/dev/null 2>&1 && ok "added Matt's marketplace @ $MATT_SKILLS_REF" || warn "couldn't add Matt's marketplace; run: claude plugin marketplace add '$MATT_SKILLS_URL#$MATT_SKILLS_REF'"; fi
      claude plugin install "$MATT_PLUGIN" >/dev/null 2>&1 && ok "installed $MATT_PLUGIN" || warn "couldn't install $MATT_PLUGIN; run: claude plugin install $MATT_PLUGIN"
    else
      warn "claude CLI not found: install Claude Code, then re-run"
    fi
    v="$(py -m graphify --version 2>/dev/null | awk '{print $2}')"
    if [ "$v" = "$GRAPHIFY_VERSION" ]; then ok "graphify $v"
    else py -m pip install --user --quiet "$GRAPHIFY_PKG==$GRAPHIFY_VERSION" && ok "installed graphify $GRAPHIFY_VERSION" || warn "pip install $GRAPHIFY_PKG==$GRAPHIFY_VERSION failed"; fi
    have graphify || info "graphify isn't on PATH. 'python -m graphify' works everywhere; or add Python's user Scripts/bin folder to PATH"
  fi
fi

# 6) v1 leftovers
left=""
for s in $V1_SKILLS; do [ -d "$CLAUDE_DIR/skills/$s" ] && left="$left skills/$s"; done
for a in $V1_AGENTS; do [ -f "$CLAUDE_DIR/agents/$a.md" ] && left="$left agents/$a.md"; done
[ -n "$left" ] && warn "v1 (GSD) files still installed:$left. Remove them with bootstrap/uninstall.sh --apply --v1"

echo "== install $( [ "$DRY" = 1 ] && echo 'dry-run' || echo 'apply' ) complete. Next: bash bootstrap/verify.sh, then kit-init.sh in each repo =="
