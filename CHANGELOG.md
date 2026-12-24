# Changelog

## 2.1.0 (unreleased)

- **Urgency and Complexity are words** (D23): Critical, Urgent, Normal, Low, Someday and
  Fundamental, Deep, Moderate, Small, Superficial. GitHub labels are `urgency:low`,
  `complexity:small`. The old numbers 1 to 5 are still read, and shown as the word.
- **`/questionnaire <folder>`** (D22): problem notes become a one-file HTML questionnaire.
  - Each card has the problem, how the app does it today, and three options with mockups.
  - The team picks an option and an Urgency per problem and saves an answers file.
  - `questionnaire.sh answers` merges the files into `decisions.md`. Only agreed problems
    go through the gate and become tickets; disagreements go back to the person.
  - `questionnaire.sh mark` writes the ticket into the note, so it isn't asked twice.
- **GitHub Issues as the ticket queue** (`TRACKER: github`, `kit-init.sh --tracker github`).
  - Drafts are pushed as issues after you approve the breakdown, with labels for spec,
    Mode and Risk, and blockers linked.
  - Claims are race-free `claim:` comments.
  - The gate, cold reads and Ralph are unchanged, because `ticket.sh pull` renders issues
    into the same ticket files (D16).
- **`scripts/ticket.sh` replaces `claim.sh`:** `claim`, `release`, `done`, `block`,
  `frontier`, `push` and `pull`, for both trackers.
- `ready-check.sh` refreshes tickets from the tracker first, fails closed without
  network, and has `--offline`.
- Ticket references may be `#12` as well as `01`.
- **CI** (`.github/workflows/tests.yml`): the full suite plus `docs-check` on Linux, macOS
  (bash 3.2) and Windows (Git Bash), on every push and PR.
- **`scripts/docs-check.sh`** checks the code references in your docs.
  - Docs that name code as `path` or `path::Symbol` are checked against the repo and the
    code graph.
  - A path or symbol that has moved or vanished is a FAIL. In ADRs, the glossary and
    `context.md`, bare code names get a WARN.
  - It runs in `ready-check` (`context.md`), the verifier and `doctor` (D17).

## 2.0.1 — 2026-12-14

- docs/WALKTHROUGH.md: one feature from idea to merge.
- HOW_WE_WORK section 9: what needs maintaining and how often.
- doctor.sh: offline gate self-test, plus `--live`, which confirms the real Claude Code CLI
  still triggers build-gate (run after Claude Code updates).
- build-gate logs every block to `~/.claude/logs/agentic-kit.log`.
- Fix: the stale-cold-read test had silently stopped editing its ticket. It now fails
  loudly if its edit misses.

## 2.0.0 — 2026-12-09

A rewrite. v1 (GSD-first) is tagged `v1-gsd`.

- **Removed:**
  - GSD and `.planning/`
  - the Opus/Sonnet/Haiku role system
  - doctrine prompts and contracts
  - Obsidian (now future work)
  - headroom and ponytail policies
  - the setup auditor
  - v1's graphify budget guards
- **Added: the readiness gate**
  - `readiness-gate` skill and `cold-reader` agent
  - `scripts/ready-check.sh`, a deterministic check with lite and full levels and
    cold-read hashes
- **Added: enforcement**
  - `build-gate` hook gating Workflow, `ralph` and worktree agents, with a logged
    override (lead-only in team mode)
  - `spend-warn` hook (warns only)
- **Added: team mode**
  - `MODE`, `LEAD` and `GATE_DEFAULT` in the project CLAUDE.md
  - contracts-first check
  - `scripts/claim.sh` (claim by git push)
  - CHARTER and CODEOWNERS templates
- **Ralph v2:** works from tickets in `.scratch/<slug>/`, logs decisions, stops on a
  stop list, and has `ralph-afk.sh` (mac/linux) alongside `ralph-afk.ps1`, plus a
  `ralph` workflow with an independent audit.
- **Review:** `review` skill. The verifier reads test changes first, and team mode adds
  a second reviewer on risky work.
- **graphify:** code-only, rebuilt by git hooks, set up by `scripts/kit-init.sh`.
- **Matt Pocock's skills:** v1.3.2 and graphify 0.9.128 are pinned and installed by
  bootstrap.
- **Docs:** HOW_WE_WORK, CHEATSHEET, DESIGN_DECISIONS.
- **Tests:** gate, hooks, claim, Ralph launchers, kit size.

## 1.1.0 — 2026-07-06

- INSTRUCTIONS.md: agent-facing autonomous setup runbook with phase gates.
- Codex integration: plugin routing contract, `gsd-codex-executor` skill
  (Claude plans/verifies/commits; Codex writes diffs). `CODEX_EXECUTOR: ON/OFF`
  toggle in global CLAUDE.md controls whether it's the default executor
  (template ships OFF).
- `scripts/ralph-afk.ps1`: limit-aware AFK launcher — auto-resumes when the usage
  limit resets.
- Context budget hygiene doctrine: heavy MCP servers project-scope only;
  claude.ai connectors off by default in coding projects (Sonnet usability).
- Now 11 skills.

## 1.0.0 — 2026-07-06

Initial release, authored by Claude Fable 5 as a knowledge-transfer artifact.

- 7 shared doctrine contracts (GSD, verification, productivity, plugin routing,
  graphify budget, Obsidian memory, Ralph AFK).
- Opus/Sonnet/Fable prompt packs (10 prompts).
- 10 skills, 6 agents, 2 workflows, 5 staged hooks.
- CLAUDE.md templates (global/project/rules), Obsidian templates (5).
- Bootstrap: check/install(dry-run default)/verify/uninstall/doctor.
- Tests: bootstrap, hooks, no-secrets, frontmatter, portability.
- Docs: 17 files (architecture → troubleshooting).
