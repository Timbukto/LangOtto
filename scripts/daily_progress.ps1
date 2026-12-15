# daily_progress.ps1 — account daily-progress check + claim via the Missions (Daily) screen.
#
# No DB/state: each run navigates World -> Missions, normalises the list to the top,
# captures page1 (top) / page2 / page3 (bottom) as the pre-claim snapshot, then (default)
# clicks Quick Claim ONCE for all completed rows, dismisses the ITEM CLAIMED popup,
# recaptures the top page to verify Got! seals, and backs out to World.
# The caller (agent) reads the snapshot captures and compiles done/remaining rows.
# Use -NoClaim for a purely read-only check (e.g. mid-routine, where the Missions
# stamina-gift claim is deliberately timed after Aniki/Goddess — see SCAN_NOTES.md).
# GO buttons are never clicked.
#
# Preconditions (supervised, same contract as Pilot worker chunks):
#   - Step 0 done, game at World map or main screen... this script expects the WORLD map
#     (bottom-bar Missions icon). Verify with one capture before running if unsure.
#   - Pilot worker running at matching integrity (script starts it if absent).
# Usage:
#   powershell -ExecutionPolicy Bypass -File scripts\daily_progress.ps1          (live: check + claim)
#   powershell -ExecutionPolicy Bypass -File scripts\daily_progress.ps1 -NoClaim (read-only check)
#   powershell -ExecutionPolicy Bypass -File scripts\daily_progress.ps1 -DryRun  (prints plan only)
param([switch]$DryRun, [switch]$NoClaim, [int]$TimeoutSec = 40)
$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path $PSScriptRoot -Parent
$capDir = Join-Path $repoRoot 'captures'
if (-not (Test-Path $capDir)) { New-Item -ItemType Directory -Path $capDir -Force | Out-Null }
$cmdPath = Join-Path $capDir 'pilot_cmd.json'
$donePath = Join-Path $capDir 'worker_done.json'
$stamp = Get-Date -Format 'yyyyMMdd_HHmmss'
$p1 = Join-Path $capDir "daily_missions_p1_$stamp.png"
$p2 = Join-Path $capDir "daily_missions_p2_$stamp.png"
$p3 = Join-Path $capDir "daily_missions_p3_$stamp.png"
$p4 = Join-Path $capDir "daily_missions_p4_$stamp.png"
$claimPopup = Join-Path $capDir "daily_claim_popup_$stamp.png"
$afterClaim = Join-Path $capDir "daily_missions_afterclaim_$stamp.png"
$back = Join-Path $capDir "daily_world_return_$stamp.png"

function Get-Plan([long]$base) {
  $cmd1 = @{ id = $base; action = 'sequence'; focusblip = $false; steps = @(
      @{ action = 'click'; relx = 0.463; rely = 0.923; wait = 3000 },
      @{ action = 'check'; focus = $false; template = 'missions/daily_tab.png'; roi = @(1140, 170, 140, 80); minScore = 0.85 },
      @{ action = 'check'; focus = $false; template = 'missions/quickclaim.png'; roi = @(1070, 580, 210, 120); minScore = 0.85 },
      @{ action = 'drag'; relx = 0.30; rely = 0.32; relx2 = 0.30; rely2 = 0.68; wait = 1500 },
      @{ action = 'drag'; relx = 0.30; rely = 0.32; relx2 = 0.30; rely2 = 0.68; wait = 1500 }
    ); capture = 'printwindow'; out = $p1 }
  $cmd2 = @{ id = $base + 1; action = 'sequence'; focusblip = $false; steps = @(
      @{ action = 'drag'; relx = 0.30; rely = 0.68; relx2 = 0.30; rely2 = 0.32; wait = 1800 }
    ); capture = 'printwindow'; out = $p2 }
  $cmd3 = @{ id = $base + 2; action = 'sequence'; focusblip = $false; steps = @(
      @{ action = 'drag'; relx = 0.30; rely = 0.68; relx2 = 0.30; rely2 = 0.32; wait = 1800 }
    ); capture = 'printwindow'; out = $p3 }
  $cmdP4 = @{ id = $base + 3; action = 'sequence'; focusblip = $false; steps = @(
      @{ action = 'drag'; relx = 0.30; rely = 0.68; relx2 = 0.30; rely2 = 0.32; wait = 1800 }
    ); capture = 'printwindow'; out = $p4 }
  $plan = @($cmd1, $cmd2, $cmd3, $cmdP4)
  $next = $base + 4
  if (-not $NoClaim) {
    # Claim phase: Quick Claim (bottom-right on Missions screen, desktop-calibrated
    # centre (1175,720) in a 1316x823 window = rel (0.893,0.875)), verify ITEM CLAIMED
    # popup via the mail/item_claimed template, dismiss by clicking outside the popup,
    # renormalise list to top and capture to verify Got! seals / Daily badge cleared.
    $cmdClaim = @{ id = $next; action = 'sequence'; focusblip = $false; steps = @(
        @{ action = 'check'; focus = $false; template = 'missions/quickclaim.png'; roi = @(1070, 580, 210, 120); minScore = 0.85 },
        @{ action = 'click'; relx = 0.893; rely = 0.875; wait = 3500 },
        @{ action = 'check'; focus = $false; template = 'mail/item_claimed.png'; roi = @(350, 150, 600, 250); minScore = 0.85 }
      ); capture = 'printwindow'; out = $claimPopup }
    $cmdAfter = @{ id = $next + 1; action = 'sequence'; focusblip = $false; steps = @(
        @{ action = 'click'; relx = 0.072; rely = 0.164; wait = 2000 },
        @{ action = 'drag'; relx = 0.30; rely = 0.32; relx2 = 0.30; rely2 = 0.68; wait = 1500 },
        @{ action = 'drag'; relx = 0.30; rely = 0.32; relx2 = 0.30; rely2 = 0.68; wait = 1500 },
        @{ action = 'drag'; relx = 0.30; rely = 0.32; relx2 = 0.30; rely2 = 0.68; wait = 1500 },
        @{ action = 'drag'; relx = 0.30; rely = 0.32; relx2 = 0.30; rely2 = 0.68; wait = 1500 }
      ); capture = 'printwindow'; out = $afterClaim }
    $plan += @($cmdClaim, $cmdAfter); $next += 2
  }
  $cmdBack = @{ id = $next; action = 'click'; relx = 0.072; rely = 0.164; wait = 2500; capture = 'printwindow'; out = $back }
  $plan += $cmdBack
  return $plan
}

