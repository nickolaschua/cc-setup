# Cheat sheet

## Once per machine
```bash
git clone https://github.com/nickolaschua/cc-setup && cd cc-setup
bash bootstrap/install.sh            # dry run: shows what it will do
bash bootstrap/install.sh --apply    # install (backs up everything it touches)
bash bootstrap/install.sh --apply --agent codex   # or both: Codex gets the same hooks, skills, agents
bash bootstrap/verify.sh             # check it worked
```

## Once per repo
```bash
bash ~/.claude/scripts/kit-init.sh                 # solo
bash ~/.claude/scripts/kit-init.sh --team "Alice"  # team: Alice is the lead
bash ~/.claude/scripts/kit-init.sh --tracker local  # tickets as files (default: GitHub issues if the repo is on GitHub and gh is logged in)
bash ~/.claude/scripts/kit-init.sh --agent codex    # also writes AGENTS.md (points Codex at CLAUDE.md)
```

## Day to day

| You want to… | Do this |
|---|---|
| Fix a bug or make a small change | Just ask. The agent does TDD + verify |
| Build something big | `/readiness-gate`, then follow it until READY |
| Turn a folder of problem notes into tickets | `/questionnaire <folder>`: the team answers one HTML file, then give the saved answers back |
| Check if a spec is ready | `bash ~/.claude/scripts/ready-check.sh <slug>` |
| See what's startable / claim a ticket | `bash ~/.claude/scripts/ticket.sh frontier <slug>` / `ticket.sh claim <slug> <NN>` |
| Build all the ready tickets | `/implement-spec`, or Ralph: `ralph-afk.sh --slug <slug>` (Windows: `ralph-afk.ps1 -Slug <slug>`); Codex: add `--agent codex` |
| Check work before merging | "review this" (the `review` skill + `verifier` agent) |
| Ask about the code | `graphify query "how does X work"` |
| Skip the gate (rarely) | put `GATE_OVERRIDE: <reason>` in the prompt (team: lead only) |

## Rules worth remembering
- Big build = gate first. Small fix = test first.
- The agent decides and logs small ambiguities, and stops for risky ones.
- About 4 agent threads per person. Merge small PRs often. A human merges.

Worked example: `docs/WALKTHROUGH.md`. Rules: `docs/HOW_WE_WORK.md`.
After a Claude Code update: `bash bootstrap/doctor.sh --live` (checks the gate still fires).
