---
name: codex-executor
description: Opt-in. Have Codex write the code for a ticket while Claude keeps the spec, verification and commits. Use only when the person asks, with phrases like "use codex to implement", "codex writes it" or "delegate coding to codex", or when the project CLAUDE.md says CODEX_EXECUTOR: ON. Not for planning, reviews, one-line fixes, or work without a ticket and acceptance criteria.
---

# Codex as executor (opt-in)

Division of labour: **Claude** owns the ticket, verification, commits and
`progress.md`. **Codex** writes the diff for one ticket at a time. Codex never
commits, never edits `.scratch/`, and never decides scope.

## Preconditions
1. The Codex plugin is authenticated: `codex login status`. If not, tell the person
   to run `! codex login` then `/codex:setup`.
2. **Windows only:** the companion's write sandbox must be patched, or writes fail
   silently. Run `bash ~/.claude/scripts/codex-write-fix.sh` (again after every Codex
   plugin update), then check with `--check`. If the check fails, don't delegate writes.
3. There is a ticket with acceptance criteria and a verification command
   (`context.md`). If there isn't, write one first.

## Per ticket
1. **Write a self-contained prompt.** Codex shares none of your context, so include:
   - the ticket text and acceptance criteria;
   - the relevant files and conventions;
   - the no-touch zones;
   - "Do not commit. Do not touch .scratch/. Do not add dependencies.";
   - the verification command it must satisfy.
2. **Delegate it:** `/codex:rescue --wait <prompt>`. For long work, use `--background`,
   then check `/codex:status` and `/codex:result`.
3. **Verify it yourself.** Never trust Codex's summary. Run the verification command,
   review the diff against the criteria, and read test changes first.
4. **If it passes,** commit `{type}(<slug>-<NN>): <title>` and note "via codex" in the
   `progress.md` log line.
   **If it fails,** send one `/codex:rescue --resume` with the exact failing output.
   If it still fails, implement it in Claude or mark the ticket blocked. Never loop
   Codex more than twice on one ticket.

## Budget and safety
- Codex spends OpenAI quota and saves Anthropic tokens.
- Keep the plugin's per-turn stop-review gate OFF. This skill is the bounded way to use Codex.
- Ralph runs don't use Codex unless the person explicitly says so for that run.
