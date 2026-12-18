#!/usr/bin/env bash
# kit-init.sh: set up the current git repo for the agentic kit. Safe to re-run.
#
#   kit-init.sh [--team <lead-name>] [--gate lite|full] [--tracker local|github] [--agent claude|codex|both]
#   With no --tracker, tickets are GitHub issues when origin is on GitHub and gh is logged in, else local files (D21).
#
# Steps:
#  - CLAUDE.md from the project template, only if missing. It never overwrites an
#    existing one; it prints the lines to add instead.
#  - .gitignore entries for graphify-out/ and Ralph logs.
#  - .graphifyignore with sensible exclusions.
#  - graphify git hooks: code-only rebuilds, no LLM, no cost. Then a first build.
#  - Team mode: CHARTER.md and .github/CODEOWNERS from templates, if missing.
#  - --tracker github: TRACKER line, checks the gh CLI, gitignores the pulled ticket copies.
#  - docs/agents/issue-tracker.md and domain.md, only if missing: Matt Pocock's skills
#    (/to-tickets, /implement-spec) read them, so his skills claim and close through ticket.sh.
#  - a commit-msg git hook that WARNS when a commit touching .scratch/<slug>/issues or
#    evidence isn't '{type}(<slug>-<NN>): <title>'. Never blocks; skipped if core.hooksPath is set.
#  - --agent codex|both: AGENTS.md (Codex's instructions file), only if missing. It points at
#    CLAUDE.md, so the repo's rules live in one file for every agent.
set -u
KIT="${AGENTIC_KIT_HOME:-$HOME/.claude/agentic-kit}"
LEAD=""; GATE="lite"; TRACKER=""; AGENT="claude"
while [ $# -gt 0 ]; do
  case "$1" in --team) LEAD="${2:-}"; shift ;; --gate) GATE="${2:-lite}"; shift ;; --tracker) TRACKER="${2:-local}"; shift ;;
    --agent) AGENT="${2:-claude}"; shift ;;
    *) echo "usage: kit-init.sh [--team <lead>] [--gate lite|full] [--tracker local|github] [--agent claude|codex|both]" >&2; exit 2 ;; esac; shift
done
case "$AGENT" in claude|codex|both) ;; *) echo "kit-init: unknown --agent. fix: use --agent claude, codex or both" >&2; exit 2 ;; esac
case "${TRACKER:-local}" in local|github) ;; *) echo "kit-init: unknown --tracker. fix: use --tracker local or github (gitlab is planned)" >&2; exit 2 ;; esac
ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || { echo "kit-init: not in a git repo. fix: git init (or cd into the repo), then re-run" >&2; exit 2; }
cd "$ROOT"
say() { printf '%s\n' "$*"; }
# Default tracker: GitHub issues when they can work here, else local files (D21).
if [ -z "$TRACKER" ]; then
  if ! git remote get-url origin 2>/dev/null | grep -qi 'github\.com'; then
    TRACKER=local; say "note: tickets are local files: origin isn't a GitHub repo. fix: add a GitHub remote and re-run kit-init, or pass --tracker github"
  elif ! ${AGENTIC_KIT_GH:-gh} auth status >/dev/null 2>&1; then
    TRACKER=local; say "note: tickets are local files: the gh CLI is missing or not logged in. fix: install gh (https://cli.github.com), run 'gh auth login', then re-run kit-init"
  else TRACKER=github; fi
fi

if [ -f CLAUDE.md ]; then
  grep -qE '^MODE:' CLAUDE.md && say "ok    CLAUDE.md already has MODE" || {
    say "note  CLAUDE.md exists; add these lines near the top yourself:"
    say "        MODE: $( [ -n "$LEAD" ] && echo team || echo solo )"; say "        LEAD: $LEAD"; say "        GATE_DEFAULT: $GATE"; say "        TRACKER: $TRACKER"; }
