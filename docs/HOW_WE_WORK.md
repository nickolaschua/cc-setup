# How we work

This is the single source of truth for agents and people using this kit. If anything
else disagrees with this file, this file wins. Goal: good, maintainable, working
software, fast, solo or as a team.

## 1. Size the work

| Size | Examples | Process |
|---|---|---|
| **Small** | bug fix, small feature, one-area refactor | **TDD + verify.** Failing test → fix → show the passing output. No spec, tickets or planning files. |
| **Big** | anything needing more than one agent (Ralph, workflows, `implement-spec`, parallel implementers) or more than one context window | **The readiness gate first.** No exceptions without a logged override. |

Research and explore subagents are never gated. Reading isn't building.

**Done (any size) means all of these:**
- It meets the acceptance criteria.
- The diff is small and follows the codebase's style.
- Tests sit at the right seam.
- Lint, types and build pass, and you actually ran them.
- There are no secrets and no new dependencies without a recorded reason.
- The evidence is written down: the exact command plus its key output.

## 2. The readiness gate (big work)
Run the `readiness-gate` skill. It produces `.scratch/<slug>/`:

| Step | Output | Lite (hackathon) | Full (product) |
|---|---|---|---|
| Grill | decisions | short `grilling` | until every decision is settled, plus glossary and ADRs |
| Spec | `spec.md` | problem, solution, out of scope, quality bar | + user stories, implementation and testing decisions |
| Contracts (team) | commit on main | the lead commits API shapes, types, schema and stubs (~45 min) | same, plus an ADR |
| Context | `context.md` | verified commands + code map | + glossary, no-touch zones, comprehension memo |
| Tickets | `issues/NN-*.md` | criteria, Blocked by, Owner | + Mode, Risk |
| Cold read | `cold-read/NN.md` | riskiest ticket | more; `ready-check` names which |

`bash ~/.claude/scripts/ready-check.sh <slug>` decides it deterministically; every FAIL names its fix.

**What enforces it:**
- The `build-gate` hook blocks Workflow runs, `ralph` agents and worktree-isolated
  agents unless they name a READY spec (`.scratch/<slug>` or `args.slug`).
- Both Ralph launchers run the same check.
- **Codex** (`install.sh --agent codex`): the same hook gates `worker` and `ralph` spawns,
  once you trust it in `/hooks`. D19 lists what's enforced and what's only advised there.

**Override:** `GATE_OVERRIDE: <reason>` in the build prompt. It's logged to
`.scratch/overrides.log` and copied into the PR. In team mode only the `LEAD` can
override. Agents never add an override on their own.

Gate level: `gate:` in the spec, else `GATE_DEFAULT:` in the project CLAUDE.md (default lite).

## 3. Building
- **TDD at the agreed seam.** Fewer seams are better.
- **Ambiguity: decide, log, continue.** Log it in `progress.md ## Decisions` as
  `NN: chose X over Y because Z`.
- **Stop and ask (or mark the ticket blocked) before:**
  - schema or migration changes
  - deleting data
  - public API or contract changes
  - auth or security code
  - new dependencies
  - no-touch zones
  - push or deploy
- **Never weaken, skip or delete a test** to get green.
- **Commits** are `{type}(<slug>-<NN>): <title>`, one ticket per commit, small PRs.
- **Matt's skills** (`/to-tickets`, `/implement-spec`) claim and close through `ticket.sh`,
  because `kit-init.sh` writes the tracker doc they read (docs/agents/issue-tracker.md).
- **Ralph:** builds AFK tickets unattended with
  `ralph-afk.sh --slug <slug>` or `ralph-afk.ps1 -Slug <slug>`, or with the `ralph`
  workflow. Check its handoff at `.scratch/<slug>/handoff-<date>.md`.

## 4. Knowledge
- **What the code is → graphify.**
  - It builds a code-only graph (tree-sitter parsing, no LLM, free).
  - A git hook rebuilds it on commit, checkout and merge (`kit-init.sh` installs the hook).
  - `graphify-out/` is gitignored, because the same commit gives the same graph.
  - Query it with `graphify query "<q>" --budget 2000`, or `python -m graphify` if it's
    not on PATH. Treat `INFERRED` edges as hints.
- **Why it's that way → the repo:**
  - `GLOSSARY.md`
  - `docs/adr/`
  - specs
  - decision logs

  Each fact lives in one place. Don't write docs that only restate the code.
- **Docs point at code checkably.** In backticks, write `src/todo.ts` or <!-- docs-check: ignore -->
  `src/todo.ts::TodoService::list`, not a bare `TodoService`. <!-- docs-check: ignore -->
  - `docs-check.sh` FAILs any doc whose path or symbol no longer exists, so a rename
    can't silently rot the docs.
  - In ADRs, the glossary and `context.md`, it also warns on bare code names.
  - It runs in `ready-check` (on `context.md`), at review (the verifier) and in
    `doctor`. In CI run `docs-check.sh` and `docs-check.sh --diff origin/main` (D20).
