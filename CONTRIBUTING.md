# Contributing

The kit is opinionated. Changes should keep it small.

1. `docs/HOW_WE_WORK.md` is the single source of truth. Change it first, then the
   skill, agent or script that implements the change.
2. Rules go into structure (a check, hook, script or test) before they go into prose.
   A new rule with no enforcement needs a reason in `docs/DESIGN_DECISIONS.md`.
3. Hooks are deterministic, LLM-free, timeout-bounded bash, and covered by `tests/`.
4. `bash tests/run-all.sh` must pass. That includes `test-kit-size.sh`, which caps the
   number of kit files and the length of the docs, and `test-no-secrets.sh`.
5. Pinned versions live in `bootstrap/lib/common.sh`. Record the date when you bump one.
