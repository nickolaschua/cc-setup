# cc-setup v2 — Update Plan (rev 3)

## Purpose
cc-setup v2 is the shared operating pack for me and my engineering teams — used
heavily at hackathons and for real product build-outs — to ship **good, maintainable,
working software, fast**.

- The repo is the source agents read to learn how we work.
- A new teammate is productive in **under 15 minutes**: one install, one cheat sheet.
- Small work stays frictionless; big builds cannot start without sufficient context.
- Works solo; switches on team rigour (Addy Osmani) per repo.
- Stays small: built on others' tools (Matt Pocock's skills, graphify; pstack later).
  We own only the gate, its enforcement, team coordination, Ralph, review, and safety.

**v1 problems not to repeat:** too much ceremony · too much to read · slow
multi-model handoffs · hard to onboard.

**Out of scope for this version** (see Future work): Obsidian (personal and
hackathon vaults), GitHub Issues as the ticket queue.

---

## How work flows

| Work size | What happens |
|---|---|
| **Small** — bug fix, small feature, one-area refactor | TDD + verify: failing test → fix → passing output shown. No spec, tickets or planning files. |
| **Big** — >1 agent (Ralph, Workflow, `implement-spec`, parallel implementers) or > one context window | Must pass the **readiness gate**. Research / explore subagents are never gated. |

### Readiness gate — two levels (default per repo, overridable per spec)

| | **Lite** (hackathons) | **Full** (product work) |
|---|---|---|
| Grill | short `/grill-me` | `/grill-with-docs` (updates `GLOSSARY.md` + `docs/adr/`) |
| `spec.md` | one page: problem, solution, out-of-scope, quality bar | + user stories, test seams |
| **Contracts** *(team mode)* | lead commits API shapes, shared types, DB schema + stubs to main, ~45-min time-box | same, plus ADR for each contract |
| `context.md` | verified commands; graph summary | + glossary/ADR links, no-touch zones, brownfield comprehension memo (graph-backed, file-cited) |
| Tickets | acceptance criteria, `Blocked by:`, `Owner:` | + `Mode: HITL/AFK`, `Risk: low/high` |
| Cold read | riskiest ticket only | every ticket (small specs) / high-risk + sample (large) |

### Rules
- **Override:** `GATE_OVERRIDE: <reason>` — anyone in solo mode; the **lead** in team
  mode. Logged to the session log and the PR body.
- **Ambiguity mid-build:** decide, log under `## Decisions` in `progress.md`,
  continue. **Stop** for: schema migrations, data deletion, public API / contract
  changes, auth/security code, new dependencies, no-touch zones, push/deploy.
- **Token spend:** lookup / explore subagents use a cheaper model; implement and
  review use the top model. Warned, never blocked. No model-role system.
- **Solo vs team:** project `CLAUDE.md` has `MODE: solo | team` and, in team mode,
  `LEAD: <name>`.

### Team coordination (team mode)
- **Contracts first** (above): parallel building starts only after the contracts
  commit lands on main.
- **Tickets are files in the repo** (`.scratch/<slug>/issues/NN-*.md`), committed like
  code. **Claim** with `scripts/claim.sh <slug> <NN>`: sets `Owner:`, commits, pushes.
  Push rejected → pull; if someone else owns it, pick another. First push wins.
- **Work the frontier:** only tickets whose `Blocked by:` are all done.
- **Vertical slices, one owner each;** each person's agents work in their own git
  worktrees (`claude --worktree`, `isolation: worktree`).
- **Hotspot files** (routes, registries, config, contracts) owned by the lead via
  CODEOWNERS; agents stop before changing them (on the stop list).
- **Small PRs, merge to main every 30–60 min,** rebase often.
- **WIP warning** at >~4 agent threads or open PRs per person (warn, never block).
- **No Ralph / background loops until the skeleton and contracts are stable.**
- **Enforced by tooling** (branch protection, CODEOWNERS, hooks), not prompt text.
- Review rules: read test changes first · writer never grades its own work · two
  different reviewers on high-risk paths · no removed tests / skipped lint / lowered
  thresholds · human merges.

### Knowledge (no Obsidian this version)
- **What the code is →** graphify. Code-only builds (tree-sitter, no LLM, free),
  rebuilt by git hooks (`graphify hook install`) on each machine; `graphify-out/` is
  gitignored (same commit ⇒ same graph). `.graphifyignore` excludes generated,
  vendored and build output. Agents query with a capped `--budget`; graphify's
  PreToolUse nudge makes them query before grepping. No LLM doc pass for now.
