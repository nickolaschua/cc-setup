---
name: setup-maintenance-audit
description: Use monthly, after installing/updating any plugin, after Claude Code major updates, or when the setup feels slow/expensive/broken - audits config surfaces, hook costs, plugin drift, GSD availability, and secret hygiene. Trigger words - audit setup, check my config, something feels off, token usage spiked, plugin forensics, cost review.
---

# Setup Maintenance Audit

Read-only first; propose fixes with backups. This skill absorbs the plugin-forensics
and cost-sentinel roles.

## Checklist

1. **Instruction load**: `~/.claude/CLAUDE.md` still < ~80 lines? Project CLAUDE.md
   < ~200? Any `@import` pointing at a missing file? Procedures creeping into
   always-loaded files → move to skills.
2. **Hooks** (`~/.claude/settings.json` + each enabled plugin's `hooks/hooks.json`):
   - Any hook calling an LLM? → remove/flag (forbidden).
   - Any PowerShell hook on a high-frequency event (PreToolUse/PostToolUse on
     Bash/Edit)? → ~1s startup each; flag latency.
   - Any hook referencing a missing binary? (History: `rtk hook claude` failed silently
     for days because `~/.headroom/bin` isn't on PATH. Test each hook command once.)
   - Every hook has a timeout? Failures visible somewhere?
3. **Plugins**: `claude plugin list` (or read settings enabledPlugins + plugin cache).
   For each: version drift vs marketplace, hook count by event, always-loaded skill
   descriptions. Update `PLUGIN_ROUTING_CONTRACT.md` table. Anything unused for a
   month → propose disabling.
4. **GSD**: `/gsd:help` works? `~/.claude/commands/gsd/` and `~/.claude/get-shit-done/`
   intact? Installer updates pending (open-gsd/gsd-core)?
5. **Token layers**: headroom doctor green; RTK hook full-path correct; savings accruing
   (`rtk gain`, headroom stats).
6. **Budget compliance**: graphify not wired to any hook; Obsidian writes only under
   `Claude/`; Ralph artifacts (handoffs) match actual git history.
7. **Secrets**: no tokens/keys in CLAUDE.md, skills, hooks scripts (the notify-*.ps1
   bearer token is known/accepted locally — must never enter a shareable repo);
   `.credentials.json` never copied anywhere.
8. **Backups**: `~/.claude/backups/` exists and recent config changes have backups.

## Output

A short report: OK items in one line each; findings ranked; for each finding the exact
fix command/edit and its rollback. Apply fixes only after showing the plan.
