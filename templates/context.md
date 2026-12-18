<!--
Context pack for one spec (cc-setup v2). It holds everything a fresh agent
needs that the code alone can't tell it.
Lines marked [full] are only required at the full gate level.
Rule: don't restate what the code says. The graph covers that.
-->

# Context: <feature slug>

## Verified Commands
Each command must have actually been run, with the output that proved it worked.

| Purpose | Command | Proof (trimmed output) | Checked at commit |
|---|---|---|---|
| install | | | |
| test | | | |
| typecheck / lint | | | |
| run app | | | |

## Code Map
From graphify. It's code-only and rebuilt by a git hook, so it's always current.
Name code as `path` or `path::Symbol` so ready-check can verify it exists.
- Graph built from commit: <sha> (compare with `git rev-parse HEAD`)
- Areas this spec touches: <communities / god nodes from GRAPH_REPORT.md>
- How to query: `graphify query "<question>" --budget 2000`

## Glossary and ADRs  [full]
- `GLOSSARY.md` terms used in this spec: …
- ADRs that constrain this area: `docs/adr/NNNN-*.md`

## No-touch Zones  [full]
Paths agents must not change without stopping to ask: contracts, hotspot files, generated code, …

## Comprehension Memo  [full, existing codebases]
Short claims about how the relevant code works today, each citing a file.
- <claim> — `<path/to/file.ts>::<Symbol>`
