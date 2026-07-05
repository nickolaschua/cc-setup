# Ponytail Policy

Ponytail (plugin, DietrichGebert/ponytail, v4.8.x) injects a "lazy senior developer"
discipline every SessionStart (~2k tokens): the reuse-first ladder, shortest-diff rule,
`ponytail:` ceiling comments, and a self-check requirement for non-trivial logic.
Levels: lite/full/ultra via `/ponytail <level>`; off via "stop ponytail". Current
default: full.

## How it serves GSD (not competes)

- Scope: ponytail governs DIFF SIZE during Execute. GSD governs WORKFLOW. Plans outrank
  "shortest diff": if a PLAN.md task specifies an approach, ponytail chooses the leanest
  implementation OF that approach, it doesn't veto the task.
- Discuss/Plan phases: ponytail's YAGNI instinct is welcome input (cut speculative
  phases), but roadmap decisions are recorded in GSD artifacts, not silently skipped.
- Hard floor (ponytail's own rules + our contracts): never simplify away input
  validation, error handling that prevents data loss, security, accessibility, tests
  for non-trivial logic, or anything explicitly requested.

## Verified behavior (2026-07-06)

Hooks: SessionStart inject, SubagentStart inject, UserPromptSubmit level tracker —
all local JS, no LLM calls, no network. Statusline badge available
(`ponytail-statusline.ps1`). Accepted cost: ~2k tokens/session.
Re-verify after plugin updates (setup audit).
