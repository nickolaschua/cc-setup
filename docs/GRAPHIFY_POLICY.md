# Graphify Policy

Canonical: `prompts/shared/GRAPHIFY_BUDGET_CONTRACT.md`; decision procedure:
`skills/graphify-budgeted-knowledge-graph/SKILL.md`; enforcement (optional):
`hooks/scripts/graphify-budget-guard.sh` + `changed-file-queue.sh`.

Summary: queries cheap and encouraged (graph-first when `graphify-out/` exists);
builds expensive and gated (manual approval, ~1/milestone, justified by onboarding or
real architecture change). Never in hooks — the guard blocks automation-launched builds
unless a human created the one-shot `.graphify-approved` marker.

State on this machine (2026-07-06): graphify is a personal skill wired to zero hooks;
the policy prevents regression rather than fixing an existing leak.
