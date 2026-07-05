# Design Decisions

Format: decision · rationale · evidence · alternatives · portability · maintenance.

## D1. GSD as universal default, encoded in global CLAUDE.md (not a hook)
- **Rationale:** a CLAUDE.md policy costs ~0 marginal tokens per prompt; a
  UserPromptSubmit router hook costs a process spawn every prompt.
- **Evidence:** GSD already installed (21 commands); 3 projects shipped/progressed with it.
- **Alternatives:** prompt-router hook (staged in hooks/, disabled); forcing GSD for
  everything (rejected — non-code questions don't need artifacts).
- **Maintenance:** re-check after GSD updates (`npx @opengsd/gsd-core@latest`).

## D2. Opus plans/reviews, Sonnet implements, Haiku only mechanical
- **Rationale:** matches model economics; `opusplan` automates the split in plan mode.
- **Evidence:** model-config docs (aliases incl. opusplan); agent frontmatter supports
  per-agent `model:`.
- **Alternatives:** one model for everything (wastes Opus or under-plans with Sonnet).
- **Portability:** agent files carry the routing; no env var needed. The old global
  `CLAUDE_CODE_SUBAGENT_MODEL=haiku` was REMOVED because it forced every subagent to
  haiku and broke role routing.

## D3. everything-claude-code disabled; ideas absorbed, files not vendored
- **Rationale:** ~90 always-listed skill descriptions + ~20 hooks per turn was the
  single largest context/latency load; its used surface (verification loop, reviewers,
  session resume) is covered by GSD + built-ins (/code-review, /security-review,
  /verify) + superpowers.
- **Evidence:** plugin forensics 2026-07-06; hooks confirmed LLM-free but numerous.
- **Alternatives:** keep-and-route (still pays full context cost); vendor files
  (duplicate maintenance for redundant content).
- **Rollback:** one settings.json toggle.

## D4. superpowers kept, subordinated to GSD
- **Rationale:** its process skills are genuinely good and map 1:1 into GSD phases;
  conflict resolved by hierarchy (GSD owns workflow, superpowers skills are tools).
- **Alternatives:** disable (loses TDD/debugging discipline); let both compete (context
  churn and doctrine fights).

## D5. Graphify manual + milestone-gated with an optional blocking guard
- **Rationale:** owner mandate; full builds are the expensive path, queries are cheap.
- **Evidence:** graphify is a 712-line personal skill, currently wired to NO hooks —
  policy prevents regression rather than fixing breakage.

## D6. Obsidian = curated Claude/ folder in the real vault, filesystem writes
- **Rationale:** owner wants an organised vault, not a dump; template + milestone
  gates enforce that. Filesystem transport = zero new dependencies.
- **Alternatives:** claude-obsidian wiki system (powerful but heavier; kept as separate
  experiment); Obsidian MCP/CLI (not installed; unnecessary for curated writes).

## D7. Hooks: minimal, bash, staged-off by default
- **Rationale:** PowerShell startup ~1s makes per-tool PS hooks expensive; Claude Code
  permissions already gate dangerous commands; warn-first beats block-first.
- **Evidence:** the broken `rtk hook claude` (bare name, binary off PATH) failed
  silently on every Bash call for days — hooks must be few and testable.

## D8. Ralph = agent + contract + workflow, completion gated on evidence
- **Rationale:** string-matched completion promises get gamed; verification commands
  don't. Budget caps (iterations, blocked-count) bound the worst case.
- **Evidence:** Ralph-loop ecosystem practices (max-iterations as primary safety).

## D9. Repo is canonical; ~/.claude is an install target
- **Rationale:** reproducibility ("point another computer at it"); edits happen in the
  repo, installs are re-runnable with backups.

## D10. Six agents instead of nine
- plugin-forensics + cost-sentinel → setup-auditor; graphify-cartographer → skill.
  Overlapping standing roles bloat the agent list each session for no capability gain.
