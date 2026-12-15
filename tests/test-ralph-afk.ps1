# test-ralph-afk.ps1 — units for the limit parsers + one stubbed integration run.
$ErrorActionPreference = 'Stop'
$script:fails = 0
function Assert { param($Cond, [string]$Name)
  if ($Cond) { Write-Host "ok   - $Name" } else { Write-Host "FAIL - $Name"; $script:fails++ }
}

$scriptPath = Join-Path $PSScriptRoot '..\scripts\ralph-afk.ps1'
. $scriptPath   # dot-source: loads functions, skips main

# --- units: limit detection ---
Assert (Test-LimitHit 'Claude usage limit reached. Your limit will reset at 7pm.') 'detects limit message'
Assert (Test-LimitHit '{"error":"rate_limit_error","resetsAt":1751234567}') 'detects json rate limit'
Assert (-not (Test-LimitHit 'All 42 tests passed')) 'no false positive on normal output'

# --- units: reset time parsing ---
$t = Get-ResetTime 'Your limit will reset at 7pm.'
Assert ($t -and $t.Hour -eq 19 -and $t -gt (Get-Date)) 'parses "7pm" as future 19:00'
$t = Get-ResetTime 'resets 3:30am'
Assert ($t -and $t.Hour -eq 3 -and $t.Minute -eq 30) 'parses "3:30am"'
$t = Get-ResetTime 'reset at 19:00'
Assert ($t -and $t.Hour -eq 19) 'parses 24h "19:00"'
$epoch = [DateTimeOffset]::Now.ToUnixTimeSeconds() + 3600
$t = Get-ResetTime ('"resetsAt": ' + $epoch)
Assert ($t -and [Math]::Abs(($t - (Get-Date).AddHours(1)).TotalSeconds) -lt 10) 'parses epoch resetsAt'
Assert ($null -eq (Get-ResetTime 'usage limit reached, try again later')) 'unparseable returns null'

# --- units: status sentinel ---
Assert ((Get-RalphStatus "did stuff`nRALPH_STATUS: COMPLETE") -eq 'COMPLETE') 'parses COMPLETE'
Assert ((Get-RalphStatus "RALPH_STATUS: CONTINUE") -eq 'CONTINUE') 'parses CONTINUE'
Assert ((Get-RalphStatus "RALPH RUN COMPLETE: all done") -eq 'COMPLETE') 'legacy completion line'
Assert ($null -eq (Get-RalphStatus 'no sentinel here')) 'missing sentinel returns null'

