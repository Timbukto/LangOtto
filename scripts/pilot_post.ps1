# One-shot PostMessage click prototype (superseded by pilot_worker_elev.ps1).
# Works from a normal shell against a de-escalated (Step 0) game; see check_elevation.ps1.
param(
  [Parameter(Mandatory=$true)][double]$RelX,
  [Parameter(Mandatory=$true)][double]$RelY,
  [string]$OutPath = "$PSScriptRoot\..\captures\post_click.png",
  [int]$WaitMs = 2500
)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI4 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI4]::SetProcessDpiAwareness(2)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32e {
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool ClientToScreen(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  public const uint WM_MOUSEMOVE = 0x0200;
  public const uint WM_LBUTTONDOWN = 0x0201;
  public const uint WM_LBUTTONUP = 0x0202;
  public const uint SWP_NOMOVE = 0x0002;
  public const uint SWP_NOSIZE = 0x0001;
  public const uint SWP_SHOWWINDOW = 0x0040;
}
"@
$HWND_TOPMOST = [IntPtr](-1); $HWND_NOTTOPMOST = [IntPtr](-2)
$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Write-Output "NO_PROCESS"; exit 1 }
$hwnd = $p.MainWindowHandle
[void][W32e]::ShowWindow($hwnd, 9)
[void][W32e]::SetWindowPos($hwnd, $HWND_TOPMOST, 0,0,0,0, [W32e]::SWP_NOMOVE -bor [W32e]::SWP_NOSIZE -bor [W32e]::SWP_SHOWWINDOW)
[void][W32e]::BringWindowToTop($hwnd)
[void][W32e]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 700
$rect = New-Object W32e+RECT; [void][W32e]::GetWindowRect($hwnd, [ref]$rect)
$crect = New-Object W32e+RECT; [void][W32e]::GetClientRect($hwnd, [ref]$crect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
$sx = [int]($rect.Left + $RelX*$w); $sy = [int]($rect.Top + $RelY*$h)
$pt = New-Object W32e+POINT; $pt.X=$sx; $pt.Y=$sy
$ok1 = [W32e]::ScreenToClient($hwnd, [ref]$pt)
Write-Output "WINDOW L=$($rect.Left) T=$($rect.Top) W=$w H=$h CLIENT w=$($crect.Right) h=$($crect.Bottom) SCREEN=($sx,$sy) CLIENTPT=($($pt.X),$($pt.Y)) s2c=$ok1 FG=$([W32e]::GetForegroundWindow()) hwnd=$hwnd"
[void][W32e]::SetCursorPos($sx,$sy)
Start-Sleep -Milliseconds 400
$cur = New-Object W32e+POINT; [void][W32e]::GetCursorPos([ref]$cur)
Write-Output "CURSOR_VERIFY ($($cur.X),$($cur.Y)) expected ($sx,$sy)"
$lparam = [IntPtr](($pt.Y -shl 16) -bor ($pt.X -band 0xFFFF))
# mouse move, down, up via PostMessage
$m1 = [W32e]::PostMessage($hwnd, [W32e]::WM_MOUSEMOVE, [IntPtr]::Zero, $lparam)
Start-Sleep -Milliseconds 300
$d1 = [W32e]::PostMessage($hwnd, [W32e]::WM_LBUTTONDOWN, [IntPtr]1, $lparam)
Write-Output "POST move=$m1 down=$d1"
Start-Sleep -Milliseconds 200
$u1 = [W32e]::PostMessage($hwnd, [W32e]::WM_LBUTTONUP, [IntPtr]::Zero, $lparam)
Write-Output "POST up=$u1"
Start-Sleep -Milliseconds $WaitMs
[void][W32e]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$g.Dispose()
[void][W32e]::SetWindowPos($hwnd, $HWND_NOTTOPMOST, 0,0,0,0, [W32e]::SWP_NOMOVE -bor [W32e]::SWP_NOSIZE)
$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "SAVED $OutPath"
