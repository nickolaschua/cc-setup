# GSD Operating Model

Canonical: `prompts/shared/GSD_UNIVERSAL_CONTRACT.md`. This doc adds orientation.

GSD (Get Shit Done, open-gsd/gsd-core lineage) is a context-engineering framework:
heavy research/planning/execution runs in fresh-context subagents; durable state lives
in `.planning/` artifacts, not in any one session's memory.

## The loop per milestone
Discuss (`/gsd:discuss-phase`) → Plan (`/gsd:plan-phase`) → Execute
(`/gsd:execute-plan`) → Verify (`/gsd:verify-work`) → Ship (`/gsd:complete-milestone`).
`/gsd:progress` shows where you are and routes to the next action.

## Why it works
- PLAN.md is the prompt: objective, context, 2–3 atomic tasks, success criteria.
- One task = one commit — git history is context engineering.
- STATE.md survives session death, compaction, and model switches.
- Context quality degrades past ~70% usage; atomic plans keep every executor early
  on that curve.

## Command → phase map
| Phase | Commands |
|---|---|
| Orient | /gsd:progress, /gsd:map-codebase, /gsd:help |
| Discuss | /gsd:new-project, /gsd:discuss-milestone, /gsd:discuss-phase, /gsd:list-phase-assumptions |
| Plan | /gsd:create-roadmap, /gsd:plan-phase, /gsd:research-phase, /gsd:plan-fix |
| Execute | /gsd:execute-plan |
| Verify | /gsd:verify-work, /gsd:consider-issues |
| Ship | /gsd:complete-milestone, /gsd:new-milestone |
| Session | /gsd:pause-work, /gsd:resume-work |
| Roadmap surgery | /gsd:add-phase, /gsd:insert-phase, /gsd:remove-phase |

## Imposing GSD on another project
`cd <project> && claude` → `/gsd:map-codebase` (existing code) or `/gsd:new-project` →
copy `claude/project/CLAUDE.md.template` to `./CLAUDE.md` and fill the verified
commands → work the loop.
