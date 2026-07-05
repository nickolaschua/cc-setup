# Contributing

This is a personal environment kit; PRs welcome but the doctrine is opinionated.

Rules for changes:
1. Doctrine changes go to `prompts/shared/` contracts FIRST, then propagate to
   skills/agents/docs that reference them.
2. Every volatile fact (versions, paths, plugin behavior) gets a date and a
   verification command.
3. New hooks must be deterministic, LLM-free, timeout-bounded, warn-first, and covered
   in `tests/test-hooks.sh`.
4. `bash tests/run-all.sh` must pass; `test-no-secrets.sh` is non-negotiable.
5. Keep it lean: no new file that duplicates a contract; pointer docs stay short.
