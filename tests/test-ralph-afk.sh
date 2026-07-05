#!/usr/bin/env bash
# test-ralph-afk.sh — runs the PowerShell launcher tests; skips if no PowerShell.
set -u
DIR="$(cd "$(dirname "$0")" && pwd)"
PS=""
command -v pwsh >/dev/null 2>&1 && PS=pwsh
[ -z "$PS" ] && command -v powershell.exe >/dev/null 2>&1 && PS=powershell.exe
if [ -z "$PS" ]; then echo "SKIP test-ralph-afk (no PowerShell on this machine)"; exit 0; fi
"$PS" -NoProfile -ExecutionPolicy Bypass -File "$DIR/test-ralph-afk.ps1"
