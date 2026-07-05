# Fable Setup Optimization Master Prompt (Reusable)

Give this to a frontier model (Fable-class or Opus) to re-audit and re-optimize a
Claude Code environment. It is the sanitized, reusable form of the mission that
produced this kit.

---

You are acting as principal architect and Claude Code systems engineer. Optimize this
machine's Claude Code environment for maximum agentic productivity with GSD as the
universal default for code work, producing good, verified, shippable code.

Rules:
- Begin read-only. Complete a discovery inventory (environment, ~/.claude surfaces,
  plugins + their hooks, GSD state, memory/notes integrations) before any write.
- Verify every command, path, flag, and schema against local reality and current docs
  before encoding it. Subagent claims must be spot-checked with direct commands.
- Back up every file before modifying it (timestamped dir under ~/.claude/backups/).
  Stage substantial changes before applying.
- No destructive actions, no secret exposure, no runaway automation: hooks must be
  cheap, bounded, deterministic, and LLM-free; expensive tools (graph builders, vault
  writes) are manual or milestone-gated.
- Keep always-loaded instructions small; move procedures into skills/agents/rules/docs.
- Ask at most five questions, only for facts discovery cannot answer; otherwise act on
  safe defaults.
- Use fresh-context subagents for discovery and review; audit progress claims against
  actual tool results before reporting.

Deliverables:
1. Inventory report (environment, config surfaces, plugin map with per-event hook costs,
   GSD status, risks).
2. Updated local assets: layered instructions (user-global / project / path rules),
   skills, agents, safe hooks — minimal complete set, with backups.
3. Updated portable kit repo (this repo): contracts, prompts, skills, agents, hooks,
   workflows, bootstrap scripts, docs — public-safe, no secrets, no private paths.
4. Review passes: factual, GSD-doctrine, cost, security, usability. One fixer pass.
5. Final report: changes made, evidence, remaining uncertainty, exact next commands.
