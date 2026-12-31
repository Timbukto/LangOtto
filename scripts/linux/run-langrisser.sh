#!/usr/bin/env bash
# Langrisser PC client (Global) on CachyOS/Arch via Proton (proton-cachyos-slr).
# Verified 2026-12-30: installer -> PDLauncher patch (v1.67.0) -> in-game update
# -> title/login screen, 1280x720 window. Login stays manual (see README.md).
# Key gotcha: PDLauncher.exe must run with cwd = Launcher\ or it exits instantly.
set -euo pipefail

PREFIX="${WINEPREFIX:-$HOME/Games/langrisser}"
PROTONPATH="${PROTONPATH:-/usr/share/steam/compatibilitytools.d/proton-cachyos-slr}"
GAME_DIR="$PREFIX/drive_c/langrisser"
LAUNCHER_DIR="$GAME_DIR/Launcher"
PROTON_WINE="$PROTONPATH/files/bin/wine"
REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SETUP_ZIP_URL="https://us-mhmnzupdate.zlongame.com/USMHMNZ/clientdown/Langrisser_Setup_un_ob.zip"
# SHA256 from SCAN_NOTES.md (verified at download time).
SETUP_ZIP_SHA256="ee46fe65ead36bde98999ea565734b2e16d1b09181822bc7212c8c6d0c4fceb9"
# VC++ 2013 x64: PDLaunch.bin checks the Uninstall DisplayName and nags on every
# launch without it; the bundled installer only installs the x86 package.
VC_X64_URL="https://download.microsoft.com/download/0/5/6/056dcda9-d667-4e27-8001-8a0c6971d6b1/vcredist_x64.exe"
VC_X64_SHA256="20e2645b7cd5873b1fa3462b99a665ac8d6e14aae83ded9d875fea35ffdd7d7e"
DLL_OVERRIDES="mscoree=;msvcp120=native,builtin;msvcr120=native,builtin;atl120=native,builtin;vcomp120=native,builtin"

if pgrep -x Langrisser.exe >/dev/null 2>&1; then
  echo "Langrisser.exe already running; not starting a second instance."
  exit 0
fi
[[ -x "$PROTON_WINE" ]] || { echo "error: Proton wine not found at $PROTON_WINE" >&2; exit 1; }
command -v umu-run >/dev/null || { echo "error: umu-run not found (umu-launcher)" >&2; exit 1; }

if [[ ! -x "$LAUNCHER_DIR/PDLauncher.exe" ]]; then
  echo "Installing Langrisser PC client into $PREFIX (Inno Setup, silent)..."
  mkdir -p "$PREFIX" "$REPO_ROOT/downloads/extracted"
  if [[ ! -f "$REPO_ROOT/downloads/Langrisser_Setup_un_ob.zip" ]]; then
    curl -L -o "$REPO_ROOT/downloads/Langrisser_Setup_un_ob.zip" "$SETUP_ZIP_URL"
  fi
  echo "$SETUP_ZIP_SHA256  $REPO_ROOT/downloads/Langrisser_Setup_un_ob.zip" | sha256sum -c -
  unzip -o "$REPO_ROOT/downloads/Langrisser_Setup_un_ob.zip" -d "$REPO_ROOT/downloads/extracted"
  GAMEID=langrisser PROTONPATH="$PROTONPATH" WINEPREFIX="$PREFIX" \
    umu-run "$REPO_ROOT/downloads/extracted/Langrisser_Setup.1.31.0.exe" \
    /VERYSILENT /SUPPRESSMSGBOXES /NORESTART '/DIR=C:\langrisser'
fi

if ! grep -q 'Microsoft Visual C++ 2013 Redistributable (x64)' "$PREFIX/system.reg" 2>/dev/null; then
  echo "Installing Microsoft Visual C++ 2013 (x64) runtime into $PREFIX..."
  VC_X64="$REPO_ROOT/downloads/vcredist_x64.exe"
  mkdir -p "$REPO_ROOT/downloads"
  [[ -f "$VC_X64" ]] || curl -L -o "$VC_X64" "$VC_X64_URL"
  echo "$VC_X64_SHA256  $VC_X64" | sha256sum -c - >/dev/null
  export WINEDLLOVERRIDES="$DLL_OVERRIDES"
  for d in atl120 msvcp120 msvcr120 vcomp120; do
    "$PROTON_WINE" reg add 'HKCU\Software\Wine\DllOverrides' /v "$d" /t REG_SZ /d native,builtin /f >/dev/null
  done
  rm -f "$PREFIX/drive_c/windows/system32/msvcp120.dll" \
        "$PREFIX/drive_c/windows/system32/msvcr120.dll" \
        "$PREFIX/drive_c/windows/system32/vcomp120.dll"
  "$PROTON_WINE" "$VC_X64" /install /quiet /norestart
fi

# cwd must be Launcher\ (PDLauncher reads .\launcher.ini / ..\GameInfo.ini);
# PDLauncher.exe spawns PDLaunch.bin -runbin, patches, then starts the game.
cd "$LAUNCHER_DIR"
exec env WINEPREFIX="$PREFIX" WINEDLLOVERRIDES="$DLL_OVERRIDES" WINEDEBUG=-all \
  "$PROTON_WINE" PDLauncher.exe
