# Changelog

## 1.1.0 — 2026-07-06

- INSTRUCTIONS.md: agent-facing autonomous setup runbook with phase gates.
- Codex integration (opt-in): plugin routing contract, `gsd-codex-executor` skill
  (Claude plans/verifies/commits; Codex writes diffs only when explicitly invoked).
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
