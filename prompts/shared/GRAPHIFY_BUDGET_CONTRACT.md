# Graphify Budget Contract

Graphify (`~/.claude/skills/graphify/SKILL.md`, trigger `/graphify`) builds persistent
knowledge graphs from code/docs. Powerful, expensive, and therefore strictly budgeted.

## Hard rules

1. Full graph builds are MANUAL ONLY — a human types `/graphify` or explicitly approves it.
2. Full builds are justified only by: project onboarding, major architecture change,
   dependency restructure, monorepo split, or an approved milestone boundary.
3. NEVER run graphify from hooks: not PreToolUse, not PostToolUse, not commit hooks,
   not edit hooks, not prompt hooks, not SessionStart.
4. Hooks may at most QUEUE changed paths to `.graphify-queue` (a text file). A human or a
   milestone-gated skill decides whether the queue justifies a refresh.
5. Max one full graphify run per project per milestone unless explicitly approved.
6. Query the existing graph (`graphify-out/`) for relevant slices; never paste a whole
   graph into context. If `graphify-out/` exists, treat codebase questions as graph
   queries first — that is the cheap direction.
7. Ralph may not run full graphify unless the run's budget explicitly allows it.

## Cheap vs expensive operations

- CHEAP: querying an existing graph, reading GRAPH_REPORT.md, path/explain queries.
- EXPENSIVE: full extraction/build, re-clustering, whole-repo re-index, media ingestion.

## Refresh decision checklist (run at milestone completion)

- Did architecture actually change (new modules, moved boundaries, new deps)? If no → skip.
- Is anyone going to query the graph before the next milestone? If no → skip.
- Otherwise: refresh the changed scope only, if the tool supports it; else full build.