- **No LLM-extracted facts in the shared graph.** Accuracy comes from parsing (code)
  and review (docs).

## 5. Agents and spend
- **Lookups** (search, reading, research): Explore, or `model: haiku`/`sonnet`.
  **Implementing and reviewing:** the top model (`model: inherit`).
- **About 4 parallel threads per person.** Your speed is capped by how much you can
  review, not by how many agents you start.
- **`spend-warn` warns, never blocks,** when you have:
  - more than 4 spawns in 15 minutes
  - a lookup agent on a top-tier model
  - more than 4 worktrees

## 6. Review (the `review` skill)
- **Solo:**
  - a fresh `verifier` agent checks the work, reading test changes first
  - the agent that wrote the code never grades it
  - a human merges
- **Team** (`MODE: team`): all of the above, plus:
  - a second, different reviewer for `Risk: high`, contracts or no-touch zones
    (Matt Pocock's `code-review` or Codex adversarial review)
  - tests written separately from the implementation on high-risk tickets
  - CI never loosened
  - the lead reviews CODEOWNERS paths

## 7. Team mode
Set `MODE: team` and `LEAD: <git user.name>` in the project CLAUDE.md
(`kit-init.sh --team <lead>`).
1. **Contracts first.** Nobody builds in parallel until the lead's contracts commit is
   on main. The gate checks for it.
2. **Claim tickets with `ticket.sh`**: `claim`, `release`, `done`, `block`, and
   `frontier` to list what's startable. Same commands for both trackers (`TRACKER:` in
   the project CLAUDE.md; github when the repo is on GitHub and `gh` is logged in, D21):
   - **local:** tickets are files in `.scratch/<slug>/issues/`. A claim is pushed to
     main, and the first push wins. A claim sets only `Owner:` and `done` only `Status:`,
     so work branches merge back cleanly. With no remote, a claim locks a git ref.
   - **github:** tickets are issues. After you approve the breakdown, `ticket.sh push`
     publishes the drafts. A claim is a `claim: <name>` comment, and the earliest wins.
   - Either way, you can't claim a ticket someone else owns, or one whose blockers
     aren't done.
3. **Vertical slices, one owner each.** Each person's agents work in their own git
   worktrees (`claude --worktree <name>`, or `isolation: worktree`).
4. **Hotspots** (routes, registries, config, contracts) belong to the lead through
   CODEOWNERS. Agents stop before changing them.
5. **Merge small PRs every 30–60 minutes** and rebase often. Agent PRs over about 25
   changed lines conflict about three times as often as tiny ones.
6. **No Ralph or background loops until the skeleton runs end to end** and the
   contracts are stable.
7. **Tooling enforces the rules, not prompt text:** branch protection, CODEOWNERS,
   hooks, `CHARTER.md`.

## 8. Where things live

| Thing | Where |
|---|---|
| Specs, tickets, cold reads, progress, handoffs | `.scratch/<slug>/` |
| Kit scripts | `~/.claude/scripts/` (`ready-check.sh`, `ticket.sh`, `questionnaire.sh`, `kit-init.sh`, `ralph-afk.*`) |
| Templates | `~/.claude/agentic-kit/templates/` |
| Logs | `~/.claude/logs/agentic-kit*.log` |
| Overrides | `.scratch/overrides.log` |
| A complete example spec | the kit's `tests/fixtures/due-dates/`; story in `docs/WALKTHROUGH.md` |

## 9. Maintenance
The kit is meant to need almost none.

| What | How often | How |
|---|---|---|
| Global `~/.claude/CLAUDE.md` | Only on kit upgrades | `git pull` + `install.sh --apply` |
| Project `CLAUDE.md` | At setup; then only when a command or no-touch zone changes | Edit by hand |
| Code map (`graphify-out/`) | Never | Git hooks rebuild it |
| `.scratch/<slug>/` | Per big build (it's the work, not upkeep) | Delete or keep when done |
| Pinned deps (Matt's skills, graphify) | When you choose; they never change under you | Bump in `bootstrap/lib/common.sh`, re-install, run the tests |
| **After each Claude Code update** | ~1 minute | `bash bootstrap/doctor.sh --live` |

**The one real risk is Claude Code changing under the kit.** Tool names or hook input
can change in an update, and then `build-gate` would silently stop firing.
`doctor.sh --live` catches this: it asks the real CLI to make a gated call (haiku, a
few cents) and checks the hook blocked it. Every block is logged to
`~/.claude/logs/agentic-kit.log`.
