---
name: headroom-token-hygiene
description: Use when diagnosing token spend, checking whether the headroom proxy is running, verifying RTK command filtering, handling very long logs/outputs, or when the user mentions headroom, RTK, token savings, or context bloat.
---

# Headroom + RTK Token Hygiene

Two transparent savings layers already installed (verified 2026-07-06):

- **Headroom proxy**: `headroom.EXE` (Python 3.13 Store install), autostarted by
  `~/.headroom/start-proxy.vbs`, listening on `127.0.0.1:8787`, routed via
  `ANTHROPIC_BASE_URL`. Also registered as an MCP server (`headroom`) offering
  compress/retrieve/stats tools.
- **RTK**: `~/.headroom/bin/rtk.exe` (installed by headroom; ensure the bin dir is on
  the user PATH). Hooked into PreToolUse:Bash via
  `"%USERPROFILE%\.headroom\bin\rtk.exe" hook claude` to rewrite shell commands into
  token-filtered variants.

## Status checks (exact commands)

```
headroom doctor                              # proxy + wiring health
netstat -ano | findstr :8787                 # proxy listening?
"%USERPROFILE%\.headroom\bin\rtk.exe" gain   # RTK savings analytics
"%USERPROFILE%\.headroom\bin\rtk.exe" hook check "git status"   # dry-run a rewrite
```

## Rules

1. Don't double-wrap: one proxy, one CLI filter. Never add another compression layer
   or a second base-URL redirect without removing the first.
2. Preserve exact error lines. If compression/filtering ever obscures an error message,
   rerun the raw command (`rtk proxy <cmd>` or bypass) — debugging needs verbatim errors.
3. Long outputs: prefer the headroom MCP compress tool (reversible via retrieve-by-hash)
   over pasting; keep the hash in context.
4. Any headroom feature that would WRITE to CLAUDE.md or memory is review-gated —
   inspect the diff before accepting.
5. Proxy down? Symptom: requests fail or savings stop accruing. Fix: run the VBS
   (`wscript "%USERPROFILE%\.headroom\start-proxy.vbs"`) or `headroom proxy` in a
   terminal; verify with `headroom doctor`.

## When NOT to use

Normal-sized outputs need no hygiene work — these layers are transparent by design.
