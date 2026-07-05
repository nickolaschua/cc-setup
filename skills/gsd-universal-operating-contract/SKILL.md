---
name: gsd-universal-operating-contract
description: Use at the start of any code-work session or when unsure how to route a coding request — decides between answering directly, GSD-lite, or full GSD, and states the evidence/failure rules that govern all code work. Trigger words - workflow, GSD, how should we approach, routing, operating model.
---

# GSD Universal Operating Contract

GSD is the default operating model for ALL code work unless the user explicitly opts out.

## Route the request

1. Non-code question → answer normally, no GSD.
2. Trivial code question / one-liner → answer or fix directly; still verify the result.
3. Small code change (< ~1 hr, few files, clear criteria) → use the **gsd-lite** skill.
4. Substantial work (feature, refactor, new project, multi-file) → full GSD:
   - No `.planning/`? → `/gsd:new-project` (new) or `/gsd:map-codebase` (existing repo).
   - Has `.planning/`? → `/gsd:progress` to see state, then `/gsd:discuss-phase` →
     `/gsd:plan-phase` → `/gsd:execute-plan` → `/gsd:verify-work`.

## Non-negotiables (all routes)

- **Evidence rule**: a step is done only when verification evidence (exact command +
  output) exists. Never "should work".
- **Failure rule**: reality contradicts plan → stop, diagnose, update the plan, record
  the mismatch in `.planning/STATE.md`.
- **Context hygiene**: heavy research/execution/review goes to fresh-context subagents.
  After compaction, re-read STATE.md + active plan + project CLAUDE.md.
- **Plugins serve GSD**: superpowers brainstorming→Discuss, writing-plans→Plan,
  TDD/debugging→Execute, verification→Verify; ponytail governs diff size inside Execute;
  graphify and Obsidian writes are milestone-gated (see their skills).

## When NOT to use

- Pure conversation, research questions, ops/admin tasks with no code artifact.

Full doctrine: `prompts/shared/GSD_UNIVERSAL_CONTRACT.md` in the gsd-kit repo.
