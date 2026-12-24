# 01: Set and clear a due date

**What to build:** a user can create a todo with a due date, change it, or clear it,
via the API, and see it in the todo's JSON.

**Blocked by:** None (can start immediately)

**Owner:** unclaimed

**Mode:** AFK

**Risk:** high

**Urgency:** Urgent

**Nature:** missing-feature

**Complexity:** Moderate

**Status:** ready-for-agent

- [ ] POST /todos accepts an optional `dueDate`; a non-`YYYY-MM-DD` or impossible date returns 400
- [ ] PATCH /todos/:id can change `dueDate`, and `dueDate: null` clears it
- [ ] API tests cover set, change, clear and the invalid case