$baseId = [long]([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())
$plan = Get-Plan $baseId
if ($DryRun) {
  Write-Output 'DRY RUN - no game interaction. Commands that would be sent:'
  foreach ($c in $plan) { Write-Output ($c | ConvertTo-Json -Depth 10 -Compress) }
  Write-Output "Captures would be written to: $p1 ; $p2 ; $p3 ; $p4 $(if (-not $NoClaim) { "; claim popup: $claimPopup ; after-claim: $afterClaim" }) ; back-out: $back"
  exit 0
}

# Step 0 gate: elevation must match (de-escalated preferred). Exit 1 = mismatch/no process.
& powershell -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'check_elevation.ps1')
if ($LASTEXITCODE -ne 0) { throw "check_elevation.ps1 exit=$LASTEXITCODE - fix Step 0 / launch game at World first (see README Step 0)" }

# Ensure pilot worker is running (start at normal integrity if absent; Step 0 mode).
$workerProc = Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
  Where-Object { $_.CommandLine -like '*pilot_worker_elev.ps1*' }
if (-not $workerProc) {
  Remove-Item (Join-Path $capDir 'worker.stop') -ErrorAction SilentlyContinue
  $started = Get-Date
  Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', (Join-Path $PSScriptRoot 'pilot_worker_elev.ps1')
  $ready = $false
  for ($i = 0; $i -lt 40; $i++) {
    Start-Sleep -Milliseconds 300
    if ((Test-Path $donePath) -and (Get-Item $donePath).LastWriteTime -ge $started) {
      try { $d = Get-Content $donePath -Raw | ConvertFrom-Json; if ($d.id -eq 0 -and $d.status -eq 'ready') { $ready = $true; break } } catch {}
    }
  }
  if (-not $ready) { throw 'pilot worker did not become ready (check captures\worker.log.txt)' }
  Write-Output 'WORKER started (normal integrity)'
} else { Write-Output "WORKER already running pid=$($workerProc.ProcessId)" }

function Send-Cmd($cmd) {
  $tmp = "$cmdPath.tmp"
  [System.IO.File]::WriteAllText($tmp, ($cmd | ConvertTo-Json -Depth 10 -Compress))
  Move-Item $tmp $cmdPath -Force
  $deadline = (Get-Date).AddSeconds($TimeoutSec)
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Milliseconds 300
    if (Test-Path $donePath) {
      try { $d = Get-Content $donePath -Raw | ConvertFrom-Json } catch { continue }
      if ($d.id -eq $cmd.id) {
        if ($d.status -ne 'ok') { throw "worker cmd id=$($cmd.id) status=$($d.status) error=$($d.error) (exception capture in captures\exceptions\)" }
        return $d
      }
    }
  }
  throw "timeout waiting for worker cmd id=$($cmd.id) (check captures\worker.log.txt)"
}

foreach ($c in $plan) {
  try { $r = Send-Cmd $c; Write-Output "CMD id=$($c.id) status=$($r.status) out=$($r.out)" }
  catch {
    # Claim phase check can legitimately fail when nothing is claimable (Quick Claim
    # button greyed -> blue template mismatch). Warn and continue: the after-claim
    # Back click dismisses a popup if one is open, otherwise simply backs out.
    if ($c.out -eq $claimPopup) { Write-Warning "Claim phase failed (possibly nothing claimable): $($_.Exception.Message) -- continuing to verify/back-out" }
    else { throw }
  }
}
if ($NoClaim) { Write-Output 'DAILY PROGRESS CHECK DONE (read-only (-NoClaim); no Claim/QuickClaim/GO clicked)' }
else { Write-Output 'DAILY PROGRESS CHECK + CLAIM DONE (Quick Claim once after snapshot; GO never clicked)' }
Write-Output "READ CAPTURES (pre-claim snapshot): $p1 ; $p2 ; $p3 ; $p4"
if (-not $NoClaim) { Write-Output "CLAIM VERIFY CAPTURES: popup=$claimPopup ; after-claim top page=$afterClaim (expect Got! seals, Daily badge cleared)" }
Write-Output "Back-out capture: $back"
Write-Output 'Compile rows (dedupe by mission name across pages): Completed / partial x/y / not started. Do not store balances; account label comes from the header in the capture, no DB.'
