#!/usr/bin/env bash
# session-log.sh — Stop hook (async). Appends one line per turn to a local run log.
# No content capture — timestamps + cwd only. Secret-safe by construction.
LOG="$HOME/.claude/logs/agentic-kit-sessions.log"
mkdir -p "$(dirname "$LOG")"
echo "$(date '+%F %T') turn-complete cwd=$PWD" >> "$LOG"
exit 0
