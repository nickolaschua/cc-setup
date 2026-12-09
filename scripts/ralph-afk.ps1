#Requires -Version 5.1
<#
ralph-afk.ps1: limit-aware Ralph AFK launcher (cc-setup v2 agentic kit)

Runs bounded headless Ralph iterations (claude -p) over the AFK tickets of a READY
spec in .scratch/<slug>/. When the Claude usage limit is hit, it parses the reset
time from the error output, sleeps until the reset (plus a grace period), and
relaunches a FRESH iteration. The tickets and progress.md are the only memory
across iterations, so an interrupted ticket is simply redone. It refuses to start
unless ready-check.sh passes. The mac/linux twin is ralph-afk.sh.

Typical detached launch (from an interactive Claude session or any terminal):
  Start-Process powershell -WindowStyle Hidden -ArgumentList @(
    '-NoProfile','-ExecutionPolicy','Bypass',
    '-File',"$HOME\.claude\scripts\ralph-afk.ps1",
    '-ProjectDir','C:\path\to\repo','-Slug','my-feature','-MaxIterations','10')

Watch progress:  Get-Content <repo>\.scratch\<slug>\ralph.log -Tail 20 -Wait

Exit codes: 0 complete/budget done · 1 repeated failures · 2 preflight failed
            3 wall-clock cap · 4 all tasks blocked
#>
[CmdletBinding()]
param(
  [string]$ProjectDir = ".",
  [string]$Slug = "",
  [string]$ReadyCheck = "$HOME\.claude\scripts\ready-check.sh",
  [int]$MaxIterations = 10,
  [int]$MaxTurns = 80,
  [double]$MaxHours = 12,
  [int]$GraceSeconds = 120,
  [int]$ProbeMinutes = 15,
  [string]$ClaudeCmd = "claude",   # test seam: point at a stub
  [switch]$SkipGuardCheck          # test seam: bypass guard-hook + power checks
)

$ErrorActionPreference = 'Continue'
$script:LogFile = $null

function Write-RalphLog {
  param([string]$Message)
  $line = "[{0}] {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Message
  Write-Host $line
  if ($script:LogFile) { Add-Content -Path $script:LogFile -Value $line -Encoding utf8 }
}

function Test-LimitHit {
  # Only called on non-zero exit codes, so patterns can be generous.
  param([string]$Output)
  return [bool]($Output -match '(?i)(usage limit|rate limit|limit reached|limit will reset|resets? at|resetsAt)')
}

function Get-ResetTime {
  param([string]$Output)
  # 1) epoch: resetsAt: 1751234567 (seconds or ms), JSON or plain
  if ($Output -match '(?i)resets?At"?\s*[:=]\s*(\d{10,13})') {
    $epoch = [double]$Matches[1]
    if ($epoch -gt 1e12) { $epoch = $epoch / 1000 }
    return ([DateTimeOffset]::FromUnixTimeSeconds([long]$epoch)).LocalDateTime
  }
  # 2) clock time: "resets at 7pm" / "resets 3:30am" / "reset at 19:00"
  if ($Output -match '(?i)resets?\s*(?:at\s*)?(\d{1,2})(?::(\d{2}))?\s*(am|pm)?') {
    $h = [int]$Matches[1]
    $m = 0
    if ($Matches[2]) { $m = [int]$Matches[2] }
    $ampm = $Matches[3]
    if ($ampm -ieq 'pm' -and $h -lt 12) { $h += 12 }
    if ($ampm -ieq 'am' -and $h -eq 12) { $h = 0 }
    if ($h -le 23 -and $m -le 59) {
      $t = (Get-Date).Date.AddHours($h).AddMinutes($m)
      if ($t -le (Get-Date)) { $t = $t.AddDays(1) }
      return $t
    }
  }
  return $null
}

function Get-RalphStatus {
  param([string]$Output)
  if ($Output -match 'RALPH_STATUS:\s*(CONTINUE|COMPLETE|BLOCKED)') { return $Matches[1] }
  if ($Output -match 'RALPH RUN COMPLETE') { return 'COMPLETE' }
  return $null
}

# ---- main (skipped when dot-sourced by tests) ----
if ($MyInvocation.InvocationName -eq '.') { return }

$ProjectDir = (Resolve-Path $ProjectDir).Path
Set-Location $ProjectDir
$specDir = Join-Path $ProjectDir ".scratch\$Slug"
if ($Slug -and (Test-Path $specDir)) { $script:LogFile = Join-Path $specDir 'ralph.log' }

# ---- preflight (mirrors agents/ralph.md) ----
$fail = @()
if (-not $Slug) { $fail += '-Slug is required (the .scratch/<slug> spec to build)' }
elseif (-not (Test-Path $specDir)) { $fail += ".scratch/$Slug not found - run the readiness-gate skill first" }
else {
  $rc = & bash $ReadyCheck $Slug --no-write --quiet 2>&1 | Out-String
  if ($LASTEXITCODE -ne 0) { $fail += "spec '$Slug' is NOT READY - Ralph only builds READY specs: $($rc.Trim())" }
}
if (-not (Test-Path (Join-Path $ProjectDir '.git')))   { $fail += 'not a git repository' }
if (-not (Get-Command $ClaudeCmd -ErrorAction SilentlyContinue)) { $fail += "claude not found on PATH ($ClaudeCmd)" }
if (Test-Path (Join-Path $ProjectDir '.git')) {
  $dirty = (git -C $ProjectDir status --porcelain 2>$null | Where-Object { $_ -notmatch "ralph.log$" }) | Out-String
  if ($dirty.Trim()) { $fail += 'uncommitted changes present - commit or stash before an AFK run (contract: never start over clobber-able work)' }
}
if (-not $SkipGuardCheck) {
  $settings = Join-Path $HOME '.claude\settings.json'
  $guardOk = (Test-Path $settings) -and ((Get-Content $settings -Raw) -match 'dangerous-command-guard')
  if (-not $guardOk) { $fail += 'dangerous-command-guard hook not registered in ~/.claude/settings.json - refusing --dangerously-skip-permissions without it (see kit hooks/settings.example.json)' }
}
if ($fail.Count -gt 0) {
  foreach ($f in $fail) { Write-RalphLog "PREFLIGHT FAIL: $f" }
  exit 2
}

