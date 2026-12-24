<!--
Template for docs/agents/issue-tracker.md, written by kit-init.sh. Matt Pocock's skills
(/to-tickets, /implement-spec, ...) read it for every ticket operation, so this routes them
through ticket.sh. kit-init keeps lines tagged [local] or [github] for the repo's tracker,
drops the rest, and removes this comment.
-->
# Issue tracker: the agentic kit (`ticket.sh`)

[local]Tickets are markdown files in `.scratch/<slug>/issues/`, committed to the repo.
[github]Tickets are GitHub issues labelled `spec:<slug>`. `ticket.sh` keeps a gitignored copy in `.scratch/<slug>/issues/` in the same format.
Every ticket operation goes through `bash ~/.claude/scripts/ticket.sh`, never by hand: it
refuses a ticket someone else owns or whose blockers aren't done. The rules behind it
are in the kit's `docs/HOW_WE_WORK.md` (sections 2, 3 and 7).

## Conventions

- One feature per directory: `.scratch/<slug>/`. The spec is `.scratch/<slug>/spec.md`.
- Tickets use the kit's ticket template (`~/.claude/agentic-kit/templates/ticket.md`):
  `**Blocked by:**`, `**Owner:**`, `**Mode:**`, `**Risk:**`, `**Urgency:**`, `**Nature:**`,
  `**Complexity:**` and `**Status:**` lines.
[github]- Urgency, Nature and Complexity are also labels, in lowercase words (`urgency:low`, `nature:logic-bug`, `complexity:small`): change them on GitHub.
- A big build needs a READY spec first: `bash ~/.claude/scripts/ready-check.sh <slug>`.

## When a skill says "publish to the issue tracker"

Write one draft per ticket to `.scratch/<slug>/issues/NN-<title>.md`, numbered from `01`
with blockers first. Show the person the breakdown and wait for their approval.
[local]Then commit the spec and tickets and push them to the default branch: claims are pushed there, so they must exist on it.
[github]Then run `ticket.sh push <slug>`: it creates the issues, sets their blockers and replaces the drafts with the pulled copies.

## When a skill says "fetch the relevant ticket"

[local]Read the file in `.scratch/<slug>/issues/`.
[github]Run `ticket.sh pull <slug>`, then read the file in `.scratch/<slug>/issues/`.

## Working the tickets (`/implement-spec`, Ralph, people)

- **Frontier:** `ticket.sh frontier <slug> [--afk]` lists what can start now.
- **Claim:** each implementer runs `ticket.sh claim <slug> <NN> --as "<agent> (<user>)"`
  before any other work. If it's refused, the ticket is taken or blocked: pick another
  from the frontier. Never edit `Owner:` or `Status:` by hand.
- **Finish:** `ticket.sh done <slug> <NN> --as "<same name>" --note "<command>: <key output>"`.
[local]  `done` marks the ticket file and writes `.scratch/<slug>/evidence/<NN>.md` in your worktree; commit both with the work. The commit says `{type}(<slug>-<NN>): <title>`.
[github]  `done` closes the issue. The commit or PR says `Refs #<NN>`.
- **Can't finish:** `ticket.sh block <slug> <NN> --as "<same name>" --note "<why>"`, and
  stop. Hit anything on the stop list in `HOW_WE_WORK.md`: block, don't guess.
- **Subagent prompts:** always include the path `.scratch/<slug>`. The `build-gate`
  hook uses it to check the spec is READY. Without it, a worktree agent (Codex: a `worker`) is blocked.
- **Closing out:** implementers have already closed their tickets. At the end, run
  `ticket.sh frontier <slug>` to confirm nothing is left, rather than closing tickets again.
[local]- **Claims and branches:** claims land on the default branch; `done` lands on your work branch. They touch different lines, so merging the integration branch back is clean.

## Other skills (triage, wayfinder)

They aren't routed through `ticket.sh`.
[local]Follow `/setup-matt-pocock-skills`' local-markdown conventions for them.
[github]Follow `/setup-matt-pocock-skills`' GitHub conventions for them (the `gh` CLI).
