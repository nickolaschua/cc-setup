# Design decisions (v2)

Each entry gives the decision and why. v1's decisions are in the `v1-gsd` tag.

## D1. Drop GSD; compose small skills
GSD's phases and `.planning/` files added ceremony to work that didn't need it. v1
was also too much to read and hard to onboard. Matt Pocock's skills give the
planning pieces (grilling, spec, tickets, implement) without a framework. We own
only the gate, its enforcement, team coordination, Ralph, review and safety.

## D2. A readiness gate in front of every multi-agent build
Parallel agents amplify vague intent. The gate is passed only when a fresh agent
could build every ticket from what's written down. That's the cold read. A
deterministic script (`ready-check.sh`) decides, not an LLM. Two levels: **lite** for
hackathons, **full** for products.

## D3. Enforce with structure, not prose (Lauren Tan)
- The gate is enforced by a PreToolUse hook and by the Ralph launchers.
- Ticket claims go through git, or through GitHub's ordered comment ids.
- Kit size is capped by a test.
- Failure messages always name the fix.

Prose (`HOW_WE_WORK.md`) explains. Tooling enforces.

## D4. A cold read's hash ignores Owner, Status and checkboxes
Claiming or ticking a ticket must not invalidate its cold read. Changing what it
asks for must.

## D5. What the gate covers: Workflow, `ralph`, and worktree-isolated agents
By convention, implementers run in worktrees. That lets the hook tell builders from
research agents without guessing from prompt text. Research and explore agents are
never gated.

## D6. Overrides are logged and never hard-blocked (lead-only in team mode)
A gate nobody can step around gets uninstalled. The override needs a one-line
reason, lands in `.scratch/overrides.log`, and goes into the PR.

## D7. Ambiguity: decide, log, continue, with an explicit stop list
Asking about every small choice kills AFK runs. Guessing on irreversible ones is
worse. The stop list: schema changes, data deletion, contracts and public APIs,
auth, new dependencies, no-touch zones, push or deploy.

## D8. No model-role system; spend is warn-only
v1's Opus-plans/Sonnet-implements handoffs were slow and lost context. Now the top
model implements and reviews, and lookups use cheaper models. `spend-warn` warns the
person (spawns, model choice, worktree count) but never blocks.

## D9. Team tickets are files in the repo by default, claimed by git push
No tracker to set up for a weekend. `ticket.sh claim` pushes the claim from a temp
worktree straight to the default branch, so the first push wins (the same lock-by-git
approach Anthropic used for its 16-agent C compiler). GitHub Issues is an option (D16).

## D10. Contracts first in team mode
Parallel agents collide on shared files and drift off the contract. The lead commits
API shapes, types, schema and stubs before parallel work starts, and the gate checks
that commit is on main.

## D11. graphify, code-only, rebuilt by hooks, gitignored
Code-only extraction uses tree-sitter and no LLM, so it costs nothing. It runs in about
10 s on a mid-size repo and is deterministic, so each machine rebuilds its own graph
with no merge conflicts. The LLM pass over docs is deferred. "Why" lives in the repo
(GLOSSARY, ADRs, specs), not in the graph.

## D12. Review depth follows blast radius (Addy Osmani)
- **Solo:** a fresh verifier, reading test changes first.
- **Team, high-risk:** a second, different reviewer as well.
- **Always:** a human merges.

## D13. No Obsidian in v2.0
Personal and per-hackathon vaults are designed (see V2_PLAN, "Future work") but
deferred, to keep v2 small.

## D14. Install with bootstrap scripts, not as a plugin
The hooks need stable script paths, and `ready-check.sh` is called from skills,
agents, hooks and launchers. Copying to `~/.claude/` gives one predictable location.
Matt's skills and graphify are pinned dependencies (`bootstrap/lib/common.sh`).

## D15. Kit file cap raised from 35 to 36 for WALKTHROUGH.md
People couldn't see how a ticket gets from an idea to READY without piecing together
the skill and a fixture. A worked story is cheaper than everyone working it out alone.

## D16. Trackers are adapters; the gate only ever reads ticket files
`TRACKER: github` keeps every check unchanged. `ticket.sh pull` renders issues into
the same `issues/NN-*.md` format, so `ready-check.sh`, cold-read hashes, `frontier` and
Ralph don't know which tracker they're on. Adding GitLab (or Linear) means one new
backend in `ticket.sh`, and nothing else.
- **Drafts first.** Tickets are written locally and pushed only after the person approves
  the breakdown. Authoring is identical everywhere, and nothing half-baked lands on the
  board.
