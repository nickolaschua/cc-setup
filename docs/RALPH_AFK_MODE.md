# Ralph AFK Mode

Contract: `prompts/shared/RALPH_AFK_CONTRACT.md` · Agent: `agents/ralph.md` ·
Workflow: `workflows/ralph-afk-gsd.workflow.js` · Skill: `skills/ralph-afk-gsd-loop/`.

Default permission: **code-with-local-commits**. Higher levels (PR-ready, deploy)
require explicit per-run approval.

## Invocations (exact)

**Dry run / plan-only** (always do this first on a new repo):
```
> Use the ralph agent in PLAN-ONLY mode: run the full RALPH_AFK_CONTRACT preflight
> for .planning/phases/<phase>/<NN-MM>-PLAN.md and report LAUNCH-READY or the
> blocker list. Make no edits.
```

**Code-with-tests (no commits)**:
```
> Use the ralph agent on .planning/phases/<...>-PLAN.md with permission
> code-with-tests: implement and verify but do NOT commit. Budget: 5 iterations.
```

**Standard overnight run**:
```
> Use the ralph agent on .planning/phases/<...>-PLAN.md. Permission:
> code-with-local-commits. Budget: 10 iterations, 3 subagents/iteration.
> Allowed: web/context7 lookups, one Obsidian handoff note at the end.
> Forbidden: push, deploy, destructive git, graphify builds.
```

**Limit-aware launcher (default for real AFK runs)** — survives usage-limit hits:
```
> Ralph, run .planning/phases/<...>-PLAN.md overnight
```
The ralph-afk-gsd-loop skill launches `~/.claude/scripts/ralph-afk.ps1` detached.
What happens on a limit hit: the failing iteration's uncommitted work is lost but
STATE.md still marks the task incomplete; the launcher parses the reset time from
the error ("resets at 7pm" / `resetsAt` epoch), sleeps until reset + 2 min, and
relaunches a fresh iteration that redoes the task from STATE.md. Unparseable
reset time → probes every 15 min. Budget spans resumes; wall-clock cap 12 h.
Log: `<repo>\.planning\ralph-afk.log`. Exit codes: 0 done · 1 failures ·
2 preflight · 3 wall-clock · 4 blocked.

Caveats: (1) machine must not sleep — the launcher warns if the AC power plan
would sleep it (`powercfg /change standby-timeout-ac 0` for overnight runs);
(2) it runs `--dangerously-skip-permissions` and therefore refuses to start
unless the dangerous-command-guard hook is registered — trusted repos only.

**Workflow variant (resumable, audited)**:
```
> Run workflows/ralph-afk-gsd.workflow.js with
> args {"planPath": ".planning/phases/<...>-PLAN.md", "maxIterations": 10,
> "date": "<YYYY-MM-DD>"}
```

**Built-in loop alternatives**: `/goal "<verifiable condition>"` for
keep-going-until-green; `/loop` for interval polling; the anthropics `ralph-wiggum`
plugin's `/ralph-loop` if installed (always set `--max-iterations`).

## Stop / resume
- Stop: Esc (interactive) or TaskStop the workflow via /workflows.
- Resume: workflows resume via `resumeFromRunId`; otherwise `/gsd:resume-work` — STATE.md
  and commits are the durable state, so a fresh session picks up cleanly.

## Reading the results
1. `.planning/ralph-handoff-<date>.md` — the 10-point handoff.
2. `git log --oneline` — the run's actual commits.
3. `.planning/STATE.md` — per-task evidence lines and blockers.
4. Vault: `Claude/Projects/<project>/Ralph Runs/<date>.md`.

## Opus review of a run
```
/model opus
> Audit last night's Ralph run per OPUS_RALPH_SUPERVISOR_PROMPT (post-run):
> handoff at .planning/ralph-handoff-<date>.md. Verify commits and re-run
> verification before any verdict.
```

## Sonnet continuation
```
/model sonnet
> Continue from the Ralph handoff at .planning/ralph-handoff-<date>.md:
> address the FIX-FIRST list from Opus's audit, then resume the plan per
> SONNET_GSD_IMPLEMENTATION_PROMPT.
```

## When Ralph must stop (by contract)
Budget exhausted · all tasks blocked · verification harness broken · plan/reality
architecture mismatch · any next step needs push/deploy/approval · 2 failures on the
same task (permanent block for the run) · 3 blocked iterations (workflow variant).

## Failure modes and defenses
- Fabricated completion → audit phase re-runs verifications; handoff lists only
  git-verified commits.
- Loop thrash on a broken test harness → preflight runs verification ONCE before launch.
- Scope creep → plan tasks are the whitelist; deviations recorded, architectural ones blocked.
- Token burn → iteration cap + subagent cap + no expensive tools by default.
