# Obsidian Memory Model

Canonical: `prompts/shared/OBSIDIAN_MEMORY_CONTRACT.md` (boundaries, structure, gates);
mechanics: `skills/claude-obsidian-project-memory/SKILL.md`; templates:
`obsidian/templates/`.

Summary: the vault is the owner's curated second brain. Claude contributes only under
`Claude/`, only via templates, only after verification, only for durable events
(decisions, milestones, Ralph runs, reusable lessons). Everything operational lives in
`.planning/`; everything machine-facing lives in Claude's own memory dir.

The `claude-obsidian` wiki project (separate Desktop clone, AgriciDaniel/claude-obsidian)
is a heavier LLM-wiki system with 16 skills (ingest/query/lint/modes). It remains a
standalone experiment: open THAT folder as its own Claude project to use it. It is
deliberately not part of the daily flow — two write systems on one vault would fight
the curation policy.
