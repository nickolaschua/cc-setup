#!/usr/bin/env bash
# run-all.sh — runs every kit test. Exit non-zero if any fails.
set -u
cd "$(dirname "$0")"
STATUS=0
for t in test-ready-check.sh test-hooks.sh test-ticket-local.sh test-ticket-github.sh test-questionnaire.sh test-implement-spec.sh test-error-messages.sh test-docs-check.sh test-ralph-afk.sh test-bootstrap.sh test-portability.sh test-skill-frontmatter.sh test-no-secrets.sh test-kit-size.sh; do
  echo "--- $t"
  bash "$t" || { echo "FAILED: $t"; STATUS=1; }
done
echo "=== tests $( [ $STATUS -eq 0 ] && echo PASSED || echo FAILED ) ==="
exit $STATUS
