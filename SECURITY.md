# Security

This kit is configuration, prompts and shell scripts. It runs no services.

- **No secrets.** The kit stores and requires none. `tests/test-no-secrets.sh` guards the repo.
- **Hooks** are deterministic, LLM-free bash that makes no network calls.
  `build-gate` reads only local files and git.
- **Installer:**
  - `bootstrap/install.sh` defaults to a dry run and backs up anything it replaces.
  - It asks before touching `CLAUDE.md` or `settings.json`.
  - It installs third-party pieces at pinned versions only: Matt Pocock's skills (a git
    tag) and graphify (a PyPI version).
- **Agent limits:** agents never push code, deploy or merge. `ticket.sh` pushes only a
  one-line ticket claim, or posts claim/done comments on GitHub issues. Ralph launchers refuse to run with
  `--dangerously-skip-permissions` unless `dangerous-command-guard` is registered.

Report issues by opening a GitHub issue, without sensitive details.
