# Diagnostic only: moves the real cursor via absolute SendInput. For elevation
# state itself, prefer scripts\check_elevation.ps1 (no cursor movement).
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class DPI6 {
  [DllImport("shcore.dll")] public static extern int SetProcessDpiAwareness(int value);
}
"@
[void][DPI6]::SetProcessDpiAwareness(2)
Add-Type @"
using System;
using System.Runtime.InteropServices;
public class AbsIn {
  [DllImport("user32.dll", SetLastError=true)] public static extern uint SendInput(uint n, INPUT[] inp, int sz);
  [DllImport("user32.dll")] public static extern bool GetCursorPos(out POINT p);
  [DllImport("user32.dll")] public static extern int GetSystemMetrics(int idx);
  [StructLayout(LayoutKind.Sequential)] public struct POINT { public int X, Y; }
  [StructLayout(LayoutKind.Sequential)] public struct INPUT { public uint type; public MOUSEINPUT mi; }
  [StructLayout(LayoutKind.Sequential)] public struct MOUSEINPUT { public int dx; public int dy; public uint mouseData; public uint dwFlags; public uint time; public UIntPtr dwExtraInfo; }
  public static uint MoveAbs(int x, int y, int w, int h) {
    int nx = (int)((long)x * 65535 / (w - 1));
    int ny = (int)((long)y * 65535 / (h - 1));
    INPUT[] i = new INPUT[1];
    i[0].type = 0; i[0].mi.dx = nx; i[0].mi.dy = ny; i[0].mi.dwFlags = 0x8001; // ABSOLUTE|MOVE
    return SendInput(1, i, Marshal.SizeOf(typeof(INPUT)));
  }
}
"@
$sw = [AbsIn]::GetSystemMetrics(0); $sh = [AbsIn]::GetSystemMetrics(1)
Write-Output "screen metrics physical $sw x $sh"
$cur = New-Object AbsIn+POINT; [void][AbsIn]::GetCursorPos([ref]$cur)
Write-Output "cursor start ($($cur.X),$($cur.Y))"
$r = [AbsIn]::MoveAbs(1049, 802, $sw, $sh)
$e = [System.Runtime.InteropServices.Marshal]::GetLastWin32Error()
Start-Sleep -Milliseconds 300
$c2 = New-Object AbsIn+POINT; [void][AbsIn]::GetCursorPos([ref]$c2)
Write-Output "MoveAbs(1049,802) ret=$r err=$e cursor_after=($($c2.X),$($c2.Y))"
$r2 = [AbsIn]::MoveAbs(500, 500, $sw, $sh)
Start-Sleep -Milliseconds 300
$c3 = New-Object AbsIn+POINT; [void][AbsIn]::GetCursorPos([ref]$c3)
Write-Output "MoveAbs(500,500) ret=$r2 cursor_after=($($c3.X),$($c3.Y))"
