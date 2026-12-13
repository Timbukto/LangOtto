param([string]$OutPath = "C:\Users\timda\projects\LangOtto\captures\main_max.png")
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32 {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool IsZoomed(IntPtr h);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
}
"@
$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_PROCESS"; exit 0 }
$hwnd = $p.MainWindowHandle
Write-Output "before IsZoomed=$([W32]::IsZoomed($hwnd))"
[void][W32]::ShowWindow($hwnd, 3)  # SW_MAXIMIZE
[void][W32]::BringWindowToTop($hwnd)
[void][W32]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 1200
Write-Output "after IsZoomed=$([W32]::IsZoomed($hwnd))"
$rect = New-Object W32+RECT
[void][W32]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
Write-Output "RECT L=$($rect.Left) T=$($rect.Top) W=$w H=$h"
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$g.Dispose()
$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "SAVED $OutPath"
