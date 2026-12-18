#!/usr/bin/env bash
# test-kit-size.sh: keeps the kit small (v1 grew to ~110 files nobody read).
# Raising a cap needs a line in docs/DESIGN_DECISIONS.md saying why.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0
MAX_FILES=40        # kit files outside tests/ and repo meta (37 + the questionnaire's skill, script and page: D22)
MAX_HOW=170         # lines in docs/HOW_WE_WORK.md
MAX_GLOBAL=40       # lines in the global CLAUDE.md template (loaded every session)
MAX_SKILL=120       # lines per SKILL.md / agent file

n="$(cd "$KIT" && git ls-files --cached --others --exclude-standard 2>/dev/null \
  | grep -vE '^(tests/|\.git|LICENSE|CHANGELOG|CONTRIBUTING|SECURITY|docs/V2_PLAN)' | wc -l | tr -d ' ')"   # V2_PLAN is history, like CHANGELOG
[ "$n" -le "$MAX_FILES" ] && echo "ok   - $n kit files (cap $MAX_FILES)" || { echo "FAIL - $n kit files > cap $MAX_FILES"; STATUS=1; }

l="$(wc -l < "$KIT/docs/HOW_WE_WORK.md" | tr -d ' ')"
[ "$l" -le "$MAX_HOW" ] && echo "ok   - HOW_WE_WORK.md $l lines (cap $MAX_HOW)" || { echo "FAIL - HOW_WE_WORK.md $l lines > $MAX_HOW"; STATUS=1; }
l="$(wc -l < "$KIT/claude/global/CLAUDE.md.template" | tr -d ' ')"
[ "$l" -le "$MAX_GLOBAL" ] && echo "ok   - global CLAUDE template $l lines (cap $MAX_GLOBAL)" || { echo "FAIL - global CLAUDE template $l lines > $MAX_GLOBAL"; STATUS=1; }
for f in "$KIT"/skills/*/SKILL.md "$KIT"/agents/*.md; do
  l="$(wc -l < "$f" | tr -d ' ')"
  [ "$l" -le "$MAX_SKILL" ] || { echo "FAIL - ${f#$KIT/} $l lines > $MAX_SKILL"; STATUS=1; }
done
[ $STATUS -eq 0 ] && echo "ok   - every skill/agent under $MAX_SKILL lines"
exit $STATUS
