---
name: good-shippable-code
description: Use before claiming any implementation is done, before commits/PRs, or when asked whether code is ready to ship - the definition-of-done checklist for this environment. Trigger words - done, ready, ship it, can we merge, is this finished.
---

# Good Shippable Code — Definition of Done

Full contract: `prompts/shared/VERIFICATION_AND_SHIPPING_CONTRACT.md`.

## The checklist

- [ ] Solves the actual acceptance criteria (re-read them; not an adjacent problem).
- [ ] Small coherent diff; follows the project's architecture, style, and naming.
- [ ] Typed where the project uses types; readable at 3am.
- [ ] Tested at the right level: business logic has tests; non-trivial branches/loops/
      parsers leave one runnable check; trivial one-liners skip tests (YAGNI).
- [ ] Lint / typecheck / build pass where the project defines them — actually run.
- [ ] Errors and edge cases handled at trust boundaries; no data-loss paths.
- [ ] No secrets in code, logs, or commits. No new deps without recorded need.
- [ ] No accidental public API breakage; migration/rollback notes if behavior/schema
      changed.
- [ ] Docs/GSD artifacts updated when behavior changed (STATE.md, README, CLAUDE.md).
- [ ] Verification evidence captured: exact commands + output, in the report/handoff.

## Verdict language

Pass → "Done. Evidence: <commands + key output lines>."
Fail → "Not done: <criterion> fails with <exact output>." Never "should pass",
never silent partials, never hidden TODOs.
