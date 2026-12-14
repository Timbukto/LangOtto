# One-shot click prototype (superseded by pilot_worker_elev.ps1). Works from a
# normal shell against a de-escalated (Step 0) game; see check_elevation.ps1.
param(
  [Parameter(Mandatory=$true)][double]$RelX,
  [Parameter(Mandatory=$true)][double]$RelY,
  [string]$OutPath = "$PSScriptRoot\..\captures\after_click.png",
  [int]$WaitMs = 1800
)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI2 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI2]::SetProcessDpiAwareness(2)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32c {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint flags, uint dx, uint dy, uint data, UIntPtr extra);
  public const uint LEFTDOWN = 0x0002;
  public const uint LEFTUP = 0x0004;
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_PROCESS"; exit 1 }
$hwnd = $p.MainWindowHandle
[void][W32c]::ShowWindow($hwnd, 9)
[void][W32c]::BringWindowToTop($hwnd)
[void][W32c]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 500
$rect = New-Object W32c+RECT
[void][W32c]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
$x = [int]($rect.Left + $RelX * $w)
$y = [int]($rect.Top + $RelY * $h)
Write-Output "WINDOW L=$($rect.Left) T=$($rect.Top) W=$w H=$h CLICK phys=($x,$y) rel=($RelX,$RelY)"
[void][W32c]::SetCursorPos($x, $y)
Start-Sleep -Milliseconds 250
[W32c]::mouse_event([W32c]::LEFTDOWN, 0, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds 120
[W32c]::mouse_event([W32c]::LEFTUP, 0, 0, 0, [UIntPtr]::Zero)
Start-Sleep -Milliseconds $WaitMs
# re-measure (window may have moved/resized)
[void][W32c]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
Write-Output "AFTER L=$($rect.Left) T=$($rect.Top) W=$w H=$h"
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$g.Dispose()
$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "SAVED $OutPath"
