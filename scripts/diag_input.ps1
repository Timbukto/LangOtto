Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI5 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI5]::SetProcessDpiAwareness(2)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Diag {
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint access, bool inherit, uint pid);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool OpenProcessToken(IntPtr hp, uint acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool GetTokenInformation(IntPtr tok, int cls, out uint info, uint len, out uint retlen);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  public static int ElevationOf(uint pid) {
    IntPtr hp = OpenProcess(0x1000, false, pid); // PROCESS_QUERY_LIMITED_INFORMATION
    if (hp == IntPtr.Zero) return -1;
    IntPtr tok;
    if (!OpenProcessToken(hp, 0x0008, out tok)) { CloseHandle(hp); return -2; } // TOKEN_QUERY
    uint info; uint rl;
    bool ok = GetTokenInformation(tok, 20, out info, 4, out rl); // TokenElevation
    CloseHandle(tok); CloseHandle(hp);
    if (!ok) return -3;
    return (int)info;
  }
}
"@
Write-Output "whoami: $(whoami)"
$id = [System.Security.Principal.WindowsIdentity]::GetCurrent()
$pr = New-Object System.Security.Principal.WindowsPrincipal($id)
Write-Output "Our IsAdmin=$($pr.IsInRole([System.Security.Principal.WindowsBuiltInRole]::Administrator))"
Write-Output "Our PID=$PID Elevation=$([Diag]::ElevationOf([uint32]$PID))"

$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Select-Object -First 1
if ($p) {
  Write-Output "Langrisser PID=$($p.Id) Elevation=$([Diag]::ElevationOf([uint32]$p.Id)) HWND=$($p.MainWindowHandle)"
  $procId = [uint32]0
  [void][Diag]::GetWindowThreadProcessId($p.MainWindowHandle, [ref]$procId)
  Write-Output "HWND owner PID=$procId"
} else { Write-Output "NO Langrisser" }

$cur = New-Object Diag+POINT
[void][Diag]::GetCursorPos([ref]$cur)
Write-Output "cursor start ($($cur.X),$($cur.Y))"
foreach ($t in @(@(1049,802), @(960,600), @(500,500))) {
  $ok = [Diag]::SetCursorPos($t[0], $t[1])
  $err = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
  $c2 = New-Object Diag+POINT; [void][Diag]::GetCursorPos([ref]$c2)
  Start-Sleep -Milliseconds 300
  $c3 = New-Object Diag+POINT; [void][Diag]::GetCursorPos([ref]$c3)
  Write-Output "SetCursorPos($($t[0]),$($t[1])) ok=$ok err=$err immediate=($($c2.X),$($c2.Y)) after300ms=($($c3.X),$($c3.Y))"
}
if ($p) {
  $posted = [Diag]::PostMessage($p.MainWindowHandle, 0x0200, [IntPtr]::Zero, [IntPtr]((545 -band 0xFFFF) -bor (729 -shl 16)))
  $err2 = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
  Write-Output "PostMessage WM_MOUSEMOVE to Langrisser=$posted err=$err2 FG=$([Diag]::GetForegroundWindow()) hwnd=$($p.MainWindowHandle)"
}
Write-Output "GUIDANCE: preferred state is game Elevation=0 + shell Elevation=0 (Step 0: scripts\setup_no_uac.ps1, then close+relaunch the game). If game=1 and shell=0, either de-escalate or run the worker elevated (fallback). Quick verdict: scripts\check_elevation.ps1"
