# Obsidian Memory Contract

The vault is curated human knowledge, not a log file. The owner's requirement, verbatim in
spirit: "I don't think everything should be ingested into Obsidian. I want my vaults
organised and containing important stuff."

## Memory boundaries (what goes where)

| Store | Contents |
|---|---|
| `.planning/` (GSD) | Active execution state: STATE.md, plans, verification logs. |
| Project `CLAUDE.md` | Always-needed project instructions, verified commands. |
| `.claude/rules/*.md` | Path-scoped instructions. |
| `.claude/skills/` | Reusable procedures. |
| `~/.claude/projects/<proj>/memory/` | Small machine-facing lessons (Claude's own memory). |
| **Obsidian `Claude/` folder** | Durable HUMAN-facing knowledge: decisions, milestone retrospectives, Ralph handoffs, cross-project reusable lessons. |
| graphify-out/ | Architecture graph. |

## Vault structure (created under the user's vault root)

```
Claude/
  Index.md
  Projects/<project-name>/
    Index.md
    Decisions/          # one Decision Record per significant choice
    Milestones/         # one summary per shipped milestone
    Ralph Runs/         # one handoff note per AFK run
  Cross Project/
    Reusable Lessons.md
    Claude Code Setup.md
```

## Write policy (the curation gate)

Write to the vault ONLY when ALL of these hold:
1. The event is durable: a shipped milestone, a significant decision, a completed Ralph run,
   or a verified reusable lesson. Never per-session, never per-edit, never mid-execution.
2. The content passed verification (evidence exists) — no speculative notes.
3. A template from `obsidian/templates/` is used (Decision Record, Milestone Summary,
   Ralph AFK Handoff, Reusable Lesson).
4. The write lands inside `Claude/` only. Never touch, index, or ingest notes outside
   `Claude/` without explicit permission for that specific operation.
5. Secrets, tokens, and private absolute paths are redacted.

## Read policy

- Query only relevant notes under `Claude/` (and paths the user explicitly names).
- Never bulk-ingest the vault. Never index unrelated personal notes.

## Mechanism

Plain filesystem writes (no MCP/CLI required). The vault path is machine-specific
local config — set `OBSIDIAN_VAULT` in `~/.claude/gsd-kit.env` or accept the default
`~/Documents/Obsidian Vault`.
