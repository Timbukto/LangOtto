# Step 0 setup: make the Langrisser launcher run WITHOUT admin/UAC elevation.
# Adds the per-user RUNASINVOKER AppCompatFlags shim for PDLauncher.exe and
# PDLaunch.bin (identical launcher copies; the .bin is used for self-update).
# No game files are modified. Takes effect on the NEXT launch of the game.
# Revert with -Undo (or scripts\restore-uac-elevation.reg).
param(
  [string]$InstallDir = 'C:\langrisser',
  [switch]$Undo
)
$exe = Join-Path $InstallDir 'Launcher\PDLauncher.exe'
$bin = Join-Path $InstallDir 'Launcher\PDLaunch.bin'
if (-not (Test-Path $exe)) { throw "PDLauncher.exe not found under $InstallDir - adjust -InstallDir" }
$key = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
New-Item -Path $key -Force | Out-Null
foreach ($name in @($exe, $bin)) {
  if (Test-Path $name) {
    if ($Undo) {
      Remove-ItemProperty -Path $key -Name $name -ErrorAction SilentlyContinue
      Write-Output "REMOVED shim: $name"
    } else {
      New-ItemProperty -Path $key -Name $name -Value '~ RUNASINVOKER' -PropertyType String -Force | Out-Null
      Write-Output "APPLIED shim: $name = ~ RUNASINVOKER"
    }
  } else {
    Write-Output "SKIP (not present): $name"
  }
}
$running = Get-Process -Name Langrisser, PDLauncher -ErrorAction SilentlyContinue
if ($running) {
  Write-Output "NOTE: game/launcher is currently running - close it fully and relaunch via the shortcut for the change to take effect."
} else {
  Write-Output "Next: launch the game via its shortcut (no UAC prompt expected), then verify with scripts\check_elevation.ps1"
}
Write-Output "Undo: powershell -ExecutionPolicy Bypass -File scripts\setup_no_uac.ps1 -Undo"
