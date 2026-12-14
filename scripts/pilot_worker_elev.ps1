# Pilot worker: polls captures\pilot_cmd.json, executes click/capture/check via PostMessage, writes worker_done.json.
# Preferred mode (Step 0): game de-escalated to Elevation=0 (scripts\setup_no_uac.ps1) and this
# worker launched at NORMAL integrity - no UAC needed. Fallback if the game still runs elevated:
# start this worker elevated (RunAs), otherwise input/foreground calls are denied.
# The "_elev" filename is kept for compatibility with existing sequences/runbooks.
# Stop by creating captures\worker.stop
$base = Join-Path $PSScriptRoot "..\captures"
if (-not (Test-Path $base)) { New-Item -ItemType Directory -Path $base -Force | Out-Null }
$cmdPath = "$base\pilot_cmd.json"
$donePath = "$base\worker_done.json"
$stopPath = "$base\worker.stop"
$logPath = "$base\worker.log.txt"
function Log($m) {
  $line = "$(Get-Date -Format o) $m"
  try { [System.IO.File]::AppendAllText($logPath, "$line`r`n") } catch {}
  Write-Output $line
}
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI8 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI8]::SetProcessDpiAwareness(2)
Add-Type -AssemblyName System.Drawing
. "$PSScriptRoot\lib_template.ps1"
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32g {
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a, bool i, uint pid);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool OpenProcessToken(IntPtr hp, uint acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool GetTokenInformation(IntPtr tok, int cls, out uint info, uint len, out uint rl);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  public static int ElevationOf(uint pid) {
    IntPtr hp = OpenProcess(0x1000, false, pid); if (hp == IntPtr.Zero) return -1;
    IntPtr tok; if (!OpenProcessToken(hp, 0x0008, out tok)) { CloseHandle(hp); return -2; }
    uint info; uint rl; bool ok = GetTokenInformation(tok, 20, out info, 4, out rl);
    CloseHandle(tok); CloseHandle(hp); return ok ? (int)info : -3;
  }
  public const uint WM_MOUSEMOVE = 0x0200;
  public const uint WM_LBUTTONDOWN = 0x0201;
  public const uint WM_LBUTTONUP = 0x0202;
  public const uint WM_MOUSEWHEEL = 0x020A;
  public const uint SWP_NOMOVE = 0x0002; public const uint SWP_NOSIZE = 0x0001; public const uint SWP_SHOWWINDOW = 0x0040;
}
"@
$HWND_TOPMOST = [IntPtr](-1); $HWND_NOTTOPMOST = [IntPtr](-2)
Log "WORKER START elev=$([W32g]::ElevationOf([uint32]$PID)) pid=$PID"
function Report-ElevationState {
  $workerElev = [W32g]::ElevationOf([uint32]$PID)
  $gp = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if (-not $gp) { Log "ELEVATION CHECK worker=$workerElev game=none (de-escalate the game via Step 0: scripts\setup_no_uac.ps1)"; return }
  $gameElev = [W32g]::ElevationOf([uint32]$gp.Id)
  Log "ELEVATION CHECK worker=$workerElev game=$gameElev pid=$($gp.Id)"
  if ($gameElev -eq 1 -and $workerElev -eq 0) {
    Log "WARNING elevation mismatch: game elevated, worker normal - clicks/foreground will fail. Fix: apply Step 0 (scripts\setup_no_uac.ps1, close+relaunch game) or restart this worker elevated (fallback)."
  } elseif ($gameElev -eq 0) {
    Log "ELEVATION CHECK OK: game de-escalated, normal-integrity operation (no UAC)"
  } else {
    Log "ELEVATION CHECK OK: both elevated (fallback mode)"
  }
}
Report-ElevationState

