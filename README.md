# cc-setup

Make Claude Code (and Codex) build big things without guessing.

## Why

I use coding agents every day, and the bottleneck stopped being the agents a while ago.
They write code fast. What goes wrong is that they build the wrong thing fast. Give one
agent a vague request and you get one plausible guess. Give four agents the same vague
request in parallel and you get four different guesses, and an afternoon of untangling.

So this kit splits work in two.

**Small work stays fast.** A bug fix or a small feature gets a failing test, the fix, and
the passing output. No spec, no tickets, no planning files. Most days are mostly this.

**Big work has to be ready before any agent builds it.** Anything that needs more than one
agent, or more than one context window, goes through a readiness gate first: I get
grilled on the decisions, it writes a spec and tickets, and then a fresh agent reads each
ticket cold. If that agent would have to guess, the ticket isn't ready. Fixing a ticket
takes minutes. Untangling three parallel builds takes the afternoon.

**The rules live in checks, not prose.** Agents skim instructions. They can't skim a hook
that refuses to start an unready build, or a script that fails with the exact fix. Where a
rule still needs judgment, the kit warns instead of blocking, and says so.

It works solo, at hackathons, and in teams on real products.

This kit stands on other people's work: [Matt Pocock's skills](https://github.com/mattpocock/skills)
for grilling, specs, tickets and implementation, and [graphify](https://github.com/Graphify-Labs/graphify)
for the code map. The review rules come from Addy Osmani, and "put the rule in structure,
not prose" comes from Lauren Tan.

## Install

You need git, bash (Git Bash on Windows), Python 3.10+ and Claude Code.

```bash
git clone https://github.com/nickolaschua/cc-setup && cd cc-setup
bash bootstrap/install.sh            # dry run: shows everything it would change
bash bootstrap/install.sh --apply    # install
bash bootstrap/verify.sh             # check it worked
bash bootstrap/doctor.sh --live      # optional: proves the gate fires in real Claude Code (a few cents)
```

The installer backs up everything it replaces, and asks before it touches your
`settings.json`. It installs into `~/.claude`, so the kit is on for every project on that
machine. It also installs pinned versions of Matt's skills and graphify for you.

Then, in each repo you want to use it in:

```bash
bash ~/.claude/scripts/kit-init.sh
```

That writes the project's `CLAUDE.md`, installs the git hooks and builds the code map.
Tickets become GitHub issues if the repo is on GitHub and `gh` is logged in. Otherwise
they're markdown files in the repo, and `kit-init` tells you why.
Fill in the project's commands and no-touch zones in `CLAUDE.md`, and commit.

## Get started

Two things to remember:

1. **Small work: just ask.** The agent writes a failing test, fixes it, and shows you the
   passing output.
2. **Big work: run `/readiness-gate` and follow it until it says READY.** Then build.

That's it. Everything else is either automatic or something you reach for when you need it.

New here? [docs/WALKTHROUGH.md](docs/WALKTHROUGH.md) takes one feature from "I want X" to
merged. [CHEATSHEET.md](CHEATSHEET.md) is the one-page version.

## Usage

Pick by what you have in front of you:

| Situation | Use |
|---|---|
| One bug or small change | Just ask |
| One feature too big for one session | `/readiness-gate` |
| A pile of problems, and you decide | `/readiness-gate` on the notes folder |
| A pile of problems, and the team decides | `/questionnaire`, then hand back the answers |

Small work, just ask:

```
the overdue badge shows the wrong colour, fix it
```

Big work, get it ready first:

```
/readiness-gate add due dates to todos, overdue ones first
```

It grills you one question at a time, writes the spec and tickets into
`.scratch/<slug>/`, shows you the ticket breakdown to approve, cold-reads the tickets,
and runs `ready-check.sh`. You approve the breakdown; that's the one required human step.

Every ticket is classified, so you can see where to start and how to attack it:

| Field | Scale |
|---|---|
| **Urgency** | Critical, Urgent, Normal, Low, Someday |
| **Nature** | `math-error`, `wrong-assumption`, `misconception`, `unrealistic`, `logic-bug`, `data-issue`, `missing-feature`, `other`: the direction to tackle it from |
| **Complexity** | Fundamental (a basic assumption that touches many layers), Deep, Moderate, Small, Superficial (a local fix) |

On GitHub they're labels (`urgency:urgent`, `nature:wrong-assumption`, `complexity:fundamental`),
so you can filter by them and correct them in the UI. They're words, not numbers, so anyone
reading an issue knows what "Low" means without learning a scale.

Got a folder of problem notes instead of one feature? If you already know what you want
done about each, the gate takes the folder:

```
/readiness-gate turn the notes in docs/problems into tickets
```

If the team should decide, ask them first. This is how I work through a long list: I go
through the app, write one note per problem, and point the agent at the folder:

```
/questionnaire docs/problems
```

1. It studies each note in the code and builds one HTML file. Each card has the problem,
   how the app does it today, and three options with mockups.
2. I send that file to the team. Each person picks an option and an Urgency per problem,
   presses **Save answers**, and sends back a small file.
3. I put those files in `.scratch/<slug>/questionnaire/answers/` and say:
   ```
   here are the answers for <slug>, turn them into tickets
   ```
4. It reports what came back: decided, disagreements, "none of these". Only what everyone
   agreed on goes through the gate and becomes issues. Disagreements come back to me, not
   to an agent.
5. Each ticketed note gets a `> Ticketed: #12` line, so it's never asked twice.

The mockups are sketches. They show a direction, and they make it obvious when an idea
looks wrong.

Once it's READY, build it:

```
/implement-spec .scratch/due-dates/spec.md
```

Or let it build unattended while you're away:

```bash
bash ~/.claude/scripts/ralph-afk.sh --slug due-dates      # Windows: ralph-afk.ps1 -Slug due-dates
```

Ralph builds one ticket at a time with tests, commits locally, never pushes, and leaves
a handoff with the evidence in `.scratch/<slug>/`.

Before anything merges:

```
review this
```

A fresh `verifier` agent re-runs the checks and reads the test changes first. The agent
that wrote the code never grades it, and a human always merges.

## What's enforced, and what's advice

| Rule | How |
|---|---|
| A big build needs a READY spec | **Blocked** by the `build-gate` hook on Workflow runs, `ralph` agents and worktree agents, and by both Ralph launchers |
| You can still skip the gate | Put `GATE_OVERRIDE: <reason>` in the prompt. It's allowed and logged, and in team mode only the lead can do it |
| Every failure names its fix | **Tested**: every error in the kit's scripts and hooks contains `fix:` |
| Docs can't point at code that's gone | **Failed** by `docs-check.sh`, which runs in the gate and in review. Add it to your CI too |
| No deleted tests, no new skips, no unexplained dependency changes | **Failed** by `docs-check.sh --diff origin/main` |
| Destructive commands, no-touch zones | **Warned** by the guard hook, and **blocked** in no-touch zones when an agent runs unattended |
| A ticket is done only with evidence | **Refused** by `ticket.sh done` without a note |
| Spend (too many agents, an expensive model doing lookups) | **Warned**, never blocked |
| Small vs big, stop-and-ask list, review depth | Advice, in `CLAUDE.md` and [docs/HOW_WE_WORK.md](docs/HOW_WE_WORK.md) |

After a Claude Code update, run `bash bootstrap/doctor.sh --live`. It's the one thing that
can silently break: if Claude Code changes its tool names, the gate would stop firing.

<details>
<summary><b>Team mode</b></summary>

```bash
bash ~/.claude/scripts/kit-init.sh --team "Alice"          # Alice is the lead
bash ~/.claude/scripts/kit-init.sh --tracker local         # tickets as files, even on a GitHub repo
```

- **Contracts first.** The lead commits the API shapes, types, schema and stubs to main
  before anyone builds in parallel. The gate checks that commit is there.
- **Claim tickets with `ticket.sh`.** `frontier` lists what's startable, `claim` takes a
  ticket, `done` closes it. The first claim wins, and you can't claim a ticket whose
  blockers aren't done.
- **One owner per slice, one worktree per agent.**
- **Risky tickets get a second, different reviewer.**
- **Merge small PRs every 30–60 minutes.** A human merges.

The full rules are in [docs/HOW_WE_WORK.md](docs/HOW_WE_WORK.md).
</details>

<details>
<summary><b>Everything in the kit</b></summary>

| Skills | |
|---|---|
| `readiness-gate` | Takes a big build from idea to READY |
| `review` | Checks finished work at the right depth, before a human merges |
| `questionnaire` | Problem notes to a team questionnaire, and the answers to tickets |
| `codex-executor` | Opt-in: Codex writes the code for a ticket, Claude keeps the spec and checks |

| Agents | |
|---|---|
| `cold-reader` | Reads one ticket with no history and says whether it could build it |
| `verifier` | Independent review: re-runs the checks, reads test changes first |
| `ralph` | Builds the AFK tickets of a READY spec, one at a time |

| Scripts (in `~/.claude/scripts/`) | |
|---|---|
| `ready-check.sh <slug>` | Decides READY. Every FAIL names its fix |
| `ticket.sh` | `frontier`, `claim`, `release`, `done`, `block`, `push`, `pull`, for local files or GitHub Issues |
| `docs-check.sh` | Docs can't point at code that's gone. `--diff <base>` also checks the change |
| `questionnaire.sh` | `build` the questionnaire page, merge `answers` into decisions, `mark` a note as ticketed |
| `kit-init.sh` | Sets up a repo. `--team`, `--tracker local` or `github`, `--agent codex` |
| `ralph-afk.sh` / `ralph-afk.ps1` | Runs Ralph unattended, after checking READY |

| Hooks | |
|---|---|
| `build-gate` | Blocks a big build without a READY spec |
| `dangerous-command-guard` | Warns on destructive commands and no-touch edits |
| `spend-warn` | Warns on too many agents or the wrong model |
| `session-log` | Logs each session, and warns on a big diff with no spec |

Templates for the spec, context, tickets, questionnaire page, CHARTER and CODEOWNERS are in `templates/`.
Why each piece is the way it is: [docs/DESIGN_DECISIONS.md](docs/DESIGN_DECISIONS.md).
</details>

## What it builds on

The installer pins and installs these, so they don't change under you:

- **[Matt Pocock's skills](https://github.com/mattpocock/skills)** (v1.3.2): `grilling`,
  `to-tickets`, `implement-spec`, `tdd`, `code-review` and more. The kit doesn't fork them.
  It points their ticket steps at `ticket.sh`.
- **[graphify](https://github.com/Graphify-Labs/graphify)** (0.9.128): a map of the code
  built by parsing, with no LLM. Git hooks keep it current. Ask it with
  `graphify query "how does X work"`.

To move to newer versions, bump them in `bootstrap/lib/common.sh`, re-install and run the
tests.

## FAQ

**Why plan at all? Isn't the best spec code?**
For one agent on one task, often yes, and small work here has no planning at all. But
parallel agents don't share a head. The gate isn't a plan for its own sake. It's the
minimum written down so that four agents make the same decisions. The cold read is the
test: if a fresh agent would guess, the ticket isn't done.

**Can I skip the gate?**
Yes. Put `GATE_OVERRIDE: <reason>` in the prompt. It's logged to `.scratch/overrides.log`
and copied into the PR. A gate nobody can step around gets uninstalled.

**Does it work with Codex?**
Experimental. `install.sh --apply --agent codex` (or `both`) installs the same hooks,
skills and agents for Codex, and `kit-init.sh --agent codex` writes an `AGENTS.md`. It's
tested against Codex-shaped input, not against Codex itself yet.
[DESIGN_DECISIONS D19](docs/DESIGN_DECISIONS.md) lists what's enforced there and what
isn't verified.

**Does GitHub Issues work as the ticket tracker?**
It's the default on GitHub repos, but still experimental: it's tested against a fake `gh`,
not real GitHub yet. `--tracker local` keeps tickets as files in the repo, with no setup.

**Why not a plugin?**
The hooks need fixed script paths, and the same scripts are called from skills, agents,
hooks and launchers. Copying them to `~/.claude/` gives one predictable place.

**Does it cost much?**
The gate itself is free: `ready-check.sh` is a script, and the code map is built without
an LLM. Cold reads are short agent runs. The kit warns you if you start a lot of agents
at once, or put an expensive model on lookups.

## Make it yours

Everything per-project lives in the project's `CLAUDE.md`:

- `GATE_DEFAULT: lite` (hackathons, prototypes) or `full` (product work). A spec can
  override it.
- `## No-touch zones`: paths agents must stop and ask about.
- `## Banned`: APIs you've replaced. `docs-check.sh --diff` fails a change that adds one
  and names the replacement.
- `MODE: team`, `LEAD:` and `TRACKER:` for team work.

The kit's own rules are in [docs/HOW_WE_WORK.md](docs/HOW_WE_WORK.md). Fork it and change
them.

## Safety and uninstall

- Installs default to a dry run and back up everything they replace.
- Nothing edits `settings.json` or `CLAUDE.md` without asking.
- Hooks are plain bash and never call an LLM.
- Agents never push, deploy or merge.

```bash
bash bootstrap/uninstall.sh            # dry run
bash bootstrap/uninstall.sh --apply    # removes only the files and hook entries the kit installed
```

v1 (the GSD-based version) is tagged `v1-gsd`.

## License

MIT
