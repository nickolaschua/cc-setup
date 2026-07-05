---
name: ralph-afk-gsd-loop
description: Use when the user says Ralph, AFK mode, overnight run, work while I sleep, autonomous loop, or keep going until done - sets up and runs a bounded autonomous GSD execution loop with preflight checks, budgets, evidence gates, and a mandatory handoff. Not for interactive sessions or tasks without verifiable completion criteria.
---

# Ralph AFK GSD Loop

Ralph = bounded autonomous execution over an existing GSD plan.
Contract: `prompts/shared/RALPH_AFK_CONTRACT.md`. Default permission:
**code-with-local-commits** (no push, no deploy, no destructive git).

## Preflight (all must pass, else write a blocker report and stop)

1. `git status` clean enough (no uncommitted work the run could clobber); note branch.
2. `.planning/STATE.md` + active PLAN.md exist and match the requested task.
   No plan → run `/gsd:plan-phase` FIRST or refuse (Ralph executes plans, it doesn't invent them).
3. Restate task, acceptance criteria, forbidden actions, permission level.
4. Run the verification commands once NOW to prove the harness works.
5. Set budget: max iterations (default 10), max subagents per iteration (default 3),
   expensive tools (graphify NO, web/context7 YES, Obsidian handoff YES at end).

## Run mechanics (pick one)

- **Same-session loop**: iterate the SONNET_RALPH_WORKER_PROMPT protocol until plan
  complete / blocked / budget out. Completion = verification evidence, never a phrase.
- **Workflow**: `workflows/ralph-afk-gsd.workflow.js` (resumable, budget-tracked) —
  copy to `.claude/workflows/` and invoke per its header comment.
- **Headless overnight**: `claude -p "<worker prompt>" --max-turns N` in a bounded shell
  loop; safest with plan-only or code-with-tests on first use.

## Per-iteration invariants

Read STATE.md fresh → next task → implement → verify → commit
`{type}({phase}-{plan}): {task}` → update STATE.md with one-line evidence → budget check.
Blocked task → record blocker, move to next independent task. Two failures on the same
task → blocker, never a third blind attempt.

## Handoff (mandatory)

`.planning/ralph-handoff-<date>.md` with the contract's 10 points (outcome, files,
commands+outputs, real commits only, risks, blockers, next action, artifacts, Obsidian
note path, budget consumed). Then the Obsidian `Ralph Runs` note from the template.

## Stop conditions

Budget exhausted; all tasks done/blocked; verification harness itself breaks;
any action would need push/deploy/destructive git; plan-reality mismatch that
changes architecture.
