# Charter: <project / hackathon>
<!--
Team mode. Owned by the lead; agents read it but never edit it.
It is the single place for how much autonomy agents get in this repo.
-->

**Lead:** <git user.name>   **Team:** <names>   **Gate default:** lite | full

## Risk tiers
| Tier | What counts | Review |
|---|---|---|
| high | contracts, auth, payments, data deletion, migrations | verifier + second reviewer + lead |
| low | everything else | verifier + one human |

## Protected paths
Enforced by `CODEOWNERS` and branch protection, not by this text.
- <contracts path>, <config>, <routes/registry files>

## What may run unattended (AFK)
- Tickets marked `Mode: AFK` on a READY spec, once the contracts are on main.
- No Ralph or background loops until the skeleton runs end to end.

## Stop conditions
- More than 4 open PRs per person waiting for review: stop starting new work and review.
- Two tickets blocked on the same question: re-grill the spec before building more.
- Main is red: fix it before merging anything else.

## Cadence
- Merge small PRs to main every 30–60 minutes and rebase often.
- Contracts change only through the lead, announced to the whole team.