- **Why it is that way →** in the repo: `GLOSSARY.md`, `docs/adr/`, specs,
  `progress.md` decision logs. One canonical place per fact; nothing that only
  restates what the code says.

---

## Target shape (~28 kit files, excluding tests)

```
README.md  CHEATSHEET.md
docs/HOW_WE_WORK.md            THE agent-facing doc (flows + rules above)
docs/DESIGN_DECISIONS.md
claude/global/CLAUDE.md.template    ≤40 lines
claude/project/CLAUDE.md.template   MODE, LEAD, GATE_DEFAULT, verified cmds, no-touch zones
templates/spec.md  context.md  ticket.md  CHARTER.md  CODEOWNERS
skills/readiness-gate/SKILL.md
skills/review/SKILL.md
skills/codex-executor/SKILL.md      opt-in, off by default
agents/cold-reader.md  agents/verifier.md  agents/ralph.md
scripts/ready-check.sh  scripts/claim.sh
scripts/ralph-afk.sh  scripts/ralph-afk.ps1  scripts/codex-write-fix.sh
workflows/ralph.workflow.js
hooks/scripts/build-gate.sh  dangerous-command-guard.sh  spend-warn.sh  session-log.sh
hooks/settings.example.json
bootstrap/install.sh  verify.sh  uninstall.sh  lib/common.sh
```
External, pinned: `mattpocock/skills`, `graphifyy` (graphify). Later: pstack.

---

## Decisions (all confirmed)
Drop GSD · Matt's small skills, pinned dependency · gate before every multi-agent
build (Ralph, Workflow, implementer agents) · lite/full gate · logged override (lead
in team mode) · decide-log-continue with a stop list · cheap model for lookups, spend
and WIP warn-only · `MODE: solo|team` + `LEAD:` per repo · contracts-first step ·
tickets as repo files, claimed by first push · graphify code-only, hook-rebuilt,
gitignored · "why" lives in repo (glossary, ADRs, specs) · Codex opt-in · drop
headroom, ponytail and the model-role system · mac/linux + Windows Ralph launchers ·
repo is the agent source of truth · ≤15-min onboarding · Lauren pass after v2.

---

## Phases

### 0 — Safety net ✅ (2026-12-08)
Tag `main` as `v1-gsd`; work on branch `v2`; back up live `~/.claude/`.
**Done when:** tag + branch exist, backup path recorded.

- Annotated tag `v1-gsd` on `bb8857f` (local only, not pushed yet). Branch `v2` created.
- `check.sh` is read-only and doesn't back anything up. The backup was taken
  separately: `settings.json` + `skills/` → `~/.claude/backups/v2-pre-20261208-112504/`.
- Finding: v1 is **not installed** on this machine. There's no global CLAUDE.md, no
  GSD and no kit agents. So v2 installs onto a clean `~/.claude` here.

### 1 — Planning front end + graph
- Install `mattpocock/skills` and `graphifyy` (pinned); run
  `/setup-matt-pocock-skills` and `graphify hook install` in one real repo; add
  `.graphifyignore`.
- Write `templates/spec.md`, `context.md`, `ticket.md` (lite/full sections marked).
- Take one real feature through grill → spec → tickets; fill `context.md` from graph
  queries.

**Done when:** artifacts in `.scratch/<slug>/`; graph rebuilds on commit with no LLM
calls (`cost.json` unchanged).

**Progress (2026-12-08):**
- ✅ Matt's skills: marketplace `mattpocock` pinned to `https://github.com/mattpocock/skills.git#v1.3.2`.
  Plugin `mattpocock-skills@mattpocock` 1.3.2 has 27 skills and costs about 1.65k always-on tokens.
