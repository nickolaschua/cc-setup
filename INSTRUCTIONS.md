# INSTRUCTIONS.md — autonomous setup runbook

**Audience: an AI agent** (Claude Code or similar) asked to recreate this entire
setup on a fresh machine. Follow the phases in order. Every phase ends with a
verification gate — do not proceed past a failed gate; report the failure and stop.
A human-readable version of this process is `docs/RECREATE_ON_NEW_MACHINE.md`.

## Ground rules

- Dry-run before apply. Back up before replacing. Never overwrite silently.
- A step is DONE only with evidence: the exact command you ran and its output.
- Steps marked **HUMAN** need the user (interactive logins, browser auth).
  Ask, wait for confirmation, then verify — never assume they did it.
- Windows: run all `bash` commands in Git Bash. PowerShell only where noted.

## Phase 0 — prerequisites

Check, and install anything missing:

```bash
git --version          # any recent version
bash --version         # Git Bash on Windows (ships with git-for-windows)
node --version         # >= 20
claude --version       # Claude Code >= 2.1.154
```

**HUMAN:** if `claude` is not logged in, have the user run `claude` once and
authenticate.

Gate: all four commands print versions; `claude` starts without an auth prompt.

## Phase 1 — GSD

```bash
npx @opengsd/gsd-core@latest    # global GSD install
```

Gate: inside Claude Code, `/gsd:help` lists the GSD commands.

## Phase 2 — install the kit

```bash
git clone <repo-url> && cd claude-gsd-agentic-productivity-kit
bash bootstrap/check.sh              # read-only environment report
bash bootstrap/install.sh            # DRY RUN — read every planned action
bash bootstrap/install.sh --apply    # installs skills/agents/workflows/hooks
bash bootstrap/verify.sh
bash tests/run-all.sh
```

`--apply` asks before touching CLAUDE.md or the Obsidian vault — relay those
questions to the user rather than answering them yourself.

Gate: `verify.sh` passes and `tests/run-all.sh` reports all tests green.

## Phase 3 — local configuration (machine-specific, never in this repo)

1. `~/.claude/settings.json` — merge from `claude/global/settings.json.template`.
   Back up the existing file to `~/.claude/backups/<timestamp>/` first.
2. `~/.claude/gsd-kit.env` — set `OBSIDIAN_VAULT=<path>` if the user has a vault
   at a non-default location. Skip if no Obsidian.

Gate: `bash bootstrap/doctor.sh` run from any project directory passes.

## Phase 4 — optional layers (install only what the user wants; ask first)

**Headroom / RTK** (token savings proxy):
`pip install headroom`, then `headroom doctor`. RTK lands at
`~/.headroom/bin/rtk.exe`; wire the hook using the *full path* from the settings
template (PATH alone is unreliable in hooks). Verify: `rtk gain` prints analytics.

**Plugins** — superpowers, ponytail, context7, exa, playwright:
install via `claude plugin install <name>` or the `/plugin` manager.
After installing, run the setup-audit workflow once to record their token costs.

**Codex second-opinion engine** (opt-in executor, not part of the default flow):
```bash
npm install -g @openai/codex
claude plugin marketplace add openai/codex-plugin-cc
claude plugin install codex@openai-codex
```
**HUMAN:** `codex login` (interactive browser auth).
Verify: `codex login status` → "Logged in". Keep the plugin's stop-review gate
OFF (contract rule — see `prompts/shared/` routing contract). Routing is controlled
by the `CODEX_EXECUTOR: ON/OFF` line in global CLAUDE.md (template ships OFF):
OFF = Codex only on explicit `/codex:rescue`; ON = GSD execution steps delegate to
Codex by default. Only set ON after `codex login` succeeds and the user asks for it.

## Phase 5 — context budget hygiene (required for Sonnet usability)

MCP tool schemas load into every session's context. Keep the baseline lean:

- Register heavy MCP servers (e.g. tokensave, ~25k tokens of schemas) at
  **project scope only**, in the repos that need them — never user scope.
- **HUMAN:** claude.ai connectors (Gmail/Calendar/Drive, ~22k tokens) should be
  toggled OFF via `/mcp` inside coding projects; re-enable per-session when needed.
- Target: baseline context (system + tools + MCP) under ~70k so Sonnet sessions
  keep 100k+ of working space. Check with `/context`.

Gate: `/context` in a fresh session of a coding project shows MCP tools < 10k.

## Phase 6 — final validation

1. `bash bootstrap/doctor.sh` in a real project directory.
2. Start Claude Code there: confirm kit skills are listed (`gsd-lite`,
   `gsd-universal-operating-contract`, ...) and agents include `ralph`,
   `opus-supervisor`, `sonnet-implementer`, `verifier`.
3. Run one small GSD-lite task end to end and confirm the evidence-based
   completion report (command + output, no "should work").

Gate: all three pass. Report to the user: what was installed, what was skipped,
every HUMAN step completed, and the `/context` baseline number.

## If something breaks

`docs/TROUBLESHOOTING.md`, then `bash bootstrap/doctor.sh` for diagnosis.
Uninstall cleanly with `bash bootstrap/uninstall.sh` (removes only kit files).
