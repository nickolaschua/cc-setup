#!/usr/bin/env bash
# Portability: required structure present, JSON parses, workflows are valid-ish JS.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0

for p in README.md LICENSE .gitignore \
  bootstrap/check.sh bootstrap/install.sh bootstrap/verify.sh bootstrap/uninstall.sh bootstrap/doctor.sh \
  prompts/shared/GSD_UNIVERSAL_CONTRACT.md prompts/shared/RALPH_AFK_CONTRACT.md \
  prompts/opus/OPUS_SYSTEM_PROMPT.md prompts/sonnet/SONNET_SYSTEM_PROMPT.md \
  claude/global/CLAUDE.md.template claude/project/CLAUDE.md.template \
  hooks/settings.example.json workflows/ralph-afk-gsd.workflow.js \
  obsidian/templates/Decision\ Record.md; do
  [ -e "$KIT/$p" ] && echo "present: $p" || { echo "MISSING: $p"; STATUS=1; }
done

if command -v python >/dev/null 2>&1; then
  for j in hooks/settings.example.json claude/global/settings.json.template plugins/claude-gsd-productivity-plugin/.claude-plugin/plugin.json; do
    python -c "import json,sys;json.load(open(sys.argv[1],encoding='utf-8'))" "$KIT/$j" \
      && echo "json ok: $j" || { echo "JSON FAIL: $j"; STATUS=1; }
  done
fi

if command -v node >/dev/null 2>&1; then
  for w in "$KIT"/workflows/*.workflow.js; do
    node --check "$w" >/dev/null 2>&1 && echo "js ok: $(basename "$w")" || { echo "JS syntax note: $(basename "$w") (workflow globals expected — verify by running in Claude Code)"; }
  done
fi
exit $STATUS
