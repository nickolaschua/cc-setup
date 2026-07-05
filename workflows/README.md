# Workflows

Dynamic workflows (Claude Code ≥ 2.1.154) — deterministic JavaScript orchestration of
fresh-context subagents. To use: copy a `.workflow.js` into the project's
`.claude/workflows/` (or ask Claude to run it via the Workflow tool with `scriptPath`).

| Workflow | Purpose | Invocation |
|---|---|---|
| ralph-afk-gsd.workflow.js | Bounded AFK execution of a GSD plan with verify gates and a final audited handoff | args: `{ "planPath": ".planning/phases/...PLAN.md", "maxIterations": 10 }` |
| setup-audit.workflow.js | Parallel audit of config, hooks, plugins, budgets + synthesis | no args |

Deliberately NOT workflows (they're skills/manual instead, to avoid orchestration
overhead for single-agent jobs):
- plugin-audit → covered by setup-audit.workflow.js + setup-maintenance-audit skill.
- graphify-refresh → a budget DECISION + one manual command (graphify skill).
- obsidian-sync → single curated write (claude-obsidian-project-memory skill).

Notes:
- Workflow scripts are plain JS; `agent()` spawns fresh-context subagents; `meta` must
  be a pure literal. No Date.now()/Math.random() inside scripts (breaks resume) — pass
  timestamps via args.
- Both scripts respect the contracts: no push/deploy, evidence-gated completion,
  budget caps.
