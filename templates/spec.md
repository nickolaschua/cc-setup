---
gate: lite            # lite | full — overrides the repo's GATE_DEFAULT
quality: production   # prototype | production | library
---
<!--
Spec template for cc-setup v2. Based on Matt Pocock's /to-spec output.
Lines marked [full] are only required at the full gate level.
Never put file paths or code in a spec. The one exception is a prototype snippet
that pins down a decision (state machine, schema, type shape).
-->

# <Feature name>

## Problem Statement
The problem, from the user's point of view.

## Solution
The solution, from the user's point of view.

## User Stories  [full]
1. As a <actor>, I want <feature>, so that <benefit>

## Implementation Decisions  [full]
- Modules built or changed, and their interfaces
- Schema changes, API contracts, architectural decisions

## Contracts  [team mode]
Link the commit on main with the shared API shapes, types, DB schema and stubs.
Parallel building starts only once it has landed.
- Contracts commit: <sha>

## Testing Decisions  [full]
- What makes a good test here (external behaviour only)
- Test seams: as few as possible, as high up as possible
- Prior art in the codebase

## Out of Scope
- …

## Open Questions
<!-- Must be empty for the gate to pass. Move anything you can't answer yet into Out of Scope. -->

## Further Notes
