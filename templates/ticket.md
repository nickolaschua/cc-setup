<!--
Ticket template for cc-setup v2. It is Matt Pocock's /to-tickets local format
plus the v2 fields: Owner, Mode, Risk, and the classification: Urgency, Nature, Complexity.
Save as .scratch/<slug>/issues/NN-<slug>.md, numbered in dependency order.
Claim with ticket.sh claim <slug> <NN>. With TRACKER: github, write tickets here as drafts, then ticket.sh push <slug> turns them into issues.
-->

# <NN>: <Ticket title>

**What to build:** the end-to-end behaviour this ticket makes work, from the
user's point of view. A narrow but complete vertical slice (schema → API → UI →
tests) that can be demoed on its own and fits in one fresh context window.

**Blocked by:** <NN, NN> or "None (can start immediately)"

**Owner:** unclaimed

**Mode:** AFK            <!-- [full] AFK = safe to run unattended · HITL = needs a human -->

**Risk:** low            <!-- [full] low | high: high gets a cold read and, in team mode, two reviewers -->

**Urgency:** 3          <!-- 1 (most urgent) to 5 (can wait) -->

**Nature:** logic-bug   <!-- the direction to tackle it from: math-error | wrong-assumption | misconception | unrealistic | logic-bug | data-issue | missing-feature | other -->

**Complexity:** 4       <!-- how deep it goes: 1 (a fundamental assumption, changes across many layers) to 5 (a superficial, local fix) -->

**Status:** ready-for-agent

- [ ] Acceptance criterion 1
- [ ] Acceptance criterion 2
