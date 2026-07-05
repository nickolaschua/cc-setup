---
name: graphify-budgeted-knowledge-graph
description: Use when considering a graphify run (build or refresh a code/knowledge graph), when graphify-out/ exists and an architecture question arrives, or at milestone completion to decide whether a graph refresh is justified. Enforces the graphify budget - manual, milestone-gated, never in hooks. Trigger words - graphify, knowledge graph, architecture map, code graph.
---

# Graphify — Budgeted Knowledge Graph

Contract: `prompts/shared/GRAPHIFY_BUDGET_CONTRACT.md`. The actual tool lives at
`~/.claude/skills/graphify/SKILL.md` (trigger `/graphify`).

## Decision tree

1. **Question about a codebase and `graphify-out/` exists** → QUERY the existing graph
   (cheap): treat the question as a graph query first; read GRAPH_REPORT.md slices.
   Never paste the whole graph into context.
2. **Question and no graph exists** → answer with targeted reads / tokensave / Explore
   subagents. Do NOT build a graph just to answer one question.
3. **Milestone completed / onboarding / major architecture change** → run the refresh
   checklist:
   - Architecture actually changed? (new modules, moved boundaries, new deps)
   - Will anyone query the graph before the next milestone?
   - Both yes → propose `/graphify` to the user (manual approval), scoped as narrowly
     as the tool allows. Either no → skip and note why.

## Hard budget

- Full builds: manual approval, max ~1 per project per milestone.
- NEVER from hooks (PreToolUse/PostToolUse/commit/edit/prompt/SessionStart) — the
  hooks/scripts/graphify-budget-guard script exists to warn if this is attempted.
- Hooks may only append changed paths to `.graphify-queue` for later human decision.
- Ralph: no graph builds unless the run budget explicitly grants it.

## When NOT to use

- Small repos a few Reads can hold. Trivial questions. Mid-execution curiosity.
