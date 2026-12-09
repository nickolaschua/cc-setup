export const meta = {
  name: 'ralph',
  description: 'Bounded AFK build of a READY spec: preflight, one ticket per iteration with TDD, independent audit, evidence-only handoff',
  whenToUse: 'A spec in .scratch/<slug>/ has passed the readiness gate and the person wants its AFK tickets built while they are away',
  phases: [
    { title: 'Preflight', detail: 'ready-check, clean tree, test command works' },
    { title: 'Build', detail: 'one fresh agent per ticket: TDD, verify, commit' },
    { title: 'Audit', detail: 'independent verifier re-runs checks against the tickets' },
    { title: 'Handoff', detail: 'write .scratch/<slug>/handoff-<date>.md' },
  ],
}

// args: { slug: string, maxIterations?: number, date?: string }
// The build-gate hook reads args.slug and blocks this workflow unless the spec is READY.
const SLUG = args?.slug
const MAX = args?.maxIterations ?? 10
const DATE = args?.date ?? new Date().toISOString().slice(0, 10)
if (!SLUG) throw new Error('args.slug is required (the .scratch/<slug> spec to build)')
const RALPH = 'Read ~/.claude/agents/ralph.md and follow it exactly (ignore its frontmatter).'

phase('Preflight')
const pre = await agent(
  `Ralph preflight for spec "${SLUG}". ${RALPH} Do ONLY its Preflight section. Do not build anything.
Return JSON: ok (all preflight checks passed), branch, blockers (exact failures), frontier (ticket numbers that are buildable now, risky first).`,
  {
    phase: 'Preflight',
    schema: {
      type: 'object',
      properties: {
        ok: { type: 'boolean' }, branch: { type: 'string' },
        blockers: { type: 'array', items: { type: 'string' } },
        frontier: { type: 'array', items: { type: 'string' } },
      },
      required: ['ok', 'blockers', 'frontier'],
    },
  }
)
if (!pre?.ok) return { outcome: 'BLOCKED-AT-PREFLIGHT', blockers: pre?.blockers ?? ['preflight agent failed'] }

phase('Build')
const results = []
let blocked = 0
for (let i = 1; i <= MAX; i++) {
  const r = await agent(
    `Ralph iteration ${i}/${MAX} for spec "${SLUG}". ${RALPH} Build exactly ONE ticket from the frontier, then stop.
The tickets and .scratch/${SLUG}/progress.md are the only trusted memory.
Return JSON: ticket (NN or empty), status ('done' | 'blocked' | 'frontier-empty'), evidence ('command -> key output'), commit (hash or empty), decisions (strings logged this iteration).`,
    {
      phase: 'Build',
      label: `ticket:${i}`,
      schema: {
        type: 'object',
        properties: {
          ticket: { type: 'string' }, status: { type: 'string' }, evidence: { type: 'string' },
          commit: { type: 'string' }, decisions: { type: 'array', items: { type: 'string' } },
        },
        required: ['status'],
      },
    }
  )
  if (!r) { blocked++; continue }
  results.push(r)
  log(`iteration ${i}: ${r.ticket || '-'} ${r.status}`)
  if (r.status === 'frontier-empty') break
  if (r.status === 'blocked' && ++blocked >= 3) { log('3 blocked tickets, stopping'); break }
}

phase('Audit')
const audit = await agent(
  `You are the verifier for a Ralph run on spec "${SLUG}". Read ~/.claude/agents/verifier.md and follow it (ignore its frontmatter).
You did not write this code. Claims: ${JSON.stringify(results)}.
Check each claimed ticket against its acceptance criteria in .scratch/${SLUG}/issues/: the commits exist, test changes were read first, the verification commands pass when re-run now.
Return JSON: verdict ('ACCEPT' | 'PARTIAL' | 'REJECT'), verifiedCommits (hashes), findings (strings).`,
  {
    phase: 'Audit',
    schema: {
      type: 'object',
      properties: {
        verdict: { type: 'string' },
        verifiedCommits: { type: 'array', items: { type: 'string' } },
        findings: { type: 'array', items: { type: 'string' } },
      },
      required: ['verdict', 'findings'],
    },
  }
)

phase('Handoff')
await agent(
  `Write .scratch/${SLUG}/handoff-${DATE}.md per the Handoff section of ~/.claude/agents/ralph.md.
Inputs: iterations=${JSON.stringify(results)}; audit=${JSON.stringify(audit)}.
List ONLY commits the audit verified. Include the decisions log. Return the file path.`,
  { phase: 'Handoff' }
)

return { outcome: audit?.verdict ?? 'UNKNOWN', tickets: results.length, findings: audit?.findings ?? [] }
