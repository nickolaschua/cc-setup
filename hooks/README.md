# Hooks

Deterministic, cheap, LLM-free guards. ALL DISABLED BY DEFAULT — register the ones you
want by merging entries from `settings.example.json` into `~/.claude/settings.json`
(back it up first).

| Script | Event | Purpose | Default |
|---|---|---|---|
| dangerous-command-guard.sh | PreToolUse (Bash) | Warn/block destructive git + rm -rf patterns | staged (warn-only when enabled) |
| graphify-budget-guard.sh | PreToolUse (Bash) | Block full graphify runs launched from automation | staged |
| changed-file-queue.sh | PostToolUse (Edit\|Write) | Append changed paths to .graphify-queue for milestone-time refresh decisions | staged |
| gsd-prompt-router.sh | UserPromptSubmit | One-line GSD nudge when a code-work prompt arrives with no .planning/ | staged |
| session-log.sh | Stop | Append a one-line turn record to a local run log | staged |

Design rules every hook here follows (and any new hook must):
- No LLM calls, no network calls, no whole-repo scans.
- Bounded: single-purpose, timeout set in settings, exits 0 fast on the common path.
- Warn-only first: guards print a warning (exit 0) until you flip `MODE=block` inside
  the script, which switches to exit 2 (blocks the tool call).
- Logs to `~/.claude/logs/gsd-kit-hooks.log`; never logs secrets.
- Rollback = remove the entry from settings.json (originals in ~/.claude/backups/).

Windows note: scripts are bash (Git Bash ships with git-for-windows). Register as
`bash "<absolute path>/script.sh"`. PowerShell startup costs ~1s per invocation —
that is why these are bash, and why nothing here attaches to high-frequency events
beyond the two PreToolUse guards (which are grep-cheap).

Why the local machine (2026-07-06) enables NONE of these by default: the GSD routing
lives in CLAUDE.md (zero marginal cost per prompt), Claude Code's permission system
already gates dangerous commands, and graphify is not wired to any automation. Enable
guards when running Ralph unattended or after loosening permission modes.
