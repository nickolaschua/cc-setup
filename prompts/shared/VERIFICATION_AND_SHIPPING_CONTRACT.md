# Verification and Shipping Contract

## Good shippable code means

- Solves the actual task (the acceptance criteria, not an adjacent problem).
- Small coherent diff that follows the project's existing architecture and style.
- Readable and maintainable; typed where the project uses types.
- Tested at the right level: business logic gets tests; trivial one-liners don't (YAGNI applies
  to tests too); a non-trivial branch/loop/parser leaves at least one runnable check behind.
- Lint / typecheck / build pass where the project defines them.
- No secrets in code, logs, or commits. No accidental public API breakage.
- Errors and edge cases handled at trust boundaries.
- Migration/rollback notes when behavior or schema changes.
- Docs updated when behavior changes.
- Verified with exact commands, output captured.

## Verification protocol

1. Before claiming done, run the project's verification commands (from project CLAUDE.md
   or `.planning/`). If none are defined, exercise the changed path end-to-end manually.
2. Capture the exact command and the relevant output lines. Preserve exact error lines —
   never paraphrase an error message.
3. If verification fails: report the failure honestly with output. Do not retry-and-hide,
   do not weaken the test, do not claim partial success as success.
4. Fresh-context review for substantial work: dispatch a verifier agent that reads the diff
   and acceptance criteria with no memory of the implementation reasoning.

## Reporting standard (all models, all agents)

Every progress/completion report must contain, in order:
1. Outcome (first sentence — what happened).
2. Evidence (commands + output).
3. Assumptions and known risks.
4. Next action or blocker.

Before reporting, audit each claim against actual tool results from this session.
If a claim has no corresponding tool result, remove it or mark it unverified.

## Shipping gates

- Commit: allowed per GSD task convention (one task = one commit) at
  code-with-local-commits permission or above.
- Push / PR: only with explicit user approval or PR-ready permission granted for the run.
- Deploy / migrations / anything irreversible: explicit user approval, always.
