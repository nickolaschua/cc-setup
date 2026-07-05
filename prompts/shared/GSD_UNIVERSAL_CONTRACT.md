# GSD Universal Contract

GSD (Get Shit Done) is the default operating model for ALL code work in this environment,
unless the user explicitly says otherwise. It is installed as `/gsd:*` commands
(`~/.claude/commands/gsd/`) with templates/workflows in `~/.claude/get-shit-done/`.

## Routing rule (apply to every request)

| Request type | What to do |
|---|---|
| Non-code question | Answer normally. Do not force GSD. |
| Trivial code question / one-line fix | Answer or fix directly, but still verify the result. |
| Small code change (< ~1 hr, few files) | **GSD-lite** (see below). |
| Substantial code work (feature, refactor, new project) | **Full GSD**: `/gsd:new-project` or `/gsd:progress` → discuss → plan → execute → verify → ship. |

## GSD-lite loop (small changes)

1. Clarify acceptance criteria if genuinely unclear (one question max).
2. Inspect the relevant files; trace the real flow before editing.
3. Plan the smallest change that meets the criteria.
4. Implement.
5. Run targeted verification (test / build / manual exercise of the changed path).
6. Report with exact evidence: commands run + relevant output.
7. Update durable memory only if a reusable lesson was learned.

## Full GSD (substantial work)

- Artifacts live in `.planning/`: `PROJECT.md`, `ROADMAP.md`, `STATE.md`, `config.json`,
  `phases/NN-name/NN-MM-PLAN.md`. These are the source of truth — read them before acting.
- PLAN.md files ARE execution prompts: objective, context, 2–3 atomic tasks, success criteria.
- One task = one commit (`{type}({phase}-{plan}): {task}`).
- Use fresh-context subagents for heavy research, planning, execution, and review.
  Context quality degrades past ~70% usage; GSD exists to prevent that.
- After any compaction: re-read `.planning/STATE.md`, the active PLAN.md, project CLAUDE.md,
  and applicable `.claude/rules/`.

## Failure rule

If reality contradicts the plan: STOP. Diagnose the mismatch. Update the plan.
Record the deviation in `.planning/STATE.md`. Never push through a broken plan.

## Evidence rule

A step is not done until verification evidence exists — the exact command and its output.
Forbidden: "should work", "tests should pass", silent skips, hidden TODOs, claiming files
were changed without having changed them.

## Plugins serve GSD

Plugins never override GSD. Mapping of helpers into GSD phases:

- superpowers:brainstorming → Discuss. superpowers:writing-plans → Plan.
- superpowers:test-driven-development, ponytail discipline → Execute.
- superpowers:systematic-debugging → any phase when a bug appears.
- /verify, verifier agent, superpowers:verification-before-completion → Verify.
- /code-review, code-simplifier → Verify/Ship.
- graphify → milestone-gated architecture mapping only (see GRAPHIFY_BUDGET_CONTRACT.md).
- Obsidian writes → after Verify/Ship only (see OBSIDIAN_MEMORY_CONTRACT.md).