if (-not $SkipGuardCheck) {
  # Non-fatal: a sleeping machine cannot wake to relaunch after a limit reset.
  try {
    $pc = powercfg /query SCHEME_CURRENT SUB_SLEEP STANDBYIDLE 2>$null | Out-String
    if ($pc -match 'Current AC Power Setting Index:\s*0x([0-9a-fA-F]+)') {
      $secs = [Convert]::ToInt32($Matches[1], 16)
      if ($secs -gt 0) {
        Write-RalphLog ("WARN: power plan sleeps after {0} min on AC - the run dies with the machine. Fix: powercfg /change standby-timeout-ac 0" -f [int]($secs / 60))
      }
    }
  } catch { }
}

$workerPromptTemplate = @'
You are one iteration of a Ralph AFK run: slug {SLUG}, iteration {ITER} of {MAX}.
Read ~/.claude/agents/ralph.md and follow it exactly (ignore its frontmatter). Build ONE ticket this iteration.
Tickets and .scratch/{SLUG}/progress.md are the only trusted memory; earlier iterations' claims are not, their commits are.
If this is the final iteration, or the frontier is empty, write the handoff.
End your output with EXACTLY ONE final line, nothing after it:
RALPH_STATUS: CONTINUE | RALPH_STATUS: COMPLETE | RALPH_STATUS: BLOCKED
'@

$deadline = (Get-Date).AddHours($MaxHours)
$iter = 1
$consecFail = 0
Write-RalphLog "RUN START project=$ProjectDir slug=$Slug maxIterations=$MaxIterations maxTurns=$MaxTurns maxHours=$MaxHours"

while ($iter -le $MaxIterations) {
  if ((Get-Date) -gt $deadline) { Write-RalphLog "STOP: wall-clock cap ($MaxHours h) reached"; exit 3 }

  $prompt = $workerPromptTemplate.Replace('{ITER}', "$iter").Replace('{MAX}', "$MaxIterations").Replace('{SLUG}', $Slug)
  Write-RalphLog "ITER $iter/$MaxIterations starting"
  $out = & $ClaudeCmd -p $prompt --dangerously-skip-permissions --max-turns $MaxTurns 2>&1 | Out-String
  $code = $LASTEXITCODE
  if ($script:LogFile) { Add-Content -Path $script:LogFile -Value $out -Encoding utf8 }

  if ($code -ne 0 -and (Test-LimitHit $out)) {
    $reset = Get-ResetTime $out
    if ($reset) {
      $wake = $reset.AddSeconds($GraceSeconds)
      if ($wake -gt $deadline) { $wake = $deadline }
      Write-RalphLog ("LIMIT HIT - resets ~{0:HH:mm}; sleeping until {1:yyyy-MM-dd HH:mm}" -f $reset, $wake)
      $sleepSec = [int][Math]::Max(0, ($wake - (Get-Date)).TotalSeconds)
      Start-Sleep -Seconds $sleepSec
    } else {
      Write-RalphLog "LIMIT HIT - reset time unparseable; probing every $ProbeMinutes min"
      while ($true) {
        Start-Sleep -Seconds ($ProbeMinutes * 60)
        if ((Get-Date) -gt $deadline) { Write-RalphLog "STOP: wall-clock cap while waiting on limit"; exit 3 }
        $null = & $ClaudeCmd -p "Reply with the single word OK." --max-turns 1 2>&1 | Out-String
        if ($LASTEXITCODE -eq 0) { Write-RalphLog "limit lifted (probe OK)"; break }
        Write-RalphLog "still limited"
      }
    }
    Write-RalphLog "relaunching iteration $iter fresh from the tickets"
    continue   # interrupted iteration does not consume budget
  }

  if ($code -ne 0) {
    $consecFail++
    Write-RalphLog "ITER $iter FAILED (exit $code) - failure $consecFail/2"
    if ($consecFail -ge 2) { Write-RalphLog "STOP: 2 consecutive non-limit failures - see log for the error"; exit 1 }
    $iter++
    continue
  }

  $consecFail = 0
  $status = Get-RalphStatus $out
  if (-not $status) { $status = 'CONTINUE'; Write-RalphLog "WARN: no RALPH_STATUS line in iteration output; assuming CONTINUE" }
  Write-RalphLog "ITER $iter done - status: $status"
  if ($status -eq 'COMPLETE') { Write-RalphLog "RUN COMPLETE - read .scratch/$Slug/handoff-<date>.md"; exit 0 }
  if ($status -eq 'BLOCKED')  { Write-RalphLog 'RUN BLOCKED - read the handoff for blockers'; exit 4 }
  $iter++
}

Write-RalphLog "STOP: iteration budget exhausted ($MaxIterations) - read .scratch/$Slug/progress.md and the latest handoff"
exit 0
