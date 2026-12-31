# LangOtto

Unofficial, fan-made **supervised** daily-automation pilot for **Langrisser Mobile
(Global/EN, PC client)** — a playbook plus a PowerShell pilot worker that
clicks/captures the game window from JSON command sequences. **Step 0 (do this
first): de-escalate the launcher so the game runs WITHOUT admin/UAC** — then the
worker and all scripts run from a normal shell. The old elevated-worker flow
remains as a fallback for machines where the shim hasn't been applied. The
same PC client also now runs on **Linux (CachyOS/Arch via Proton)** — see
[`LINUX.md`](LINUX.md). Two launcher friction points are fixed: Step 0
removes Windows UAC elevation (no game files modified),
and installing the **VC++ 2013 x64** redistributable silences the launcher's
"missing Visual C++ components" check on Windows and Linux/Proton alike
(the bundled installer only adds x86, which never satisfies that check).
On Linux there is no elevation issue to shim — Proton runs the launcher as
your normal user, its `requireAdministrator` manifest notwithstanding.

> Not affiliated with Zlongame, BlackJack, or the Langrisser publishers. Use at your
> own risk: game automation can violate the game's terms of service and carries ban
> risk. Run it supervised and watch it work.

## Status — read this first

This repo is **not** a finished one-click unattended bot. What *has* been done and
verified (screenshot-checked, on two accounts, 2026-12-12):

- The full daily routine was executed **supervised**, step by step, via the worker
  below driven by JSON sequences: mail → friendship summon ×1 → Secret Realm sweeps
  (stamina-first order) → Missions claims (including the stamina-gift claim between
  sweeps) → Training ×1 → Bonding → Gate of Fate shard sweeps (top-3 heroes) →
  Floating Realm Quick Claim → Arena ×5 auto-battle → Friends give/claim →
  Time Rift Elite round-robin ×3 → Map Event salad sweeps.
- **De-escalated mode verified on the desktop (2026-12-14):** with the Step 0
  `RUNASINVOKER` shim applied, `Langrisser.exe` runs at Elevation=0 (no UAC) and
  the worker, captures, foregrounding, and SendInput clicks all work from a
  normal-integrity shell — including a worker `PrintWindow` capture of the login
  screen. `scripts\check_elevation.ps1` reports the state/verdict and the worker
  logs a WARNING on any elevation mismatch.
- **Linux (CachyOS/Proton) verified 2026-12-30:** installer + PDLauncher
  patch, in-game update, and saved-account login all work under Proton.
  The recurring "missing Visual C++ components" nag was root-caused on
  both platforms: the launcher checks the Uninstall registry for
  **Microsoft Visual C++ 2013 Redistributable (x64)**, while the bundled
  installer only adds x86 (clicking Confirm re-installs x86 and never
  clears it). Installing the real x64 runtime fixes Windows and
  Linux/Proton alike — no elevation shim is needed on Linux/Proton.
  Dailies (Secret Realm sweeps, summons incl. the free daily 10x, Arena
  via the new Prep Skip Battle flow, Gate of Fate top-3) have been
  executed supervised via direct-to-window `XSendEvent` input; see
  [`LINUX.md`](LINUX.md) and the dated logs in [`SCAN_NOTES.md`](SCAN_NOTES.md).
  The PowerShell pilot worker itself remains Windows-only.
- The exact click coordinates (window-relative fractions), sweep costs, daily caps,
  and gotchas are documented in [`SCAN_NOTES.md`](SCAN_NOTES.md) ("Daily routine V1"
  and the dated research logs). [`HANDOFF.md`](HANDOFF.md) is the session-restart
  summary and pending checklist — **read `SCAN_NOTES.md` first**.

The next planned step (not yet built) is a standalone template/OCR script so the
routine can run without an agent issuing per-click screenshots. Escalation to
unattended scheduling is deliberately later.

## Why PowerShell + a pilot worker (and why Step 0 comes first)

By default the PC client's `Langrisser.exe` runs **elevated** (its launcher
manifest is `requireAdministrator`), so a normal-integrity shell cannot move the
cursor or post input to it (`ACCESS_DENIED`) — originally this forced one
elevated worker process per session (one UAC prompt). **Step 0 removes that root
cause:** a per-user `RUNASINVOKER` shim (below) makes the launcher start the game
non-elevated, after which the worker polls `captures\pilot_cmd.json` and performs
clicks/drags/wheel/checks plus screenshots at **normal integrity — no UAC at all**.
The worker (`scripts\pilot_worker_elev.ps1`, name kept for compatibility) logs an
elevation check at startup and per command, and warns loudly on mismatch.
Elevated operation remains documented only as a fallback for machines that have
not applied Step 0.

