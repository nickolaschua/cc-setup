---
gate: full
quality: production
---

# Due dates for todos

## Problem Statement
People add todos with deadlines but the app can't record them, so urgent items are
missed among the rest.

## Solution
A todo can carry an optional due date. The list shows overdue todos first, marked
as overdue.

## User Stories
1. As a user, I want to set a due date when I create a todo, so that I remember the deadline.
2. As a user, I want to change or clear a todo's due date, so that I can re-plan.
3. As a user, I want overdue todos listed first and marked, so that I see them at a glance.

## Implementation Decisions
- The Todo model gains an optional `dueDate` (ISO date, no time).
- The API accepts `dueDate` on create and update as `YYYY-MM-DD`. Anything else, or an
  impossible date (2026-02-30), returns 400. On update, `dueDate: null` clears it and
  omitting it leaves it unchanged.
- List ordering: overdue first, then by due date, then undated by creation time.

## Contracts
- Contracts commit: CONTRACT_SHA (adds optional `dueDate: string | null` to `Todo` in
  `src/contracts/todo.ts`; implementers use it and don't edit it)

## Testing Decisions
- Test through the HTTP API only (one seam), as the existing todo API tests do.
- Date logic takes "today" as a parameter so tests don't depend on the clock.

## Out of Scope
- Reminders and notifications.
- Times of day and time zones.

## Open Questions

## Further Notes
