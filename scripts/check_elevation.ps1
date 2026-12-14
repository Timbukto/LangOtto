# Elevation state check (run from the SAME shell that will drive the pilot).
# Preferred state (Step 0 / de-escalated): game Elevation=0 + this shell
# Elevation=0 -> capture, foreground and input work at normal integrity,
# no UAC/elevated worker needed.
# Exit codes: 0 = matched pair (either de-escalated or both-elevated fallback),
#             1 = mismatch (game elevated, shell normal) or no game process.
param([string]$InstallDir = 'C:\langrisser')
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class ElevCheck {
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a, bool i, uint pid);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool OpenProcessToken(IntPtr hp, uint acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool GetTokenInformation(IntPtr tok, int cls, out uint info, uint len, out uint rl);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  public static int ElevationOf(uint pid) {
    IntPtr hp = OpenProcess(0x1000, false, pid); if (hp == IntPtr.Zero) return -1;
    IntPtr tok; if (!OpenProcessToken(hp, 0x0008, out tok)) { CloseHandle(hp); return -2; }
    uint info; uint rl; bool ok = GetTokenInformation(tok, 20, out info, 4, out rl);
    CloseHandle(tok); CloseHandle(hp); return ok ? (int)info : -3;
  }
}
"@
$id = [Security.Principal.WindowsIdentity]::GetCurrent()
$pr = New-Object Security.Principal.WindowsPrincipal($id)
$shellElev = [ElevCheck]::ElevationOf([uint32]$PID)
Write-Output "SHELL user=$($id.Name) IsAdmin=$($pr.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) Elevation=$shellElev PID=$PID"
$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
foreach ($leaf in @('PDLauncher.exe', 'PDLaunch.bin')) {
  $name = Join-Path $InstallDir "Launcher\$leaf"
  $val = ''
  if (Test-Path $key) { $val = (Get-ItemProperty $key -ErrorAction SilentlyContinue).$name }
  if ($val) { Write-Output "SHIM $name = $val" } else { Write-Output "SHIM $name = <not set>" }
}
$procs = Get-Process -Name Langrisser, PDLauncher -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 }
if (-not $procs) {
  Write-Output "VERDICT NO_PROCESS: game is not running. Apply Step 0 (scripts\setup_no_uac.ps1), launch via the shortcut, log in, then re-run this check."
  exit 1
}
$verdict = 0
foreach ($p in $procs) {
  $e = [ElevCheck]::ElevationOf([uint32]$p.Id)
  Write-Output "GAME PID=$($p.Id) Name=$($p.ProcessName) Elevation=$e Title='$($p.MainWindowTitle)'"
  if ($p.ProcessName -eq 'Langrisser' -and $e -eq 1 -and $shellElev -eq 0) { $verdict = 1 }
}
if ($verdict -eq 1) {
  Write-Output "VERDICT MISMATCH: game elevated but this shell is normal - foreground/cursor/input will fail.`n  Preferred fix: close game, run scripts\setup_no_uac.ps1, relaunch (de-escalated).`n  Fallback: start scripts\pilot_worker_elev.ps1 elevated (RunAs) for this session."
} else {
  $gameElev = ($procs | Where-Object ProcessName -eq 'Langrisser' | Select-Object -First 1 | ForEach-Object { [ElevCheck]::ElevationOf([uint32]$_.Id) })
  if ($gameElev -eq 0) {
    Write-Output "VERDICT OK (de-escalated): game + shell at normal integrity - run capture/worker from this shell, no UAC needed."
  } else {
    Write-Output "VERDICT OK (elevated fallback): matched elevated pair works, but prefer Step 0 de-escalation (scripts\setup_no_uac.ps1) so no UAC is needed."
  }
}
exit $verdict
