---
name: claude-obsidian-project-memory
description: Use when writing durable knowledge to the Obsidian vault - milestone summaries, decision records, Ralph AFK handoffs, reusable lessons - or when asked to save/remember something important long-term. Enforces the curation gate - template-based writes into the Claude/ folder only, after verification only. Not for session logs, scratch notes, or reading personal notes.
---

# Obsidian Project Memory (Curated)

Contract: `prompts/shared/OBSIDIAN_MEMORY_CONTRACT.md`. The vault is curated human
knowledge — the owner explicitly does NOT want everything ingested.

## Vault location

`%OBSIDIAN_VAULT%` if set in `~/.claude/gsd-kit.env`, else
`~/Documents/Obsidian Vault`. All writes go under `<vault>/Claude/` — nowhere else.

## Write gate (all four required)

1. Durable event: shipped milestone, significant decision, completed Ralph run, or a
   verified reusable lesson. (NOT: per-session notes, WIP, speculation.)
2. Verification evidence exists for whatever the note claims.
3. Use a template from the kit's `obsidian/templates/`:
   - `Decision Record.md` → `Claude/Projects/<project>/Decisions/`
   - `Milestone Summary.md` → `Claude/Projects/<project>/Milestones/`
   - `Ralph AFK Handoff.md` → `Claude/Projects/<project>/Ralph Runs/`
   - `Reusable Lesson.md` → `Claude/Cross Project/` (append to Reusable Lessons.md)
4. Redact secrets, tokens, and machine-specific private paths.

Then update `Claude/Projects/<project>/Index.md` with a one-line link.

## Read gate

Read only under `Claude/` or paths the user names explicitly. Never bulk-ingest, index,
or search the wider vault without permission for that specific operation.

## Mechanism

Plain filesystem writes (Write tool). No MCP or CLI needed. Create missing folders
as you go. Filename convention: `YYYY-MM-DD <short title>.md`.

## When NOT to use

- Active execution state → `.planning/` (GSD owns it).
- Machine-facing lessons → `~/.claude/projects/<proj>/memory/`.
- Anything unverified or trivial — skip the vault entirely.
