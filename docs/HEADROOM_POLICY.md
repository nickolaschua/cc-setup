# Headroom Policy

Canonical: `skills/headroom-token-hygiene/SKILL.md`.

Summary: Headroom is a transparent token-saving proxy (compression + cache) with an
MCP server (compress/retrieve/stats), autostarted on this machine via
`~/.headroom/start-proxy.vbs` on port 8787 and wired through `ANTHROPIC_BASE_URL`.
RTK ships with it (`~/.headroom/bin/rtk.exe`) filtering Bash output via a PreToolUse
hook (FULL PATH required — the bin dir is not on PATH).

Rules: one proxy + one CLI filter, never double-wrap; exact error lines are sacred —
bypass filtering when debugging (`rtk proxy <cmd>`); any headroom feature writing to
CLAUDE.md/memory is review-gated; health = `headroom doctor` + `rtk gain`.

New-machine setup is optional: the kit works without headroom; install it per its own
docs, then verify with `headroom doctor` before adding the rtk hook.
