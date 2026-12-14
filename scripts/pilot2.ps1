# One-shot click prototype (superseded by pilot_worker_elev.ps1). Works from a
# normal shell against a de-escalated (Step 0) game; see check_elevation.ps1.
param(
  [double]$RelX = -1,
  [double]$RelY = -1,
  [string]$OutPath = "$PSScriptRoot\..\captures\pilot2.png",
  [int]$WaitMs = 2000,
  [switch]$NoClick
)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI3 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI3]::SetProcessDpiAwareness(2)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32d {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr after, int x, int y, int cx, int cy, uint flags);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("user32.dll", SetLastError=true)] public static extern uint SendInput(uint n, INPUT[] inp, int sz);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, uint dx, uint dy, uint d, UIntPtr e);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public MOUSEINPUT mi; }
  [StructLayout(LayoutKind.Sequential)] public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public UIntPtr dwExtraInfo; }
  public static uint ClickDown() {
    INPUT[] i = new INPUT[1]; i[0].type = 0; i[0].mi.dwFlags = 0x0002;
    return SendInput(1, i, Marshal.SizeOf(typeof(INPUT)));
  }
  public static uint ClickUp() {
    INPUT[] i = new INPUT[1]; i[0].type = 0; i[0].mi.dwFlags = 0x0004;
    return SendInput(1, i, Marshal.SizeOf(typeof(INPUT)));
  }
  public const uint SWP_NOMOVE = 0x0002;
  public const uint SWP_NOSIZE = 0x0001;
  public const uint SWP_SHOWWINDOW = 0x0040;
}
"@
$HWND_TOPMOST = [IntPtr](-1)
$HWND_NOTTOPMOST = [IntPtr](-2)
$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_PROCESS"; exit 1 }
$hwnd = $p.MainWindowHandle
[void][W32d]::ShowWindow($hwnd, 9)
[void][W32d]::SetWindowPos($hwnd, $HWND_TOPMOST, 0, 0, 0, 0, [W32d]::SWP_NOMOVE -bor [W32d]::SWP_NOSIZE -bor [W32d]::SWP_SHOWWINDOW)
[void][W32d]::BringWindowToTop($hwnd)
$fgok = [W32d]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 700
Write-Output "FGok=$fgok FG=$([W32d]::GetForegroundWindow()) hwnd=$hwnd INPUT_SIZE=$([System.Runtime.InteropServices.Marshal]::SizeOf([type][W32d+INPUT]))"
$rect = New-Object W32d+RECT
[void][W32d]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
Write-Output "WINDOW L=$($rect.Left) T=$($rect.Top) W=$w H=$h"

if (-not $NoClick -and $RelX -ge 0) {
  $tx = [int]($rect.Left + $RelX * $w)
  $ty = [int]($rect.Top + $RelY * $h)
  $cur = New-Object W32d+POINT
  [void][W32d]::GetCursorPos([ref]$cur)
  Write-Output "CURSOR from ($($cur.X),$($cur.Y)) to ($tx,$ty) rel=($RelX,$RelY)"
  # gradual move so Unity gets hover frames
  $steps = 12
  for ($i=1; $i -le $steps; $i++) {
    $mx = [int]($cur.X + ($tx-$cur.X)*$i/$steps)
    $my = [int]($cur.Y + ($ty-$cur.Y)*$i/$steps)
    [void][W32d]::SetCursorPos($mx, $my)
    Start-Sleep -Milliseconds 30
  }
  Start-Sleep -Milliseconds 300
  $rd = [W32d]::ClickDown()
  Write-Output "SendInput DOWN returned $rd err=$([System.Runtime.InteropServices.Marshal]::GetLastWin32Error())"
  if ($rd -eq 0) { [W32d]::mouse_event(0x0002,0,0,0,[UIntPtr]::Zero) }
  Start-Sleep -Milliseconds 180
  $ru = [W32d]::ClickUp()
  Write-Output "SendInput UP returned $ru"
  if ($ru -eq 0) { [W32d]::mouse_event(0x0004,0,0,0,[UIntPtr]::Zero) }
  Start-Sleep -Milliseconds $WaitMs
}

[void][W32d]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
Write-Output "AFTER L=$($rect.Left) T=$($rect.Top) W=$w H=$h FG=$([W32d]::GetForegroundWindow())"
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$g.Dispose()
# drop topmost again so user's OpenCode use isn't blocked
[void][W32d]::SetWindowPos($hwnd, $HWND_NOTTOPMOST, 0, 0, 0, 0, [W32d]::SWP_NOMOVE -bor [W32d]::SWP_NOSIZE)
$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "SAVED $OutPath"
