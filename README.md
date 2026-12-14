# LangOtto

Unofficial, fan-made **supervised** daily-automation pilot for **Langrisser Mobile
(Global/EN, PC client)** — a playbook plus an elevated PowerShell pilot worker that
clicks/captures the game window from JSON command sequences.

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
- The exact click coordinates (window-relative fractions), sweep costs, daily caps,
  and gotchas are documented in [`SCAN_NOTES.md`](SCAN_NOTES.md) ("Daily routine V1"
  and the dated research logs). [`HANDOFF.md`](HANDOFF.md) is the session-restart
  summary and pending checklist — **read `SCAN_NOTES.md` first**.

The next planned step (not yet built) is a standalone template/OCR script so the
routine can run without an agent issuing per-click screenshots. Escalation to
unattended scheduling is deliberately later.

## Why PowerShell + an elevated worker?

The PC client's `Langrisser.exe` runs **elevated** by default (its launcher forces
it), so a normal-integrity shell cannot move the cursor or post input to it
(`ACCESS_DENIED`). The proven pattern is one elevated worker process (one UAC
prompt per session) that polls a JSON file and performs clicks/drags/wheel input
plus screenshots. (Exception: the [optional no-UAC shim](#optional-run-the-launcher-without-admin--uac-elevation)
below lets the client itself run non-elevated — verified on the desktop, where the
worker/scripts then work from a normal shell.)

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
  launcher shortcut (elevated by default, unless you apply the optional no-UAC
  shim below)
- Manual login — the bot starts only after you are in-game. Login/captcha/2FA are
  always yours.

## Optional: run the launcher without admin / UAC elevation

By default the shortcut launches `Launcher\PDLauncher.exe`, whose manifest is
`requireAdministrator` — so UAC prompts and `Langrisser.exe` runs elevated, which
means normal-integrity tools (including these scripts) can't fully control it.
You can suppress that elevation with a per-user compatibility shim. **No game
files are modified** (signatures stay intact, and the launcher still self-updates
and patches the game as normal — the shim is path-based, so it survives updates).

1. Close Langrisser completely first.
2. Either double-click [`scripts\disable-uac-elevation.reg`](scripts/disable-uac-elevation.reg)
   and approve the registry prompt, **or** run this in PowerShell:

   ```powershell
   $k = 'HKCU:\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
   New-Item -Path $k -Force | Out-Null
   New-ItemProperty -Path $k -Name 'C:\langrisser\Launcher\PDLauncher.exe' -Value '~ RUNASINVOKER' -Force
   New-ItemProperty -Path $k -Name 'C:\langrisser\Launcher\PDLaunch.bin' -Value '~ RUNASINVOKER' -Force
   ```

   Both entries are needed: `PDLaunch.bin` is an identical copy of the launcher
   used for self-updates. If your game is installed somewhere other than
   `C:\langrisser`, adjust the paths.

3. Launch via the shortcut as usual — no UAC prompt expected. (Optional check:
   Task Manager → Details tab → enable the **Elevated** column → `Langrisser.exe`
   should show **No**.)

Notes:

- This is **per Windows user account** — repeat it for each account that launches
  the game.
- The `.reg` files are in standard UTF-16LE registry format, so they look binary
  in a text view/download them as-is. If you copy text manually, use the
  PowerShell version above instead.
- Revert anytime with [`scripts\restore-uac-elevation.reg`](scripts/restore-uac-elevation.reg),
  or delete the two values from
  `HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers`.

## Quick start

1. Clone this repo anywhere, e.g.:

   ```powershell
   git clone https://github.com/<owner>/LangOtto.git
   cd LangOtto
   ```

2. Launch the game (elevated, via its launcher shortcut), log in manually, and get
   to the main screen. Set the client resolution to 1280×720 windowed.

3. Smoke-test capture (safe with the game closed — prints `NO_PROCESS`):

   ```powershell
   powershell -ExecutionPolicy Bypass -File scripts\capture_dpi.ps1
   # writes captures\main_dpi.png
   ```

4. Start the worker **elevated** (approve the one UAC prompt):

   ```powershell
   Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File','scripts\pilot_worker_elev.ps1'
   ```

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
| `scripts\pilot_worker_elev.ps1` | **Main entry point.** Elevated persistent worker: polls `captures\pilot_cmd.json`, executes click/drag/wheel/sequence (optional focus-blip), captures screenshots, writes `worker_done.json`. Stop via `captures\worker.stop`. |
| `scripts\pilot_elev.ps1` | One-shot elevated PostMessage click at `(RelX, RelY)` + screenshot + log. |
| `scripts\capture_dpi.ps1` | DPI-aware (per-monitor) screenshot of the game window. |
| `scripts\capture_window.ps1` | Screenshot via `PrintWindow` with screen-copy fallback; lists processes. |
| `scripts\maximize_capture.ps1` | Maximizes the game window, then screenshots it. |
| `scripts\pilot.ps1` / `pilot2.ps1` / `pilot_post.ps1` | Earlier one-shot click prototypes (SendInput / `mouse_event` / PostMessage variants) kept as reference — mostly superseded by the worker. |
| `scripts\diag_input.ps1` / `diag_abs.ps1` | Diagnostics: elevation levels of you vs. the game, cursor/input reachability. Useful if clicks "do nothing". |
| `scripts\disable-uac-elevation.reg` / `restore-uac-elevation.reg` | Double-click registry shim to run the launcher without UAC/admin elevation (or revert it). See the section above; UTF-16LE format is required by `regedit`. |

All paths are `$PSScriptRoot`-relative (`captures\` lives next to the repo root and
is gitignored, along with `reference\` and `downloads\`).

## Operating rules learned the hard way

From `SCAN_NOTES.md` — don't relearn these:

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
├── scripts/           ← PowerShell capture + pilot worker (see table above)
└── captures/          ← created at runtime (gitignored): screenshots, pilot_cmd.json, worker logs
```

## License

MIT — see [`LICENSE`](LICENSE). Unofficial fan project; Langrisser is a trademark
of its respective owners.