- Coordinates are **window-relative fractions** of the live game window rect, so
  they scale with window size — calibrated for a **1280×720 client area, windowed**
  (1302×776 physical window at 150% DPI on the author's laptop). Different DPI or
  title-bar height can shift small targets a few px: re-pinpoint small icons by
  cropping a capture before clicking them (see "Click calibration lesson" in
  `SCAN_NOTES.md`).
- Captures use `PrintWindow` (works unfocused/occluded) with a screen-copy fallback.
- Pure background clicks don't work on this Unity client; the worker's
  `focusblip` mode foregrounds the game for ~600 ms per click, then restores your
  previous window.

## Requirements

- Windows 10/11 with Windows PowerShell 5.1 (built in — no dependencies, no Python)
- Langrisser Mobile PC client installed from the official site
  (<https://langrisser.zlongame.com/main.html>, PC button). The author's install is
  at `C:\langrisser`; adjust to yours. Installer hashes are in `SCAN_NOTES.md`.
- Game running **windowed at 1280×720 client resolution**, launched via the
  launcher shortcut **after Step 0** (non-elevated, no UAC expected; on an
  un-shimmed install it runs elevated and the worker fallback applies)
- Manual login — the bot starts only after you are in-game. Login/captcha/2FA are
  always yours.
- Linux (CachyOS/Arch): `proton-cachyos-slr` (or a recent GE-Proton) +
  `umu-launcher` + `curl`/`unzip`; launch via
  `scripts/linux/run-langrisser.sh`. No elevation shim is needed on Linux,
  and the VC++ 2013 **x64** redistributable fix above applies on both
  platforms. Full steps in [`LINUX.md`](LINUX.md).

## Step 0 (first): run the launcher without admin / UAC elevation

Do this before anything else, on every machine. By default the shortcut launches
`Launcher\PDLauncher.exe`, whose manifest is `requireAdministrator` — so UAC
prompts and `Langrisser.exe` runs elevated, which means normal-integrity tools
(including these scripts) can't fully control it. A per-user `RUNASINVOKER`
compatibility shim suppresses that elevation. **No game files are modified**
(signatures stay intact, and the launcher still self-updates and patches the game
as normal — the shim is path-based, so it survives updates).

1. Close Langrisser completely first.
2. Apply the shim — preferred, the bundled setup script:

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\setup_no_uac.ps1
   ```

   Equivalents: double-click [`scripts\disable-uac-elevation.reg`](scripts/disable-uac-elevation.reg)
   and approve the registry prompt, or run manually in PowerShell:

   ```powershell
   $k = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
   New-Item -Path $k -Force | Out-Null
   New-ItemProperty -Path $k -Name 'C:\langrisser\Launcher\PDLauncher.exe' -Value '~ RUNASINVOKER' -Force
   New-ItemProperty -Path $k -Name 'C:\langrisser\Launcher\PDLaunch.bin' -Value '~ RUNASINVOKER' -Force
   ```

   Both entries are needed: `PDLaunch.bin` is an identical copy of the launcher
   used for self-updates. If your game is installed somewhere other than
   `C:\langrisser`, pass `-InstallDir <path>` to the setup script (or adjust the
   paths above).

3. Launch via the shortcut as usual — no UAC prompt expected. Verify the state
   from the shell that will drive the pilot (expect `VERDICT OK (de-escalated)`,
   exit code 0):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\check_elevation.ps1
   ```

   (Manual alternative: Task Manager → Details tab → enable the **Elevated**
   column → `Langrisser.exe` should show **No**.)

Notes:

- This is **per Windows user account** — repeat it for each account that launches
  the game.
- The `.reg` files are in standard UTF-16LE registry format, so they look binary
  in a text view/download them as-is. If you copy text manually, use the
  PowerShell version above instead.
- Revert anytime with `scripts\setup_no_uac.ps1 -Undo`,
  [`scripts\restore-uac-elevation.reg`](scripts/restore-uac-elevation.reg), or by
  deleting the two values from
  `HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers`.
- All automation in this repo assumes this state first and **checks** it:
  `check_elevation.ps1` exits non-zero on mismatch/no-process, and the worker
  logs `ELEVATION CHECK` + a WARNING per command if the game is elevated while
  the worker is not. Only sustained mismatch should fall back to running the
  worker elevated.

## Quick start

1. Clone this repo anywhere, e.g.:

   ```powershell
   git clone https://github.com/<owner>/LangOtto.git
   cd LangOtto
   ```

2. **Step 0 first** (see above): close the game, run
   `scripts\setup_no_uac.ps1` once per Windows user, then launch via the shortcut
   (**no UAC expected**), log in manually, and get to the main screen. Keep the
   client at 1280×720 windowed. (If a past resize skewed it, the game persists
   window size/position in `HKCU\Software\BlackJack\Langrisser` Screenmanager
   values — with the game closed, reset Width/Height = 1280/720.)

3. Verify elevation state + smoke-test capture (capture is safe with the game
   closed — prints `NO_PROCESS`):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\check_elevation.ps1
   # expect: VERDICT OK (de-escalated), exit 0
   powershell -ExecutionPolicy Bypass -File scripts\capture_dpi.ps1
   # writes captures\main_dpi.png
   ```

4. Start the worker at **normal integrity** (no UAC in de-escalated mode):

   ```powershell
   Start-Process powershell -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','scripts\pilot_worker_elev.ps1'
   ```

   Fallback only, if `check_elevation.ps1` reports a mismatch because the game
   still runs elevated (shim not applied): start it elevated instead —
   `Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','scripts\pilot_worker_elev.ps1'`
   — and approve the one UAC prompt.

   It creates `captures\` on first run, writes `captures\worker.log.txt`, and sets
   `captures\worker_done.json` to `{"id":0,"status":"ready"}`.

5. Issue a command by writing `captures\pilot_cmd.json` (use a **new `id`** every
   time — the worker ignores a repeated id), then watch `captures\worker_done.json`
   for the matching id/status. Single click:

   ```json
   {"id": 1, "action": "click", "relx": 0.5, "rely": 0.5, "wait": 2000,
    "out": "C:\\path\\to\\LangOtto\\captures\\after_click.png"}
   ```

   Sequence (focus-blip between steps — the normal way to run routine chunks):

   ```json
   {"id": 2, "action": "sequence", "focusblip": true,
    "steps": [
      {"action": "click", "relx": 0.941, "rely": 0.851, "wait": 2000},
      {"action": "drag", "relx": 0.906, "rely": 0.50, "relx2": 0.906, "rely2": 0.20, "wait": 800}
    ],
    "capture": "printwindow",
    "out": "C:\\path\\to\\LangOtto\\captures\\after_sequence.png"}
   ```

   Step actions: `click`, `drag`, `wheel` (top-level only). Coordinates are
   fractions of the game window rect (0–1). Full coordinate map for every daily
   task is in `SCAN_NOTES.md` — start from the "Daily routine V1" order there
   rather than inventing your own.

6. Stop the worker:

   ```powershell
   New-Item -ItemType File captures\worker.stop
   ```

## Scripts

| Script | Purpose |
|---|---|
| `scripts\setup_no_uac.ps1` | **Step 0.** Applies (or with `-Undo`, removes) the `RUNASINVOKER` shim for `PDLauncher.exe` + `PDLaunch.bin`. Takes effect next launch. |
| `scripts\check_elevation.ps1` | Reports shell vs. game elevation + shim state with a verdict (exit 0 = matched/de-escalated OK, 1 = mismatch/no process). Run it first every session. |
| `scripts\pilot_worker_elev.ps1` | **Main entry point.** Persistent worker: polls `captures\pilot_cmd.json`, executes click/drag/wheel/sequence/check (optional focus-blip), captures screenshots, writes `worker_done.json`. Run at normal integrity in de-escalated mode; RunAs only as fallback vs. an elevated game. Logs elevation checks and warns on mismatch. Filename kept for compatibility. Stop via `captures\worker.stop`. |
| `scripts/linux/run-langrisser.sh` | **Linux launcher.** Silent Proton install on first run, VC++ 2013 x64 runtime check/fix, then launches PDLauncher from `Launcher\` under Proton (no elevation involved). |
| `scripts\pilot_elev.ps1` | One-shot **elevated** PostMessage click at `(RelX, RelY)` + screenshot + log. Fallback variant; prefer the worker/normal scripts after Step 0. |
| `scripts\capture_dpi.ps1` | DPI-aware (per-monitor) screenshot of the game window. |
| `scripts\capture_window.ps1` | Screenshot via `PrintWindow` with screen-copy fallback; lists processes. |
| `scripts\maximize_capture.ps1` | Maximizes the game window, then screenshots it. |
| `scripts\pilot.ps1` / `pilot2.ps1` / `pilot_post.ps1` | Earlier one-shot click prototypes (SendInput / `mouse_event` / PostMessage variants) kept as reference — mostly superseded by the worker. |
| `scripts\diag_input.ps1` / `diag_abs.ps1` | Diagnostics: elevation levels of you vs. the game, cursor/input reachability. Useful if clicks "do nothing". (For a quick verdict without moving the cursor, use `check_elevation.ps1`.) |
| `scripts\disable-uac-elevation.reg` / `restore-uac-elevation.reg` | Double-click form of the Step 0 shim (or its revert). See Step 0 above; UTF-16LE format is required by `regedit`. |

All paths are `$PSScriptRoot`-relative (`captures\` lives next to the repo root and
is gitignored, along with `reference\` and `downloads\`).

## Operating rules learned the hard way

From `SCAN_NOTES.md` — don't relearn these:

- **Step 0 first, every machine/session:** de-escalate (`setup_no_uac.ps1`), launch
  without UAC, then run `check_elevation.ps1` from the driving shell (expect
  `VERDICT OK (de-escalated)`). On mismatch, fix the state — don't just elevate
  the worker and carry on; the elevated path is the fallback, not the default.
- **Never spend paid currency unconfirmed.** Verify the confirm dialog (stage name
  included) before every sweep; screenshot each step while supervised.
- **Sweep MAX only.** Scroll the stage list to the bottom/highest cleared stage
  each run; max stages rise over time, so never hardcode a level or row.
- **Banner order is volatile.** Limited banners rotate; search/scroll until the
  target (e.g. "Friendship Voucher Summon") is found and verify the screen title
  and counters before confirming. Never hardcode banner positions.
- **Stamina order matters:** check stamina → Aniki gyms → Goddess → claim the
  Missions stamina gift → Training/Bonding. Preserve the last Daily Sweep (no
  no-reward repeat sweeps), and skip capped Gate of Fate heroes.
- **Training School ×1 only** (surplus EXP potions) — don't use "Sweep Again" there
  by default; it's an instant repeat with no confirm dialog, easy to misclick.
- Small icons (<~60 px) miss by eyeball: crop-zoom, measure the centre, convert
  mathematically, then click.

## Reference material

- [`SCAN_NOTES.md`](SCAN_NOTES.md) — client scan, pilot history, the full daily
  routine with coordinates, and dated research logs (Arena loop, Time Rift,
  Map Events, Gate of Fate, Friends).
- [`HANDOFF.md`](HANDOFF.md) — restart checklist and current state.
- [MaaLangrisser](https://github.com/youthsbc/MaaLangrisser) (not vendored;
  `reference\` is gitignored) — MaaFramework pipelines for the *emulator/ADB*
  client. Its task list is the spec this PC playbook was mapped from; treat its
  1280×720 targets as approximate and re-pinpoint on PC captures.

## Layout

```
LangOtto/
├── README.md          ← you are here
├── HANDOFF.md         ← session restart / pending checklist
├── SCAN_NOTES.md      ← scan notes + daily-routine playbook (read first)
├── LINUX.md           ← Linux (CachyOS/Proton) install, VC++ nag fix, automation notes
├── scripts/           ← PowerShell capture + pilot worker (see table above)
└── captures/          ← created at runtime (gitignored): screenshots, pilot_cmd.json, worker logs
```

## License

GPL-3.0 — see [`LICENSE`](LICENSE). Unofficial fan project; Langrisser is a trademark
of its respective owners.

## Support this work

If this playbook saves you clicks, an optional tiny sponsorship helps cover the cheap-model tokens used to build, test, and document it: [github.com/sponsors/Timbukto](https://github.com/sponsors/Timbukto). No pressure and no perks — just small models, supervised by a human. Run it supervised and watch it work: it will never spend your in-game currency unconfirmed, unlike my token budget.
