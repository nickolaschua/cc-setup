---
name: plugin-budget-router
description: Use when deciding whether/how to use a plugin or tool (graphify, Obsidian, superpowers, ponytail, exa, context7, playwright, headroom, RTK), when a new plugin is installed, or when token usage feels high - routes tools to GSD phases and enforces cost budgets. Trigger words - plugin, token cost, expensive, budget, which tool.
---

# Plugin Budget Router

Canonical table: `prompts/shared/PLUGIN_ROUTING_CONTRACT.md`. Quick routing:

| Need | Use | Never |
|---|---|---|
| Library/API docs | context7 MCP | web-scraping docs manually |
| Web research | exa / WebSearch (Discuss/Plan/Research phases) | mid-execution rabbit holes |
| E2E verification | playwright (Verify phase) | screenshots as proof of logic |
| Architecture questions, `graphify-out/` exists | query the existing graph | full rebuild to answer one question |
| Architecture map missing at a milestone | `/graphify` WITH user approval | graphify in any hook or per-commit |
| Durable knowledge | Obsidian via claude-obsidian-project-memory | per-session vault dumps |
| Long log/output handling | headroom (already proxying) + RTK (already filtering Bash) | adding more compression layers |
| Process discipline | superpowers skills INSIDE GSD phases | letting them replace .planning/ artifacts |
| Diff size discipline | ponytail (Execute phase) | letting "minimal" delete safety/tests |

## Budget rules

1. Nothing that calls an LLM runs from hooks. Ever.
2. Full graphify: manual, milestone-gated, ~once per milestone max.
3. Obsidian writes: template-gated, after verification only.
4. New plugin checklist: read its hooks.json → count SessionStart/PreToolUse/PostToolUse
   registrations → estimate always-loaded skill descriptions → record in the routing
   contract → only then enable.
5. Token spike response: check `/context` breakdown; the fix is usually disabling a
   noisy plugin or shrinking always-loaded instructions, not answering shorter.

## When NOT to use

Don't invoke for ordinary tool calls — this skill is for routing DECISIONS and audits.