function Focus-Game {
  $p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if (-not $p) { throw "NO_PROCESS" }
  $hwnd = $p.MainWindowHandle
  [void][W32g]::ShowWindow($hwnd, 9)
  [void][W32g]::SetWindowPos($hwnd, $HWND_TOPMOST, 0,0,0,0, [W32g]::SWP_NOMOVE -bor [W32g]::SWP_NOSIZE -bor [W32g]::SWP_SHOWWINDOW)
  [void][W32g]::BringWindowToTop($hwnd)
  [void][W32g]::SetForegroundWindow($hwnd)
  Start-Sleep -Milliseconds 600
  return $hwnd
}
function Capture-Game($hwnd, $OutPath, $Method = "screen", $RestoreTopmost = $true) {
  $rect = New-Object W32g+RECT; [void][W32g]::GetWindowRect($hwnd, [ref]$rect)
  $w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $used = "screen"
  if ($Method -eq "printwindow") {
    $hdc = $g.GetHdc()
    $okpw = [W32g]::PrintWindow($hwnd, $hdc, 2)
    $errpw = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
    $g.ReleaseHdc($hdc)
    Log "PRINTWINDOW ok=$okpw err=$errpw"
    if ($okpw) { $used = "printwindow" } else { $g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size); $used = "screen-fallback" }
  } else {
    $g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
  }
  $g.Dispose()
  $dir = Split-Path $OutPath -Parent
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
  $bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $bmp.Dispose()
  if ($RestoreTopmost) {
    try { [void][W32g]::SetWindowPos($hwnd, $HWND_NOTTOPMOST, 0,0,0,0, [W32g]::SWP_NOMOVE -bor [W32g]::SWP_NOSIZE) } catch {}
  }
  Log "CAPTURED($used) $OutPath rect=$($rect.Left),$($rect.Top) ${w}x${h}"
}
function Get-CanonicalFrameLive($hwnd) {
  $rect = New-Object W32g+RECT; [void][W32g]::GetWindowRect($hwnd, [ref]$rect)
  $crect = New-Object W32g+RECT; [void][W32g]::GetClientRect($hwnd, [ref]$crect)
  $pt = New-Object W32g+POINT; $pt.X = 0; $pt.Y = 0; [void][W32g]::ClientToScreen($hwnd, [ref]$pt)
  $offX = $pt.X - $rect.Left; $offY = $pt.Y - $rect.Top
  $w = $rect.Right - $rect.Left; $h = $rect.Bottom - $rect.Top
  $bmp = New-Object System.Drawing.Bitmap $w, $h
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $hdc = $g.GetHdc(); $okpw = [W32g]::PrintWindow($hwnd, $hdc, 2); $g.ReleaseHdc($hdc); $g.Dispose()
  if (-not $okpw) {
    $g2 = [System.Drawing.Graphics]::FromImage($bmp)
    $g2.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size); $g2.Dispose()
  }
  $canon = ConvertTo-Canonical $bmp $offX $offY $crect.Right $crect.Bottom
  $bmp.Dispose()
  return $canon
}
function Invoke-CheckStep($hwnd, $step, $cid, $si) {
  $canon = Get-CanonicalFrameLive $hwnd
  try {
    $details = @()
    if ($step.template) {
      $repoRoot = Split-Path $PSScriptRoot -Parent
      $tplPath = Join-Path $repoRoot ("assets\templates\" + $step.template)
      $roi = $step.roi; if (-not $roi) { $roi = @(0,0,1280,720) }
      $r = Test-Template $canon $tplPath ([int]$roi[0]) ([int]$roi[1]) ([int]$roi[2]) ([int]$roi[3])
      $min = 0.80; if ($null -ne $step.minScore) { $min = [double]$step.minScore }
      $details += ("tpl {0} score={1:N3} at=({2},{3}) min={4}" -f $step.template, $r.Score, $r.X, $r.Y, $min)
      if ($r.Score -lt $min) { throw "CHECK_FAILED cmd=$cid step=$si template $($step.template) score=$($r.Score) min=$min" }
    }
    if ($step.probes) {
      foreach ($pr in $step.probes) {
        $tol = 40; if ($null -ne $pr.tol) { $tol = [int]$pr.tol }
        $r = Test-PixelProbe $canon ([int]$pr.x) ([int]$pr.y) ([int]$pr.r) ([int]$pr.g) ([int]$pr.b) $tol
        $details += ("probe ({0},{1}) avg=({2},{3},{4}) dist={5:N1} tol={6}" -f $pr.x, $pr.y, $r.AvgR, $r.AvgG, $r.AvgB, $r.Distance, $tol)
        if (-not $r.Pass) { throw "CHECK_FAILED cmd=$cid step=$si probe ($($pr.x),$($pr.y)) dist=$($r.Distance) tol=$tol" }
      }
    }
    Log "CHECK PASS cmd=$cid step=$si $($details -join '; ')"
  } catch {
    try {
      $excDir = Join-Path $base "exceptions"
      if (-not (Test-Path $excDir)) { New-Item -ItemType Directory -Path $excDir -Force | Out-Null }
      $excPath = Join-Path $excDir ("cmd{0}-step{1}.png" -f $cid, $si)
      Capture-Game $hwnd $excPath "printwindow" $false
      Log "CHECK EXCEPTION CAPTURED $excPath"
    } catch {}
    throw
  } finally {
    $canon.Dispose()
  }
}
function Focus-GameBlip($hwnd) {
  [void][W32g]::ShowWindow($hwnd, 9)
  [void][W32g]::BringWindowToTop($hwnd)
  [void][W32g]::SetForegroundWindow($hwnd)
  Start-Sleep -Milliseconds 600
  return $hwnd
}
function Get-GameHwnd {
  $p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
  if (-not $p) { throw "NO_PROCESS" }
  return $p.MainWindowHandle
}
function Drag-Rel($hwnd, $RelX1, $RelY1, $RelX2, $RelY2, $WaitMs, $NoCursor = $false) {
  $rect = New-Object W32g+RECT; [void][W32g]::GetWindowRect($hwnd, [ref]$rect)
  $w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
  $sx1 = [int]($rect.Left + $RelX1*$w); $sy1 = [int]($rect.Top + $RelY1*$h)
  $sx2 = [int]($rect.Left + $RelX2*$w); $sy2 = [int]($rect.Top + $RelY2*$h)
  $p1 = New-Object W32g+POINT; $p1.X=$sx1; $p1.Y=$sy1; [void][W32g]::ScreenToClient($hwnd, [ref]$p1)
  $p2 = New-Object W32g+POINT; $p2.X=$sx2; $p2.Y=$sy2; [void][W32g]::ScreenToClient($hwnd, [ref]$p2)
  Log "DRAG client ($($p1.X),$($p1.Y)) -> ($($p2.X),$($p2.Y)) nocursor=$NoCursor"
  if (-not $NoCursor) { [void][W32g]::SetCursorPos($sx1,$sy1) }
  $lp1 = [IntPtr](($p1.Y -shl 16) -bor ($p1.X -band 0xFFFF))
  [void][W32g]::PostMessage($hwnd, [W32g]::WM_MOUSEMOVE, [IntPtr]::Zero, $lp1)
  Start-Sleep -Milliseconds 250
  [void][W32g]::PostMessage($hwnd, [W32g]::WM_LBUTTONDOWN, [IntPtr]1, $lp1)
  Start-Sleep -Milliseconds 200
  $steps = 24
  for ($i=1; $i -le $steps; $i++) {
    $cx = [int]($p1.X + ($p2.X-$p1.X)*$i/$steps); $cy = [int]($p1.Y + ($p2.Y-$p1.Y)*$i/$steps)
    $sx = [int]($sx1 + ($sx2-$sx1)*$i/$steps); $sy = [int]($sy1 + ($sy2-$sy1)*$i/$steps)
    if (-not $NoCursor) { [void][W32g]::SetCursorPos($sx,$sy) }
    $lp = [IntPtr](($cy -shl 16) -bor ($cx -band 0xFFFF))
    [void][W32g]::PostMessage($hwnd, [W32g]::WM_MOUSEMOVE, [IntPtr]1, $lp)
    Start-Sleep -Milliseconds 35
  }
  Start-Sleep -Milliseconds 200
  $lp2 = [IntPtr](($p2.Y -shl 16) -bor ($p2.X -band 0xFFFF))
  [void][W32g]::PostMessage($hwnd, [W32g]::WM_LBUTTONUP, [IntPtr]::Zero, $lp2)
  Log "DRAG posted"
  Start-Sleep -Milliseconds $WaitMs
}
function Wheel-Rel($hwnd, $RelX, $RelY, $Notches, $WaitMs) {
  $rect = New-Object W32g+RECT; [void][W32g]::GetWindowRect($hwnd, [ref]$rect)
  $w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
  $sx = [int]($rect.Left + $RelX*$w); $sy = [int]($rect.Top + $RelY*$h)
  [void][W32g]::SetCursorPos($sx,$sy)
  Start-Sleep -Milliseconds 250
  $lparam = [IntPtr](($sy -shl 16) -bor ($sx -band 0xFFFF))
  for ($i=0; $i -lt [Math]::Abs($Notches); $i++) {
    $delta = if ($Notches -lt 0) { -120 } else { 120 }
    $wparam = [IntPtr]([uint32]((($delta -band 0xFFFF)) -shl 16))
    $okw = [W32g]::PostMessage($hwnd, [W32g]::WM_MOUSEWHEEL, $wparam, $lparam)
    Log "WHEEL notch delta=$delta ok=$okw at=($sx,$sy)"
    Start-Sleep -Milliseconds 120
  }
  Start-Sleep -Milliseconds $WaitMs
}
function Click-Rel($hwnd, $RelX, $RelY, $WaitMs, $NoCursor = $false) {
  $rect = New-Object W32g+RECT; [void][W32g]::GetWindowRect($hwnd, [ref]$rect)
  $w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
  $sx = [int]($rect.Left + $RelX*$w); $sy = [int]($rect.Top + $RelY*$h)
  $pt = New-Object W32g+POINT; $pt.X=$sx; $pt.Y=$sy
  [void][W32g]::ScreenToClient($hwnd, [ref]$pt)
  $scok = $null; $cur = New-Object W32g+POINT
  if (-not $NoCursor) { $scok = [W32g]::SetCursorPos($sx,$sy) }
  [void][W32g]::GetCursorPos([ref]$cur)
  Log "CLICK rel=($RelX,$RelY) screen=($sx,$sy) client=($($pt.X),$($pt.Y)) nocursor=$NoCursor SetCursorPos=$scok cursor=($($cur.X),$($cur.Y)) fg=$([W32g]::GetForegroundWindow()) hwnd=$hwnd"
  $lparam = [IntPtr](($pt.Y -shl 16) -bor ($pt.X -band 0xFFFF))
  $m1 = [W32g]::PostMessage($hwnd, [W32g]::WM_MOUSEMOVE, [IntPtr]::Zero, $lparam)
  Start-Sleep -Milliseconds 350
  $d1 = [W32g]::PostMessage($hwnd, [W32g]::WM_LBUTTONDOWN, [IntPtr]1, $lparam)
  Start-Sleep -Milliseconds 200
  $u1 = [W32g]::PostMessage($hwnd, [W32g]::WM_LBUTTONUP, [IntPtr]::Zero, $lparam)
  Log "POST move=$m1 down=$d1 up=$u1"
  Start-Sleep -Milliseconds $WaitMs
}

$lastId = $null
# initialise done file
[System.IO.File]::WriteAllText($donePath, '{"id":0,"status":"ready"}')
while ($true) {
  if (Test-Path $stopPath) {
    try { Remove-Item $stopPath -Force } catch {}
    Log "WORKER STOP requested, exiting"
    break
  }
  if (Test-Path $cmdPath) {
    try {
      $raw = [System.IO.File]::ReadAllText($cmdPath)
      $cmd = $raw | ConvertFrom-Json
      $cid = $cmd.id
      if ($null -ne $cid -and $cid -ne $lastId) {
        $lastId = $cid
        Log "CMD id=$cid action=$($cmd.action) relx=$($cmd.relx) rely=$($cmd.rely) out=$($cmd.out)"
        Report-ElevationState
        $status = "ok"; $errMsg = ""
        try {
          $noFocus = ($cmd.focus -eq $false)
          $method = "screen"; if ($cmd.capture) { $method = [string]$cmd.capture }
          Log "CMD id=$cid nofocus=$noFocus capture=$method"
          if ($cmd.action -eq "sequence") {
            $hwnd = Get-GameHwnd
            $blipMode = ($cmd.focusblip -eq $true)
            Log "SEQUENCE steps=$($cmd.steps.Count) focusblip=$blipMode"
            $si = 0
            foreach ($step in $cmd.steps) {
              $si++
              $stepNoFocus = ($step.focus -eq $false)
              $waitS = 1500; if ($step.wait) { $waitS = [int]$step.wait }
              $prevFg = [IntPtr]::Zero; $didBlip = $false
              if (-not $stepNoFocus) {
                if ($blipMode) {
                  $prevFg = [W32g]::GetForegroundWindow()
                  [void](Focus-GameBlip $hwnd); $didBlip = $true
                } else { $hwnd = Focus-Game }
              }
              $innerWait = $waitS
              if ($didBlip) { $innerWait = [Math]::Min($waitS, 400) }
              Log "STEP $si/$($cmd.steps.Count) action=$($step.action) nofocus=$stepNoFocus blip=$didBlip wait=$waitS"
              if ($step.action -eq "click") {
                Click-Rel $hwnd ([double]$step.relx) ([double]$step.rely) $innerWait $stepNoFocus
              } elseif ($step.action -eq "drag") {
                Drag-Rel $hwnd ([double]$step.relx) ([double]$step.rely) ([double]$step.relx2) ([double]$step.rely2) $innerWait $stepNoFocus
              } elseif ($step.action -eq "check") {
                Invoke-CheckStep $hwnd $step $cid $si
                if (-not $didBlip) { Start-Sleep -Milliseconds $innerWait }
              } else {
                Log "STEP $si unknown action $($step.action)"
                Start-Sleep -Milliseconds $innerWait
              }
              if ($didBlip) {
                if ($prevFg -ne [IntPtr]::Zero -and $prevFg -ne $hwnd) { [void][W32g]::SetForegroundWindow($prevFg) }
                $rem = $waitS - $innerWait
                if ($rem -gt 0) { Start-Sleep -Milliseconds $rem }
              }
            }
            $outP = $cmd.out
            if ($outP) { Capture-Game $hwnd $outP $method $false }
          } else {
            if ($noFocus) { $hwnd = Get-GameHwnd } else { $hwnd = Focus-Game }
            if ($cmd.action -eq "click") {
              $wait = 2500; if ($cmd.wait) { $wait = [int]$cmd.wait }
              Click-Rel $hwnd ([double]$cmd.relx) ([double]$cmd.rely) $wait $noFocus
            } elseif ($cmd.action -eq "drag") {
              $wait = 1500; if ($cmd.wait) { $wait = [int]$cmd.wait }
              Drag-Rel $hwnd ([double]$cmd.relx) ([double]$cmd.rely) ([double]$cmd.relx2) ([double]$cmd.rely2) $wait $noFocus
            } elseif ($cmd.action -eq "wheel") {
              $wait = 2000; if ($cmd.wait) { $wait = [int]$cmd.wait }
              $notches = -5; if ($null -ne $cmd.notches) { $notches = [int]$cmd.notches }
              Wheel-Rel $hwnd ([double]$cmd.relx) ([double]$cmd.rely) $notches $wait
            } elseif ($cmd.action -eq "check") {
              $wait = 500; if ($cmd.wait) { $wait = [int]$cmd.wait }
              Invoke-CheckStep $hwnd $cmd $cid 0
              Start-Sleep -Milliseconds $wait
            }
            $outP = $cmd.out
            if ($outP) { Capture-Game $hwnd $outP $method (-not $noFocus) }
          }
        } catch {
          $status = "error"; $errMsg = $_.Exception.Message
          Log "CMD ERROR id=$cid $($_.Exception.Message)"
        }
        $doneObj = @{ id=$cid; status=$status; error=$errMsg; out=$cmd.out }
        [System.IO.File]::WriteAllText($donePath, ($doneObj | ConvertTo-Json -Compress))
        Log "DONE id=$cid status=$status"
      }
    } catch {
      Log "poll error: $($_.Exception.Message)"
    }
  }
  Start-Sleep -Milliseconds 400
}
Log "WORKER END"
