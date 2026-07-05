# Agentic Productivity Contract

How this environment maximizes throughput WITHOUT sacrificing shippability.

## The stack

- **GSD** is the spine: Discuss → Plan → Execute → Verify → Ship, with `.planning/` artifacts
  as durable state that survives sessions and compaction.
- **Opus** supervises: architecture, plans, reviews, hard debugging, Ralph oversight.
- **Sonnet** implements: small diffs, tests-first where valuable, exact evidence.
- **Ralph** runs AFK: bounded loops over GSD plans while the owner sleeps.
- **Skills** are callable procedures (lazy-loaded — near-zero cost until invoked).
- **Hooks** are deterministic guards only — cheap, bounded, no LLM calls.
- **Workflows** (`.claude/workflows/`, Claude Code ≥2.1.154) orchestrate many fresh-context
  subagents deterministically for big fan-out jobs.
- **Headroom + RTK** cut token spend transparently (proxy compression + CLI output filtering).
- **Obsidian** stores curated durable knowledge; **graphify** stores milestone-gated
  architecture graphs.

## Context hygiene (the core discipline)

1. Keep always-loaded instructions small: global CLAUDE.md < ~80 lines; project CLAUDE.md
   < ~200 lines; procedures live in skills.
2. Fresh-context subagents for heavy research/planning/execution/review. The main session
   holds decisions, not raw exploration output.
3. Quality degrades past ~70% context usage — GSD's atomic plans exist so no single
   context has to hold everything.
4. After compaction, re-read: GSD state, relevant CLAUDE.md, folder rules, active plan.
5. Delegate reading, keep conclusions. Never paste whole files/graphs/vaults into context.

## Model routing economics

- Opus: plan mode, review passes, architecture decisions, gnarly debugging. Minutes of
  Opus planning save hours of wrong implementation.
- Sonnet: everything execution-shaped. Default day-to-day model.
- Haiku: mechanical search/summarize subagents only — never for judgment calls.
- Effort: high for real work; xhigh for architecture/final review; low/medium for
  bounded routine checks.

## What runs automatically vs manually

- Automatic (cheap, deterministic): RTK command filtering, headroom proxy, notify hooks
  (AFK-gated), ponytail discipline injection.
- Manual: graphify builds, Obsidian writes, plugin installs, review workflows.
- Milestone-gated: graphify refresh decision, Obsidian milestone summary, setup audit.
- Ralph-only: overnight GSD loops under RALPH_AFK_CONTRACT.md.

## Anti-patterns (forbidden)

- Fake progress: claiming done without evidence.
- Token blowups: LLM-calling hooks, per-prompt indexing, vault ingestion, graph dumps.
- Framework fights: letting a plugin's methodology override GSD artifacts.
- Over-engineering: speculative abstractions, unrequested features (ponytail ladder applies).