# --- integration: stub claude hits the limit once (epoch +2s), then completes ---
$tmp = Join-Path ([IO.Path]::GetTempPath()) ("ralph-afk-test-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path (Join-Path $tmp '.scratch\demo'), (Join-Path $tmp '.git') -Force | Out-Null
$readyOk = Join-Path $tmp 'ready-ok.sh'
Set-Content $readyOk "echo READY; exit 0" -Encoding ascii
$readyNo = Join-Path $tmp 'ready-no.sh'
Set-Content $readyNo "echo 'FAIL  cold read 01 is stale'; exit 1" -Encoding ascii
$resetEpoch = [DateTimeOffset]::Now.ToUnixTimeSeconds() + 2
$stub = Join-Path $tmp 'claude-stub.ps1'
@"
`$cnt = Join-Path '$tmp' 'calls.txt'
if (-not (Test-Path `$cnt)) {
  Set-Content `$cnt '1'
  Write-Output 'Claude usage limit reached. resetsAt: $resetEpoch'
  exit 1
}
Write-Output 'RALPH_STATUS: COMPLETE'
exit 0
"@ | Set-Content $stub -Encoding utf8

& $scriptPath -ProjectDir $tmp -Slug demo -ReadyCheck $readyOk -ClaudeCmd $stub -SkipGuardCheck -GraceSeconds 1 -MaxIterations 3 -MaxTurns 5 | Out-Null
$exit = $LASTEXITCODE
$log = Get-Content (Join-Path $tmp '.scratch\demo\ralph.log') -Raw
Assert ($exit -eq 0) 'integration: exits 0 on COMPLETE'
Assert ($log -match 'LIMIT HIT') 'integration: limit detected'
Assert ($log -match 'relaunching iteration 1') 'integration: relaunched same iteration after reset'
Assert ($log -match 'RUN COMPLETE') 'integration: run completed after resume'

# --- integration: -Agent codex runs 'codex exec ... -' with the prompt on stdin ---
Remove-Item (Join-Path $tmp 'calls.txt'), (Join-Path $tmp '.scratch\demo\ralph.log') -ErrorAction SilentlyContinue
$resetEpoch = [DateTimeOffset]::Now.ToUnixTimeSeconds() + 2
$cstub = Join-Path $tmp 'codex-stub.ps1'
@"
Set-Content (Join-Path '$tmp' 'codex-args.txt') (`$args -join ' ')
Set-Content (Join-Path '$tmp' 'codex-stdin.txt') ((@(`$input) -join "``n"))
Set-Content (Join-Path '$tmp' 'codex-env.txt') "afk=`$env:AGENTIC_KIT_AFK"
`$cnt = Join-Path '$tmp' 'calls.txt'
if (-not (Test-Path `$cnt)) { Set-Content `$cnt '1'; Write-Output "You've hit your usage limit. resetsAt: $resetEpoch"; exit 1 }
Write-Output 'RALPH_STATUS: COMPLETE'
exit 0
"@ | Set-Content $cstub -Encoding utf8
& $scriptPath -ProjectDir $tmp -Slug demo -Agent codex -ReadyCheck $readyOk -ClaudeCmd $cstub -SkipGuardCheck -GraceSeconds 1 -MaxIterations 3 | Out-Null
Assert ($LASTEXITCODE -eq 0) 'codex: limit, rerun, exits 0 on COMPLETE'
$cargs = Get-Content (Join-Path $tmp 'codex-args.txt') -Raw
Assert ($cargs -match '^exec --sandbox workspace-write .*-\s*$') "codex: runs 'codex exec --sandbox workspace-write ... -'"
Assert ((Get-Content (Join-Path $tmp 'codex-stdin.txt') -Raw) -match 'RALPH_STATUS') 'codex: the prompt goes on stdin'
Assert ((Get-Content (Join-Path $tmp 'codex-env.txt') -Raw) -match 'afk=1') 'launcher sets AGENTIC_KIT_AFK=1 (the guard blocks no-touch edits)'
$env:CODEX_HOME = Join-Path $tmp 'nocodex'
& $scriptPath -ProjectDir $tmp -Slug demo -Agent codex -ReadyCheck $readyOk -ClaudeCmd $cstub | Out-Null
Assert ($LASTEXITCODE -eq 2) 'codex: refuses without the guard in ~/.codex/hooks.json (exit 2)'
Remove-Item Env:CODEX_HOME

# --- integration: preflight refusals ---
$tmp2 = Join-Path ([IO.Path]::GetTempPath()) ("ralph-afk-test-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory -Path $tmp2 -Force | Out-Null
& $scriptPath -ProjectDir $tmp2 -ClaudeCmd $stub -SkipGuardCheck | Out-Null
Assert ($LASTEXITCODE -eq 2) 'preflight: refuses without -Slug (exit 2)'
& $scriptPath -ProjectDir $tmp2 -Slug nope -ReadyCheck $readyOk -ClaudeCmd $stub -SkipGuardCheck | Out-Null
Assert ($LASTEXITCODE -eq 2) 'preflight: refuses a missing spec folder (exit 2)'
Remove-Item (Join-Path $tmp 'calls.txt') -ErrorAction SilentlyContinue
& $scriptPath -ProjectDir $tmp -Slug demo -ReadyCheck $readyNo -ClaudeCmd $stub -SkipGuardCheck | Out-Null
Assert ($LASTEXITCODE -eq 2) 'preflight: refuses a NOT READY spec (exit 2)'
Assert (-not (Test-Path (Join-Path $tmp 'calls.txt'))) 'preflight: claude never called for a NOT READY spec'

Set-Location $PSScriptRoot   # launcher Set-Locations into the temp dirs; leave before deleting them
Remove-Item $tmp, $tmp2 -Recurse -Force -ErrorAction SilentlyContinue
if ($script:fails -gt 0) { Write-Host "=== test-ralph-afk FAILED ($script:fails) ==="; exit 1 }
Write-Host '=== test-ralph-afk PASSED ==='
exit 0
