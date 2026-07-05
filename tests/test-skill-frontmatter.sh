#!/usr/bin/env bash
# Every SKILL.md has YAML frontmatter with name + description; every agent has name/description/model.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0

for f in "$KIT"/skills/*/SKILL.md; do
  if head -1 "$f" | grep -q '^---$' && grep -q '^name:' "$f" && grep -q '^description:' "$f"; then
    echo "skill ok: $(basename "$(dirname "$f")")"
  else
    echo "FAIL frontmatter: $f"; STATUS=1
  fi
done

for f in "$KIT"/agents/*.md; do
  [ "$(basename "$f")" = "README.md" ] && continue
  if head -1 "$f" | grep -q '^---$' && grep -q '^name:' "$f" && grep -q '^description:' "$f" && grep -q '^model:' "$f"; then
    echo "agent ok: $(basename "$f")"
  else
    echo "FAIL frontmatter: $f"; STATUS=1
  fi
done
exit $STATUS
