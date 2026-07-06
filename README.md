# claude-gsd-agentic-productivity-kit

A reproducible operating system for a GSD-first Claude Code workflow — designed by
Claude Fable 5 as a knowledge-transfer artifact for Claude Opus, Claude Sonnet, the
Ralph AFK agent, and future agents.

**What it gives you:**
- GSD (Get Shit Done) as the universal default for code work, with routing rules for
  everything from one-line fixes (GSD-lite) to multi-milestone projects.
- Model roles: Opus plans/reviews/supervises · Sonnet implements · Ralph runs AFK under
  hard budgets · Haiku does mechanical lookups only.
- 11 skills, 6 agents, 2 workflows, 5 staged hooks — all lazy/cheap by design.
- Doctrine contracts (`prompts/shared/`) that keep plugins (graphify, Obsidian,
  headroom, ponytail, superpowers, codex) serving GSD instead of competing with it.
- Codex executor path (`gsd-codex-executor`): Claude plans/verifies/commits, Codex
  writes diffs. Toggled by the `CODEX_EXECUTOR: ON/OFF` line in global CLAUDE.md
  (template defaults OFF; when OFF, Codex runs only on explicit request).
- Bootstrap scripts to recreate the whole setup on a new machine, safely (dry-run
  default, backups always, no silent overwrites).

## Install

Agent-driven setup on a fresh machine: point your agent at **`INSTRUCTIONS.md`**
(phased runbook with verification gates). Manual install:

```bash
bash bootstrap/check.sh              # read-only environment check
bash bootstrap/install.sh            # DRY RUN — review the plan
bash bootstrap/install.sh --apply    # install (asks before touching CLAUDE.md / vault)
bash bootstrap/verify.sh             # confirm
bash tests/run-all.sh                # kit self-tests
```

Prereqs: git + bash (Git Bash on Windows), Claude Code ≥ 2.1.154, GSD
(`npx @opengsd/gsd-core@latest`). Optional: headroom/RTK, graphify, Obsidian,
superpowers/ponytail plugins.

## Map

| Dir | Contents |
|---|---|
| `prompts/shared/` | The doctrine: GSD, verification, plugin routing, graphify/Obsidian budgets, Ralph contract, productivity model |
| `prompts/opus/`, `prompts/sonnet/` | Role prompts: system, session, GSD review/implementation, Ralph supervisor/worker |
| `prompts/fable/` | The reusable optimization master prompt + Fable's judgment lessons |
| `skills/`, `agents/`, `workflows/`, `hooks/` | Installable Claude Code assets |
| `claude/` | CLAUDE.md + settings templates (global, project, rules, memory) |
| `obsidian/` | Curated-vault templates (decisions, milestones, Ralph handoffs, lessons) |
| `bootstrap/`, `tests/` | Recreate + verify scripts |
| `scripts/` | `ralph-afk.ps1` — limit-aware AFK launcher (auto-resumes when usage limit resets) |
| `docs/` | Architecture, quickstart, recreate guide, design decisions, policies, Ralph manual, troubleshooting |

Start reading at `docs/QUICKSTART.md`, then `docs/ARCHITECTURE.md`,
then `prompts/fable/FABLE_KNOWLEDGE_TRANSFER_PROMPT.md`.

## Safety properties

Dry-run installs · timestamped backups before any replacement · no secrets, no private
machine paths (CI-testable: `tests/test-no-secrets.sh`) · hooks are deterministic and
LLM-free · expensive tools (graph builds, vault writes) are human-gated · uninstall
removes only kit-installed files.

License: MIT.
