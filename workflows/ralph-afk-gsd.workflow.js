export const meta = {
  name: 'ralph-afk-gsd',
  description: 'Bounded AFK execution of a GSD plan: preflight, iterate tasks with verification, audited handoff',
  whenToUse: 'User is going AFK and wants a GSD plan executed autonomously with code-with-local-commits permission',
  phases: [
    { title: 'Preflight', detail: 'git status, plan exists, verification harness works' },
    { title: 'Execute', detail: 'one agent per iteration: task, verify, commit, STATE.md' },
    { title: 'Audit', detail: 'fresh-context verification of claims vs git/tests' },
    { title: 'Handoff', detail: 'write .planning/ralph-handoff + summary' },
  ],
}

// args: { planPath: string, maxIterations?: number, date?: string }
const PLAN = args?.planPath
const MAX = args?.maxIterations ?? 10
const DATE = args?.date ?? 'today'
if (!PLAN) throw new Error('args.planPath is required (a .planning/.../PLAN.md)')

phase('Preflight')
const preflight = await agent(
  `Ralph preflight per RALPH_AFK_CONTRACT. Read-only. Check and report:
1) git status --porcelain (must have no uncommitted changes that plan execution could clobber) and current branch.
2) ${PLAN} exists; extract objective, acceptance criteria, task list, per-task verification commands.
3) .planning/STATE.md exists and is consistent with the plan.
4) Run each verification command ONCE to prove the harness works; capture exact output.
Return JSON only.`,
  {
    schema: {
      type: 'object',
      properties: {
        ok: { type: 'boolean' },
        branch: { type: 'string' },
        blockers: { type: 'array', items: { type: 'string' } },
        tasks: { type: 'array', items: { type: 'object', properties: {
          id: { type: 'string' }, description: { type: 'string' }, verify: { type: 'string' } },
          required: ['id', 'description'] } },
      },
      required: ['ok', 'blockers', 'tasks'],
    },
  }
)
if (!preflight || !preflight.ok) {
  return { outcome: 'BLOCKED-AT-PREFLIGHT', blockers: preflight?.blockers ?? ['preflight agent failed'] }
}

phase('Execute')
const results = []
let blocked = 0
for (let i = 0; i < Math.min(MAX, preflight.tasks.length + 2); i++) {
  const r = await agent(
    `You are one Ralph iteration (iteration ${i + 1}/${MAX}) executing ${PLAN}.
Permission: code-with-local-commits. Forbidden: push, deploy, destructive git, test weakening, scope expansion, secret printing.
Protocol: re-read .planning/STATE.md; take the next incomplete unblocked task; implement the smallest change; run that task's verification command; on pass commit '{type}({phase}-{plan}): {task}' and append a one-line evidence entry to STATE.md; on fail record the exact error in STATE.md, attempt ONE root-cause fix, else mark the task blocked.
Return JSON only: { done: bool (whole plan complete), taskId, status: 'passed'|'blocked'|'no-tasks-left', evidence: 'command -> key output', commit: 'hash or empty' }.`,
    {
      phase: 'Execute',
      label: `iteration:${i + 1}`,
      schema: {
        type: 'object',
        properties: {
          done: { type: 'boolean' }, taskId: { type: 'string' },
          status: { type: 'string' }, evidence: { type: 'string' }, commit: { type: 'string' },
        },
        required: ['done', 'status'],
      },
    }
  )
  if (!r) { blocked++; continue }
  results.push(r)
  log(`iter ${i + 1}: ${r.taskId ?? '-'} ${r.status}`)
  if (r.done || r.status === 'no-tasks-left') break
  if (r.status === 'blocked') blocked++
  if (blocked >= 3) { log('3 blocked iterations — stopping run'); break }
}

phase('Audit')
const audit = await agent(
  `Fresh-context Ralph audit per OPUS_RALPH_SUPERVISOR_PROMPT (post-run). Read-only plus running tests.
Claims: ${JSON.stringify(results)}.
Verify independently: (1) claimed commits exist in git log with plausible diffs; (2) re-run the plan's verification commands NOW and capture output; (3) STATE.md updated coherently.
Return JSON only: { verdict: 'ACCEPT'|'PARTIAL'|'REVERT', findings: string[], evidence: string }.`,
  {
    schema: {
      type: 'object',
      properties: {
        verdict: { type: 'string' },
        findings: { type: 'array', items: { type: 'string' } },
        evidence: { type: 'string' },
      },
      required: ['verdict', 'findings'],
    },
  }
)

phase('Handoff')
await agent(
  `Write .planning/ralph-handoff-${DATE}.md using the 10-point format from RALPH_AFK_CONTRACT
(outcome, files changed, commands+outputs, verified commits only, risks, blockers, next action,
GSD artifacts, obsidian note path or 'not written', budget consumed).
Inputs: iterations=${JSON.stringify(results)}; audit=${JSON.stringify(audit)}.
List ONLY commits the audit confirmed. Then, if the run produced verified results, also write the
Obsidian 'Ralph Runs' note per the claude-obsidian-project-memory skill (template-gated, Claude/ folder only).
Return the handoff file path.`
)

return { outcome: audit?.verdict ?? 'UNKNOWN', iterations: results.length, findings: audit?.findings ?? [] }