- **Claims are comments.** GitHub assignment isn't atomic, but comment ids only go up, so
  "earliest `claim:` since the owner's last `release:`" is a race-free lock.
- **Blockers live in the body.** They're written as a `Blocked by: #n` line in the issue
  body: one API call reads them, and older `gh` versions still work. Native GitHub
  dependencies are also set, for the UI.
- **The gate fails closed without network.** `--offline` checks the last pulled copy.

## D17. Graph accuracy: parse code, review docs, check the links (cap 36 -> 37 for docs-check.sh)
A wrong knowledge graph is worse than none, because people stop trusting all of it.
So nothing in the shared graph is guessed:
- Code structure comes from tree-sitter parsing.
- The "why" comes from reviewed docs (ADRs, glossary, specs).
- The links between them are `path::Symbol` references that `docs-check.sh` verifies
  on every run.

graphify's LLM pass over docs stays out: it costs tokens, differs from machine to
machine, and its INFERRED / "semantically similar" edges are exactly the noise we're
avoiding. A one-off LLM pass over unstructured material (PDFs, notes) can be run by
hand into a separate output, never merged.

## D18. Matt's skills get a kit tracker doc; local claims touch only Owner (cap 37 -> 38)
`/implement-spec` takes every ticket operation from `docs/agents/issue-tracker.md`. So <!-- docs-check: ignore -->
`kit-init` writes a kit version from `templates/issue-tracker.md`, which routes claim,
done and block through `ticket.sh`. We don't fork Matt's skill. It's a template file,
not a heredoc, because people read and edit it. That's the +1 file.
- **Claims touch only `Owner:`, `done` only `Status:`.** A claim lands on main while
  `done` lands on the work branch. When both edited Status, every ticket conflicted when
  the integration branch merged back. This refines D9; it doesn't reverse it.
- **`done` and `block` check the owner on origin**, because a worktree's copy is stale.
- **Blockers count as done** on origin or in your own checkout (the integration branch).
- **No remote: the lock is `refs/tickets/<slug>/<NN>`**, created with `git update-ref`
  only if the ref is absent. Every worktree shares refs, so a second run is refused.

## D19. Codex: same scripts, same hooks; enforced vs advised, written down
Codex (checked against 0.177.4, 2026-12-12) has PreToolUse hooks with Claude's input shape
and exit-2 blocking. So `install.sh --agent codex` registers the *same* hook scripts in
`~/.codex/hooks.json`, rather than porting the gate to git or CI. Scripts stay in
`~/.claude/scripts`, so both agents share one install. Skills go to `~/.agents/skills` (same
SKILL.md format). Agents become `~/.codex/agents/*.toml`. A repo's rules stay in CLAUDE.md,
and `kit-init --agent codex` writes an AGENTS.md that points at it. No new kit files.

