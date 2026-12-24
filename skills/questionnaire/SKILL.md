---
name: questionnaire
description: Turn a folder of problem notes (.md files) into a one-file HTML questionnaire the team answers, then turn the saved answers into tickets. Each card shows the problem, how the app does it today, and three options with mockups. Use it when someone points at a folder of problem notes and says "questionnaire", "/questionnaire <folder>", "ask the team", or hands back saved answers ("here are the answers", an answers .json). Not for a single bug (just fix it) or a new feature idea (use readiness-gate).
---

# Questionnaire

The person finds problems and writes one note per problem. This skill asks the team what
to do about each, and only what they agree on becomes a ticket. It replaces the grill of
the readiness gate; the rest of the gate still runs.

Everything goes in `.scratch/<slug>/questionnaire/`. `questionnaire.sh` does the mechanical
half: it checks the cards, builds the page, merges answers and marks notes.

## A. Notes to questionnaire

1. **Set up.** Pick a kebab-case `<slug>`. List the `.md` files in the folder. Skip any
   note with a `> Ticketed:` line: it's done. More than about 15 notes: do the first 15
   and tell the person, because a long questionnaire doesn't get answered.
2. **Study each problem in the code** before writing anything. One Explore subagent per
   note, at most 4 at a time, each returning: what the note means, where the code is
   (files), how it works today, and what else depends on it. Try
   `graphify query "<q>" --budget 2000` first. If a note is too vague to find in the code,
   ask the person about that note; don't guess.
3. **Write `data.json`**, one card per note:
   ```json
   {"title": "…", "commit": "<git rev-parse HEAD>", "problems": [{
     "id": "P-01", "title": "…", "note": "notes/cards.md", "nature": "misconception",
     "ui": true, "summary": "one sentence, from the user's side",
     "details": "the facts, with blank lines between paragraphs", "where": "Deals › Inputs",
     "files": ["src/cards.ts"], "related": ["P-04"],
     "today": {"text": "how it works now", "pics": [{"label": "Live app", "src": "img/p01-today.png"}]},
     "options": [{"key": "A", "name": "…", "sentence": "what changes",
       "effect": "what it does to the rest of the app", "complexity": "Small",
       "size": "S · about a day", "layer": "Web", "html": "<div style=…>mockup</div>"}],
     "recommended": "A", "why": "one line"}]}
   ```
   - **Options:** three that really differ (for example a local patch, a fix at the cause,
     and a rethink), not one idea in three wordings. `complexity` is one of the ticket template's words,
     Fundamental to Superficial. `nature` is one of its values too.
   - **`related`:** problems whose choices could cancel or conflict with this one.
   - **`ui: true`** when the person would see the change. Then today and every option
     need a picture.
4. **Pictures.**
   - *Today:* if the app runs, start it and screenshot the screen into the questionnaire's img folder (the `run`
     skill or any browser tool). If it can't run, sketch today as `today.html`. Say which
     you did.
   - *Options:* always mockups, as `html`: plain HTML with inline CSS, no scripts, no
     links. Copy the app's real colours, labels and layout from the code so the mockup
     looks like the app with the change made. The page labels each one "Mockup".
5. **Build:** `bash ~/.claude/scripts/questionnaire.sh build <slug>`. Fix every FAIL it
   lists and re-run. Open the page once and look at it before handing it over.
6. **Hand over** `questionnaire.html`. Tell the person: the team picks an option per
   problem, sets Urgency, presses **Save answers**, and the saved files come back to you.

## B. Answers to tickets

1. Put each saved file in `.scratch/<slug>/questionnaire/answers/` (pasted text: save it
   as `<name>.json`). Run `bash ~/.claude/scripts/questionnaire.sh answers <slug>` and read
   `decisions.md`.
2. Report every section, then act only on **Decided**:
   - **Disagreement:** show who chose what and ask the person to settle it. No ticket.
   - **None of these:** write new options from the comments and ask again. No ticket.
   - **Not a problem / Later / Unanswered:** no ticket.
   - A **STALE** line means the code changed since the cards were written: re-read it.
   - A **Related** line: check the two choices fit together. If they don't, ask.
3. **Run the readiness gate** (`readiness-gate` skill) on the Decided problems, starting
   at its step 2: the decisions are the grill. The spec's Solution is the chosen options.
   For each ticket:
   - Urgency, Nature and Complexity come from `decisions.md`, as words. If Urgency says
     "not given", ask the person.
   - Add `**Source:** <note path> (P-NN, option X)` under the classification.
   - One decision can need several tickets. Slice as the gate says.
   - Acceptance criteria describe the chosen option, not the mockup's pixels.
   The gate's approval step, cold reads and `ready-check.sh` are not skipped.
4. **Mark the notes** once the tickets exist (after `ticket.sh push` on GitHub):
   `bash ~/.claude/scripts/questionnaire.sh mark <slug> P-NN <ticket>`, for example `'#12'`.
   That writes `> Ticketed: #12` into the note, so it's never asked twice.

## Limits
- Never invent a team answer, and never settle a disagreement yourself.
- A mockup shows a direction. It is not a design to copy exactly.
- Don't build anything here. This skill ends at READY tickets.
