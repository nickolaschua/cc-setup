# Architecture

## Three instruction layers

1. **User-global** — `~/.claude/CLAUDE.md` (from `claude/global/CLAUDE.md.template`):
   GSD-default policy, model roles, safety gates, budgets, memory routing. < ~80 lines;
   procedures live in skills, not here.
2. **Project** — `./CLAUDE.md` (from `claude/project/CLAUDE.md.template`): purpose,
   repo map, VERIFIED commands, invariants, validation gates, Ralph constraints.
3. **Path-scoped** — `.claude/rules/*.md`: package-specific commands and invariants,
   loaded only when matching files are touched.

Precedence: project overrides global; path rules refine project. (Claude Code loads
managed → user → project → local.)

## Component map

```
GSD (/gsd:* + .planning/)          <- the spine: workflow + durable state
├── skills/   (10)                 <- callable procedures, lazy-loaded
├── agents/   (6)                  <- ralph, opus-supervisor, sonnet-implementer,
│                                     verifier, setup-auditor, obsidian-memory-curator
├── workflows/ (2)                 <- ralph-afk-gsd, setup-audit (deterministic fan-out)
├── hooks/    (5, staged)          <- deterministic guards, LLM-free, disabled by default
├── prompts/  (opus|sonnet|shared|fable) <- knowledge-transfer pack
└── memory:   .planning/ | project CLAUDE.md | rules | Claude memory | Obsidian Claude/ | graphify-out/
```

## Data flow of a substantial task

Discuss (Opus/user) → Plan (`/gsd:plan-phase`, Opus standard) → Execute
(Sonnet/sonnet-implementer or Ralph, one commit per task) → Verify (verifier agent,
evidence) → Ship (user approval for push/PR) → curated Obsidian milestone note →
graphify refresh DECISION (usually skip).

## Why it's shaped this way

- Always-loaded context is the scarcest resource → tiny CLAUDE.md, lazy skills,
  fresh-context subagents.
- Autonomy is bounded by artifacts, not trust → `.planning/` + evidence rules + audits.
- Everything expensive has a human gate → graphify, vault writes, push/deploy.
Full rationale: DESIGN_DECISIONS.md, prompts/shared/AGENTIC_PRODUCTIVITY_CONTRACT.md.
