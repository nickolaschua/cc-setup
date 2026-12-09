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

## Future work
- **Obsidian.** Personal vault as its own git repo (lessons, decisions, context about
  me). Per-hackathon shared vault as `/vault` inside the hackathon repo, synced by
  git; one file per person/ticket, append-only `log.md`, single-owner `index.md`,
  lint pass. Optional Relay for live co-editing. Never dump graphify's per-node export
  into a shared vault. Researched 2026-12-07; not started.
- **GitHub Issues** as the team queue (claim by assignee / first branch push,
  `ready-for-agent` labels, Addy's factory model) — replaces repo-file tickets when
  teams outgrow them.
- **Graphify LLM doc pass** once there are enough docs to justify the tokens.
