# One-shot ELEVATED click variant - fallback only, for when the game still runs
# elevated. Preferred mode (Step 0 de-escalated game): use pilot_worker_elev.ps1
# or the normal-integrity pilot/capture scripts from a regular shell (no UAC).
param(
  [Parameter(Mandatory=$true)][double]$RelX,
  [Parameter(Mandatory=$true)][double]$RelY,
  [string]$OutPath = "$PSScriptRoot\..\captures\elev_click.png",
  [int]$WaitMs = 2500
)
$logPath = "$OutPath.log.txt"
function Log($m) { "$(Get-Date -Format o) $m" | Tee-Object -FilePath $logPath -Append }
Set-Content -Path $logPath -Value ""
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI7 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI7]::SetProcessDpiAwareness(2)
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class W32f {
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetClientRect(IntPtr h, out RECT r);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool ScreenToClient(IntPtr h, ref POINT p);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
  [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr h);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll", SetLastError=true)] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll", SetLastError=true)] public static extern uint SendInput(uint n, INPUT[] inp, int sz);
  [DllImport("user32.dll")] public static extern IntPtr GetForegroundWindow();
  [DllImport("kernel32.dll")] public static extern IntPtr OpenProcess(uint a, bool i, uint pid);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool OpenProcessToken(IntPtr hp, uint acc, out IntPtr tok);
  [DllImport("advapi32.dll", SetLastError=true)] public static extern bool GetTokenInformation(IntPtr tok, int cls, out uint info, uint len, out uint rl);
  [DllImport("kernel32.dll")] public static extern bool CloseHandle(IntPtr h);
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int Left, Top, Right, Bottom; }
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public MOUSEINPUT mi; }
  [StructLayout(LayoutKind.Sequential)] public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public UIntPtr dwExtraInfo; }
  public static int ElevationOf(uint pid) {
    IntPtr hp = OpenProcess(0x1000, false, pid); if (hp == IntPtr.Zero) return -1;
    IntPtr tok; if (!OpenProcessToken(hp, 0x0008, out tok)) { CloseHandle(hp); return -2; }
    uint info; uint rl; bool ok = GetTokenInformation(tok, 20, out info, 4, out rl);
    CloseHandle(tok); CloseHandle(hp); return ok ? (int)info : -3;
  }
  public const uint WM_MOUSEMOVE = 0x0200;
  public const uint WM_LBUTTONDOWN = 0x0201;
  public const uint WM_LBUTTONUP = 0x0202;
  public const uint SWP_NOMOVE = 0x0002; public const uint SWP_NOSIZE = 0x0001; public const uint SWP_SHOWWINDOW = 0x0040;
}
"@
Log "START elev=$([W32f]::ElevationOf([uint32]$PID)) pid=$PID RelX=$RelX RelY=$RelY"
$HWND_TOPMOST = [IntPtr](-1); $HWND_NOTTOPMOST = [IntPtr](-2)
$p = Get-Process -Name Langrisser -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne 0 } | Select-Object -First 1
if (-not $p) { Log "NO_PROCESS"; exit 1 }
$hwnd = $p.MainWindowHandle
Log "game pid=$($p.Id) elev=$([W32f]::ElevationOf([uint32]$p.Id)) hwnd=$hwnd"
[void][W32f]::ShowWindow($hwnd, 9)
[void][W32f]::SetWindowPos($hwnd, $HWND_TOPMOST, 0,0,0,0, [W32f]::SWP_NOMOVE -bor [W32f]::SWP_NOSIZE -bor [W32f]::SWP_SHOWWINDOW)
[void][W32f]::BringWindowToTop($hwnd)
$fgok = [W32f]::SetForegroundWindow($hwnd)
Start-Sleep -Milliseconds 700
Log "foreground ok=$fgok fg=$([W32f]::GetForegroundWindow())"
$rect = New-Object W32f+RECT; [void][W32f]::GetWindowRect($hwnd, [ref]$rect)
$crect = New-Object W32f+RECT; [void][W32f]::GetClientRect($hwnd, [ref]$crect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
$sx = [int]($rect.Left + $RelX*$w); $sy = [int]($rect.Top + $RelY*$h)
$pt = New-Object W32f+POINT; $pt.X=$sx; $pt.Y=$sy
[void][W32f]::ScreenToClient($hwnd, [ref]$pt)
Log "WINDOW L=$($rect.Left) T=$($rect.Top) W=$w H=$h CLIENT=$($crect.Right)x$($crect.Bottom) SCREEN=($sx,$sy) CLIENTPT=($($pt.X),$($pt.Y))"
$scok = [W32f]::SetCursorPos($sx,$sy); $scerr = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
$cur = New-Object W32f+POINT; [void][W32f]::GetCursorPos([ref]$cur)
Log "SetCursorPos ok=$scok err=$scerr cursor_now=($($cur.X),$($cur.Y)) expected=($sx,$sy)"
$lparam = [IntPtr](($pt.Y -shl 16) -bor ($pt.X -band 0xFFFF))
$m1 = [W32f]::PostMessage($hwnd, [W32f]::WM_MOUSEMOVE, [IntPtr]::Zero, $lparam); $e1 = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
Start-Sleep -Milliseconds 350
$d1 = [W32f]::PostMessage($hwnd, [W32f]::WM_LBUTTONDOWN, [IntPtr]1, $lparam); $e2 = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
Log "PostMessage MOVE=$m1 err=$e1 DOWN=$d1 err=$e2"
Start-Sleep -Milliseconds 200
$u1 = [W32f]::PostMessage($hwnd, [W32f]::WM_LBUTTONUP, [IntPtr]::Zero, $lparam); $e3 = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
Log "PostMessage UP=$u1 err=$e3"
Start-Sleep -Milliseconds $WaitMs
[void][W32f]::GetWindowRect($hwnd, [ref]$rect)
$w=$rect.Right-$rect.Left; $h=$rect.Bottom-$rect.Top
$bmp = New-Object System.Drawing.Bitmap $w, $h
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.CopyFromScreen($rect.Left, $rect.Top, 0, 0, $bmp.Size)
$g.Dispose()
[void][W32f]::SetWindowPos($hwnd, $HWND_NOTTOPMOST, 0,0,0,0, [W32f]::SWP_NOMOVE -bor [W32f]::SWP_NOSIZE)
$dir = Split-Path $OutPath -Parent
if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
$bmp.Save($OutPath, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Log "SAVED $OutPath"
Log "END"
