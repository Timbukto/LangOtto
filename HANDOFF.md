# HANDOFF — Restart LangOtto work after reboot

## CURRENT STATE — 2026-12-31 00:30 PST (read this first)

- Platform now also **Linux**: CachyOS/KDE Wayland, official PC client via
  Proton in `~/Games/langrisser` (launcher + `client\`), 1280x720 window.
  Windows playbook/scripts unchanged. See `LINUX.md`.
- **Both launcher fixes done:** Windows Step 0 `RUNASINVOKER` UAC shim
  (below/README); VC++ 2013 **x64** runtime install fixes the launcher's
  "missing Visual C++" nag on **both** platforms (bundled installer only
  adds x86; the check looks for the x64 Uninstall entry — clicking Confirm
  re-installs x86 and never clears it). No elevation issue on Linux/Proton
  (manifest ignored, runs as normal user; never run Proton under sudo).
- **2026-12-30 completed (Linux):** Aniki round-robin Adon/Jones/Valan
  Lv75, Goddess Thunder Dragon Lv75 x1, Training Cavalry Lv65 x1,
  Bonding Rayguard Lv70 x1 (Daily Sweeps left 1/7 preserved), Arena
  Prep-Skip-Battle flow 4W-1L (tickets 0/5, Received 12/12), Missions
  Quick Claims x2, Friends Claim All, Mail already-claimed verified,
  Free daily 10x Hero Summon, Friendship x1 on PC via XSendEvent orb drag
  (voucher 16->15), GoF top-3 sweeps: Necroblade 29->32/150, Shurato
  74->77/150, **Tidal Vindicator 146->149/150 (do NOT 3-gate sweep Tidal
  again — max +1 gate to reach exactly 150, or promote first)**.
- **Remaining at Dec-30 close:** Laws 0/1 (flow undiscovered — Delegated
  Battle panel found via main hourglass icon; try Missions GO for Laws),
  Consume 150/200/300 SR stamina at 120. Daily reset is 00:00 GMT-6
  (= 22:00 PST); Dec-31 maintenance (01:00-02:00 GMT-6) done, compensation
  mail (3 Advanced Crafter's Hammers + 50,000 Gold) waiting — claim first.
- **Automation method (720p window):** XSendEvent direct-to-window clicks/
  drags/wheel (`scripts/linux/xsend.py`) + XGetImage window capture
  (`scripts/linux/ximg.py`) — works cross-desktop with no focus steal.
  `/tmp` helpers are wiped on reboot: recopy from `scripts/linux/` first.
  XTest warp/wheel/drag cannot reach a game window on another KDE desktop
  (real cursor stays with the user); KWin activate scripts switch the
  user's desktop — avoid both during automation. Popup buttons are often
  right-of-centre: pixel-measure blue/red/gold bboxes per popup (Sweep
  ~(798,625), Confirm ~(742,455) at 720p are proven). Summon orb clears
  with XSendEvent drag (0.5,0.25->0.5,0.65, 24 steps) at prompt phase.
  Missions-list scrolling is unresolved by any synthetic method — use GO
  buttons / Events route instead of scrolling where possible.
- **Do-nots:** never click paid summon buttons or the + crystal ticket
  buys (verify FREE/cost labels by screenshot first); Training x1 only
  (never Sweep Again there); preserve last Daily Sweep unless draining
  stamina pre-reset is instructed; GoF cap check per hero before any
  checkbox (owned+3 <= 150 for 5-star heroes); one game session at a
  time (mobile login kicks the PC client mid-animation).
- **Plan handed off 2026-12-31:** claim maintenance mail, try 2x Way of
  Laws (stop and report if manual-only), free 10x + friendship x1,
  Aniki x1, then shut the client down; rest later. Drain-stamina
  alternative: repeat Goddess sweeps (Sweep Again) only if instructed.
- Git: `main` synced at `980201a` at handoff time; commit/push doc and
  helper updates at end of run (never commit `captures/`/`downloads/`).

Created: 2026-12-11, just before user reboot.
Goal project: supervised PvE daily-automation bot for **Langrisser Mobile (Global/EN, PC client)** —
log in manually, then automate mail, friendship summon, daily missions, Secret Realm/daily sweeps, etc.

## How to restart (paste this to the agent)

> Read `<clone-dir>\LangOtto\HANDOFF.md` and `SCAN_NOTES.md` in this workspace.
> Verify the state listed there (game at `C:\langrisser`, reference projects, no re-cloning).
> Step 0 first: de-escalate the launcher (`scripts\setup_no_uac.ps1`, once per Windows
> user), launch with no UAC, and run `scripts\check_elevation.ps1` from the driving
> shell (expect `VERDICT OK (de-escalated)`). All automation runs at normal integrity.
> Then continue from "Pending checklist" step 1. Do not redo the installer download,
> binary scan, or reference-project cleanup that are already done.

## Verified state at handoff

- Workspace: `<clone-dir>\LangOtto`
  - `SCAN_NOTES.md` — full first-pass scan record (read this first)
  - `HANDOFF.md` — this file
  - `downloads\Langrisser_Setup_un_ob.zip` + `downloads\extracted\Langrisser_Setup.1.31.0.exe`
  - `reference\MaaLangrisser` — ONLY reference project kept (see below)
- Game installed: `C:\langrisser` — launcher at `Launcher\PDLauncher.exe`, shortcut
  `C:\langrisser\Langrisser.lnk`; game in `client\`.
  Base game downloaded, user reached login screen once, quit cleanly. No game process running at handoff.
- Old empty folder `<clone-dir>\New folder` may still exist (was locked by user's
  terminal/Explorer window). It is empty and obsolete.
  CORRECTED 2026-12-12: folder was empty/unlocked and has been DELETED (see checklist item 1).

## Key facts (from SCAN_NOTES.md — verify there, don't re-derive)

- Unity 2022.3.62f2, IL2CPP x64: `GameAssembly.dll` 142.8 MB + `global-metadata.dat` 30.1 MB
  (Il2CppDumper/Cpp2IL pair). Internal codename "BlackJack", assemblies `ProjectL*`.
- HybridCLR hotfix `1.104.510` DLLs in `StreamingAssets\Hotfix\` (ProjectLGame/ProjectLConfig/
  ProjectLLibClient...), Obfuz-obfuscated. Decompile read-only with ILSpy.
- Asset bundles are plain UnityFS (renamed `.b`/`.en` etc.), openable in AssetStudio/AssetRipper.
  Priority parse target: `StreamingAssets\ExportAssetBundle\configdata_configdata_abs.en` (26.8 MB).
  CORRECTED 2026-12-12: `.en` is actually a 10,299 B UnityFS stub (`.cn` likewise);
  full-size bundles are `.de` (29.1 MB) / `.ru` (31.6 MB) / others ~28 MB. Parse a
  full-size locale bundle (`.de`/`.ru`) for structure, `.en` for English strings.
- No named anti-cheat DLL seen in Plugins; protection = Obfuz + valid HK/GlobalSign signatures + PDLauncher.
- Elevation (UPDATED 2026-12-14): `PDLauncher.exe` manifest is `requireAdministrator`
  (`Langrisser.exe` itself is `asInvoker` and inherits the launcher's token).
  Step 0 — per-user `RUNASINVOKER` shim for `PDLauncher.exe` + `PDLaunch.bin`
  (`scripts\setup_no_uac.ps1` / `.reg` files) — makes the game run at Elevation=0
  with **no game files modified**; verified on the desktop (launcher patching,
  capture, foreground, clicks, and the pilot worker all work at normal integrity).
  Check any session with `scripts\check_elevation.ps1`.
- Installer (already done, do NOT redo): from https://langrisser.zlongame.com/main.html PC button,
  SHA256 in SCAN_NOTES.md, installed to default `C:\langrisser`.

## Reference projects — do not re-clone removed ones

- KEEP/use: `reference\MaaLangrisser` (youthsbc/MaaLangrisser @ 939eb5b, 2026-05-02) —
  MaaFramework pipelines (28 JSON) + 81 templates for Global EN **emulator/ADB** client.
  Task list is the spec for our PC bot: mail, friendship summon, daily/weekly missions,
  Secret Realm, Ways of the Laws, Eternal Temple, Timeless Trial, Time Rift, bonds, Arena,
  Floating Realm, world events, stop-app.
- REMOVED (scanned, unhelpful, deleted): langbot-app/LangBot (LLM chat platform, no game code),
  shangfire/LangrisserMobileBat (2021 outdated script), Daikou/LangrisserM (Spine asset dump only).

## User decisions / constraints

- Manual login OK (bot starts after user is in-game; login/captcha/2FA are user's).
- Supervised MVP first (watch it run, kill-switch), unattended scheduling only later.
- "Anything that works" on method (vision first; decompile/hook allowed) — ban risk acknowledged.
- Install location `C:\langrisser` is intended (short path, no Program Files).
- De-escalated (Step 0) is the **default operating mode** on every machine
  (2026-12-14): game Elevation=0, worker/scripts at normal integrity, no UAC.
  Elevated worker = fallback only for a not-yet-de-escalated install.

## Pending checklist (continue here)

1. Delete obsolete empty `<clone-dir>\New folder` if it still exists and is unlocked
   (user closes any terminal/Explorer in it first). Verify `LangOtto` is the session workspace.
   DONE 2026-12-11 (resumed session): deleted, was empty/unlocked. Workspace is `LangOtto`.
2. Post-reboot sanity check: confirm `C:\langrisser\client\Langrisser.exe`,
   `reference\MaaLangrisser\README.md`, and this file exist. No process should be running.
   DONE 2026-12-11: all present, no game process running. NOTE discrepancy — see
   SCAN_NOTES.md post-reboot section: `configdata_configdata_abs.en` is 10,299 B, not 26.8 MB.
3. STEP 0 FIRST: apply the de-escalation shim (`scripts\setup_no_uac.ps1`, once per
   Windows user; close the game first). User then launches `C:\langrisser\Langrisser.lnk`
   (no UAC expected under the shim), logs in manually, gets to main screen,
   sets a fixed window resolution, tells agent "at main screen". Before driving,
   agent runs `scripts\check_elevation.ps1` (expect de-escalated OK).
   DONE 2026-12-12: server corrected to the intended server / the main character Lv70 by agent pilot
   (game must be piloted ELEVATED — see SCAN_NOTES pilot section, worker script).
   SUPERSEDED 2026-12-14: elevated piloting was the pre-shim workaround; de-escalated
   piloting (Step 0) is now the default, elevated worker is fallback only.
   Fixed client resolution 1280x720 (window 1302x776 physical @150% DPI).
4. Agent captures PC-window screenshots, maps MaaLangrisser pipelines/tasks to PC screens.
   IN PROGRESS/DONE for: title/server select, main, mail, summon/friendship, World map,
   Secret Realm Daily Events (Aniki/Goddess/Training/Bonding), Missions, Gains.
   Full supervised routine V1 executed 2026-12-12 — see SCAN_NOTES "Daily routine V1".
   Since also mapped/executed: Bonds+Shard Sweep (GoF), Floating Realm Quick Claim,
   Arena loop, Friends Give/Claim, Time Rift (Elite, round-robin 26-5/26-4/26-3),
   Map Events (salad-icon sweeps), Delegated Battle/Deploy menu. Laws via Deploy
   hourglass is the remaining discovery (round-robin law maps, 2 continuous battles).
5. Read-only asset/code pass: ILSpy on Hotfix `ProjectLConfig.dll`; AssetStudio on
   `configdata_configdata_abs.en` — identify daily/stage/gacha config tables.
   CORRECTION: use a full-size locale bundle (`.de`/`.ru`), not the 10,299 B `.en` stub.
6. Build supervised MVP (Python + OpenCV/OCR + Win32 input): launch/attach -> wait for manual
   login signal -> dismiss popups -> mail -> friendship summon -> ONE daily sweep via in-game
   auto/sweep -> log screenshots each step, ESC kill-switch, never spend paid currency unconfirmed.
   SUPERVISED PILOT MVP EXECUTED 2026-12-12 via elevated PowerShell worker
   (scripts\pilot_worker_elev.ps1, PostMessage/PrintWindow, sequence JSON commands):
   mail + friendship x1 + Aniki x2 + Goddess + Missions claim (+70 stamina) + Training x2
   + Bonding + Missions claim #2, all screenshot-verified at confirm dialogs, no paid
   currency spent. Standalone template/OCR script (no per-click agent screenshots) is the
   next build step over the next test-bed days; worker UAC once per session (see SCAN_NOTES).
   POLICY UPDATE 2026-12-12 (user): Training School now x1 only (surplus EXP potions),
   not x2. Missions bread amounts vary by account/day (the main account +70, the alt character +50 on claim #1).
   Since also executed: GoF shard sweeps, Floating Realm, Arena x5, Friends, Time Rift
   x3 round-robin + Map Event equipment sweep + final Missions claim (the main account + alt-account runs).
   UPDATE 2026-12-14 (de-escalated mode): worker runs at normal integrity against the
   de-escalated game (no per-session UAC); it logs `ELEVATION CHECK` per command and
   warns on mismatch. Template/check layer Phase 1 has since landed
   (`scripts\lib_template.ps1`, `assets\checks.json`) inside the same worker.
7. Expand task-by-task from MaaLangrisser list; only then consider scheduling/unattended mode.
   FUTURE (advanced, user 2026-12-12): Gate of Fate sweeps to build character stars —
   per-hero max-gate sweeps by user priority. See SCAN_NOTES "Future planning — Gate of Fate".

## Notes
- Reboot was done by user after GitHub login in browser; no agent-side GitHub auth is needed.
- Nothing was left running in background at handoff.
- Desktop clone (2026-12-13): scripts use `$PSScriptRoot`-relative `captures\` paths
  (no hardcoded username). Cursor coordinates are window-relative fractions of the
  1302x776 window rect (1280x720 client @150% DPI on the laptop), computed from the
  live window rect each click, so they scale to another machine IF the game runs
  windowed at the same 1280x720 client size. Different DPI/title-bar height can shift
  small targets a few px — re-pinpoint small icons by crop on the first desktop run.
  Desktop verified 2026-12-14: window 1316x823 physical incl. title bar (1280x720
  client); an accidental resize had persisted as 2047x818 in the Unity Screenmanager
  registry values (`HKCU\Software\BlackJack\Langrisser`) — reset to 1280x720 with the
  game closed. SUPERSEDES the elevated-launch note: after Step 0 the game launches
  non-elevated (no UAC) and the worker relaunches at normal integrity (0 UAC);
  verified live with a normal-shell announcement dismiss click and a worker
  PrintWindow capture of the login screen. See SCAN_NOTES "Desktop de-escalation".
