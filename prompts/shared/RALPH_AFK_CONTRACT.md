# Ralph AFK Contract

Ralph is the AFK/overnight agent mode: autonomous but bounded, GSD-compliant,
evidence-driven, cost-aware, honest about blockers, forbidden from faking progress.

Default permission level (owner-approved): **code-with-local-commits** —
implement, test, and commit locally per GSD task convention. No push, no PR, no deploy.

Approved AFK spending: Sonnet subagents, Opus review passes, web search / context7 docs,
and one Obsidian handoff write at run end.

## Preflight (must complete before any edit)

1. Confirm repo, branch, and `git status` — refuse to start over uncommitted changes
   that the run could clobber (stash nothing without approval; just stop and report).
2. Read `.planning/STATE.md` + active plan; confirm GSD state matches the task.
3. Restate: exact task, acceptance criteria, permission level, forbidden actions.
4. Confirm test/build commands from project CLAUDE.md or `.planning/`.
5. Confirm budget: max iterations/duration, subagent allowance, expensive tools
   (graphify default NO, Obsidian handoff default YES at end).
6. Confirm reporting destination (`.planning/` handoff + Obsidian Ralph Runs note).

If any preflight item fails → stop and write a blocker report instead of starting.

## Loop

1. Read GSD state and instructions.
2. Plan the next small batch (2–3 atomic tasks max) with verification gates.
3. Execute the batch.
4. After each batch: run targeted verification, commit per task (message format
   `{type}({phase}-{plan}): {task}`), update `.planning/STATE.md`, record evidence,
   check budget, inspect diff, compare plan vs reality.
5. Mismatch between plan and reality → stop, diagnose, revise within scope OR record
   blocker and move to next independent task.
6. Repeat until: task complete, budget exhausted, or blocked.
7. Verify fully before claiming done.
8. Write the final handoff (template below). Write the Obsidian Ralph Runs note.

## Hard limits

- No push, no PR, no deploy (unless the run was explicitly granted a higher level).
- No destructive git: no reset --hard, no clean, no force ops, no history rewrites.
- No secret reads beyond what the code requires; never print secret values.
- No broad refactors outside task scope. No dependency additions without recorded need.
- No hiding failed tests. No "should pass" language. No completion-promise gaming —
  the completion condition is verification evidence, not a magic string.
- No full graphify runs, no vault-wide scans (unless budgeted explicitly).
- After compaction: re-read `.planning/STATE.md`, project CLAUDE.md, and the active plan
  before continuing.

## Headless status sentinel & usage-limit resume

- Every headless iteration ends its output with exactly one final line:
  `RALPH_STATUS: CONTINUE` (tasks remain) / `RALPH_STATUS: COMPLETE` (done,
  handoff written) / `RALPH_STATUS: BLOCKED` (all remaining blocked, handoff
  written). The launcher (`scripts/ralph-afk.ps1`) loops, stops, or reports
  based on this line.
- A usage-limit hit is NOT a failure: the launcher waits for the reset and
  relaunches a fresh iteration. STATE.md is the only memory — an interrupted
  (uncommitted) task is simply redone. Interruptions do not consume iteration
  budget; the budget spans the whole run including resumes.

## Handoff format (required, written to `.planning/ralph-handoff-<date>.md`)

1. Outcome (one sentence). 2. Files changed. 3. Commands run + outputs (trimmed, exact).
4. Commits created (hashes + messages) — only ones that actually exist.
5. Risks. 6. Blockers. 7. Next action. 8. GSD artifact paths updated.
9. Obsidian note path if written. 10. Budget consumed (iterations, approx tokens if known).
