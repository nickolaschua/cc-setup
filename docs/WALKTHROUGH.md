# Walkthrough: from "I want X" to merged

One feature, end to end, showing what you type and what happens. The finished spec
from this story is in `tests/fixtures/due-dates/`. Rules live in
[HOW_WE_WORK.md](HOW_WE_WORK.md); this file just shows them in motion.

## 0. Setup (once)
```bash
bash bootstrap/install.sh --apply                 # per machine
cd ~/code/todo-app && bash ~/.claude/scripts/kit-init.sh --team alice   # per repo
```
`kit-init` writes the project `CLAUDE.md` (`MODE: team`, `LEAD: alice`), installs
graphify's git hooks and builds the code map. In team mode it also writes `CHARTER.md`
and `.github/CODEOWNERS`. Fill in the verified commands and no-touch zones in
`CLAUDE.md`, commit, done.

## 1. Small work: no ceremony
> You: "Overdue todos show the wrong colour, fix it."

The agent sizes it as **small** (one area, one agent):
1. It writes a failing test.
2. It makes the fix.
3. It shows the passing output.

No spec, no tickets, no gate. Most days are mostly this.

## 2. Big work: the gate
> You: "Add due dates to todos. Overdue ones first."

That's several tickets and probably parallel agents, so it's **big**. The agent runs
the `readiness-gate` skill and picks the slug `due-dates`.

| Step | What happens | You do |
|---|---|---|
| **Grill** | The agent asks you questions one at a time. In this example: can you clear a date? Is a todo due today overdue? Which date format? | Answer. Anything unsettled goes into Out of Scope. |
| **Spec** | It writes `.scratch/due-dates/spec.md`: problem, solution, stories, decisions, quality bar. | Skim it. |
| **Contracts** (team) | alice commits the shared shape (`Todo.dueDate: string \| null`) to main, and the spec records that commit. | alice: about 45 minutes. |
| **Context** | It runs `npm test` and pastes the real output, then writes a code map from graphify. Full level also gets a glossary and no-touch zones. | Nothing. |
| **Tickets** | It slices the work into `issues/01-set-due-date.md` (Risk: high) and `02-overdue-first.md` (Blocked by: 01) and shows you the breakdown. | **Approve or reshape it.** This is the one required human step. |
| **Cold reads** | It hands each ticket to a fresh `cold-reader` agent, which sees only the ticket and what it links to. | Read the verdicts. |
| **Check** | `ready-check.sh due-dates` prints READY, or a list of FAIL lines, each with its fix. | Nothing. |

**What a failed cold read looks like.** The first time this example was cold-read, it
failed with three questions:
- How is "clear" sent?
- What counts as an invalid date?
- Which file holds the contract?

None was answered on the page, so three agents building in parallel could have
picked three different answers. The fix was three lines in the spec and ticket, and
then it passed. That's the gate doing its job: about 20 seconds of a cheap model
instead of a wasted afternoon.

If someone starts a build before READY, the `build-gate` hook blocks it and prints the
same FAIL and fix lines. To skip the gate deliberately, put `GATE_OVERRIDE: <reason>`
in the prompt. It's logged, and in team mode only alice can do it.

## 3. Building
- **Solo:** `/implement-spec` (parallel implementers in worktrees), or AFK with
  `ralph-afk.sh --slug due-dates` (`ralph-afk.ps1 -Slug due-dates` on Windows).
  Ralph takes the AFK tickets, does TDD, commits each ticket, logs any decisions it
  made, and stops on the stop list (schema, auth, new dependencies, …).
- **Team:**
  - bob runs `ticket.sh frontier due-dates` to see what's startable, then
    `ticket.sh claim due-dates 01`. If alice claims it at the same moment, only one
    of them wins and the other is told to pick another ticket.
  - With `TRACKER: github`, the tickets were pushed as issues #1 and #2 right after you
    approved them. Claims show up as comments, and `done` closes the issue.
  - Ticket 02 can't be claimed until 01 is done.
  - Everyone builds in their own worktree and merges small PRs every 30–60 minutes.

## 4. Review and merge
"Review this" runs the `review` skill:
1. A fresh `verifier` reads the **test changes first**, looking for skipped tests or
   weakened assertions.
2. It checks the diff against the ticket and re-runs the commands.
3. In team mode, a high-risk ticket like 01 also gets a second, different reviewer.
4. A human merges.

## What enforces what

| Rule | Enforced by |
|---|---|
| Big builds need READY | `build-gate` hook (Workflow, `ralph`, worktree agents; Codex: `worker`/`ralph` spawns) + both Ralph launchers |
| Small vs big | the agent's judgement, plus a Stop-hook warning when a branch's diff passes 10 files or 400 lines with no READY spec (never blocks) |
| One owner per ticket | `ticket.sh` (git push race, a git ref lock with no remote, or earliest claim comment on GitHub) |
| Matt's skills use `ticket.sh` | the tracker doc `kit-init` writes (docs/agents/issue-tracker.md); a model following it, not a hook |
| Lead-only overrides, contracts first | `build-gate` + `ready-check.sh` |
| Hotspot files | CODEOWNERS + branch protection (turn it on in GitHub) |
| Tests not deleted or skipped, deps have a reason, no banned APIs | `docs-check.sh --diff <base>` (CI, the verifier) |
| Tests not weakened, writer doesn't grade itself | `verifier` agent + human review |
| Done has evidence | `ticket.sh done` refuses without `--note "<command>: <output>"` |
| No-touch zones | the guard hook: warns on edits there, blocks them in Ralph runs |
| Commit format `{type}(<slug>-<NN>): …` | a `commit-msg` hook from `kit-init` (warns) |
| Docs and `context.md` match the code | `docs-check.sh` (in ready-check, the verifier, `doctor`, CI) |

`/implement-spec` puts implementers in worktrees, so its runs are normally gated. Its
tracker doc tells it to name `.scratch/<slug>` in every implementer prompt, so the hook
can find the spec, and to claim and finish every ticket with `ticket.sh`.
Whether the hook sees a given run depends on how Claude creates the worktree.
