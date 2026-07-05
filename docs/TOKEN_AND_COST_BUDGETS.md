# Token and Cost Budgets

## Automatic (accepted standing costs)
- RTK Bash filtering + Headroom proxy: SAVE tokens; keep healthy (headroom doctor).
- Ponytail SessionStart injection (~2k tokens/session) — accepted for diff discipline.
- superpowers SessionStart injection (~1k) — accepted for process skills.
- Plugin skill descriptions in context: audit after every plugin change.

## Manual only
- Graphify full builds (approval per run). Obsidian writes (template-gated).
- Plugin installs. Push/PR/deploy. Global package upgrades.

## Milestone-gated
- Graphify refresh decision, Obsidian milestone summary, setup audit (also monthly).

## Ralph-only (AFK approved spend)
- Sonnet subagents, Opus review passes, web/context7 lookups, one Obsidian handoff
  write per run. NOT: graphify builds, vault scans, anything push-shaped.

## Model policy
- Opus: planning, review, architecture, hard debugging, Ralph audits.
- Sonnet: implementation, tests, refactors, docs — the daily default.
- Haiku: mechanical search/summarize subagents only.
- Effort: high default; xhigh for architecture/final review; low/medium for bounded
  routine checks.

## When token usage spikes
1. `/context` — find what's loaded (plugins? oversized CLAUDE.md? runaway transcript?).
2. Check headroom stats + `rtk gain` — are the saving layers alive?
3. Run the setup-audit workflow; the fix is usually structural (disable a noisy plugin,
   shrink always-loaded files), not behavioral.
4. Long session? Let GSD pause/resume with a fresh session instead of fighting
   compaction (`/gsd:pause-work` → `/gsd:resume-work`).
