---
name: gsd-codex-executor
description: Use when the user wants Codex to do the code execution while Claude runs GSD - phrases like use codex to execute, delegate coding to codex, codex implements, run this plan through codex - or by default whenever CLAUDE.md says CODEX_EXECUTOR ON. Claude keeps planning, verification, commits, and STATE.md; Codex generates the diffs via /codex:rescue. Not for planning, review-only requests, or repos without a plan/clear task spec.
---

# GSD with Codex as Executor

Division of labor: **Claude = GSD brain** (Discuss/Plan/Verify/Ship, git, STATE.md).
**Codex = hands** (writes the code for each task via the codex plugin). Codex never
commits, never edits `.planning/`, never decides scope.

## Preconditions

1. Codex plugin available and authenticated (`codex login status` → logged in; else
   stop and tell the user to run `! codex login` then `/codex:setup`).
2. **Windows write-sandbox patch applied (REQUIRED — writes fail silently without it).**
   The companion asks Codex for a `workspace-write` sandbox; on Windows there is no OS
   sandbox to enforce, so Codex degrades it to READ-ONLY and refuses every file edit —
   the handoff reports success but writes nothing. Fix once (and after every codex
   plugin update): `! bash ~/.claude/scripts/codex-write-fix.sh` (flips the write-task
   sandbox to `danger-full-access`). Verify with `~/.claude/scripts/codex-write-fix.sh
   --check` or `bootstrap/doctor.sh`. If the check fails, do NOT delegate writes — Codex
   will no-op. (macOS/Linux: patch is harmless; the real sandbox works there either way.)
3. A PLAN.md task (full GSD) or a GSD-lite spec with acceptance criteria and a
   verification command. No spec → plan first; Codex amplifies whatever you hand it,
   including vagueness.

## Per-task loop

1. **Compose the task prompt** from the plan — self-contained, since Codex shares no
   context with this session:
   - Objective + acceptance criteria.
   - Files to touch, approach, project conventions/invariants (from project CLAUDE.md).
   - Constraints: "Do not commit. Do not touch .planning/ or files outside <scope>.
     Do not add dependencies. Follow existing style."
   - The verification command it should satisfy.
2. **Delegate**: `/codex:rescue --wait <task prompt>` (use `--background` + `/codex:status`
   / `/codex:result` for long tasks; `--resume` to continue the same Codex thread for
   follow-up fixes on the same task).
3. **Verify yourself** — never trust Codex's summary: run the task's verification
   command, `git diff` review against acceptance criteria, scan for scope creep,
   weakened tests, new deps, secrets.
4. **Pass** → Claude commits `{type}({phase}-{plan}): {task}` and updates STATE.md
   (note "executed via codex" in the evidence line).
   **Fail** → one follow-up `/codex:rescue --resume` with the exact failing output;
   still failing → take over in Claude (sonnet-implementer) or record a blocker.
   Never loop Codex more than twice on one task.
5. Deviation/architecture mismatch discovered → GSD failure rule: stop, diagnose,
   update the plan. Claude decides; Codex is not consulted on scope.

## Budget + safety

- Codex spends OpenAI/ChatGPT quota (preserves Anthropic tokens for plan/verify).
- Keep the plugin's stop-review gate OFF (contract rule) — this skill is the
  intentional, bounded way to use Codex, not a per-turn loop.
- Ralph runs stay Sonnet-executed by default; Codex-as-executor under Ralph only if
  the run budget explicitly says so (two autonomous systems unattended needs opt-in).
- First use in a repo: start with one small task and inspect the diff closely to
  calibrate how much context Codex needs (its approval/sandbox behavior follows
  `~/.codex/config.toml`).

## When NOT to use

Planning, reviews (`/codex:review` / `/codex:adversarial-review` are for that),
tiny one-line fixes (Claude is faster), tasks without verifiable criteria.
