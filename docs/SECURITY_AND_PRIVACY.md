# Security and Privacy

## Secrets policy
- Never print, log, or commit: API keys, OAuth tokens, .env values, SSH keys,
  bearer tokens. Redact in all reports (`sk-ant-***`).
- `~/.claude/.credentials.json` is Claude Code's managed OAuth store — never copy it
  anywhere, never include `~/.claude` wholesale in any repo or backup that leaves the
  machine.
- Machine-local hooks that embed endpoint tokens (e.g. personal notification workers)
  stay in local settings only; the portable repo carries no notification hooks.
- `tests/test-no-secrets.sh` gates the repo; run before every push.

## Obsidian privacy
- Reads/writes confined to `<vault>/Claude/`. The wider vault is personal — no
  indexing, ingestion, or search outside `Claude/` without explicit per-operation
  permission. Notes never include secrets or private absolute paths.

## Trust boundaries
- MCP servers: only user-approved ones (headroom, context7, exa, playwright, tokensave).
  New MCP = new trust decision; check what it can read and where it sends data.
- Plugins: hooks run arbitrary code on your machine — read a plugin's hooks/ dir before
  enabling. Prefer official marketplace; pin/re-audit after updates (setup audit).
- Hook safety: deterministic, LLM-free, timeout-bounded, no network calls in
  kit-provided hooks (local notify hooks are the owner's accepted exception).

## Public repo sanitation checklist (before pushing this kit anywhere)
1. `bash tests/test-no-secrets.sh` → clean.
2. `git log -p | grep -iE 'sk-ant|ghp_|Bearer'` → nothing (history matters too).
3. No `~/.claude/settings.json`, `.credentials.json`, history/session files committed.
4. .gitignore intact (local/, *.env, logs).
5. Private project names/paths reviewed in docs and examples.