else
  sed -e "s/^MODE: solo/MODE: $( [ -n "$LEAD" ] && echo team || echo solo )/" -e "s/^LEAD:$/LEAD: $LEAD/" \
      -e "s/^GATE_DEFAULT: lite/GATE_DEFAULT: $GATE/" -e "s/^TRACKER: local/TRACKER: $TRACKER/" "$KIT/claude/project/CLAUDE.md.template" > CLAUDE.md
  say "ok    wrote CLAUDE.md (fill in the verified commands and no-touch zones)"
fi

AGENT_SKILLS="## Agent skills
### Issue tracker
Tickets go through ticket.sh (TRACKER above). See \`docs/agents/issue-tracker.md\`.
### Domain docs
Single-context: \`GLOSSARY.md\` and \`docs/adr/\`. See \`docs/agents/domain.md\`."
grep -q '^## Agent skills' CLAUDE.md || { say "note  CLAUDE.md has no '## Agent skills' block; add it so Matt's skills find the tracker:"; printf '%s\n' "$AGENT_SKILLS" | sed 's/^/        /'; }

mkdir -p docs/agents
if [ -f docs/agents/issue-tracker.md ]; then
  grep -q 'ticket.sh claim' docs/agents/issue-tracker.md && say "ok    docs/agents/issue-tracker.md already routes through ticket.sh" || {
    say "note  docs/agents/issue-tracker.md exists (kept). Matt's skills will claim and close tickets without ticket.sh."
    say "        fix: merge in $KIT/templates/issue-tracker.md (keep its [$TRACKER] lines), or delete yours and re-run kit-init"; }
else
  awk -v tr="[$TRACKER]" 'NR==1 && /^<!--/ {c=1} c { if (/-->/) c=0; next }
    /^\[(local|github)\]/ { if (index($0, tr) == 1) print substr($0, length(tr) + 1); next } { print }' \
    "$KIT/templates/issue-tracker.md" > docs/agents/issue-tracker.md
  say "ok    wrote docs/agents/issue-tracker.md (Matt's skills claim and close tickets through ticket.sh)"
fi
if [ -f docs/agents/domain.md ]; then
  grep -q '::' docs/agents/domain.md || say "note  docs/agents/domain.md exists (kept); add: point at code as \`path::Symbol\` so docs-check can verify it"
else
  cat > docs/agents/domain.md <<'MD'
# Domain docs

Single-context: one `GLOSSARY.md` at the root and decisions in `docs/adr/`.

- Before exploring an area, read `GLOSSARY.md` and the ADRs that touch it. If they don't
  exist, carry on: `/domain-modeling` creates them once a term or decision is settled.
- Use the glossary's terms in ticket titles, test names and proposals, not synonyms.
- If your output contradicts an ADR, say so explicitly. Never override one silently.
- Point at code checkably, in backticks: `src/<file>.ts` or `src/<file>.ts::<Class>::<method>`,
  never a bare name. `docs-check.sh` fails a doc whose path or symbol no longer exists.
- Graph facts come from parsing, never from an LLM: see the kit's DESIGN_DECISIONS D17.
MD
  say "ok    wrote docs/agents/domain.md"
fi

if [ "$AGENT" != claude ]; then
  AGENTS_POINTER='This repo'"'"'s rules for every coding agent are in `CLAUDE.md` in this folder: mode, tracker,
verified commands, no-touch zones and invariants. Read it before any work.'
  if [ ! -f AGENTS.md ]; then
    cat > AGENTS.md <<MD
# Agent instructions

$AGENTS_POINTER

- Big work (more than one agent) needs a READY spec: \`bash ~/.claude/scripts/ready-check.sh <slug>\`.
- Spawn implementers with agent_type \`worker\` (Ralph: \`ralph\`) and name \`.scratch/<slug>\` in the
  message. The build-gate hook checks that; explorer agents are never gated.
- Tickets go through ticket.sh: see \`docs/agents/issue-tracker.md\`.
- The process: \`~/.claude/agentic-kit/HOW_WE_WORK.md\`.
MD
    say "ok    wrote AGENTS.md (points Codex at CLAUDE.md)"
  elif grep -q 'CLAUDE.md' AGENTS.md; then say "ok    AGENTS.md already points at CLAUDE.md"
  else say "note  AGENTS.md exists (kept); add this so Codex reads the same rules:"; printf '%s\n' "$AGENTS_POINTER" | sed 's/^/        /'; fi
fi

HOOKS="$(git rev-parse --git-path hooks)"; CM="$HOOKS/commit-msg"
if [ -n "$(git config core.hooksPath)" ]; then say "note  core.hooksPath is set, so no commit-msg hook; add the ticket-format check to your hook manager yourself"
elif [ -f "$CM" ] && ! grep -q 'agentic-kit' "$CM"; then say "note  .git/hooks/commit-msg exists (kept); the kit's ticket-format warning isn't installed"
else
  mkdir -p "$HOOKS"
  cat > "$CM" <<'HOOK'
#!/usr/bin/env bash
# agentic-kit commit-msg: warns (never blocks) when a ticket's commit isn't {type}(<slug>-<NN>): <title>.
first="$(head -1 "$1")"
for t in $(git diff --cached --name-only | sed -nE 's#^\.scratch/([^/]+)/(issues|evidence)/0*([0-9]+)[-.].*#\1-\3#p' | sort -u); do
  slug="${t%-*}"; nn="${t##*-}"; id="$slug-$(printf '%02d' "$nn")"
  printf '%s' "$first" | grep -qE "^[a-z]+\($slug-0*$nn\): " && continue
  echo "commit-msg: warning: this commit touches ticket $id but its message isn't '{type}($id): <title>'. fix: git commit --amend -m \"feat($id): ...\"" >&2
done
exit 0
HOOK
  chmod +x "$CM"; say "ok    commit-msg hook: warns when a ticket's commit isn't {type}(<slug>-<NN>): <title>"
fi

touch .gitignore
for p in 'graphify-out/' '.scratch/*/ralph.log'; do
  grep -qxF "$p" .gitignore || { echo "$p" >> .gitignore; say "ok    .gitignore += $p"; }
done
[ -f .graphifyignore ] || { printf '%s\n' node_modules/ dist/ build/ .next/ coverage/ vendor/ '*.min.js' '*.lock' .scratch/ > .graphifyignore; say "ok    wrote .graphifyignore"; }

G=""
command -v graphify >/dev/null 2>&1 && G="graphify"
[ -z "$G" ] && python -m graphify --version >/dev/null 2>&1 && G="python -m graphify"
if [ -n "$G" ]; then
  $G hook install >/dev/null 2>&1 && say "ok    graphify git hooks installed (code-only rebuild on commit/checkout/merge)" || say "WARN  graphify hook install failed; run '$G hook install' yourself"
  $G update . >/dev/null 2>&1 && say "ok    graphify-out/ built" || say "WARN  first graphify build failed; run '$G update .'"
else
  say "WARN  graphify not found; run bootstrap/install.sh --apply, then re-run kit-init.sh"
fi

if [ -n "$LEAD" ]; then
  [ -f CHARTER.md ] || { cp "$KIT/templates/CHARTER.md" CHARTER.md; say "ok    wrote CHARTER.md (lead: fill it in)"; }
  [ -f .github/CODEOWNERS ] || { mkdir -p .github; cp "$KIT/templates/CODEOWNERS" .github/CODEOWNERS; say "ok    wrote .github/CODEOWNERS (replace @lead, then turn on code-owner review in branch protection)"; }
fi
if [ "$TRACKER" = github ]; then
  grep -qxF '.scratch/*/issues/' .gitignore || { echo '.scratch/*/issues/' >> .gitignore; say "ok    .gitignore += .scratch/*/issues/ (a copy of the GitHub issues; ticket.sh refreshes it)"; }
  if ! ${AGENTIC_KIT_GH:-gh} auth status >/dev/null 2>&1; then say "WARN  TRACKER: github needs the gh CLI, logged in. fix: install it from https://cli.github.com, then 'gh auth login'"
  else say "ok    gh CLI logged in"; fi
fi
say "done. Next: commit these files. For a big build, run the readiness-gate skill."
