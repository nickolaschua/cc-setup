# Troubleshooting

**`/gsd:*` commands missing** → GSD not installed: `npx @opengsd/gsd-core@latest`
(global). Verify `~/.claude/commands/gsd/` exists.

**Skills don't trigger** → check they're in `~/.claude/skills/<name>/SKILL.md` with
valid frontmatter (`bash bootstrap/verify.sh`). Restart the Claude session — skills
load at session start.

**Agents missing from the agent list** → same: `~/.claude/agents/*.md`, valid
frontmatter, new session.

**A hook fails silently** → hooks swallow failures by design. Test the command
manually (paste it in a terminal). Known trap: bare binary names fail when the binary
isn't on PATH — use full paths (rtk lives at `~/.headroom/bin/rtk.exe`).

**Every Bash call feels slow** → count PreToolUse Bash hooks (settings + plugins);
PowerShell hooks cost ~1s startup each. Remove or convert to bash.

**Token usage spiked** → docs/TOKEN_AND_COST_BUDGETS.md § When usage spikes.

**Headroom proxy down** → `headroom doctor`; restart with
`wscript "%USERPROFILE%\.headroom\start-proxy.vbs"`.

**Ralph did nothing overnight** → read `.planning/ralph-handoff-*.md` first; a
preflight blocker (dirty git status, broken verification harness, missing plan) stops
the run by design. Fix the blocker, relaunch.

**Ralph claims work that doesn't exist** → the audit exists for this: `git log` is
truth. Revert with `git revert <hash>` (never reset --hard), tighten the plan's
verification commands, reduce max iterations.

**Workflow won't start** → Claude Code ≥ 2.1.154, paid plan required. Try `/workflows`
to see state; re-run with the same scriptPath.

**Install broke something** → originals are in `~/.claude/backups/gsd-kit-<stamp>/`
(and `setup-optimization-*` for the 2026-07-06 changes). Copy back, restart session.