- ✅ graphify: `pip install --user graphifyy==0.9.128` (newest on PyPI; GitHub also has a
  v1.0.0 tag that isn't published yet). The CLI is at
  `%APPDATA%\Python\Python314\Scripts\graphify.exe`, which is **not on PATH** yet.
- ✅ Smoke test: a code-only `graphify update .` on cc-setup took 11 s and used 0 tokens.
  Result: 375 nodes, 99% EXTRACTED edges, built from commit `bb8857f8`.
- ✅ Templates written: `templates/spec.md`, `context.md`, `ticket.md`, built on Matt's formats.
- ⏸ Deferred by Nick (2026-12-08). Real-repo run, which has to happen before Phase 7: `/setup-matt-pocock-skills`, `graphify hook install`,
  `graphify claude install`, then grill → spec → tickets on one feature.

### 2 — Readiness gate
- `skills/readiness-gate`: walks the steps for the spec's level, calling Matt's
  skills for grill/spec/tickets; adds contracts (team), `context.md`, cold read.
- `agents/cold-reader`: fresh context; one ticket + linked files + graph queries
  only; returns "what I'd build" + blocking questions. Blocking question or misread
  → re-grill.
- `scripts/ready-check.sh --level lite|full` (no LLM): required files/headings;
  empty open questions; no TODO/TBD; acceptance criteria, `Blocked by:`, `Owner:`
  field per ticket; cold-read files carry `verdict: pass` + the ticket's content hash
  (edit → stale); in team mode, a contracts commit exists on main. Success writes
  `READY`; failure names the check and the fix.

**Done when:** tests cover pass, each failure, stale hash, lite vs full, missing
contracts; the Phase 1 feature passes.

### 3 — Enforcement, override, spend, WIP
- `build-gate.sh` (PreToolUse on `Workflow` + implementer-type `Agent`): no `READY`
  → block, naming what's missing; `GATE_OVERRIDE:` → allow + log (lead-only in team).
- `ralph-afk.{sh,ps1}`, `agents/ralph.md`, `ralph.workflow.js` run `ready-check.sh` first.
- `spend-warn.sh`: warns on many concurrent agents, a top-tier model on a lookup
  agent, or >~4 threads/open PRs per person. Never blocks.

**Done when:** tests show each entry point refused unready / allowed ready / allowed +
logged on override; warnings fire on a 10-agent fan-out.

### 4 — Ralph v2
- Picks next unblocked AFK ticket it can claim (via `claim.sh`); HITL never touched;
  risky tickets first; refuses to start before contracts are on main (team mode).
- `progress.md` with `## Decisions`; stop list enforced.
- Commits `{type}(<slug>-NN): <title>`; keeps budgets, two-strike blocker rule,
  evidence-only handoff, no push/deploy, limit-aware resume; `.sh` + `.ps1` launchers.

**Done when:** an AFK run ends with a handoff whose commits exist, ticket boxes match
`git log`, decisions log is reviewable.

### 5 — Review and team mode
- `agents/verifier` + `skills/review`: solo = evidence + test-change read; team =
  full review rules.
- `scripts/claim.sh`; `templates/CHARTER.md`, `templates/CODEOWNERS`; `LEAD:` wiring.
- Worktree defaults for implementer agents (`isolation: worktree`).

**Done when:** verifier catches a planted "edited the assertion" change; team mode
demands a second reviewer on a high-risk path; two people claiming the same ticket
→ second `claim.sh` fails cleanly.

### 6 — Slim down
- **Delete:** all GSD pieces (`skills/gsd-*` except codex logic, `ralph-afk-gsd-loop`,
  `gsd-prompt-router.sh`, GSD contracts and docs, `examples/.planning`), model-role
  pieces (`opus-sonnet-handoff`, opus/sonnet agents and prompts), `prompts/` entirely,
  `plugin-budget-router`, `setup-auditor` + setup-audit workflow, headroom/ponytail
  docs, the Obsidian pieces (`obsidian/`, memory skill, curator agent — rebuilt later),
  v1 graphify budget guard + queue hooks (replaced by graphify's own hooks), most of
  `docs/`.
- **Rename** `gsd-codex-executor` → `codex-executor` (opt-in, off).
- **Write** `HOW_WE_WORK.md`, `CHEATSHEET.md`, both CLAUDE templates.
- **Rename plugin** to e.g. `agentic-kit` v2.0.0.
- `tests/test-kit-size.sh`: fails if kit files exceed ~30 or `HOW_WE_WORK.md` /
  global CLAUDE template exceed their line caps.

**Done when:** `grep -ri 'gsd\|\.planning\|obsidian'` hits only CHANGELOG / Future
work; size test passes.

### 7 — Bootstrap, onboarding, release
- install/verify/uninstall for the new set (uninstall still removes v1 files);
  install pulls pinned Matt skills + graphify.
- **Onboarding test:** a teammate (or a fresh agent with only README + CHEATSHEET)
  installs and finishes one small task + one lite-gated build in a sample repo in
  under 15 minutes. Fix what slows them.
- **Team dry run:** two people + agents build a toy feature with contracts-first,
  `claim.sh`, worktrees, small PRs. Record conflicts and friction.
- CHANGELOG 2.0.0; merge with my approval.

### 8 — Lauren pass (after release)
- pstack `/correct` on mistakes seen in real v2 use → lint/type/test/hook checks.
- `/no-prose` on HOW_WE_WORK, CLAUDE templates, skills.
- Per product repo: ban recurring risky APIs; lint messages name the fix.

**Order:** 0 → 1 → 2 → 3 → 4 is a chain. 5 alongside 3–4. 6 after 4 + 5. 7 last.
8 after release.

---

## Future work (status as of 2026-12-14)
- **Obsidian.** Personal vault as its own git repo (lessons, decisions, context about
  me). Per-hackathon shared vault as `/vault` inside the hackathon repo, synced by
  git; one file per person/ticket, append-only `log.md`, single-owner `index.md`,
  lint pass. Optional Relay for live co-editing. Never dump graphify's per-node export
  into a shared vault. Researched 2026-12-07; not started.
- **GitHub Issues as the queue.** Done on branch `tracker-github` (D16), tested against a
  fake `gh` only. Needs one real run before merge.
- **Graphify LLM doc pass.** Decided against for the shared graph (D17). `docs-check.sh`
  keeps the doc-to-code links exact instead.
- **GitLab backend.** One more `ticket.sh` backend using `glab`. First confirm that
  GitLab note ids only ever increase, which the claim race depends on.

---

## Next work (handoff, 2026-12-14)

Branch `tracker-github` (pushed, not merged) holds GitHub Issues (`ticket.sh`),
`docs-check.sh` and CI (`.github/workflows/tests.yml`). Build on top of it.

### A. The `/implement-spec` gap
**Problem.** Matt Pocock's `/implement-spec` builds tickets in parallel worktrees, but it
doesn't know about `ticket.sh`. With `TRACKER: github` it never claims or closes the
issues. In local mode it edits `Status:` lines by hand, so nothing protects against
two people or agents taking the same ticket. Its worktree agents are gated by
`build-gate` only when a prompt names `.scratch/<slug>`.

**Suggested solution: give Matt's skills a tracker doc, don't fork his skill.** Matt's
skills take every ticket operation from `docs/agents/issue-tracker.md` and the
`## Agent skills` block in CLAUDE.md, which `/setup-matt-pocock-skills` normally
writes. `kit-init.sh` should write a kit version of both, for either tracker:

| Operation | What the doc tells them to do |
|---|---|
| Publish | Write drafts to `.scratch/<slug>/issues/NN-*.md` (templates/ticket.md). Github: `ticket.sh push <slug>` after the person approves the breakdown. |
| Fetch | Read the file. Github: run `ticket.sh pull <slug>` first. |
| Frontier | `ticket.sh frontier <slug> [--afk]` |
| Claim | Each implementer runs `ticket.sh claim <slug> <NN> --as "<agent> (<user>)"` before any work. If refused, pick another ticket. |
| Close work | `ticket.sh done <slug> <NN> --note "<command>: <key output>"`; PR or commit says `Refs #N`. |
| Can't finish | `ticket.sh block <slug> <NN> --note "<why>"` |
| Subagent prompts | Always include the `.scratch/<slug>` path, so `build-gate` can find the spec. |

Also write `docs/agents/domain.md` (GLOSSARY + `docs/adr/`, with `path::Symbol`
references; see D17).

**Done when:**
- In a sandbox repo, `/implement-spec` on a READY spec claims every ticket through
  `ticket.sh` and closes it, in local mode and in github mode (against the fake `gh`).
- A second concurrent run can't take the same ticket.
- `kit-init` doesn't overwrite an existing tracker doc. It prints what to merge, like it
  does for CLAUDE.md.
- There's a test, and the docs (HOW_WE_WORK, WALKTHROUGH) are updated.

**Check first:**
- That worktree claims behave in local mode: claims push from a temp worktree to
  origin, and `done` edits the file inside the implementer's worktree.
- Whether Matt's merger subagent then merges those edits cleanly.

### B. Codex support (and a provider-neutral core)
**Goal.** The same kit works when the agent is Codex instead of Claude Code.

**Already provider-neutral:**
- `ready-check.sh`, `ticket.sh`, `docs-check.sh` and `kit-init.sh`;
- the readiness-gate artifacts in `.scratch/`;
- `docs/HOW_WE_WORK.md`.

**Claude-specific:**
- hooks (`build-gate`, `spend-warn`, guard, session-log);
- skills and agents frontmatter;
- workflows;
- the `claude` launchers;
- `doctor --live`.

**Research first, from current primary sources (not memory):**
- how Codex loads project instructions (`AGENTS.md`);
- whether it supports skills or custom agents and in what format;
- what hook or approval mechanisms exist that could enforce the gate;
- how `codex exec` runs headless, for an AFK launcher.

**Then:**
- `kit-init --agent claude|codex|both` writes `AGENTS.md`, which points at the same
  HOW_WE_WORK and project rules.
- Enforce the gate the best way Codex allows. If there's no hook equivalent, enforce it
  in the launcher and in git (a pre-push or CI check that a build branch's spec is
  READY).
- Port the Ralph launcher, or make it agent-agnostic.
- Install support in bootstrap.
- Write down in DESIGN_DECISIONS exactly which rules are *enforced* and which are only
  *advised* under Codex. Don't overclaim.

Leave GitLab out of scope unless it's trivial; it's a separate `ticket.sh` backend.

### C. Lauren pass (was phase 8)
**What it is.** Review the kit against Lauren Tan's principles for coding environments
and her pstack. Research them from her primary sources; don't paraphrase from memory.

**How:**
- For each principle: say where the kit follows it, where it doesn't, and propose the
  smallest structural change. Prefer a check, a hook or a test over more prose.
- Candidates already known:
  - `/no-prose` on HOW_WE_WORK, the CLAUDE templates and the skills: what prose could
    become a check?
  - Lint and error messages that name the fix.
  - Banning recurring risky APIs per product repo.
  - The fact that "small vs big" is judged by the agent and only partly enforced.

**Output:** a short findings doc, then the changes, with the person approving the list
first. Real-use evidence would sharpen this, but the person chose to do it now.

### Rules for all three
- Read `docs/HOW_WE_WORK.md`, `docs/DESIGN_DECISIONS.md` (D1–D17) and this file before
  starting.
- `bash tests/run-all.sh` must pass, and CI must pass on Linux, macOS and Windows.
  New behaviour needs a test.
- Kit size caps are enforced by `tests/test-kit-size.sh` (37 files now). Raising one
  needs a D-entry saying why. Prefer extending an existing file.
- Commits end with the Co-Authored-By line. Work on a branch. Never push to `main`,
  merge or tag without the person's explicit OK.

## Handoff (2026-12-15): A, B and C done

Branch `tracker-github`, pushed, not merged. Read the "Next work" section above first.

### A. The `/implement-spec` gap: done (D18)
**What was wrong:** the "check first" experiment reproduced it. With `TRACKER: local`,
`claim` pushed `Status: in-progress` to main while `done` wrote `Status: done` on the
work branch, so **every ticket conflicted** when the integration branch merged back.
`done` also checked the owner on the worktree's stale copy, so anyone could close a
ticket. With no remote there was no lock at all. A ticket blocked by one that was done
only on the integration branch couldn't be claimed. GitHub mode was already fine.

**What changed:**
- `scripts/ticket.sh` (local backend):
  - `claim` and `release` touch only `Owner:`; `done` and `block` touch only `Status:`.
  - `done` and `block` check the owner on `origin/<default>`.
  - Blockers count as done on origin or in your own checkout.
  - With no remote, a claim takes an atomic lock on `refs/tickets/<slug>/<NN>`.
  - A missing ticket on origin names the fix (commit and push `.scratch/<slug>`).
  - `git show origin/x:path` needs `MSYS_NO_PATHCONV=1` under Git Bash; without it
    the owner check silently fell back to the stale copy on Windows.
- `templates/issue-tracker.md` (new; cap 37 -> 38). kit-init renders it into
  `docs/agents/issue-tracker.md`, keeping the `[local]` or `[github]` lines. It routes <!-- docs-check: ignore -->
  Matt's skills through `ticket.sh`, and requires `.scratch/<slug>` in subagent prompts.
- `scripts/kit-init.sh` also writes `docs/agents/domain.md`. It never overwrites either <!-- docs-check: ignore -->
  doc. For a Matt-written tracker doc it prints `fix: merge in ...`. For an existing
  CLAUDE.md with no `## Agent skills` block, it prints the block. The project CLAUDE
  template now carries that block.
- `tests/test-implement-spec.sh` (new, in `run-all.sh`). It replays implement-spec's git
  steps (integration branch, a worktree per implementer, claim, done, merge, then
  integration into main) for local with a remote, local without one, and github with
  the fake `gh`, plus kit-init's docs.
- Docs: HOW_WE_WORK sections 3 and 7 (now 170/170 lines), WALKTHROUGH, D18.

**Not verified:**
- No live `/implement-spec` run by a model. The test proves the mechanics, not that a
  model follows the tracker doc. Next step: one sandbox run, e.g. `claude -p` with
  `/implement-spec` on the due-dates fixture, in both modes, and check the claim
  comments and commits.
- CI on macOS and Linux runs after the push. Check the Actions tab.
- Real `gh` is still untested (only the fake).

### B. Codex support: done (D19)
Researched from OpenAI's Codex docs (learn.chatgpt.com/docs) and the `openai/codex` source,
checked against 0.177.4. Codex now has hooks like Claude's, so the kit reuses its hook
scripts rather than porting the gate to git or CI.
- `install.sh --agent claude|codex|both`:
  - Codex gets the 4 hooks in `~/.codex/hooks.json` (merged, never replaced).
  - The skills go to `~/.agents/skills`.
  - `~/.codex/agents/*.toml` are generated from `agents/*.md`.
  - `~/.codex/AGENTS.md` is written (the global rules plus a Codex section).
  - `$KIT_HOME/agents` records which agents are set up; verify, doctor and uninstall read it.
- `kit-init --agent codex|both` writes an `AGENTS.md` that points at CLAUDE.md. It never
  overwrites an existing one.
- `build-gate` gates `spawn_agent` with `agent_type` `worker`/`ralph`.
  `spend-warn` knows `explorer`.
- `ralph-afk.sh --agent codex` and `ralph-afk.ps1 -Agent codex` run `codex exec --sandbox
  workspace-write --dangerously-bypass-hook-trust -`, and check the guard in `~/.codex/hooks.json`.
- Tests: Codex payloads in test-hooks, `--agent codex` in test-bootstrap, stub `codex` in
  both Ralph tests, and `kit-init --agent` in test-implement-spec.

**Not verified** (Codex isn't installed here; the person chose not to install it). D19
lists these: the `spawn_agent` input keys, hooks inside subagents, `--dangerously-bypass-
hook-trust` on `exec`, git commits under `workspace-write`, Codex's limit message, and
`commandWindows` running Git Bash. The first live check: install Codex, run
`install.sh --apply --agent codex`, trust the hooks in `/hooks`, spawn a `worker` without a
spec, and check that `~/.claude/logs/agentic-kit.log` shows a BLOCK.
**Not done:** Matt's skills under Codex (they're installed only as a Claude plugin).

### C. Lauren pass: done (D20)
Sources: her pstack (`cursor/plugins/pstack` 0.15.51; `/correct`, `/no-prose`, principle
skills). She has no blog, X refused the fetch, and no talk transcript was found. The person
approved all nine findings. D20 lists the changes:
1. errors name their fix (a test);
2. duplicate prose cut;
3. `done --note` required;
4. `docs-check --diff`: deleted or skipped tests, unexplained deps;
5. a commit-msg hook;
6. the guard watches no-touch zones (blocks in Ralph runs);
7. `## Banned` APIs;
8. a Stop-hook size warning;
9. the `.pyc` untracked (cap back to 37).

**Left:** her `/correct` loop (needs real mistakes) and prose ablation (needs paid runs).

### Watch out for
- HOW_WE_WORK is at its 170-line cap, so B and C will need to trim or move text.
- The file cap is back to 37 (D20). Prefer extending files (V2_PLAN and tests/ don't count).
- `refs/tickets/*` lock refs stay after `done`. They're harmless, and
  `git update-ref -d` removes one.