| Rule | Claude Code | Codex |
|---|---|---|
| Big builds need READY | enforced: hook on Workflow, `ralph`, worktree agents | **enforced** on `spawn_agent` with `agent_type` `worker`/`ralph`, once trusted in `/hooks`. A builder spawned as `default` is **not gated**: Codex has no per-agent worktree flag, so spawning builders as `worker` is only **advised** (AGENTS.md) |
| Ralph needs READY + guard | enforced in both launchers | **enforced** (`--agent codex` runs `codex exec`) |
| Destructive commands | guard hook (warns) | same guard on `Bash` (warns) |
| One owner per ticket | `ticket.sh` | same (`ticket.sh` doesn't care which agent runs it) |
| Small vs big, stop list, review rules | advised | advised |
| Spend warnings | `spend-warn` | same, on spawns (model names are Claude's, so mostly silent) |
| Hooks still fire after an update | `doctor --live` | **not checked**: doctor tests the script offline, and you re-check `/hooks` |

- **Trust is the weak point.** Codex skips hooks you installed yourself until you trust
  them in `/hooks`, and asks again whenever a hook file changes. Until you do, Codex
  enforces nothing. install, verify and doctor say so. The Ralph launcher passes
  `--dangerously-bypass-hook-trust`, so the guard it checked for actually runs unattended.
- **Unverified (Codex isn't installed here; tests use Codex-shaped JSON and stub CLIs):**
  - the exact `spawn_agent` input keys (`agent_type` comes from Codex's source, not its docs);
  - whether hooks fire inside subagents;
  - whether `--dangerously-bypass-hook-trust` is accepted by `codex exec`;
  - whether `workspace-write` lets Ralph commit (if not, use `--codex-sandbox danger-full-access`);
  - Codex's usage-limit message (the launchers fall back to probing);
  - `commandWindows` pointing at Git Bash.
- **Not done:** Matt Pocock's skills for Codex. His repo ships Codex metadata, but the
  kit installs them only as a Claude plugin.

## D20. The Lauren pass: checks instead of prose (cap 38 -> 37)
Audited against Lauren Tan's pstack (`cursor/plugins/pstack`, 0.15.51, her `/correct`,
`/no-prose` and principle skills). Her rule: fix a repeat mistake in the repo, not in
prose. Order: architecture, types, a check whose error names the fix, a test, docs last.
Delete prose that duplicates a check. Every rule has an enforcer.
- **Every error names its fix, by test.** `test-error-messages.sh` fails any stderr message
  in `scripts/` or `hooks/` without `fix:` (or `usage`/`note:`). D3 promised it; now it's checked.
- **Prose next to a check is cut.** The readiness-gate skill and HOW_WE_WORK no longer
  restate ticket fields or the cold-read table. `ready-check` names what's missing. The
  verifier's skip-marker list became `docs-check --diff`.
- **Done needs evidence.** `ticket.sh done` refuses without `--note`; `block` refuses
  without a reason. Local evidence goes to `.scratch/<slug>/evidence/<NN>.md`, one file per
  ticket, so parallel implementers can't conflict and cold-read hashes stay valid (D4).
- **`docs-check --diff <base>`** FAILs:
  - a deleted test file;
  - an added skip/only marker;
  - a lockfile or requirements change with no `dep:` reason in the change;
  - an added line matching the project CLAUDE.md's `## Banned` patterns. The message names
    the replacement. `kit-allow: <reason, expiry>` exempts one line, approved in review.

  It lives in `docs-check`, not a new script: it's the same job (claims checked against
  the repo), and the cap stays put.
- **Warn, don't block, where judgment remains.**
  - A `commit-msg` hook warns on a ticket commit without `{type}(<slug>-<NN>):`.
  - The Stop hook warns once when a branch's diff passes 10 files or 400 lines with no
    READY spec. It's now synchronous, so the warning shows.
  - The guard warns on edits in `## No-touch zones` paths, and **blocks** them when
    `AGENTIC_KIT_AFK=1` (the Ralph launchers set it): no one is there to ask. It covers
    Claude's Edit/Write and Codex's `apply_patch`.
- **Hygiene:** a tracked `__pycache__/*.pyc` was counted as a kit file. It's untracked and
  gitignored, and the cap returns to 37.
- **Not adopted (yet):**
  - Her `/correct` loop, which turns a mistake into a check after it happens twice: it
    needs real-use mistakes to start from.
  - Ablation testing of prose: it needs paid model runs.
  - Her "no planning": the gate is deliberate (D2).
- **Unverified:** whether `AGENTIC_KIT_AFK` reaches hook processes under Codex. It does
  under Claude Code, because hooks inherit the CLI's environment.

## D21. GitHub issues by default; tickets carry Urgency, Nature and Complexity
**Default tracker.** `kit-init` without `--tracker` picks GitHub issues when `origin` is on
GitHub and `gh` is logged in, and local files otherwise. The fallback prints a `note:` that
says why and how to switch. Issues are where people already look, comment and triage. A
weekend repo with no remote, or a machine without `gh`, still works with no setup. This
changes D9's default. It doesn't change D16: the gate still only reads ticket files.

**Classification, on every ticket at every level:**
- **Urgency**: Critical, Urgent, Normal, Low or Someday (D23). It's for the person ordering
  the work. Agents don't sort by it.
- **Nature**: the direction to tackle it from: `math-error`, `wrong-assumption`,
  `misconception`, `unrealistic`, `logic-bug`, `data-issue`, `missing-feature`, `other`.
  A closed list, so labels can't drift and `ready-check` can check them.
- **Complexity**: Fundamental (an assumption that changes many layers), Deep, Moderate,
  Small or Superficial (D23).

On GitHub they're labels (`urgency:low`, `nature:logic-bug`, `complexity:small`), so they can be changed in
the UI and `ticket.sh pull` brings them back. Like Owner and Status (D4), they're left out of
the cold-read hash: correcting a label shouldn't force a new cold read.

**Not yet:** routing Small and Superficial tickets to `/implement-spec` or subagents automatically.
The labels need checking against real tickets first, and fixes need a regression suite
behind them before anything runs unattended on that basis.

## D22. A questionnaire between problem notes and tickets
**The flow.** The person finds problems and writes one note per problem. `/questionnaire
<folder>` studies each in the code and builds one HTML file: the problem, how the app does
it today, and three or four options, each with its effect, Complexity and a mockup. The
team answers in a browser and saves a file each. `questionnaire.sh answers` merges them into
`decisions.md`. Only **Decided** problems (everyone who answered chose the same option) go
on to the gate and become tickets.

**Why.** The grill (D2) needs one person at the keyboard. A list of forty problems needs a
team's judgement, in their own time, and they judge a change faster from a picture than
from a paragraph. The questionnaire is the grill for that case. It doesn't replace the
gate: approval of the breakdown, cold reads and `ready-check` still run on the tickets.

**What a script checks, so it isn't left to prose (D20):**
- `build` refuses a card with fewer than three options, an unknown Nature, a Complexity
  that isn't on the scale, a recommendation that isn't an option, or a UI problem without a picture of
  today and a mockup on every option.
- Mockups are plain HTML and inline CSS: no scripts, handlers or links. The page is one
  file that loads nothing, so it can be mailed and opened anywhere.
- An answers file must carry the key of the build it answered. The key changes when the
  options change, not when the wording does.
- A disagreement never becomes a ticket. Neither does "None of these", "Not a problem" or
  "Later".
- `decisions.md` flags a decision whose code changed since the cards were written.
- A note with a `> Ticketed:` line can't go into a new questionnaire, so the notes folder
  and the issue tracker can't drift into duplicates.

**Mockups, not builds.** Option pictures are sketches that show a direction and let the
team see when an idea looks wrong. The page labels each one "Mockup". Building every option
for real would cost more than the decision is worth.

**Urgency** is set by the team in the page, because it's for the person ordering the work
(D21). The most urgent answer given goes on the ticket, and all of them are listed.

**Kit size:** the cap goes from 37 to 40 for the skill, the script and the page template.
The page is too large to live inside the script, and the script keeps the checks out of
the skill's prose.

**Unverified:** a real run on a real repo with a real team, and screenshots of a running
app taken by the skill.

## D23. Urgency and Complexity are words, not numbers
D21 used 1 to 5 for both, with 1 as the urgent and the fundamental end. People outside the
workflow read it the other way: "Urgency 4" looks high and means low. So the scales are words:

| Old | Urgency | Complexity |
|---|---|---|
| 1 | Critical: drop other work; the output is wrong or misleading today | Fundamental: a basic assumption, changes across many layers |
| 2 | Urgent: do it next | Deep: changes several connected parts |
| 3 | Normal: do it in the usual order | Moderate: contained, but touches more than one place |
| 4 | Low: do it when convenient | Small: one area |
| 5 | Someday: fine to leave until someone needs it | Superficial: a local fix, such as wording |

- **One copy.** The words and their order are in `scripts/ticket.sh` (`ticket.sh scales`).
  `ready-check.sh` and `questionnaire.sh` ask it, and the questionnaire page gets them from
  `build`. The ticket template repeats them as a comment for the person filling it in.
- **Any letter case** is accepted. New tickets show `**Urgency:** Low`; GitHub labels are
  lowercase (`urgency:low`, `complexity:superficial`).
- **Old numbers still work** in tickets, labels and saved questionnaire answers. They're
  shown as the word when a ticket is pulled or pushed and when answers are merged. Nothing
  rewrites existing tickets or issues: an old `urgency:4` label stays until a person changes it.
- **Anything else is refused**, with the five words in the error.
- **Order is the list's order**, never alphabetical: the most urgent answer in a
  questionnaire is the one nearest Critical.
- Still left out of the cold-read hash (D21), so relabelling doesn't force a new cold read.
