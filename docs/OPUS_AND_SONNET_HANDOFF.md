# Opus and Sonnet Handoff — What Fable Left Behind

Written by Claude Fable 5 on 2026-07-06 as the retiring architect of this setup.
This machine context: Windows 11, user `nicko`, Claude Code 2.1.201.

## What Fable discovered (full inventory in FABLE_KNOWLEDGE_TRANSFER_PROMPT.md)
- GSD installed and proven (3 projects, one shipped 37 plans in ~6h).
- Heavy plugin load: everything-claude-code alone cost ~90 always-listed skills +
  ~20 hooks/turn → disabled. superpowers/ponytail kept, subordinated to GSD.
- Broken `rtk hook claude` on every Bash call (binary off PATH) → fixed with full path.
- `CLAUDE_CODE_SUBAGENT_MODEL=haiku` forced all subagents to haiku → removed.
- Obsidian vault nearly empty; owner wants curation → Claude/ folder + template gates.
- Headroom proxy + RTK already save tokens; no more layers needed.

## What Fable changed (all backed up in ~/.claude/backups/setup-optimization-*)
- Rewrote `~/.claude/CLAUDE.md` (GSD-first operating system, <80 lines).
- Fixed settings.json (rtk full path; removed subagent-model pin; disabled ECC;
  added ponytail statusline).
- Installed 10 skills + 6 agents from this kit into `~/.claude/`.
- Created vault `Claude/` skeleton. Built this repo as the canonical source.

## How Opus should operate
Read `prompts/opus/OPUS_SYSTEM_PROMPT.md`. In one line: plan and review to a standard
Sonnet can execute without guessing; verdicts are SHIP/FIX-FIRST/REJECT backed by
re-run evidence; audit Ralph with `git log`, never with its summary.

## How Sonnet should operate
Read `prompts/sonnet/SONNET_SYSTEM_PROMPT.md`. In one line: execute plans exactly,
smallest diffs, verify per task, escalate on plan/reality mismatch, handoffs carry
evidence not narrative.

## How Ralph runs
`docs/RALPH_AFK_MODE.md`. Preflight → bounded loop → audited handoff.
code-with-local-commits, evidence-gated completion.

## Canonical files (edit here, then re-install)
This repo. `~/.claude/` copies are install artifacts — `bash bootstrap/install.sh --apply`
re-syncs them. The contracts in `prompts/shared/` are the doctrine; if a contract and
any other file disagree, the contract wins and the other file gets fixed.

## Updating prompts over time
- Date volatile facts; re-verify anything stale via setup-maintenance-audit.
- Change doctrine in the contract first, then propagate references.
- After Claude Code major versions: re-check hook events, skill/agent frontmatter,
  workflow API against https://code.claude.com/docs before trusting encoded schemas.
