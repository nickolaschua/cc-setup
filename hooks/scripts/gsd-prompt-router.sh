#!/usr/bin/env bash
# gsd-prompt-router.sh — UserPromptSubmit. Emits ONE short context line when a prompt
# looks like substantial code work and no .planning/ exists. Never blocks anything.
# Debounced: at most one nudge per session (marker in the session temp dir).
input=$(cat)
if command -v jq >/dev/null 2>&1; then
  prompt=$(printf '%s' "$input" | jq -r '.prompt // empty' 2>/dev/null)
else
  prompt="$input"
fi
[ -z "$prompt" ] && exit 0
[ -d ".planning" ] && exit 0

marker="${TMPDIR:-/tmp}/gsd-nudge-$(printf '%s' "$PWD" | cksum | cut -d' ' -f1)"
[ -f "$marker" ] && exit 0

if printf '%s' "$prompt" | grep -Eiq '\b(build|implement|add (a |the )?feature|refactor|create (an? )?app|rewrite|migrate|new project)\b'; then
  touch "$marker"
  echo "Reminder: this looks like substantial code work and no .planning/ exists here — default is GSD (/gsd:new-project or /gsd:map-codebase). Skip only if the user explicitly opted out."
fi
exit 0
