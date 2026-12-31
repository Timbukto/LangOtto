# Langrisser PC client on CachyOS / Arch Linux (Proton)

Unofficial guide. Verified 2026-12-30 on CachyOS (KDE/Wayland, RTX 4060):
the official Global PC client installs, patches, and reaches the title/login
screen under Proton. Login is still manual, and the PowerShell automation in
`scripts\` is Windows-only — this gets you *playing* on Linux.

You need ~12 GB free disk. First launch downloads ~9 GB (launcher) plus a
~1.9 GB in-game update.

## 1. Prerequisites (CachyOS/Arch)

```bash
sudo pacman -S --needed proton-cachyos-slr umu-launcher curl unzip
```

Other distros: any recent GE-Proton/Proton plus `umu-run` (umu-launcher)
works — adjust `PROTONPATH` below to your Proton directory.

## 2. Get the official installer

```bash
mkdir -p ~/Games/langrisser downloads/extracted && cd downloads
curl -L -o Langrisser_Setup_un_ob.zip \
  "https://us-mhmnzupdate.zlongame.com/USMHMNZ/clientdown/Langrisser_Setup_un_ob.zip"
sha256sum Langrisser_Setup_un_ob.zip
# expected: ee46fe65ead36bde98999ea565734b2e16d1b09181822bc7212c8c6d0c4fceb9
unzip -o Langrisser_Setup_un_ob.zip -d extracted
```

That 9 MB zip is an Inno Setup stub — the launcher downloads the real game.

## 3. Install silently into a Proton prefix

```bash
GAMEID=langrisser \
PROTONPATH=/usr/share/steam/compatibilitytools.d/proton-cachyos-slr \
WINEPREFIX=$HOME/Games/langrisser \
umu-run "$HOME/downloads/extracted/Langrisser_Setup.1.31.0.exe" \
  /VERYSILENT /SUPPRESSMSGBOXES /NORESTART '/DIR=C:\langrisser'
```

## 4. Fix the "missing Visual C++" nag (do this before first launch)

The launcher checks `HKLM\SOFTWARE\WOW6432Node\...\Uninstall` for a DisplayName
containing **Microsoft Visual C++ 2013 Redistributable (x64)**. The installer
only bundles the *x86* package, so clicking **Confirm** on the nag installs
x86 again and it nags forever. Install the x64 runtime properly:

```bash
PROTON_WINE=/usr/share/steam/compatibilitytools.d/proton-cachyos-slr/files/bin/wine
PREFIX=$HOME/Games/langrisser
cd ~/downloads
curl -L -o vcredist_x64.exe \
  "https://download.microsoft.com/download/0/5/6/056dcda9-d667-4e27-8001-8a0c6971d6b1/vcredist_x64.exe"
sha256sum vcredist_x64.exe
# expected: 20e2645b7cd5873b1fa3462b99a665ac8d6e14aae83ded9d875fea35ffdd7d7e

export WINEPREFIX="$PREFIX"
export WINEDLLOVERRIDES="mscoree=;msvcp120=native,builtin;msvcr120=native,builtin;atl120=native,builtin;vcomp120=native,builtin"
for d in atl120 msvcp120 msvcr120 vcomp120; do
  "$PROTON_WINE" reg add 'HKCU\Software\Wine\DllOverrides' /v $d /t REG_SZ /d native,builtin /f
done
rm -f "$PREFIX/drive_c/windows/system32/msvcp120.dll" \
      "$PREFIX/drive_c/windows/system32/msvcr120.dll" \
      "$PREFIX/drive_c/windows/system32/vcomp120.dll"
