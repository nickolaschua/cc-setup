# Obsidian templates

Templates for the curated `Claude/` folder in the owner's vault. Policy:
`prompts/shared/OBSIDIAN_MEMORY_CONTRACT.md`; write mechanics:
`skills/claude-obsidian-project-memory/`.

Structure created in the vault (by install.sh with approval, or on first curated write):

```
Claude/
  Index.md
  Projects/<project>/{Index.md, Decisions/, Milestones/, Ralph Runs/}
  Cross Project/{Reusable Lessons.md, Claude Code Setup.md}
```

The vault path is machine-specific: set `OBSIDIAN_VAULT` in `~/.claude/gsd-kit.env`
(default `~/Documents/Obsidian Vault`). The separate `claude-obsidian` wiki project
(Desktop clone) is an independent experiment and is NOT part of this flow.
