---
name: gsd-lite
description: Use for small code changes (under ~1 hour, few files, clear outcome) - bug fixes, small features, config tweaks, refactors of one module. Provides the minimal discipline loop - criteria, inspect, smallest change, verify, evidence. Not for substantial features (use full GSD /gsd commands) and not for non-code questions.
---

# GSD-lite — Small Change Loop

For changes too small for `.planning/` ceremony but too real to wing.

## Loop

1. **Criteria** — state the acceptance criteria in one or two lines. If genuinely unclear,
   ask ONE question; otherwise proceed on the reasonable reading and say so.
2. **Inspect** — read the files involved; trace the actual flow end to end; find existing
   helpers before writing new ones. Bug fix = root cause, not symptom: grep the callers.
3. **Plan** — the smallest coherent change that meets the criteria (ponytail ladder:
   delete > reuse > stdlib > existing dep > new code).
4. **Implement** — small diff, project style, no scope creep.
5. **Verify** — run the targeted check: the affected tests, the build, or exercise the
   changed path directly. Non-trivial logic leaves one runnable check behind.
6. **Report** — outcome first, then exact commands + output, assumptions, anything
   deferred. No "should work".
7. **Memory** — only if a reusable lesson emerged, record it (project memory or, if
   milestone-significant, an Obsidian note via claude-obsidian-project-memory).

## Escalate to full GSD when

- The "small change" turns out to touch >3 files or an architectural boundary.
- Acceptance criteria keep moving.
- A second GSD-lite attempt at the same problem fails — plan properly instead.