"$PROTON_WINE" ~/downloads/vcredist_x64.exe /install /quiet /norestart
```

## 5. Launch (the working-directory gotcha)

`PDLauncher.exe` must run **from the `Launcher\` directory** — run it any
other way and it exits instantly after printing `CyLauncher start!`:

```bash
cd "$HOME/Games/langrisser/drive_c/langrisser/Launcher"
WINEPREFIX=$HOME/Games/langrisser \
WINEDLLOVERRIDES="mscoree=;msvcp120=native,builtin;msvcr120=native,builtin;atl120=native,builtin;vcomp120=native,builtin" \
/usr/share/steam/compatibilitytools.d/proton-cachyos-slr/files/bin/wine PDLauncher.exe
```

The launcher self-updates, downloads/patches the game (~9 GB first time),
then auto-starts `client\Langrisser.exe`. In-game, click **Update** on the
version prompt (~1.9 GB), then log in manually at the title screen.
The window defaults to 1280×720, which is what LangOtto's coordinates assume.

If you cloned this repo, `scripts/linux/run-langrisser.sh` does steps 3–5
(install-on-first-run included) in one command.

## 6. Optional: desktop/app-menu launcher

Save the launch command from step 5 as `~/Games/langrisser/launch.sh`
(`chmod +x`), copy the game icon Proton extracted
(`~/Games/langrisser/drive_c/proton_shortcuts/icons/256x256/apps/8069_PDLauncher.0.png`)
to `~/.local/share/icons/hicolor/256x256/apps/langrisser.png`, then create
`~/.local/share/applications/langrisser.desktop`:

```ini
[Desktop Entry]
Type=Application
Version=1.0
Name=Langrisser (PC, Linux/Proton)
Exec=/home/<you>/Games/langrisser/launch.sh
Icon=langrisser
Terminal=false
Categories=Game;RolePlaying;
StartupNotify=true
```

Copy the same file to `~/Desktop/` and `chmod +x` it for a desktop icon.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Launcher exits instantly, prints `CyLauncher start! ... runbin: 0` | Wrong working directory — `cd` into `Launcher\` first (step 5) |
| "lacks the required Microsoft Visual C++ components" every launch | x64 runtime missing — do step 4; Confirm only installs x86 |
| Stuck patch/download | Check `drive_c/langrisser/Launcher/Launch.log` in the prefix |
| Blank/garbled fonts (plain Wine only) | `winetricks corefonts` (Proton already ships fonts) |

### Linux-specific difficulties (field notes, 2026-12-30)

Expect these on KDE/Wayland + Proton; the Windows worker does not hit them:

- **Touch-style gestures may not register.** Normal clicks, wheel scroll, and
  ordinary UI drags work via XTest (xdotool-style), but the friendship-summon
  orb swipe-down repeatedly failed to register (15+ attempts: slow/fast,
  fullscreen/720p, game verified on top), while the Windows worker's
  `PostMessage` drag cleared it first try. Budget one physical mouse swipe
  for such gestures instead of looping synthetic drags.
- **Synthetic-click failures are usually not permissions.** KDE may show a
  remote-control prompt for warp/XTest clicks, yet clicks can still land.
  Traced failures were (a) estimated fractions missing small buttons at
  fullscreen aspect (panels re-centre; verify position by crop/pixel-check),
  and (b) Wayland windows (terminal/Discord) covering the 720p game window —
  X11 stacking tools cannot lower Wayland windows; minimize them or set the
  game `keepAbove` via a KWin script.
- **Stay at 1280×720 windowed for automation.** Maximized/fullscreen changes
  layout fractions non-linearly (wider aspect, centred panels) and breaks the
  calibrated coordinates in `SCAN_NOTES.md`.
- **One session at a time.** Logging in on mobile kicks the PC client
  ("logged in on another device") — even mid-summon-animation, where its
  Confirm dialog may then be unresponsive. Reload the client instead of
  fighting a kicked session, and don't mobile-login while PC automation runs.
- **Screenshot cost:** capture and read only the 720p window crop, not the
  full 4K desktop.

### Automation best practices (Linux, verified 2026-12-30)

For driving the client from Linux (agent or scripted), in priority order:

1. **Send events directly to the game window first (`XSendEvent`).** This is
   the closest Linux analogue to the Windows worker's `PostMessage`: synthetic
   `MotionNotify`/`ButtonPress`/`ButtonRelease` events addressed to the
   Langrisser window in client coordinates, ignoring focus/stacking. It
   bypasses the XWayland→libei permission portal entirely. Verified: the
   title Announcement X closed on the first `XSendEvent` try after 5+ failed
   XTest attempts at the same measured centre. Use the Windows worker's
   timing profile: hover move ~250 ms, press ~200 ms, drags in 24 steps
   ~35 ms apart with button state set, release at the end point.
2. **Treat XTest/warp as fallback only.** `XWarpPointer` does not propagate
   through XWayland to the Wayland seat; `XTestFake*` events go through the
   RemoteDesktop/libei portal and are silently dropped unless granted
   (KDE prompt "control input devices"). Clicks may work intermittently
   (when a portal session is granted) — do not build on it. If you must use
   it, the user ticks "Always allow" once; the config form is
   `XwaylandEisNoPromptApps` in `kwinrc` `[Xwayland]` (trade-off: no prompt).
3. **Run windowed at 1280×720 and re-measure every session.** Window size/
   position persists in the client registry across launches (fullscreen
   after maximizing, 720p after resizing). Read the live geometry first,
   convert targets to fractions of *that* rect, and crop-zoom small icons
   (<60 px at 720p) to pinpoint centres — estimated fractions at fullscreen
   aspect missed buttons by ~100 px.
4. **Win the stacking fight before clicking.** Native Wayland windows
   (terminal, Discord) cover a 720p game window and cannot be lowered via
   X11. Minimize them and set the game `keepAbove` via a KWin script
   (`workspace.windowList()`, `w.minimized = true`, `w.keepAbove = true`,
   loaded via `qdbus6 org.kde.KWin /Scripting …loadScript …start`).
   Screenshot immediately after acting, in the same burst.
5. **Screenshot only the game window crop** (1280×720), never the full 4K
   desktop — large token/context saving, and all calibration is in client
   coordinates anyway.
6. **Verify every screen transition by screenshot; check counters before
   and after spends** (vouchers, stamina, arena tickets, Daily Sweeps).
   Confirm dialogs are screenshotted and read before clicking Confirm.
   Preserve the last Daily Sweep; Training School ×1 only (never
   "Sweep Again"); never spend crystals/tickets beyond the daily allowance.
7. **Login stays manual.** Saved-account auto-login may appear
   (`timb***@… Logging in…`) but can cycle back to title if the mobile
   session is active. Stop at any credential/captcha/QR prompt and hand
   back to the user. One session at a time: mobile login kicks the PC
   client mid-animation, and its Confirm dialog may go unresponsive —
   reload the client rather than fighting it.
8. **Drags via `XSendEvent` do register for summon orbs and banner lists**
   (verified 2026-12-30: free-10× and friendship orbs cleared first try at
   the prompt phase with a 24-step down-drag, button state set; the summon
   banner list also scrolls this way). This is the post-fix behaviour —
   pre-fix XTest drags failed the orb 15+ times. Some lists still won't
   scroll by any synthetic method tried (Missions list: wheel and drags via
   both XSendEvent and XTest) — route around them with GO buttons instead
   of looping attempts.
9. **Cross-desktop automation needs no focus tricks.** With the game moved
   to a second KDE desktop, `XSendEvent` clicks/drags addressed to the game
   window and `XGetImage` window captures (the `ximg` method) keep working
   while the user works on Desktop 1 — no activation, warp, or desktop
   switches. XTest warp/wheel/drag do **not** reach a Desktop-2 window
   (the real Wayland cursor stays where the user left it), and KWin
   `activeWindow` scripts switch the user's view — avoid both during
   automation. Creating Desktop 2 via KWin scripting: guard with
   `workspace.desktops.length >= 2` *before* assigning `w.desktops=[…]`
   (assigning an undefined desktop segfaulted kwin_wayland once; the
   session auto-restarted). X11 `SetInputFocus` alone does not switch
   KDE desktops, but is unnecessary for XSendEvent flows.

Uninstall: delete the prefix (`rm -rf ~/Games/langrisser`) — nothing else is touched.

---
Unofficial, fan-made guide; not affiliated with Zlongame/BlackJack. Game
automation can violate the ToS — run supervised, at your own risk.
