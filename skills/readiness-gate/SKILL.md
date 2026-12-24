---
name: readiness-gate
description: Get a big build ready before any multi-agent work starts. Covers Ralph, workflows, implement-spec and parallel implementers. Walks grill → spec → contracts (team mode) → context pack → tickets → cold reads → ready-check.sh. Use it when someone wants to build something that needs more than one agent or more than one context window, or says "gate", "get this ready", "plan this build", or a build was refused for lack of a READY spec. Not for small tasks, which just get TDD + verify.
---

# Readiness gate

A big build can't start until a fresh agent could build any ticket from what's
written down. This skill gets the work there. `ready-check.sh` decides when it has.

Artifacts go in `.scratch/<slug>/`: `spec.md`, `context.md`, `issues/NN-*.md`,
`cold-read/NN.md`, and `READY` (written by the check). Templates are in the kit's
`templates/` folder, installed to `~/.claude/agentic-kit/templates/`.

## 0. Set up
- Pick a short kebab-case `<slug>` for the feature.
- Level: `gate:` in the spec frontmatter overrides `GATE_DEFAULT:` in the project's
  CLAUDE.md. The default is lite.
  - **lite**: hackathons and prototypes.
  - **full**: product work.
- Mode: `MODE: solo|team` in the project CLAUDE.md. In team mode, `LEAD:` names the lead.
- If `graphify-out/` is missing, run `graphify update .` (or `python -m graphify update .`).
  This is free: it only parses code and calls no LLM.

## 1. Grill
Use the `grilling` skill (Matt Pocock's). At the full level, also update
`GLOSSARY.md` and `docs/adr/` (the `domain-modeling` skill).
- **lite:** keep it short. Cover the problem, the solution, what's out of scope and the quality bar.
- **full:** go until every decision branch is settled.

Anything still unanswerable goes in **Out of Scope**, never left as an open question.

## 2. Spec
Write `spec.md` from `templates/spec.md`:
- user's point of view;
- no file paths;
- `quality:` set;
- **Open Questions** left empty.

The lite level needs only Problem, Solution, Out of Scope and Open Questions.

## 3. Contracts (team mode only)
The **lead** commits to main the API shapes, shared types, DB schema and stubs the
slices will meet at. Time-box this to about 45 minutes. Record it in the spec as
`Contracts commit: <sha>`. No one builds in parallel until it's on main.

## 4. Context pack
Write `context.md` from `templates/context.md`.
- **Verified Commands:** run each command now and paste trimmed output as the
  proof. A command that hasn't been run doesn't count.
- **Code Map:** take it from `GRAPH_REPORT.md` and `graphify query`, and include the
  commit the graph was built from.
- **Full level only:** glossary and ADR links, no-touch zones, and a comprehension
  memo for existing code (claims that cite files).
- Write down only what the code can't tell a reader.

## 5. Tickets
Follow Matt Pocock's `to-tickets` slicing rules:
- Tracer-bullet vertical slices: each cuts through every layer, can be demoed on its
  own, and fits in one fresh context window.
- Prefactoring comes first.
- For wide refactors, use expand → migrate → contract.

Write `issues/NN-<name>.md` from `templates/ticket.md`, numbered with blockers first.
`ready-check.sh` lists any field a ticket is missing for its level.

Classify every ticket by the problem it fixes, using the template's words: **Urgency**
(Critical, Urgent, Normal, Low or Someday), **Nature** (the direction to tackle it from) and
**Complexity** (Fundamental, Deep, Moderate, Small or Superficial: how deep the change goes).
Write the word, never a number. Judge Complexity from the code, not the ticket's length, and
say why in one line when it's Fundamental or Deep.

Show the person the breakdown: titles, what blocks what, and what each delivers.
Revise until they approve it. This is the one required human step.

With `TRACKER: github` in the project CLAUDE.md (the default when the repo is on GitHub), run `bash ~/.claude/scripts/ticket.sh push <slug>`
after approval. Each draft becomes a GitHub issue (labels for spec, Mode and Risk; blockers
linked), and `issues/` is replaced by a copy named by issue number (`12-*.md`). Cold-read
those copies. From then on the issues are the source of truth: edit them on GitHub, never
the copies, and let `ticket.sh pull` (which `ready-check.sh` runs) refresh them.

## 6. Cold reads
Run `ready-check.sh <slug>`: it names each ticket that needs a passing cold read, and the
minimum count. Spawn one `cold-reader` agent per named ticket (if it asks for a count,
the riskiest first), at most 4 at a time. Pass each one only the ticket path.

When a cold read comes back:
- Compare its "What I would build" with what you meant.
- If it misread the ticket, change its verdict to `fail` and write down what it got wrong.
- For each blocking question, fix the ticket or the spec (re-grill if a *decision*
  is missing), then cold-read that ticket again.

Editing a ticket (or its issue) makes its old cold read stale. Claiming a ticket or
ticking its boxes doesn't.

## 7. Check
`bash ~/.claude/scripts/ready-check.sh <slug>`
- **NOT READY:** each failure names its fix. Fix them and run it again.
- **READY:** tell the person the build can start, and name the next step: `/implement-spec`,
  the `ralph` workflow, `ralph-afk.sh|ps1 -Slug <slug>`, or claiming tickets in team mode.

## Override
If someone insists on building without the gate, they put
`GATE_OVERRIDE: <one-line reason>` in the build prompt. The build-gate hook allows the
build and logs it. In team mode only the lead may override. Never add an override
on your own initiative.
