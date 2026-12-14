# Window screenshot (PrintWindow, screen-copy fallback). Preferred mode:
# de-escalated game (Elevation=0, Step 0) + normal shell; see check_elevation.ps1
# if foreground/capture looks wrong (elevation mismatch).
param(
  [string]$OutPath = "$PSScriptRoot\..\captures\main_current.png",
  [string]$ProcessName = "Langrisser"
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class Win32 {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool PrintWindow(IntPtr h, IntPtr hdc, uint flags);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
}
"@

$procs = Get-Process -Name $ProcessName -ErrorAction SilentlyContinue
if (-not $procs) {
  Write-Output "NO_PROCESS:$ProcessName"
  exit 0
}
foreach ($p in $procs) {
  Write-Output "PROC $($p.ProcessName) PID=$($p.Id) MainWindowTitle='$($p.MainWindowTitle)' MainWindowHandle=$($p.MainWindowHandle)"
  if ($p.MainWindowHandle -ne 0) {
    $rect = New-Object Win32+RECT
    [void][Win32]::GetWindowRect($p.MainWindowHandle, [ref]$rect)
    Write-Output "RECT L=$($rect.Left) T=$($rect.Top) R=$($rect.Right) B=$($rect.Bottom) W=$($rect.Right-$rect.Left) H=$($rect.Bottom-$rect.Top)"
  }
}

$p = $procs | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_MAIN_WINDOW"; exit 0 }
$hwnd = $p.MainWindowHandle

# Bring to foreground (supervised, user asked us to pilot)
[void][Win32]::ShowWindow($hwnd, 9)  # SW_RESTORE
[void][Win32]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 600

$rect = New-Object Win32+RECT
[void][Win32]::GetWindowRect($hwnd, [ref]$rect)
$w = $rect.Right - $rect.Left
$h = $rect.Bottom - $rect.Top
Write-Output "CAPTURE_RECT L=$($rect.Left) T=$($rect.Top) W=$w H=$h"

$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }

# Try PrintWindow first (window-only), fall back to screen copy of rect
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$hdc = $g.GetHdc()
$ok = [Win32]::PrintWindow($hwnd, $hdc, 2)  # PW_RENDERFULLCONTENT
$g.ReleaseHdc($hdc)
if (-not $ok) {
  Write-Output "PrintWindow failed, falling back to screen copy"
  $g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
}
$g.Dispose()
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "SAVED $OutPath"
