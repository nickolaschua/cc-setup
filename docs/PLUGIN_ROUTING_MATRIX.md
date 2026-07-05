# Plugin Routing Matrix

Canonical table + rules: `prompts/shared/PLUGIN_ROUTING_CONTRACT.md`.
Per-tool policies: GRAPHIFY_POLICY.md, HEADROOM_POLICY.md, PONYTAIL_POLICY.md,
OBSIDIAN_MEMORY_MODEL.md. Audit cadence: monthly or on any plugin change
(setup-audit workflow / setup-maintenance-audit skill).

Quick reference (2026-07-06 state):

| Tool | Default | Trigger | GSD phase | Verify command |
|---|---|---|---|---|
| GSD | always | /gsd:* | all | /gsd:help |
| superpowers | on | auto skills | Discuss/Plan/Execute/Verify | plugin list |
| ponytail | on (full) | SessionStart | Execute | /ponytail |
| everything-claude-code | OFF | — | — | settings.json enabledPlugins |
| context7 | on | on-demand | Plan/Execute | resolve-library-id call |
| exa | on | on-demand | Discuss/Research | web search call |
| playwright | on | on-demand | Verify | browser_navigate |
| frontend-design | on | manual | Execute | — |
| code-simplifier | on | manual | Verify/Ship | — |
| graphify skill | manual | /graphify (approved) | milestone | graphify-out/ exists |
| headroom | running | transparent | all | headroom doctor |
| RTK | hook (full path) | PreToolUse:Bash | all | rtk.exe hook check "git status" |
| claude-obsidian repo | dormant | manual experiment | — | — |
| codex (openai/codex-plugin-cc) | on, gate OFF | /codex:review, /codex:adversarial-review, /codex:rescue; executor via gsd-codex-executor skill | Verify + optional Execute | `codex login status`; `claude plugin details codex` |
