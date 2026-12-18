#!/usr/bin/env bash
# common.sh: shared helpers, the list of kit-managed files, and pinned versions.
# Bash; Git Bash works on Windows.
set -u

KIT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
CLAUDE_DIR="${CLAUDE_DIR:-$HOME/.claude}"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP_DIR="$CLAUDE_DIR/backups/agentic-kit-$STAMP"
KIT_HOME="$CLAUDE_DIR/agentic-kit"          # templates + docs the skills point at
HOOK_DIR="$CLAUDE_DIR/hooks/agentic-kit"
CODEX_DIR="${CODEX_HOME:-$HOME/.codex}"     # Codex: hooks.json, agents/, AGENTS.md
AGENTS_SKILLS="$HOME/.agents/skills"        # Codex's user skills folder
# Which agents the kit was installed for (claude, codex or both), written by install.sh.
kit_agents() { cat "$KIT_HOME/agents" 2>/dev/null || echo claude; }
for_agent() { case " $(kit_agents) " in *" $1 "*|*" both "*) return 0 ;; *) return 1 ;; esac; }

# ---- pinned dependencies (bump deliberately; record the date) ----
MATT_SKILLS_URL="https://github.com/mattpocock/skills.git"
MATT_SKILLS_REF="v1.3.2"                    # pinned 2026-12-08
MATT_PLUGIN="mattpocock-skills@mattpocock"
GRAPHIFY_PKG="graphifyy"
GRAPHIFY_VERSION="0.9.128"                  # pinned 2026-12-08 (PyPI)

# ---- what this kit installs ----
KIT_SKILLS="readiness-gate review codex-executor questionnaire"
KIT_AGENTS="cold-reader verifier ralph"
KIT_SCRIPTS="ready-check.sh ticket.sh docs-check.sh kit-init.sh ralph-afk.sh ralph-afk.ps1 codex-write-fix.sh questionnaire.sh"
KIT_HOOKS="build-gate.sh spend-warn.sh dangerous-command-guard.sh session-log.sh"
KIT_WORKFLOWS="ralph.workflow.js"
# v1 (GSD-first) names, removed by uninstall.sh and flagged by doctor.sh
V1_SKILLS="gsd-universal-operating-contract gsd-lite gsd-codex-executor ralph-afk-gsd-loop plugin-budget-router claude-obsidian-project-memory graphify-budgeted-knowledge-graph headroom-token-hygiene setup-maintenance-audit good-shippable-code opus-sonnet-handoff"
V1_AGENTS="opus-supervisor sonnet-implementer setup-auditor obsidian-memory-curator"

info()  { printf '  %s\n' "$*"; }
ok()    { printf 'OK    %s\n' "$*"; }
warn()  { printf 'WARN  %s\n' "$*"; }
fail()  { printf 'FAIL  %s\n' "$*"; }
have()  { command -v "$1" >/dev/null 2>&1; }

# A path both bash and Windows tools understand (C:/Users/... on Windows).
native_path() { if have cygpath; then cygpath -m "$1"; else printf '%s' "$1"; fi; }

# The Python that has (or will get) graphify.
# On Windows "python3" is often a Microsoft Store stub that exists but doesn't run.
py() { if python3 -c '' >/dev/null 2>&1; then python3 "$@"; else python "$@"; fi; }

# backup_then_copy <src> <dest> <dryrun:0|1>: backs up dest if it exists, then copies src over it.
backup_then_copy() {
  local src="$1" dest="$2" dry="$3"
  if [ "$dry" = "1" ]; then
    if [ -e "$dest" ]; then info "[dry-run] would back up + replace: $dest"; else info "[dry-run] would create: $dest"; fi
    return 0
  fi
  mkdir -p "$(dirname "$dest")"
  if [ -e "$dest" ]; then
    mkdir -p "$BACKUP_DIR/$(dirname "${dest#"$CLAUDE_DIR"/}")"
    cp -r "$dest" "$BACKUP_DIR/${dest#"$CLAUDE_DIR"/}"
    rm -rf "$dest"
  fi
  cp -r "$src" "$dest"
  ok "installed: ${dest#"$CLAUDE_DIR"/}"
}

# confirm <question>: returns 0 on yes. ASSUME_YES=1 answers yes; non-interactive answers no.
confirm() {
  [ "${ASSUME_YES:-0}" = 1 ] && return 0
  if [ ! -t 0 ]; then warn "non-interactive: skipping '$1' (use --yes to accept)"; return 1; fi
  printf '%s [y/N] ' "$1"
  read -r ans
  [ "$ans" = "y" ] || [ "$ans" = "Y" ]
}
