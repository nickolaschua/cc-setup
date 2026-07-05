#!/usr/bin/env bash
# run-all.sh — runs every kit test. Exit non-zero if any fails.
set -u
cd "$(dirname "$0")"
STATUS=0
for t in test-bootstrap.sh test-hooks.sh test-no-secrets.sh test-skill-frontmatter.sh test-portability.sh test-ralph-afk.sh; do
  echo "--- $t"
  bash "$t" || { echo "FAILED: $t"; STATUS=1; }
done
echo "=== tests $( [ $STATUS -eq 0 ] && echo PASSED || echo FAILED ) ==="
exit $STATUS
