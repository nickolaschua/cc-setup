# Path-scoped rules (.claude/rules/*.md)

Rules files load when Claude works with files in matching paths — cheaper than putting
everything in CLAUDE.md. Keep each rule file short and specific to its scope.

Use for: package-specific commands, local invariants, domain conventions,
generated-file warnings, folder-specific validation.

Do NOT duplicate global policy (GSD routing, safety gates) here — that lives in the
global/project CLAUDE.md.

See `examples/` for patterns. Verify the current frontmatter/scoping syntax against
https://code.claude.com/docs/en/memory before authoring new rules (mechanism confirmed
present in Claude Code 2.1.x; syntax may evolve).
