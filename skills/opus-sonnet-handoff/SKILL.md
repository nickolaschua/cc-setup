---
name: opus-sonnet-handoff
description: Use when switching models mid-workflow - handing an Opus plan to Sonnet for implementation, escalating from Sonnet to Opus for review/debugging, or choosing which model should own a task. Trigger words - hand off, switch model, opus, sonnet, who should do this, escalate.
---

# Opus ↔ Sonnet Handoff

Role prompts: `prompts/opus/` and `prompts/sonnet/` in the gsd-kit repo.

## Who owns what

- **Opus**: architecture, planning (`/gsd:plan-phase` for hard phases), review, gnarly
  debugging, Ralph pre/post audit, shippability verdicts. `/model opus` or `opusplan`
  (opus plans, sonnet executes — good default for GSD phase work).
- **Sonnet**: plan execution, tests, refactors, docs, day-to-day changes. `/model sonnet`.
- **Haiku**: mechanical search/summarize subagents only.

## Opus → Sonnet (plan handoff)

The handoff artifact is the PLAN.md (or an equivalent block) containing: objective,
acceptance criteria, 2–3 atomic tasks with files + approach + per-task verification
command, context (facts a fresh session needs), and non-goals. If any element is
missing, Sonnet asks for it BEFORE starting — a plan with gaps is Opus's bug.

## Sonnet → Opus (escalation)

Escalate with: what the plan said, what reality shows (exact output), the two attempts
made, and the narrowest question needing judgment. Escalate on: plan/reality
architecture mismatch, security/data-loss surface, dependency or scope expansion,
or two failed fix attempts.

## Sonnet → Opus (review request)

Provide: acceptance criteria, `git diff` range, verification evidence, deviations.
Opus reviews per OPUS_GSD_REVIEW_PROMPT.md → SHIP / FIX-FIRST / REJECT.

## Rules

- The artifact carries the context, not the chat history — assume the receiving model
  starts fresh.
- Never hand Sonnet a vibe. Never ask Opus to review without evidence attached.
