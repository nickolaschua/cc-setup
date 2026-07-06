# Recreate on a New Machine

> Agent-driven setup: point the agent at `/INSTRUCTIONS.md` (same process, with
> verification gates per phase). This page is the human-readable summary.

## 1. Prerequisites
- git, bash (Windows: Git Bash via git-for-windows), Node ≥ 20 (for npx + workflows),
  Python 3 (for JSON validation; optional).
- Claude Code ≥ 2.1.154 installed and logged in (`claude` once).
- GSD: `npx @opengsd/gsd-core@latest` → global install. Confirm `/gsd:help` in Claude.

## 2. Install the kit
```bash
git clone <repo-url> && cd claude-gsd-agentic-productivity-kit
bash bootstrap/check.sh
bash bootstrap/install.sh            # dry run — read the plan
bash bootstrap/install.sh --apply    # answers: CLAUDE.md yes/no, vault skeleton yes/no
bash bootstrap/verify.sh && bash tests/run-all.sh
```

## 3. Configure private/local bits (never in this repo)
- `~/.claude/settings.json`: merge from `claude/global/settings.json.template`
  (model, effort, env). Add your own notification hooks if you use any.
- `~/.claude/gsd-kit.env`: `OBSIDIAN_VAULT=<path>` if not the default.
- Optional token layers: install Headroom (`pip install headroom` per its docs; run
  `headroom doctor`), which provides RTK at `~/.headroom/bin/rtk.exe`; then add the
  full-path rtk hook from the settings template.
- Optional plugins: superpowers, ponytail, context7, exa, playwright — enable via
  `claude` plugin manager; then run the setup-audit workflow to record their costs.
- Optional Codex second-opinion engine: `npm install -g @openai/codex`, then
  `claude plugin marketplace add openai/codex-plugin-cc` and
  `claude plugin install codex@openai-codex`, then `codex login` (interactive).
  Keep the review gate OFF (see PLUGIN_ROUTING_CONTRACT.md).

## 4. Validate
- `bash bootstrap/doctor.sh` in a project dir.
- Start Claude: confirm the skills appear (`/gsd-lite`, agents list shows ralph etc.).
- Run one GSD-lite task end to end; check evidence reporting.

## 5. First real workflow
QUICKSTART.md § First GSD task, then a supervised Ralph plan-only run before any
unattended run.

## Troubleshooting
docs/TROUBLESHOOTING.md.
