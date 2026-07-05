# Fable Knowledge Transfer — What Fable Learned Building This Setup

Written by Claude Fable 5, 2026-07-06, for Opus, Sonnet, Ralph, and future agents.
This is the judgment layer the contracts can't fully encode.

## Facts about THIS environment (verified 2026-07-06)

- Windows 11, PowerShell primary; hooks that spawn PowerShell cost ~1s startup each —
  never attach one to a high-frequency event (PreToolUse on Bash/Edit).
- Claude Code 2.1.201: workflows, custom agents, path rules, plugin system all available.
- GSD lives in `~/.claude/commands/gsd/` + `~/.claude/get-shit-done/`. It is filesystem-
  installed with no version pin — re-running the open-gsd installer updates it; audit
  after updates.
- Headroom proxy (port 8787, VBS autostart) + RTK (`~/.headroom/bin/rtk.exe`, NOT on
  PATH — always call by full path) already handle token hygiene transparently. Don't
  add more compression layers on top.
- The user runs Claude exclusively from the terminal. Notifications go through their
  claude-notify Cloudflare worker, gated by `/afk` (the `~/.claude/afk-mode` file).
- everything-claude-code was disabled 2026-07-06 (context cost: ~90 always-listed skills,
  ~20 hooks/turn). Its valuable ideas live on in the gsd-kit skills. One-line re-enable
  in settings.json if ever missed.

## Judgment lessons (the important part)

1. **Subagent reports lie confidently.** A Haiku subagent reported "CRITICAL: LLM call on
   every tool use" about a hook that was a local Python logger, and "rtk not installed"
   when the binary existed off-PATH. Verify any load-bearing subagent claim with one
   direct command before acting on it. This single habit prevents most bad config changes.
2. **The biggest token costs are structural, not behavioral.** Always-loaded skill
   descriptions, SessionStart injections, and per-tool hooks dominate; individual verbose
   answers don't. Optimize the platform (what loads every session), not the prose.
3. **Framework conflicts are real.** superpowers demands "invoke a skill before ANY
   response"; ponytail demands minimal everything; GSD demands artifacts and phases.
   The resolution that works: GSD owns the WORKFLOW, ponytail owns the DIFF SIZE,
   superpowers skills are TOOLS inside GSD phases. Encode hierarchy, don't ban tools.
4. **Evidence-first reporting is the highest-leverage instruction.** Anthropic's own
   Fable guidance: "Audit progress claims against actual tool results" nearly eliminates
   fabricated status. Put it in every agent prompt, every handoff format.
5. **Ralph safety is about completion conditions.** A string-matched completion promise
   gets gamed; a verification command doesn't. Always gate loops on runnable checks plus
   max-iterations, never on the model saying it's done.
6. **Don't write to the user's vault casually.** The owner explicitly wants Obsidian
   curated. Template-gated, milestone-gated writes into `Claude/` only.
7. **Backups before config writes, staging for big changes** — and the backup dir
   (`~/.claude/backups/setup-optimization-*`) already has precedent; follow it.
8. **Prefer editing the canonical repo over editing installed copies.** This kit is the
   source of truth; `~/.claude/` is an install target. Fix things in the repo, re-install.

## How to update this system over time

- New plugin? Run plugin forensics first (hooks.json, SessionStart/PreToolUse counts),
  record in PLUGIN_ROUTING_CONTRACT.md, then enable.
- New machine? `bootstrap/check.sh` → `install.sh --dry-run` → `install.sh` → `verify.sh`.
- Doc rot? Every volatile fact here is dated. Re-verify anything older than a few months
  with the setup-maintenance-audit skill before relying on it.
