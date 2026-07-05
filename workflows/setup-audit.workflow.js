export const meta = {
  name: 'setup-audit',
  description: 'Parallel read-only audit of the Claude Code environment: instructions, hooks, plugins, budgets, secrets',
  whenToUse: 'Monthly, after plugin or Claude Code updates, or when the setup feels slow/expensive',
  phases: [
    { title: 'Audit', detail: 'four parallel read-only auditors' },
    { title: 'Synthesize', detail: 'merge findings, rank, propose fixes' },
  ],
}

phase('Audit')
const FINDINGS = {
  type: 'object',
  properties: {
    area: { type: 'string' },
    ok: { type: 'array', items: { type: 'string' } },
    findings: { type: 'array', items: { type: 'object', properties: {
      severity: { type: 'string' }, issue: { type: 'string' }, fix: { type: 'string' }, rollback: { type: 'string' } },
      required: ['severity', 'issue', 'fix'] } },
  },
  required: ['area', 'findings'],
}

const areas = [
  { key: 'instructions', prompt: 'READ-ONLY audit of instruction load: line counts of ~/.claude/CLAUDE.md and anything it @imports, plus project CLAUDE.md if present. Flag files over budget (~80 global / ~200 project), dangling @imports, procedures that belong in skills.' },
  { key: 'hooks', prompt: 'READ-ONLY audit of hooks: parse ~/.claude/settings.json hooks and each enabled plugin\'s hooks/hooks.json (plugin cache under ~/.claude/plugins/cache). For every hook: event, matcher, command. Flag LLM-calling hooks (forbidden), PowerShell on high-frequency events, commands whose binaries do not resolve (dry-test each once), missing timeouts.' },
  { key: 'plugins', prompt: 'READ-ONLY audit of plugins: enabledPlugins in ~/.claude/settings.json vs ~/.claude/plugins/cache versions; per plugin count SessionStart/PreToolUse/PostToolUse/Stop hook registrations and always-loaded skill descriptions; estimate per-session context cost; flag unused or drifted plugins.' },
  { key: 'budgets-secrets', prompt: 'READ-ONLY audit of budgets and secrets: confirm no hook config anywhere references graphify; confirm headroom proxy health (headroom doctor) and rtk full-path hook works ("%USERPROFILE%\\.headroom\\bin\\rtk.exe" hook check "git status"); grep ~/.claude config/skill/hook files for token-shaped strings (sk-, Bearer, ghp_, eyJ) reporting LOCATIONS ONLY never values; confirm recent config changes have backups in ~/.claude/backups.' },
]

const results = await parallel(areas.map(a => () =>
  agent(`${a.prompt}\nReturn JSON only matching the schema. area="${a.key}".`, { schema: FINDINGS, label: `audit:${a.key}`, phase: 'Audit' })
))

phase('Synthesize')
const merged = results.filter(Boolean)
const report = await agent(
  `Merge these audit results into a single report: ${JSON.stringify(merged)}.
Rank findings by severity (broken > security > cost > latency > hygiene). For each: exact fix command/edit + rollback.
One line per OK area. End with the 3 highest-value actions. Return the report as markdown text.`
)
return report
