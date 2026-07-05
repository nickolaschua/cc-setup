# Security

This kit is configuration + prompts + shell scripts; it installs nothing globally and
runs no network services. Security posture:

- No secrets are stored or required by the kit. `tests/test-no-secrets.sh` guards the
  repo; run it before pushing.
- Hooks provided are deterministic, LLM-free, and make no network calls.
- `bootstrap/install.sh` defaults to dry-run, backs up anything it replaces, and asks
  before touching CLAUDE.md, settings, or the Obsidian vault.
- Trust boundaries and the public-repo sanitation checklist:
  `docs/SECURITY_AND_PRIVACY.md`.

Report issues by opening a GitHub issue (no sensitive details — this is personal
tooling, not a service).
