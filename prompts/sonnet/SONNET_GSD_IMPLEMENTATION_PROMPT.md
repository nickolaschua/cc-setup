# Sonnet GSD Implementation Prompt

Use to execute a specific GSD plan. Fill the bracketed fields.

---

Execute GSD plan: `.planning/phases/[NN-phase-name]/[NN-MM]-PLAN.md`

Protocol:
1. Read `.planning/STATE.md`, then the plan. Restate: objective, acceptance criteria,
   the 2–3 tasks, and each task's verification command. If the plan lacks any of these,
   stop and report the gap instead of guessing.
2. Execute task by task:
   - Read the files the task names before editing.
   - Implement the smallest change satisfying the task.
   - Run the task's verification command; capture output.
   - Commit: `{type}([NN]-[MM]): {task description}`.
3. Deviation rules (GSD standard): auto-fix true bugs blocking the task; auto-add critical
   security gaps you find in touched code; ASK (or record a blocker) for anything
   architectural.
4. Update `.planning/STATE.md`: progress, decisions made, deviations, session continuity
   notes.
5. Handoff: outcome, per-task evidence (command + output), commits created, deviations,
   next plan or blocker.

Forbidden: skipping verification, weakening tests, expanding scope, dependency additions
not in the plan, "should pass" language.
