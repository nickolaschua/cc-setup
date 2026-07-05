#!/usr/bin/env bash
# Repo hygiene: no secrets, no machine-specific private user paths in portable files.
set -u
KIT="$(cd "$(dirname "$0")/.." && pwd)"
STATUS=0

# Token-shaped strings (report file names only, never content)
hits=$(grep -rlE 'sk-ant-[A-Za-z0-9]|sk-[A-Za-z0-9]{24,}|ghp_[A-Za-z0-9]{20,}|xox[bp]-|AKIA[A-Z0-9]{16}|cn-[a-f0-9]{20,}|eyJhbGciOi' \
  "$KIT" --exclude-dir=.git --exclude="test-no-secrets.sh" 2>/dev/null)
[ -z "$hits" ] && echo "no secret-shaped strings" || { echo "FAIL: possible secrets in:"; echo "$hits"; STATUS=1; }

# Machine-specific user paths (the local username must not leak into portable files).
# Docs describing THIS machine's install are allowed only in docs/ files that declare it.
hits=$(grep -rl "Users.nicko" "$KIT" --exclude-dir=.git --exclude="test-no-secrets.sh" 2>/dev/null | grep -v "docs/OPUS_AND_SONNET_HANDOFF.md")
[ -z "$hits" ] && echo "no hardcoded private user paths" || { echo "FAIL: private paths in:"; echo "$hits"; STATUS=1; }

exit $STATUS
