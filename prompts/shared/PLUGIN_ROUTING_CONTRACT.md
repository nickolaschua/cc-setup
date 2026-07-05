# Plugin Routing Contract

Discovered inventory (2026-07-06, Claude Code 2.1.201, Windows 11). Re-audit with the
setup-maintenance-audit skill when plugins change.

| Tool | Status | Trigger | Cost risk | Policy |
|---|---|---|---|---|
| GSD (`/gsd:*` commands) | always available | manual/routed | low | THE SPINE. Everything else serves it. |
| superpowers | enabled | auto skill triggers | medium (SessionStart injection) | Process skills map into GSD phases (brainstorm→Discuss, writing-plans→Plan, TDD/debugging→Execute, verification→Verify). Never lets a superpowers skill replace GSD artifacts. |
| ponytail | enabled, `full` | SessionStart injection | low-medium (~2k tok/session) | Minimal-change discipline during Execute. Must never remove safety, tests, validation, or error handling. GSD plans outrank "shortest diff". |
| everything-claude-code | **disabled** (was ~90 skills + ~20 hooks always loaded) | — | was HIGH | Disabled 2026-07-06 for context hygiene. Its useful ideas (verification loop, session resume, reviewers) are covered by GSD + built-ins (/code-review, /security-review, /verify) + superpowers. Re-enable: set `"everything-claude-code@everything-claude-code": true` in `~/.claude/settings.json` → enabledPlugins. |
| context7 | enabled | on-demand MCP | low | Library/API docs lookups during Plan/Execute. Prefer over web search for library docs. |
| exa | enabled | on-demand MCP | low | Web research during Discuss/Plan/Research phases. |
| playwright | enabled | on-demand MCP | low | E2E verification during Verify. |
| frontend-design, code-simplifier | enabled | manual | low | Design guidance; post-session cleanup before Ship. |
| graphify (personal skill) | manual only | `/graphify` | HIGH per run | Milestone-gated. See GRAPHIFY_BUDGET_CONTRACT.md. NEVER wire into hooks. |
| headroom (proxy + MCP) | running (port 8787, VBS autostart) | transparent | negative (saves) | Token hygiene layer. See headroom-token-hygiene skill. Don't double-wrap. |
| RTK (`~/.headroom/bin/rtk.exe`) | hook on PreToolUse:Bash | automatic | negative (saves) | Rewrites shell commands to token-filtered variants. Hook must use the FULL PATH (the bin dir is not on PATH). |
| tokensave MCP | project-scoped | on-demand | low | Code-graph queries; prefer over grepping large codebases when available. |
| claude-obsidian (Desktop repo) | not activated | manual | medium | Separate experiment. Daily durable memory uses the real vault via claude-obsidian-project-memory skill instead. |
| codex (openai/codex-plugin-cc) | enabled (user scope) | manual `/codex:*` | medium (spends OpenAI/ChatGPT quota, not Anthropic) | Two sanctioned roles: (1) second-opinion engine in Verify — `/codex:review` / `/codex:adversarial-review` before ship, `/codex:rescue` when Claude is stuck after two failed fix attempts; (2) OPTIONAL executor in Execute — the gsd-codex-executor skill delegates plan tasks to Codex while Claude keeps planning, verification, commits, and STATE.md. Requires local Codex CLI + `codex login`. **Review gate stays OFF** (`stopReviewGate: false` default) — enabling it runs a Codex LLM review on every Stop (900s timeout) and can create a Claude/Codex loop that drains quota; that violates the no-LLM-hooks rule. Its SessionStart/SessionEnd lifecycle hooks are cheap local node scripts (verified 2026-07-06, v1.0.5). |

## Rules

1. Plugins support GSD; they never replace its artifacts or phases.
2. Nothing expensive runs automatically: no LLM-calling hooks, no per-commit/per-edit/per-prompt
   indexing, no vault-wide scans.
3. Before enabling a new plugin: read its hooks.json, count SessionStart/PreToolUse/PostToolUse
   registrations, estimate per-session token cost, and record it in this table.
4. When a plugin and a built-in skill overlap, prefer the built-in.
