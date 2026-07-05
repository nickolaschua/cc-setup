# Ralph limit-aware auto-resume — design

Date: 2026-07-06 · Status: approved

## Problem

Autonomous runs (Ralph AFK) die when the Claude usage limit hits mid-run.
Nothing inside a blocked session can restart itself, and Claude Code has no
native auto-resume (anthropics/claude-code#36320 et al.). The resume must live
outside the Claude process.

## Core insight

Ralph reads `.planning/STATE.md` fresh every iteration — no conversation
continuity is needed. Resume = relaunch a fresh headless iteration. STATE.md
is the only memory; an interrupted (uncommitted) task is simply redone.

## Components

### 1. `scripts/ralph-afk.ps1` — limit-aware launcher

Outer loop that owns the run as an OS process (survives the interactive
session hitting its own limit or being closed):

- **Preflight (refuses to start otherwise):** `.planning/STATE.md` exists,
  git repo present, clean `git status`, `claude` on PATH, and the
  dangerous-command-guard hook is registered in `~/.claude/settings.json`
  (skip-permissions is only allowed with the guard active). Warns (non-fatal)
  if the Windows power plan would sleep the machine.
- **Iteration:** `claude -p "<embedded Ralph worker prompt>"
  --dangerously-skip-permissions --max-turns N`; full output appended to
  `.planning/ralph-afk.log`.
- **Limit handling:** on non-zero exit whose output matches limit patterns,
  parse the reset time (epoch `resetsAt` or clock-time "resets at 7pm");
  sleep until reset + grace (default 120 s), relaunch the SAME iteration
  number (interruptions don't consume budget). Unparseable reset time →
  probe every 15 min with a 1-turn call until one succeeds.
- **Stop conditions:** `RALPH_STATUS: COMPLETE|BLOCKED` sentinel from the
  worker, iteration budget exhausted (budget spans resumes), 2 consecutive
  non-limit failures, 12 h wall-clock cap (also enforced while sleeping).
  Never an infinite retry loop.
- **Exit codes:** 0 complete/budget-done, 1 failures, 2 preflight,
  3 wall-clock, 4 blocked.

### 2. Sentinel contract

`RALPH_AFK_CONTRACT.md` + `SONNET_RALPH_WORKER_PROMPT.md`: every headless
iteration ends its output with exactly one line
`RALPH_STATUS: CONTINUE | COMPLETE | BLOCKED`. Handoff report unchanged.

### 3. Activation — automatic via the skill

`ralph-afk-gsd-loop/SKILL.md` routes AFK-style requests ("Ralph", "overnight",
"AFK") through the wrapper by default: in-session preflight, then launch
`ralph-afk.ps1` detached (`Start-Process`), tell the user the log path, and
the session can be closed. Same-session and workflow modes remain available
on explicit request.

### 4. Packaging

- `bootstrap/install.sh` syncs `scripts/*.ps1` → `~/.claude/scripts/`.
- `docs/RALPH_AFK_MODE.md` documents the launcher, the limit-hit flow, the
  Windows-sleep caveat, and trusted-repos-only for skip-permissions.
- Test: `tests/test-ralph-afk.ps1` (parser units + stubbed integration run)
  behind `tests/test-ralph-afk.sh` which skips when PowerShell is absent;
  wired into `tests/run-all.sh`.

## Deliberately skipped

- Interactive-session keystroke injection (fragile on Windows; unnecessary).
- Bash port of the launcher (this machine is the target; port when needed).
- Task Scheduler integration (`Start-Sleep` suffices; reboot-survival is
  manual resume via STATE.md, which already works).
