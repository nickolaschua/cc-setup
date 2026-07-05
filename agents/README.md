# Agents

Custom agent definitions for `~/.claude/agents/` (user scope) or `.claude/agents/`
(project scope). Frontmatter per Claude Code agents docs: `name`, `description`,
`tools`, `model`.

Six agents cover the nine roles in the original design:

| Agent | Model | Role |
|---|---|---|
| ralph | sonnet | Bounded AFK GSD executor |
| opus-supervisor | opus | Planning, review, Ralph audit, architecture |
| sonnet-implementer | sonnet | Plan execution, day-to-day implementation |
| verifier | sonnet | Fresh-context verification of claimed-done work |
| setup-auditor | sonnet | Config/plugin/cost audit (absorbs plugin-forensics + cost-sentinel) |
| obsidian-memory-curator | sonnet | Curated vault writes via templates |

Deliberately folded (to avoid overlapping agents that would bloat the agent list):
- **plugin-forensics** and **cost-sentinel** → setup-auditor agent + setup-maintenance-audit skill.
- **graphify-cartographer** → graphify-budgeted-knowledge-graph skill (graph work is a
  budget decision + one manual command, not a standing role).
