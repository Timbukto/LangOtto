# DPI-aware window screenshot. Preferred mode: de-escalated game (Elevation=0,
# Step 0) + normal shell. If SetForegroundWindow=False / wrong window content,
# check elevation mismatch with scripts\check_elevation.ps1.
param([string]$OutPath = "$PSScriptRoot\..\captures\main_dpi.png")

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
}
"@
# 2 = PROCESS_PER_MONITOR_DPI_AWARE, 1 = SYSTEM
$r1 = [DPI]::SetProcessDpiAwareness(2)
Write-Output "SetProcessDpiAwareness(2) hr=$r1"

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32b {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
}
"@

Write-Output "Screen Primary $([System.Windows.Forms.Screen]::PrimaryScreen.Bounds) Working $([System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea)"
$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_PROCESS"; exit 0 }
$hwnd = $p.MainWindowHandle
[void][W32b]::ShowWindow($hwnd, 9)
[void][W32b]::BringWindowToTop($hwnd)
$fg = [W32b]::SetForegroundWindow($hwnd)
Write-Output "SetForegroundWindow=$fg FG=$([W32b]::GetForegroundWindow()) hwnd=$hwnd"
Start-Sleep -Milliseconds 800

$rect = New-Object W32b+RECT
[void][W32b]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
Write-Output "RECT L=$($rect.Left) T=$($rect.Top) R=$($rect.Right) B=$($rect.Bottom) W=$w H=$h"

$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$g.Dispose()
$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "SAVED $OutPath"
