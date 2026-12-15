# cc-setup: agentic engineering kit (v2)

A small Claude Code kit for building good, maintainable, working software fast. It
works solo, and in teams at hackathons and on real products.

- **Small work stays fast:** TDD + verify, with no ceremony.
- **Big builds can't start without enough context.** A readiness gate (grill → spec →
  context → tickets → cold read) sits in front of every multi-agent build. Hooks and
  launchers enforce it.
- **Team mode:** contracts first, race-safe ticket claims (repo files or GitHub Issues), worktrees, small PRs, a
  second reviewer on risky work, and a human merges.
- **Built on others' work:** [Matt Pocock's skills](https://github.com/mattpocock/skills)
  for planning and implementing, [graphify](https://github.com/Graphify-Labs/graphify)
  for the code map. Ideas from Addy Osmani (process, review) and Lauren Tan
  (put rules in structure rather than prose).

**Start here:** [CHEATSHEET.md](CHEATSHEET.md) (5 min) → [docs/WALKTHROUGH.md](docs/WALKTHROUGH.md) (one feature end to end) → [docs/HOW_WE_WORK.md](docs/HOW_WE_WORK.md) (the rules).

## Install
```bash
bash bootstrap/install.sh            # dry run
bash bootstrap/install.sh --apply    # install (asks before touching CLAUDE.md / settings.json; backs up)
                                     # add --agent codex (or both) to set up OpenAI Codex too (D19)
bash bootstrap/verify.sh
bash ~/.claude/scripts/kit-init.sh   # in each project repo (add --team <lead> for team mode)
```
You need git, bash (Git Bash on Windows), Python 3.10+ and Claude Code. The installer
pins and installs Matt Pocock's skills and graphify.

## What's in it

| Path | What |
|---|---|
| `skills/` | `readiness-gate`, `review`, `codex-executor` (opt-in) |
| `agents/` | `cold-reader` (gate check), `verifier` (independent review), `ralph` (AFK builder) |
| `scripts/` | `ready-check.sh` (the gate), `ticket.sh` (claim/done/frontier; local files or GitHub Issues), `docs-check.sh` (docs can't point at code that's gone), `kit-init.sh`, `ralph-afk.sh`/`.ps1`, `codex-write-fix.sh` |
| `hooks/scripts/` | `build-gate` (enforces the gate), `spend-warn` (warns only), `dangerous-command-guard`, `session-log` |
| `workflows/` | `ralph` (gated AFK build with an independent audit) |
| `templates/` | spec, context, ticket, CHARTER, CODEOWNERS |
| `claude/` | global + project CLAUDE.md templates |
| `docs/` | HOW_WE_WORK (the rules), WALKTHROUGH (one feature end to end), DESIGN_DECISIONS (why), V2_PLAN (the rewrite plan) |
| `bootstrap/` | install / verify / doctor / uninstall |
| `tests/` | `bash tests/run-all.sh` |

v1 (GSD-first) is tagged `v1-gsd`.

## Safety
- Installs default to a dry run and back up everything they replace.
- Nothing edits `settings.json` or `CLAUDE.md` without asking.
- Hooks are deterministic bash and never call an LLM.
- No secrets and no private paths in the repo (checked by tests).
- Agents never push code, deploy or merge.

MIT licensed.
