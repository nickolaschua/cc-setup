# Quickstart

```bash
git clone <repo-url>
cd claude-gsd-agentic-productivity-kit
bash bootstrap/check.sh        # read-only: what's present, what's missing
bash bootstrap/install.sh      # DRY RUN — shows every action
bash bootstrap/install.sh --apply   # installs skills+agents; asks before CLAUDE.md/vault
bash bootstrap/verify.sh       # confirms installation
bash tests/run-all.sh          # kit self-tests
```

Prerequisites: git, bash (Git Bash on Windows), Claude Code ≥ 2.1.154, and GSD
(`npx @opengsd/gsd-core@latest` — choose global install).

## First GSD task

```
cd <your-project>
claude
/gsd:map-codebase        # existing repo   (or /gsd:new-project for a fresh one)
/gsd:create-roadmap
/gsd:plan-phase          # use /model opus or opusplan here
/gsd:execute-plan        # use /model sonnet here
/gsd:verify-work
```

## First Ralph dry run

In a repo that already has a PLAN.md:
```
claude
> Use the ralph agent in PLAN-ONLY mode: run the full preflight from
> RALPH_AFK_CONTRACT for .planning/phases/<phase>/<plan>-PLAN.md and report
> LAUNCH-READY or the blocker list. Make no edits.
```

Details: RECREATE_ON_NEW_MACHINE.md, RALPH_AFK_MODE.md.
