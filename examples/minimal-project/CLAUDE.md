# todo-cli (example project)

Tiny Node CLI for todo lists — example of a filled project CLAUDE.md.

## Repo map
- `src/` — commands (add, list, done); `index.js` is the entry.
- `test/` — node:test files, one per command.

## Commands (verified)
- Test (all): `node --test`   Test (single): `node --test test/add.test.js`
- Run locally: `node src/index.js list`

## GSD
- Artifacts: `.planning/` — read STATE.md first. Full GSD for features; gsd-lite for fixes.
- Commits: `{type}({phase}-{plan}): {task}`.

## Architecture invariants
- Storage is a single JSON file via `src/store.js` — commands never touch the file directly.

## Validation gates
- `node --test` passes; exercise the changed command once by hand.

## What NOT to do here
- No dependencies. It's stdlib-only by design.

## Ralph constraints
- Allowed: src/, test/. Verification: `node --test`.
