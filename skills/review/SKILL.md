---
name: review
description: Review finished work before it merges, at the right depth for solo or team mode. Use when a ticket, branch or PR is claimed done, when someone asks to review or verify changes, or before merging agent-written code. It runs the verifier, adds a second independent reviewer on high-risk work in team mode, and writes the PR evidence. AI never merges.
---

# Review

The mode comes from `MODE:` in the project CLAUDE.md. The default is solo.
Review depth follows **blast radius** (`Risk:` on the ticket, plus no-touch zones and
contracts touched). It does not depend on who or what wrote the code.

## Always (solo and team)
1. Spawn the `verifier` agent with the tickets, the commit range and the claimed
   evidence. Spawn it fresh: the agent that wrote the code never grades it.
2. Verdict:
   - **NOT-VERIFIED:** hand the fix list back to the implementer. Don't fix it during
     the review.
   - **VERIFIED:** continue.
3. Keep PRs small: one ticket, or a few small ones. Agent PRs over about 25 changed
   lines conflict about three times as often as tiny ones. Split anything large.
4. Write the PR body (Matt Pocock's `pr` skill is fine):
   - which tickets it covers
   - the verifier's evidence table
   - the decisions log entries for these tickets (`progress.md`)
   - any `GATE_OVERRIDE` from `.scratch/overrides.log`
   - merge risk
5. **A human merges.** Never merge, enable auto-merge, or push to main for the person.

## Team mode adds
- **Second reviewer on `Risk: high`,** on contract changes, or on touched no-touch
  zones. It must be different from the verifier: Matt Pocock's `code-review` skill
  (standards plus spec), or `/codex:adversarial-review` if Codex is installed. Each
  reviewer gets a fresh context. Report both verdicts side by side. Merge only if
  both pass.
- **Separate test author.** For `Risk: high` tickets, check the commit history: the
  failing test should come from a different agent or person than the implementation.
  If it doesn't, flag it, and recommend writing the tests separately next time.
- **CI must hold the line:** no removed tests, no skipped lint, no lowered thresholds.
  If CI was changed, a human reads that diff.
- **Hotspot and contract files** (CODEOWNERS) need the lead's review.

## Not covered by this skill
Security audits (use `/security-review`). Cleanups and simplification (use `/simplify`).
