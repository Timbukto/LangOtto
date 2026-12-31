# LangOtto — Langrisser Mobile (Global PC) automation notes

Last updated: 2026-12-11 (before user reboot)

## Workspace / install layout
- Workspace: `<clone-dir>\LangOtto` (renamed from "New folder"; the old empty
  `<clone-dir>\New folder` still exists, locked by a terminal/Explorer window
  the user had open there — delete it once that window is closed. PENDING.)
  CORRECTED 2026-12-12: old folder was empty/unlocked and has been DELETED.
- Game install: `C:\langrisser` (launcher + `client\` game)
- Installer downloaded to `downloads\Langrisser_Setup_un_ob.zip`
  - SHA256 `EE46FE65EAD36BDE98999EA565734B2E16D1B09181822BC7212C8C6D0C4FCEB9`
  - Extracted `Langrisser_Setup.1.31.0.exe` SHA256 `2E618DA534B8919857AADC2916D9A03438DC7CBD87F94D05A48EAE5B8CFF6FA2`
  - Authenticode: Valid, Zilong Game (HK), GlobalSign EV CodeSigning
  - Source: PC button on https://langrisser.zlongame.com/main.html (zone `us`, Global EN)
    -> `https://us-mhmnzupdate.zlongame.com/USMHMNZ/clientdown/Langrisser_Setup_un_ob.zip`

## Client scan (first pass, done)
- Total: 5,805 files, 9.27 GB. Base game downloaded; user reached login screen, then quit. Manual game login NOT done yet — PENDING user action.
- Engine: Unity 2022.3.62f2, IL2CPP x64
  - `client\Langrisser.exe` (0.65 MB stub), `UnityPlayer.dll` 29.57 MB, `GameAssembly.dll` 142.82 MB
  - `Langrisser_Data\il2cpp_data\Metadata\global-metadata.dat` 30.1 MB (magic AF1BB1FA, ver 31)
    -> pair is dumpable with Il2CppDumper / Cpp2IL
  - app.info: company `BlackJack`, product `Langrisser`; boot.config build-guid `518f5c182e0f4432ae60c1fedb634960`
- Assemblies (ScriptingAssemblies.json): Assembly-CSharp, BJFramework*, ProjectLGame, ProjectLConfig,
  ProjectLCommon(+Define), ProjectLLibClient, ProjectLPlugins, ProjectLUtility, HybridCLR.Runtime,
  Obfuz.Runtime, ProjectLObfuzRuntime, ZFBrowser, CriMw.CriWare.*, Newtonsoft.Json, Ionic.Zip, NSpeex, I18N.*
- Hotfix (HybridCLR): `StreamingAssets\Hotfix\1.104.510\` contains managed DLLs:
  ProjectLGame.dll 13.26 MB, ProjectLConfig.dll 8.0 MB, ProjectLLibClient.dll 6.71 MB,
  ProjectLCommon.dll 3.24 MB, BJFrameworkPlugin.dll 0.59 MB, ProjectLPlugins.dll 0.52 MB,
  BJFrameworkRuntime.dll 0.28 MB, ProjectLCommonDefine.dll 0.06 MB, ProjectLUtility.dll 0.03 MB,
  Assembly-CSharp.dll 0.01 MB, each with a `.dhao.bytes` sidecar. Obfuz obfuscation applies.
- Assets: standard UnityFS bundles (header verified), extension renamed `.b` / `.<lang>`
  - `StreamingAssets\ExportAssetBundle\`: 4,144 files, 7.28 GB
    prefixes: spine 1740, begin 1041, ui 808, battlemap 459, collectionactivitymap 54, fx 21, configdata 9
  - Key file: `configdata_configdata_abs.en` 26.8 MB (English config data — heroes/stages/gacha/dailies likely)
  - `StreamingAssets\GameEntry\`: gameentry.bundledata/scene/settings/ui .b files
  - `StreamingAssets\Config\`: DefaultServerAddress.txt, StringTable*.txt (incl. EN), ExcludeBundleFilesFrom*.txt
- Plugins: CRIWARE (cri_ware_unity, cri_mana_vpx), CEF browser (zf_cef.dll 105 MB, ZFGameBrowser.exe,
  ZFBrowser.dll — login/payment webview), sqlite3, libcrypto/libssl-1_1-x64, steam_api64.dll,
  alinetworkdiagnosis/NetworkDiagnosis, XunfeiWin, WinClipboard, WinGetMemSize.
  No named anti-cheat DLL (EAC/BattlEye/Themida) seen. Protection = Obfuz + signing + PDLauncher.

## Reference projects (`reference\`)
KEPT:
- `MaaLangrisser` (github.com/youthsbc/MaaLangrisser, commit 939eb5b, 2026-05-02)
  MaaFramework automation for Global EN client on Android emulator (ADB + image recognition).
  28 pipeline JSONs, 81 image templates. Tasks: start game, Floating Realm, bonds sweep (top 3),
  Time Rift elite sweep, daily Arena, friendship summon vouchers, mail, friend points, daily missions,
  weekly Relics of the Gods, world events, Secret Realm dailies, Ways of the Laws (+manual),
  Eternal Temple, Stolen Treasure, Timeless Trial, stop app after.
  Caveat: emulator/ADB target, not native PC client — pipelines are a spec to adapt to PC capture.

REMOVED (scanned, did not help, deleted at user request):
- `LangBot` (langbot-app/LangBot) — LLM IM bot platform (Discord/Telegram/etc.), zero Langrisser/game code.
- `LangrisserMobileBat` (shangfire) — 2021 PyWin32/PIL CN battle-farm script, 15 files, outdated.
- `LangrisserM` (Daikou) — 1.5 GB extracted Spine hero assets only (.png/.atlas/.skel), no code/method.

## Post-reboot verification (2026-12-11, resumed session)
- Step 1 DONE: empty `<clone-dir>\New folder` deleted (was unlocked, 0 entries).
- Step 2 DONE: `C:\langrisser\client\Langrisser.exe`, `Launcher\PDLauncher.exe`,
  `Langrisser.lnk`, `reference\MaaLangrisser\README.md` (4536 B, git HEAD 939eb5b) all present.
  No Langrisser/PDLauncher process running.
- DISCREPANCY vs scan above: `configdata_configdata_abs.en` is now 10,299 B (UnityFS stub),
  NOT 26.8 MB. Full-size siblings: `.de` 29,081,403 B, `.ru` 31,555,753 B,
  `.es/.fr/.it/.pt/.tr` ~28.3 MB; `.cn` also a 10,314 B stub. For Step 5 parsing, use a
  full-size locale bundle (e.g. `.de`/`.ru`) for structure and `.en` for EN strings.
  Empty `Hotfix\1.102.1000\` dir also present alongside populated `1.104.510\` (23 files).

## Pilot / capture progress (Step 3, in progress)
- Game at title screen (not in-world): server currently **Ascallia's Peak** (wrong per user).
  Target: server **the intended server**, then character/commander **the main character** (user wording).
- Display is 150% DPI-scaled: window rect physical 1302x776 at (309,212), client area
  1280x720. DPI-unaware capture grabs a cropped 868x517 top-left — capture scripts must
  call `SetProcessDpiAwareness(2)` first. Scripts: `scripts\capture_dpi.ps1` (capture),
  `scripts\pilot2.ps1` (topmost + gradual move + SendInput click + recapture),
  `scripts\pilot_post.ps1` (PostMessage variant, not yet proven).
- Synthetic clicks unproven initially: SendInput returned 1 but UI did not react.
  ROOT CAUSE (2026-12-12): Langrisser.exe runs ELEVATED (admin, Elevation=1); agent shell
  is medium integrity (Elevation=0). PostMessage from shell -> ACCESS_DENIED err5,
  SetCursorPos fails (ok=False), absolute SendInput doesn't move cursor. Fix: ELEVATED
  pilot (`scripts\pilot_elev.ps1`, one-shot) — SetCursorPos/PostMessage then work fully.
  For multi-click sessions use persistent elevated worker `scripts\pilot_worker_elev.ps1`:
  launched once via UAC, polls `captures\pilot_cmd.json` ({id,action:click/capture,relx,
  rely,out,wait}), PostMessage click + screenshot, writes `captures\worker_done.json`.
  Stop worker by creating `captures\worker.stop`. Coordinates are relative to 1302x776
  window rect (client 1280x720).
  UPDATE 2026-12-14 (DESKTOP DE-ESCALATION, now Step 0): the elevation mismatch above
  is removable — see "Desktop de-escalation (2026-12-14)" below. Preferred mode: shim
  applied, game Elevation=0, worker/scripts at normal integrity (0 UAC). The elevated
  pilot/worker above remains the fallback for un-shimmed installs.
- SERVER/CHARACTER FIX DONE (2026-12-12): Title showed wrong server Ascallia's Peak.
  Elevated click Choose Server (rel 0.568,0.760) -> server list. Right Characters panel:
  the main character Lv70 on the intended server (Today), Ralph Price Lv2 Cellier Lake (13d). Clicked
  the main account card portrait (rel 0.909,0.365) -> title server became the intended server. Clicked TAP TO
  START (rel 0.5,0.855) -> loading -> MAIN SCREEN as the main character Lv70 (`captures\after_login_wait.png`:
  gold <balance>, crystal <balance>, stamina 102/200; mail icon has red dot). Step 3 COMPLETE,
  fixed client res 1280x720. Step 4 next: map Maa tasks (mail first) to PC screens.
  Elevated worker left RUNNING idle at this handoff point — stop or reuse explicitly.
- UAC MODEL: ~4 UACs on 2026-12-12 were one-time DEV restarts (v1 proof -> drag ->
  nofocus -> sequence). Worker is now generic/sequence-driven (JSON in
  `captures\pilot_cmd.json`: click/drag/capture/sequence, focusblip, printwindow capture),
  so steady-state = 1 UAC per reboot/session to start the worker, 0 per click/task.
  Options to reach 0: (a) leave worker running, (b) one-time Scheduled Task (highest
  privileges, at-logon) approved once by user, (c) DONE 2026-12-14: game DOES run
  non-elevated via the RUNASINVOKER shim (Step 0, see below) — now the default, so
  (a)/(b) are obsolete. Worker changes = restart (0 UAC in de-escalated mode),
  so keep worker generic and put task logic in JSON/Python sequences, not worker edits.
- BACKGROUND MODE: PrintWindow capture works unfocused/occluded (verified id11).
  Pure background PostMessage click does NOT work (id12: fg stayed OpenCode, Summon did
  not open; Unity ignores input unfocused). Working pattern = focus-blip per click
  (~600ms foreground) then restore previous foreground window; screenshots any time.
- BANNER VOLATILITY (user warning, load-bearing): summon banner list order/availability
  CHANGES as limited banners rotate/expire. Today (2026-12-12) order ends: ... Hero
  Summon, Equipment Summon, Friendship Voucher Summon (after 4 banner-list drags from
  top). Do NOT hardcode that position/count in final bot. Final logic must template/OCR
  search each run (scroll until 'Friendship Voucher Summon' found, verify screen title +
  'Friendship Voucher x1' label + voucher counter before SUMMON x1, abort otherwise),
  same detect-then-act pattern for mail Quick Claim, event/daily entries, ads.
- DAILIES / ANIKI CORRECTIONS (user, 2026-12-12):
  * SWEEP MAX ONLY: only sweep the highest cleared/max stage per gym type. Never waste
    a daily sweep on a low stage (e.g. Jones Lv65 was wrong target). User demoing max
    sweep entry manually; agent to capture resulting dialog and codify.
  * MAX MAY GO UP (user): highest stage increases over time as user clears more / caps
    rise. Never hardcode e.g. Jones=75. Per run: scroll stage list to bottom, sweep the
    bottom/highest row found that day (verify globe popup opens + Sweeps Left > 0).
  * Gym availability varies by day: some days all 6 Aniki types open, some days only 2.
    Round-robin = for each AVAILABLE type that day, sweep its max stage once; skip
    unavailable/greyed types (detect per run, do not assume all 6).
  * No ATTACK/manual battle for sweeps: sweep entry is on stage list (user pointed to
    small globe symbol by stage rows; ATTACK -> Preparation is a detour, retreat via
    dots-grid menu -> Battlefield Info -> Retreat -> Confirm if landed there).
  * Mats-aware prioritisation (check Bag material counts, favour low types) is phase-2
    optional; v1 = equal round-robin over available gyms' max stages.
  * Aniki counters seen 2026-12-12: Daily Sweeps 7/7, Daily Reward 2/2, stamina ~106/200,
    stage costs 20. Retreat from Preparation verified no daily/stamina spent.
  * STAMINA ORDER (user guide, 2026-12-12): CHECK stamina count FIRST, then do Aniki
    gyms, then Goddess Trial. Reason: completing Aniki+Goddess gives a stamina gift
    claimable on the main menu under rewards — claim that refill before spending stamina
    on later dailies (Training School / Bonding Realm etc), don't refill from bags/paid.
  * Aniki DONE 2026-12-12: Jones Lv75 sweep (Daily Reward 2->1, Sweeps 7->6, stamina
    -20) + Adon Lv75 sweep, round-robin types (Daily Reward 1->0, Sweeps 6->5,
    stamina 68/200 after). Globe sweep entry: small goddess/globe icon at stage-row
    right (client ~(954,543) for bottom row in 1280x720; window rel ~(0.741,0.758) for
    Lv75 row as currently laid out — find dynamically, do not hardcode row Y), then
    Blessing popup -> Sweep -> Confirm dialog naming [Type Stage Lv.X] -> rewards
    popup (Cancel = done, Sweep Again = repeat same stage).

## Daily routine V1 — EXECUTED supervised 2026-12-12 (test-bed day 1)
Order matters (user stamina guide): check stamina -> Aniki gyms -> Goddess -> Missions
claim (stamina gift) -> Training (x2 via Sweep Again) -> Bonding -> Missions claim #2.
All coords window-relative (1302x776 window, client 1280x720). Sustained-focus single
clicks used for banners/globes/dialogs; blip sequences for navigation/cancel/back.

1. MAIL: main mail icon -> Quick Claim (rel ~0.941,0.851) -> ITEM CLAIMED popup
   (190 arena medal + 38 crystal; gold also ticked) -> X/back dismiss -> close X.
2. FRIENDSHIP SUMMON x1: Summon icon -> swipe banner list down x4 drags (right panel
   rel x~0.906) -> Friendship Voucher Summon banner (bottom, rel ~0.902,0.928) ->
   SUMMON x1 (rel ~0.300,0.844) -> animation: swipe DOWN orb (drag 0.5,0.28->0.5,0.68)
   -> SKIP (rel ~0.933,0.106) -> Confirm (rel ~0.361,0.844). Voucher 5->4, no crystals.
3. ANIKI GYM (Secret Realm via World map right icon rel ~0.937,0.387; banner click):
   a. Jones/Archer Lv75 globe -> Blessing popup -> Sweep (rel ~0.614,0.864) -> Confirm
      dialog "[Jones Lv.75]" Confirm (rel ~0.607,0.638) -> Sweep Count popup Cancel.
      Cost 20 stamina, Daily Sweep -1, Aniki Daily Reward 2->1.
   b. Adon/Infantry Lv75 globe (round-robin diff type for 2nd daily) -> same flow,
      dialog "[Adon's Devil Training Lv.75]". Cost 20, Reward 1->0, Sweeps 6->5... (start 7)
   Globe/goddess icon centre (bottom row as laid out): window ~(965,588) rel
   (0.741,0.758) = client (954,543). Earlier clicks at x=985 MISSED RIGHT of icon —
   pinpoint small icons by crop before clicking. Max row may go up over time; find
   bottom/max row dynamically, do not hardcode level/row.
4. GODDESS TRIAL: banner (right icon area rel ~0.681,0.681 works) -> Lv75 globe ->
   Sweep -> Confirm "[Thunder Dragon Carcosa Lv.75]". Cost 30, Reward 1->0, Sweeps ->4.
5. MISSIONS CLAIM #1: World map bottom Missions icon (rel ~0.468,0.928) -> Daily tab ->
   Quick Claim centre window ~(1147,675) rel (0.881,0.870) [crop-pinpointed; x~1205 misses]
   -> ITEM CLAIMED (burgers x3, crystal 50, gold 82000, BREAD/STAMINA +70 direct to
   counter 39->109, keys etc) -> Back dismisses popup (stay in Missions), Back -> World.
   (Amounts are the main account/that-day specific: the alt character claim #1 bread was +50, gold 40000.)
6. TRAINING SCHOOL: banner -> Cavalry Tier11/Lv65 globe (same rel) -> Sweep -> Confirm
   "[Cavalry Training Lv.65]" cost 10. THEN Sweep Again button on rewards popup
   (rel ~0.604,0.831) = INSTANT repeat sweep, NO confirm dialog (never misclick it).
   Training Reward 2->0, Sweeps 4->2, stamina ->90.
   SUPERSEDED POLICY 2026-12-12 (user): Training School x1 only going forward
   (surplus EXP potions) — do NOT Sweep Again Training by default.
7. BONDING REALM: scroll Secret Realm banner list drag centre (0.52,0.75->0.52,0.35)
   -> Bonding banner (rel ~0.52,0.776) -> Lv70 globe (same rel) -> Sweep -> Confirm
   "[The Shadow of The Temple Lv.70]" (bond heroine/stage name changes daily). Cost 20.
   Reward 1->0, Sweeps 2->1 (1 sweep LEFT preserved, do not waste on no-reward repeat).
8. MISSIONS CLAIM #2: World -> Missions -> Quick Claim (same centre) -> gold 24000 +
   items (Training/Bonding/300-Stamina missions). Back, Back -> World.
FINAL 2026-12-12: stamina 70/200, gold <balance>, crystal <balance>, Daily Sweeps 1/7 left.
NOT YET DONE (future test-bed days): Training other types (scroll panel sections),
Stolen Treasure (184 attempts), Timeless/Eternal/Ways (Challenge Events tab),
Time Rift x3 mission, Arena win mission, Map event, Gate of Fate mission,
Floating Realm Gains nodes (all Claimable in Gains screen), Friend give/claim,
Bag mats check for type prioritisation. ATTACK/manual battle NOT needed for sweeps;
if landed on Preparation by mistake: dots-grid menu (top-right) -> Battlefield Info
-> Retreat -> Confirm (verified no stamina/sweep spent).

## Future planning — Gate of Fate sweeps (advanced, user 2026-12-12)
Gate of Fate = per-hero stages that drop star-up materials to build character stars.
Advanced vs Secret Realm dailies: many heroes each with own gate stages/levels, target
hero selection is a user priority decision, uncleared gates may need solo clear first
(Secret Realm Blessing pattern), mats-aware choice matters (check Bag / hero star goals).
Discovery plan when user ready:
1. Hero screen -> pick one Lv70 team hero -> find Gate of Fate entry, screenshot stages.
2. Identify sweep entry (likely same goddess/globe -> Blessing -> Sweep -> Confirm flow;
   verify on PC, do not assume), max cleared gate, stamina/sweep costs, Daily Sweep usage.
3. Supervised single max-gate sweep for one priority hero, confirm dialog verified.
4. Expand per user's hero priority list only; never spend sweeps/stamina on non-target heroes.
Also a daily mission exists: "Complete 1 Gate of Fate of any Hero" (seen in Missions list).
RESEARCH LOG 2026-12-12 (document only, NO GoF sweep spent — user: hero-based, heroes
cap out; preserve last Daily Sweep):
- Hero roster (Hero bottom-bar icon): grid sorted Lv., all top-visible heroes Lv70.
  Selected 1st hero: "Sovereign of the Ice Abyss" (silver hair, ice dragon art),
  LLR rarity, ~6 gold stars top-right, Overall Power 11578, Details button right,
  SHARDS EXTRACT bottom-right with shard count 22 and 0/0 indicator.
  Many cards marked SP; red dots on several cards (upgrade available? — research TBD).
  Hero detail side icons (centre-left): scales / magnifier / feather — Gate of Fate
  entry NOT yet located (maybe inside Details panel or Training screen; TBD supervised).
- Research checklist before any GoF sweep: (1) user picks ONE target hero (non-capped,
  star goal), (2) open that hero, locate Gate of Fate screen, screenshot stages/levels/
  costs/globe sweep icons, (3) record star cap for that hero (sweeping capped hero wastes
  shared Daily Sweeps + stamina), (4) only then supervised max-cleared-gate sweep with
  confirm-dialog verification. Daily Sweeps are a shared pool (7/day across venues).
- BONDS / SHARD SWEEP mapping (look-only research 2026-12-12, user: "look and don't
  touch"): World map bottom-bar Bonds icon centre window ~(800,712) rel (0.614,0.915)
  [crop-pinpointed; x=855 hits Covenant icon instead] -> BONDS screen: left selected
  hero art (default Matthew, Bond Power Progress 100%), Bio book bottom-left, Filter
  bottom-centre, centre tabs Intimacy / Shard Sweep, right Hero Overview grid
  (Total Intimacy 6425, name of selected hero shown). Cards: Lv70, bond heart 25,
  star rows, SP marks on many. Shard Sweep tab (centre, rel ~(0.514,0.435), active =
  cream highlight) switches grid to sweep mode (sword/flame icons on cards, grid
  re-sorts/scrolls). Gate of Fate stages NOT yet located — likely after selecting a
  target hero card in Shard Sweep mode (TBD user-guided, do not click at random).
  GRID ORDER (user): Shard Sweep grid sorted by MOST RECENTLY SWEEPED heroes at top,
  but on entry the grid was NOT scrolled to top (mid-list, cropped rows) — user had to
  scroll up manually. Bot must scroll grid to top first and not assume first-visible
  rows on entry are the recent/top heroes. Top after user scroll-up (2026-12-12,
  portraits only, no names on cards): row1 light-brown woman / teal-gold helmet woman /
  gold-helmet man / dark-green-hair woman; all bond25 Lv70 with sweep sword icons.
- SHARD SWEEP ALLOWANCE / CAP RULE (user, 2026-12-12, interpretation TBC by user):
  "the first 3 heroes from left to right on top can be swept normally you only have 9
  which is 3 per hero. if the hero is low star sweeps are always safe. at 5 star you
  don't want to go over 6 which is > 150"
  Working interpretation (UNCONFIRMED): Shard Sweeps = 9/day separate allowance,
  max 3 sweeps/hero/day; today's safe targets = first 3 heroes L->R at top of grid.
  Low-star heroes: always safe (no overflow). 5-star heroes: do not sweep beyond the
  6-star shard requirement (threshold >150, units/meaning TBC — shards needed 5->6?).
  Bot must check target hero star count + shard count before sweeping; never sweep
  a capped/overflow hero. Confirm exact 9 / 3-per-hero / 150 semantics with user.
- HERO 1 SELECTED (2026-12-12, then user STOP — paused, no further clicks):
  Bonds Shard Sweep top-row card1 (centre window ~(812,275)) -> hero detail:
  KUMO, Intimacy 25 MAX bar top-left. Right-side buttons stacked: Bond Power
  Progress 100% / Gate of Fate Progress 100% / Gifting. Bio book bottom-left
  (red dot), magnifier icon above it. Gate of Fate ENTRY LOCATED: right-mid
  "Gate of Fate" button on hero detail (not yet clicked at stop point).
  Go slow protocol (user): step-by-step with screenshot pauses so user can
  intervene; otherwise just go. Crop-pinpoint small targets (see calibration).
- KUMO SHARD SWEEP SELECTION (shortcut: sword icon bottom-right of hero card in
  Bonds Shard Sweep grid, centre window ~(864,348) for card1 -> detailed selection
  panel over grid): Kumo 5 gold stars + grey 6th (5->6 in progress),
  Shards Owned 70/150, Daily Chances 9 +16. Gate rows visible: Gate of Fate-1 (1/1),
  Gate of Fate-3 (1/1), Gate of Fate-5 (1/1) each with right-side checkbox (black);
  Sweep button bottom-right greyed until a gate is selected. Interpretation TBC by
  user at pause: 9 daily chances = 3/heroes x first 3 top heroes; 5-star cap warning
  = do not sweep beyond 150 shards needed for 6-star (Kumo 70/150 = safe).
- KUMO 3-GATE SWEEP DONE 2026-12-12: checkboxes pinpointed by crop at window
  (1212,350)/(1212,462)/(1212,573) rel (~0.931, 0.451/0.595/0.738) for Gate-1/-3/-5,
  Sweep button rel ~(0.804,0.924). Sweep executes DIRECTLY (no confirm dialog):
  Sweep Count popup Received gold +974, Team EXP +15, Got Reward incl. Kumo shard
  portrait x3 (= +3 shards, expect 70->73/150), Extra Reward dagger x7. Paused at
  rewards popup for user intervention (slow protocol) before hero 2/3.
- HEROES 2+3 DONE 2026-12-12 (user: go ahead, slow pauses between):
  * Hero2 Tidal Vindicator (teal/gold helmet): 5 gold + grey 6th stars,
    Shards 92/150, Daily Chances 6+16 after Kumo. Gates Destiny's Path-1/-2/-3
    (naming differs per hero). Sword icon centre window ~(981,348). 3-gate sweep:
    shard portrait x3 (92->95/150), gold +802, EXP +15, dagger x6.
  * Hero3 Shurato (gold helmet man): 4 gold + 2 grey stars (4-star),
    Shards 60/100 (4->5 req 100, not 150), Daily Chances 3+16 after H1+H2.
    Gates Gate of Fate-1/-3/-5. Sword centre window ~(1103,351). 3-gate sweep:
    shard portrait x3 (60->63/100), gold +974, EXP +15, dagger x7.
  * All 9 base Daily Chances used (3/hero x first 3 top heroes); +16 bonus
    chances untouched throughout (meaning TBD). Secret Realm Daily Sweeps (1 left)
    are a SEPARATE pool — untouched by shard sweeps. Dismiss rewards popup by
    clicking outside left (rel ~0.12,0.5); returns to Bonds grid (Matthew default).
  * Sword icons grey out for a hero after its 3 sweeps that day (Kumo observed).
  * STAMINA: World header after GoF = 28/200 (was 70/200 before GoF) — 9 gate sweeps
    consumed ~42 net stamina (regen during session offsets). Working hypothesis:
    ~5 stamina/gate (45 total - ~3 regen). VERIFY tomorrow with single-gate
    before/after stamina check; selection panel shows no cost label. Gold after GoF
    UPDATE: the alt character GoF day showed the same ~45-total pattern (161->120 over
    GoF+later chunks incl. regen); ~5/gate is strongly supported, single-gate
    isolated test still pending. Panel shows no cost label.
    <balance> (+974+802+974 GoF gold), crystal unchanged <balance>.
- CLICK CALIBRATION LESSON: repeated rightward misses on small targets (globe +20px,
  Quick Claim +58px, Bonds +55px onto Covenant) were agent visual-estimation error from
  full screenshots, NOT a system/DPI offset (worker client coords exact; Maa 1280x720
  client targets match crop-pinpointed PC centres within ~10px). Rule: crop-zoom and
  measure centre/colours for any target <~60px, convert mathematically
  (window rel = ((clientX+11)/1302, (clientY+45)/776) for client coords), cross-check
  Maa targets, then click. Large buttons tolerate eyeballing; small icons do not.
- FLOATING REALM QUICK CLAIM DONE 2026-12-12 (user demo/correction): ignore Expedition
  on Gains. World map Gains icon (rel ~0.100,0.413) -> Gains popup -> click ONE
  Floating Realm Claimable (Farmland measured centre window ~(990,313), rel
  ~(0.760,0.403); first bot click at x=1085 missed right of button) -> LOADING ->
  Floating Realm map (Tiseo) -> bottom-right Quick Claim (rel ~(0.946,0.750)) claims
  ALL nodes at once -> ITEM CLAIMED (food/mana 74880 each, gold 297600, crystal 5,
  puzzle pieces x2 types; stockpile counters +~1.19M each). Dismiss popup outside ->
  Back returns to Gains (Farmland/Mine/Mana/Limestone/Limonite/Lumber all No Reward;
  Expedition still Claimable left untouched) -> click outside Gains -> World main menu.
  Final header then: gold <balance>, crystal <balance>, stamina 30/200.
- ARENA LOOP DONE 2026-12-12 (user rules: ALWAYS Auto-Battle; attack HARD-
  EST difficulty = LEFTMOST enemy; 5 tickets auto-battle + hit Skip):
  World Arena icon centre window ~(1227,363) rel ~(0.942,0.468) -> ARENA panel
  rel ~(0.204,0.593) -> leftmost CHALLENGE rel ~(0.344,0.724) -> Preparation
  (Opponent Formation) -> Auto-Battle rel ~(0.399,0.870) -> first time only:
  Confirm dialog "double points, AI controlled" Confirm rel ~(0.591,0.653)
  [Don't warn until next login checked -> later Auto clicks skip dialog straight
  to Preparation battlefield] -> ATTACK big button rel ~(0.933,0.915) -> battle
  Turn screen -> Skip Battle top-left rel ~(0.196,0.106) -> Skip confirm dialog
  Skip rel ~(0.591,0.644) -> wait resolving (~5-10s, next capture shows Battle
  Report) -> TAP TO CONTINUE bottom-right rel ~(0.850,0.930) [centre tap does
  nothing] -> victory chest -> click chest centre rel ~(0.500,0.503) SUSTAINED
  (blip chest clicks missed 2/2 in batches; sustained worked 3/3) -> rewards
  icons above chest -> TAP TO CONTINUE -> back to Arena list.
  Results 2026-12-12: tickets 5/5 -> 0/5. Wins: FGizzIV4, Puxian, Jikan, Renard
  III (each +24 points Auto x2, +3 victory tokens, chest rewards e.g. dagger x3
  + gold1500 or crystal5/medal2-3). Ticket5 vs King P (39501 pts, strength
  51392) LOST: points -5, no victory/EXP/chest, ticket consumed — user: "we died
  sometimes that happens in auto battle its fine". Final: points 39465 (from
  39374, net +91), Wins 28/30, Received 0 (track reset after 12-token chest),
  crystal <balance>, medal 2617. Enemy list refreshes ~hourly; tickets may regen
  (one batch ticket appeared not to consume — verify before/after counts in bot).
  Batching lesson: whole-ticket blip sequences mostly work but chest-open step
  needs sustained click; do chest as separate sustained action + tap continue.
- ARENA RETRAIN (new UI, Linux/720p, 2026-12-30): bottom Arena icon ->
  APEX ARENA mode select -> ARENA panel (left, defense battles). Panel shows
  tickets (5/5), points, Received victory-token bar (chests at 4/8/12).
  Per ticket: leftmost CHALLENGE (rel ~(0.305,0.708) at 1280x720) ->
  Preparation screen now has a SKIP BATTLE button bottom-left
  (rel ~(0.277,0.868), badge x2) next to Auto Battle x2 and ATTACK ->
  Skip Battle jumps straight to Skip Battle Results (Auto Battle x2:
  WIN +24 pts/+3 victory pts/EXP60/rewards, LOSE -5/no rewards) ->
  TAP TO CONTINUE bottom-right (rel ~(0.898,0.924)) -> Arena list
  (chest thresholds auto-open on return; crystal/medal header increments).
  Timing: wait ~4s after Challenge for Prep to load before Skip, and ~6s
  after Tap Continue for list/chest transition before next Challenge —
  shorter waits caused missed clicks (no ticket spent, verify count).
  Old flow (Auto Battle -> ATTACK -> in-battle Skip top-left -> Skip
  confirm -> sustained chest click) is superseded for ticket battles by
  Prep Skip Battle. Results 2026-12-30: tickets 5/5->0/5, W/W/W/L/W vs
  leftmost each time, points 39742->39833 (net +91), Received 0->12/12
  (4 wins = max chest; 1 loss still caps at 12), crystal 14097->14112,
  medal 1437->1447. Never click the + ticket button (crystal purchase).
- LINUX RUN 2026-12-30 (CachyOS/Proton, 720p window, XSendEvent input):
  Aniki round-robin Adon+Jones+Valan Lv75 (Reward 3/3->0/3), Goddess
  Thunder Dragon Carcosa Lv75 x1, Training Cavalry Tier11 Lv65 x1 (no
  Sweep Again), Bonding Shadow of Rayguard Lv70 x1 (Daily Sweeps 1/7
  preserved). Popup buttons pixel-measured at 720p: Blessing Sweep centre
  ~(798,625) rel (.624,.869) — right-of-centre, eyeballing popup centre
  misses left (a full failure cycle before measurement); Confirm
  ~(742,455) rel (.580,.633); rewards Cancel varies with popup height —
  measure red/blue bbox per popup. SR globe centres (bottom/max row):
  Aniki (951,554), Goddess (963,542), Training (959,541), Bonding
  (948,537). Free 10x Hero Summon completed (SR x20 + R dupes; one
  network-error cycle first, FREE badge unconsumed on error). Friendship
  x1 completed on PC via XSendEvent orb drag (0.5,0.25->0.5,0.65, 24 steps
  after prompt phase) — first successful synthetic orb swipe on Linux;
  voucher 16->15 verified.
- GATE OF FATE 2026-12-30: Bonds Shard Sweep top-3 (most-recent order):
  Necroblade 29/150->32 (+974g), Shurato 74/150->77 (+974g), Tidal
  Vindicator 146/150->149 (+802g). Cap rule applied per hero: sweep only
  if owned+3 <= 150 for 5-star heroes (check panel before touching
  checkboxes; Sweep executes immediately, no confirm). Sword shortcut
  centres at 720p (card bottom-right corners, y~320): col1 (845,320),
  col2 (995,320), col3 (1112,320) — clicking card body opens detail
  instead. Gate checkboxes pixel-sampled centres (1197,322/442/562) rel
  (.935,.447/.614/.781) — clicks at x~1225 miss right. Sweep button
  (1025,670) rel (.801,.931). Daily Chances 9->0; GoF mission claimed.
- FRIENDS GIVE/CLAIM DONE 2026-12-12: World map Friends icon centre window
  ~(55,425) rel ~(0.042,0.548) [crop-pinpointed handshake icon; Maa client target
  (45,387) matches] -> FRIENDS screen (88/100 friends, rows with Lv/Online status
  and per-friend hex icons: yellow-left-arrow / red-right-arrow / grey-check).
  Give All button rel ~(0.207,0.921) -> button greys, some icons -> grey check.
  Claim All button rel ~(0.384,0.921) -> button greys, ALL visible icons grey
  check. No points counter/popup shown on Friends screen (points balance seen
  elsewhere TBD). Both actions once/day. Left paused on Friends screen.

- ALT ACCOUNT RUN DONE 2026-12-12: the alt character (Lv70, the alt server, near-max) start-to-
  finish warmed-up refined run, all chunks completed + verified (each ~1-2
  screenshots vs the main account discovery day): login popups dismissed (ITEM CLAIMED seed
  x20 + Rock-Solid Promise event X), Mail (+20 crystal), Friendship x1 (voucher
  counter 4439->4438, +1star hood), Aniki Jones75+Adon75 (2/2), Goddess
  Carcosa75 (1/1), Missions claim#1 (bread +50 stamina: 130->180, gold40k,
  crystal50, burgers5), Training Cavalry65 x2 via Sweep Again (2/2), Bonding
  ShadowLv70 (1/1), Missions claim#2 (gold44k, bread+20), GoF: Gai 3star
  18->21/50, Kumo 23->26/150, Tidal 92->95/150 (Daily Chances base 9 used,
  bonus +52 untouched — bonus differs per account: the main account +16, the alt character +52),
  Floating Realm Quick Claim (74880/74880/gold317600/crystal10? seed10/puzzle2),
  Arena 5/5 WINS (points 35243->35373, +26 x5; enemies Smailik/Elalanon/
  RomBurk/OptimusI/Baulson leftmost each time), Friends Give+Claim (90/100).
  FINAL: gold <balance> crystal 12,791 stamina 120/200 Daily Sweeps 1/7 left.
  GoF stamina cost now strongly supported ~5/gate: the main account 70->28 net over 9 gates
  +Floating/Arena/Friends period, the alt character 161->120 over GoF+later chunks —
  both ≈45 total minus regen. Verify per-gate in a future single-gate test.
  Worker left RUNNING idle at World map after run (stop via worker.stop).

- TIME RIFT + MAP EVENTS DISCOVERED 2026-12-12 (the main account, user-guided):
  * TIME RIFT: Missions GO button teleports directly to Time Rift screen.
    Chapter select (hardest/newest = rightmost big card, Millennium WS -
    Fate's End). Click chapter card -> stage map (horizontal PERFECT gear
    nodes). MODE: Elite/Hard via helmet icons top-right (dark horned helmet
    rel ~(0.882,0.184) works; red circular toggle button also works) ->
    red background = Elite ON. Normal/Elite rows on chapter screen are
    status only. Rightmost node = 26-5 Another Ending (Difficulty 78);
    next nodes left = 26-4 Predestination of Justice, 26-3 End of Dark Age
    (all Difficulty 78, Cost 15, Attempts Left Today: 3 PER STAGE).
    ROUND ROBIN (user): sweep 3 DIFFERENT maps x1 each (26-5, 26-4, 26-3),
    NOT Sweep Again same map. Each: click node -> detail (Sweep button
    direct execution, no confirm) -> Sweep Count popup (+1923 gold, +15 EXP,
    stage drops + dagger extra; stamina -15 each). Cancel popup to next map.
  * MAP EVENTS: spawn after Time Rift 3x; check on WORLD screen upper-right
    Event button/panel. 5 spawned today (the main account): Temple Wedding (Keys -
    silver/gold/prismatic key icons in dialogue), Injured Blacksmith
    (reward ~Gold+, slightly higher than gold - OPTIONAL, skip for now),
    Temple Relic (EQUIPMENT - sword/armor/helmet ? icons), Unavoidable
    Confrontation + Ancient Mountain Tomb (GOLD coin icons, optional).
    NO Trinity Crystal event today (user: evident by main row icon; crystal
    event would show crystal icon). Priority: Crystal > Equipment > Gold.
    Always do ALL Crystal + Equipment sweeps; Gold optional.
    SWEEP mechanics: salad-basket icon button on row = direct sweep
    (consumes 1 salad: Owned 43->42, +10 stamina cost, rewards popup,
    row disappears from list). Row NAME click opens story dialogue
    (reward icons shown, Go -> Preparation manual battle, Cancel ->
    back to World at event location; retreat prep via grid dots ->
    Retreat -> Confirm, no stamina spent). Pinpoint salad icon from a
    FRESH panel screenshot by crop: list scroll position shifts between
    screenshots and caused a wrong-row dialogue once (Unavoidable).
    Temple Relic salad centre in top-reset panel: window ~(1219,468).
  * TRAINING SCHOOL POLICY CHANGE (user): sweep Angelica Training Ground
    only ONCE per day (surplus EXP potions) — was x2 via Sweep Again.
    Saves 1 Daily Sweep + 10 stamina; second reward slot unused by choice.
  * MAP EVENT TYPES by main row icon (user + dialogue drop icons verified):
    Crystal = crystal icon (NONE spawned today 2026-12-12 on the main account), Equipment
    = armor icon (Temple Relic, sword/armor/helmet ? drops), Keys = heart/key
    icon (Temple Wedding: silver/gold/prismatic keys), Gold = coin icon
    (Unavoidable Confrontation, Ancient Mountain Tomb). Injured Blacksmith
    (heart/flame icon) reward ~Gold+ (user: "similar to gold maybe a little
    higher") — OPTIONAL, skipped today. Policy: always sweep ALL Crystal +
    Equipment spawns; Gold optional (skip if Map Event mission already done).
    Salad Sweep consumes 1 salad item (Owned) + 10 stamina, row disappears.
  UPDATE 2026-12-13 (the main account): Forest Encounter (shirt icon) = EQUIPMENT confirmed
  by drops (hood/dagger/helmet, Team EXP +10, gold +1282, stamina 27->18,
  salads 41->40). No Crystal spawn that day; Wedding=Keys, Blacksmith~Gold+,
  Unavoidable/Ancient=Gold all skipped (optional tier).
  * FINAL CLAIM: after Time Rift 3/3 + Temple Relic sweep, Missions showed
    Complete-All-Daily Completed 1/1 even though Arena/GoF/Laws today were
    not done — its required set apparently excludes those (mechanism TBD;
    do not assume). Quick Claim gave gold 12000 + red book item (Map Event
    gold 10000+2000 also in same claim). Final the main account header: gold <balance>,
    crystal <balance>, stamina 68/200. Laws discovery deferred (stamina/user pace).

## Two runs per day / server reset (user, 2026-12-13)
- Server daily reset is 22:00 PST. User usually splits automation into 2 runs/day
  because routines are stamina-burning and there is no excess stamina / burger
  refills to burn through: second run benefits from stamina regenerated between
  runs (plus mid-routine Missions stamina-gift claims), instead of forcing the
  whole routine into one session.
- Bot scheduling implication: Run A (post-reset/morning) = stamina-efficient core
  through Missions claim #1 (stamina gift); Run B (evening, before 22:00 reset) =
  remaining stamina tasks (Training x1, Bonding, GoF, Time Rift x3 -> Map Events,
  Laws via Delegated Battle) + Arena tickets + Friends/Floating, ending with a
  FINAL Missions claim before reset (unclaimed completions expire at reset —
  the main account Arena/GoF rewards were lost overnight 2026-12-11->12 that way).
- Never auto-use burger/salad stamina refill items (verify Continuous Battle
  Auto-Use toggles OFF before any Delegated Battle Begin).
- USUAL SPLIT (user habit): Run A = most dailies; Time Rift deferred to the
  later run. After Time Rift 3x in Run B, do the spawned Map Event only if
  it is a good one (Crystal/Equipment); if no good spawn (only Gold/Keys/
  Okay-tier), leave the Map Event for later (mission may go incomplete that
  day rather than burning stamina/salads on low drops).
- ETERNAL TEMPLE (user, 2026-12-13): not an official daily mission, but good
  to sweep 1/1 per day. Located in Secret Realm with the other activities
  (Daily Events list further down / Challenge Events — discovery needed:
  banner position, stage list/max level, cost, drops). Treat as core daily
  sweep x1 in Run A (presumably consumes 1 shared Daily Sweep; verify).
- WEEKLY (user, 2026-12-13): "there is a weekly which I may do on the 15th"
  (which weekly TBD — candidates: Relics of the Gods claim via Gains when
  its timer expires, weekly Missions tabs). Confirm with user on the day.

## Guild War / Delegated Battle (discovery 2026-12-13)
- DEPLOY hourglass (World left icons, centre window ~(125,375)) -> Delegated
  Battle menu: tabs All/Daily/Event. Daily = Secret Realm stage cards
  (Carcosa 30, Aniki types 20, Shadow Lv70...); Event = current event
  delegations (e.g. Descend! Tumultuous Throne! L70-A/B/C, cost 10).
  Card click -> Continuous Battle config (count 1/30, +/-1/+/-10 buttons,
  Estimated Stamina/Duration, Reselect/Begin Delegation); Reselect may not
  respond - X top-right closes menu to World. Laws are intended to be done
  via this Delegated Battle menu (user: "my way to do laws"): round-robin
  law maps, 2 continuous battles (or 2 of 1 map is fine). Laws cards are
  further down the Daily/All list (below Shadow row) - not yet reached.
- GUILD EVENT -> GUILD WAR (Opened, Chances Left This Week 2/2): tower map
  (Difficulty Catastrophe), red points counter 537. Towers: Lv60 64%,
  Lv62 75%, Lv65 55%, Lv68 30%, Lv70 85% Domination (none dominated).
  Tower click -> Stronghold Details: Team/Solo Attack + Team/Solo Sweep,
  faction +40% combat note, "Achieve Total Domination to obtain" reward.
  Solo Sweep -> Deployable Heroes: Quick Deploy fills 6x Lv70 = 420/420,
  Points Obtainable 600/600 (Lv60 tower), Sweep button enables.
  FARM RULE (user): if ALL towers dominated -> pick HIGHEST level towers;
  if NOT all dominated -> pick LOWEST level undominated tower (Lv60 first).
  Target: 5,000 guild event points (from 537). Solo Sweep farm only.
  NEVER click Forfeit Round or the Dominate button (admin actions; user:
  Dominate appears where Forfeit Round button is, different from tower
  Domination %). Just sweep and farm.

- MAIN-ACCOUNT RUN 2 DONE 2026-12-13 (autonomous, stamina-tight 68 start): Mail,
  Friendship x1 (vouchers 10->9), Aniki Jones+Adon, Missions#1 (bread+40),
  Goddess (red dragon boss today, not Carcosa - boss rotates), Missions#2
  (Goddess bread+30), Training x1 (new policy), Bonding (Shadow of Larcuss
  Lv70 today), Eternal Temple x1, Guild farm, Missions final (Training/
  Bonding gold24000). Final: gold <balance>, crystal <balance>, stamina 26/200.
- ETERNAL TEMPLE DONE (discovery+execution): Secret Realm Daily list below
  Timeless Trial. Boss rotates daily (Valkyrie today). Stages Lv60/65/70
  (Lv70 bottom/max as laid out, Cost 20), Challenge Chances 1/1 (single
  attempt/day, separate from shared Daily Sweeps 7 pool - sweep consumed
  both 1 chance + 1 Daily Sweep). Globe Lv70 -> Blessing popup (Sweeps
  Left = shared pool count) -> Sweep -> Confirm "[Valkyrie Lv.70]" ->
  Bond Keepsake rewards. Sweep MAX only (Lv70).
- GUILD WAR FARM DONE: Deploy hourglass -> Delegated Battle menu (All/
  Daily/Event tabs; card click opens Continuous Battle config - count
  1/30, Estimated Stamina/Duration, Begin Delegation; Reselect unreliable,
  X closes menu). Guild Event -> Guild War (Chances Left This Week 2/2):
  towers Lv68 30%, Lv70 85%, Lv65 55%, Lv62 75%, Lv60 64% at start.
  Solo Sweep flow: tower -> Stronghold Details -> Solo Sweep -> hero
  selection (Quick Deploy fills 6xLv70=420, Points Obtainable cap by
  tower: Lv60=600, Lv62=750, Lv65=900) -> Sweep (salad-button centre must
  be crop-pinpointed, a tad high misses) -> Confirm solo sweep -> Point
  Count popup (+500 base +100 Annihilation on first Lv60 sweep).
  RESULTS: blue session points 537?->14590, red counter 537->5787 (red
  stopped rising after Lv62 farm1 - milestone-driven, TBD). Lv60 + Lv62
  towers now DOMINATED (green), Lv65 at 90% after 7 sweeps. Guild sweeps
  cost 0 STAMINA (stamina unchanged 22->26 regen only over ~11 sweeps).
  Bonus heroes (green Bonus Points tags) still plentiful after ~13 sweeps
  (roster rotates). NEVER click Forfeit Round / Dominate button (admin;
  Dominate appears where Forfeit is — different from tower Domination %).
  LAWS still NOT located in Delegated list (below Shadow/Training rows,
  scroll further in All/Daily) — remaining discovery: 2 continuous battles.

## Token-light verification layer Phase 1 (2026-12-14, fc413f6)
Goal: routine runs without the agent reading a screenshot per step. All frames
are captured and checked locally by the elevated worker; the agent reads only
exception screenshots + text logs.
- CANONICAL FRAME: worker captures the live client rect (GetClientRect +
  ClientToScreen offset at runtime) and resizes to 1280x720. Templates/probes
  live in canonical client coords, so DPI/title-bar/window position changes
  do not matter; only the game's 1280x720 client layout must match.
- LIB (scripts/lib_template.ps1): C# SAD template matcher (Marshal.Copy, no
  unsafe blocks; needs -ReferencedAssemblies System.Drawing), ConvertTo-
  Canonical, Test-Template (ROI search step2 + refine), Test-PixelProbe
  (3x3 centre avg vs expected RGB/tolerance), Get-CenterColor (harvest aid).
- TEMPLATES (assets/templates/, cropped by scripts/harvest_templates.ps1 from
  existing captures, no new game time): mail/eagle, mail/quickclaim,
  mail/item_claimed, summon/summonx1, secret/blessing_owl,
  secret/blessing_title, secret/sweep_button, secret/confirm_button.
  Measured probe centres: quickclaim (1194,620) rgb(76,144,205);
  summonx1 (379,610) rgb(55,97,149); confirm (759,460) rgb(50,126,168).
  Sweep-button centre measured grey (133,141,150) = text pixels, so use its
  TEMPLATE, not a centre pixel probe.
- WORKER check steps (pilot_worker_elev.ps1, dot-sources lib): sequence step
  {"action":"check", focus:false, template:..., roi:[x,y,w,h], minScore:n,
  probes:[{x,y,r,g,b,tol}]} and single-action equivalent. Any failure saves
  captures/exceptions/cmd<id>-step<n>.png, logs scores, aborts the sequence
  with status=error. Captures that pass never leave the machine.
- OFFLINE SCORER (scripts/test_checks.ps1): 17/17 pass on stored captures.
  Key lesson: blessing_owl ALONE cannot discriminate (Goddess positive 0.811
  vs mail-list negative 0.813) — layer it (owl>=0.75 AND blessing_title>=0.85
  AND sweep_button>=0.80); title cross-day Goddess score 0.888, sweep button
  cross-day 0.999, negatives <=0.834 per-template.
- CHUNKS (assets/checks.json): "mail" (eagle+quickclaim-probe -> QuickClaim
  click -> item_claimed template -> X x2) and "secret_sweep_confirm"
  (title+sweepbtn+owl checks -> Sweep click -> confirm_button template ->
  Confirm click). Click coords remain window-relative as before.
- WORKER RESTART REQUIRED to pick up check action (running process keeps old
  code; file edits do not affect it). One UAC per restart.
- PHASE 2 (designed, not built): stamina-state estimator in worker
  (spend/gain deltas per action from checks.json costs, server-reset aware
  at 22:00 PST, pre-spend threshold check step aborting to exception
  screenshot instead of spending into a refill prompt). Desktop first live
  run: verify template scores at desktop DPI; re-harvest only if score
  degradation is seen (canonical resize should prevent it).
## Desktop de-escalation — Step 0 (2026-12-14, verified)
- Manifests: `Launcher\PDLauncher.exe` = `requireAdministrator`; `client\Langrisser.exe`
  = `asInvoker` (inherits the launcher's elevated token). `Launcher\PDLaunch.bin` is an
  identical copy of the launcher (self-update swap), same manifest.
- Shim (no game files modified; signatures intact): per-user
  `HKCU\Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers` values
  `~ RUNASINVOKER` for BOTH `C:\langrisser\Launcher\PDLauncher.exe` and
  `...\PDLaunch.bin`. Tools: `scripts\setup_no_uac.ps1` (preferred; `-Undo` reverts),
  `scripts\disable-uac-elevation.reg` / `restore-uac-elevation.reg` (UTF-16LE — required
  by regedit), manual PowerShell in README. Per Windows user; close the game first
  (takes effect next launch); path-based so launcher self-updates don't undo it.
  Editing the binaries instead was rejected: breaks Authenticode and the launcher's
  self-update would overwrite the edit anyway.
- Why it can work at medium integrity: launcher self/patch checks download into
  `Launcher\temp_*` and the install dir grants Authenticated Users Modify (medium
  write verified); launcher spawns the game with an empty command line (Launch.log),
  so no elevated-only handoff is visible.
- Live verification (desktop): after shim, shortcut launch produced NO UAC
  (`consent.exe` absent) and `Langrisser.exe` Elevation=0 within ~4s, Responding;
  game log progressed entry UI -> LoginUITask client-version check (local newest).
  From a normal shell: `SetForegroundWindow=True` (was False vs elevated game),
  `capture_dpi` saved the 1316x823 physical window, normal-shell `pilot2` click
  (announcement X, crop-pinpointed rel 0.891,0.192) dismissed the announcement
  (SendInput 1/1), and the pilot worker at normal integrity captured the rendered
  login screen via PrintWindow (status ok) and stopped cleanly via `worker.stop`.
- First-attempt anomaly (unresolved): the first shimmed relaunch (exe path only,
  before the resolution reset below) exited seconds in — game log truncated at
  entry-UI loading, no error lines, no Application crash event. Second attempt
  (`.bin` also shimmed + resolution reset) is stable. Root cause not proven (window
  may simply have been closed/lost); shim BOTH paths regardless — it is harmless.
- Resolution reset: an accidental resize had persisted in Unity Screenmanager prefs
  (`HKCU\Software\BlackJack\Langrisser`: Resolution/Window Width 2047, Height 818;
  defaults 1280x720, fullscreen mode 3 = windowed). With the game closed, reset all
  four values to 1280/720 (position values left as-is). Desktop window is then
  1316x823 physical incl. title bar for a 1280x720 client — title-bar proportion
  differs from the laptop's 1302x776 @150%, so re-pinpoint small icons by crop on
  first desktop clicks (existing calibration rule).
- PROCESS GOING FORWARD (all machines, Step 0 first): 1) close game, run
  `setup_no_uac.ps1` once per Windows user; 2) launch via shortcut (no UAC),
  manual login to main screen at 1280x720 windowed; 3) run
  `scripts\check_elevation.ps1` from the driving shell — expect
  `VERDICT OK (de-escalated)` (exit 0); 4) run worker/scripts at normal integrity
  (no RunAs). Mismatch = fix the state (re-apply shim / relaunch / fix path), don't
  silently elevate. Automation updated accordingly: worker header comment +
  `Report-ElevationState` at startup and per command (WARNING on mismatch),
  new `setup_no_uac.ps1` / `check_elevation.ps1`, guidance headers on the one-shot
  capture/pilot scripts, `assets\checks.json` doc. `_elev` filenames retained for
  compatibility with existing sequences/runbooks; semantics now "works at either
  integrity level, prefer de-escalated".

## Future prep — OpenAI Skydive / video-stream computer use (noted 2026-12-15)
- SOURCE: OpenAI, "Meet Skydive" (2026-12-14), https://openai.com/index/meet-skydive
  Skydive (ChatGPT desktop app, macOS at launch; Windows "soon"; Pro / Business Premium;
  GPT-6.1 Terra) replaces the screenshot->act->screenshot loop with a CONTINUOUS LIVE
  VIDEO (+audio) stream of the desktop: the model watches while actions run, gaining
  passage-of-time understanding. Claimed 17x (Default) / 26x (Fastest) response vs the
  prior computer-use loop; OSWorld 2.1 tasks ~2 min vs ~11 min before, similar accuracy.
  Images/audio are never stored; user input interrupts/prioritises; Esc x2 / stop button exits.
  Usage draws on ChatGPT/Codex weekly limits (Pro 100: 5 h/wk .. Pro 500 Fastest: 2.7 h/wk).
- WHY IT MATTERS HERE: LangOtto's current loop is exactly the old pattern (agent reads a
  screenshot per click via the pilot worker), which is slow and token-heavy — visible in
  Joint Battle team-join windows expiring during agent polling (2026-12-14). A video-stream
  agent in this harness could watch battle animations / room countdowns continuously.
- PREP (do now, no rewrite): keep automation as state-verified chunks in
  `assets\checks.json` (template/pixel pre+postconditions, exception-capture on failure) —
  these become the executable playbook a stream agent can run-and-watch. Keep window-scoped
  `PrintWindow` capture at canonical 1280x720 (not full-desktop screen grabs) as the video
  source equivalent; record timing-sensitive flows (JB expiry, X4/Anim-Off save, invite-dialog
  measured centre) as notes, not polling loops. Do NOT attempt Skydive from this Windows /
  screenshot-only session yet; pilot it, when Windows/video access exists here, on low-risk
  navigation (World -> Missions progress check) before any combat.

## Guild sweeps to 5k — practice run 2026-12-15 (anti-overflow method)
User: at world screen, practice guild sweeps til 5k; previous Dec-13 farm
"overflowed a lot" (blue points 537 -> 14,590, i.e. +9,590 past the 5,000 target).
- COUNTERS CLARIFIED (verified live): header BLUE medal = Personal Total Points
  (Personal Points Reward panel shows "Total Points" = blue value; Contribution
  List ranks members by it). Header RED star = guild-coin currency balance
  (same counter as Guild screen bottom) — NOT the 5k target. Red only rises on
  reward-tier crossings (one sweep today gave +0 red); tier amounts seen: +700/
  +1,225/+1,400 coins (+35,000..70,000 gold). Next-tier display on Point Count
  popup: at blue 4,350 it read "650 till reward" = the 5,000 tier.
- PER-SWEEP POINTS (full Quick Deploy 420/420, all Bonus heroes):
  Lv62 = +625 base +125 annihilation = 750. Lv65 = +750 +150 = 900.
  Annihilation = +20% of base EVERY sweep (not completion-only; repeated
  identically on Lv65 sweeps 1-5). Points Obtainable panel = that total
  (Lv62 750/750, Lv65 900/900 pattern; Lv60 presumed 600, Lv68/Lv70 untested).
  Domination: each Lv65 sweep = +5% (55% -> 80% over 5 sweeps).
- DOMINATED TOWERS ARE NOT CLICKABLE: after Lv62 became dominated, clicks on
  both its pedestal (0.403,0.620) and flame icon (0.404,0.505) were no-ops —
  no Stronghold panel opens, so a dominated tower cannot be sweep-farmed that
  way. Only undominated towers open (farm rule still = lowest undominated).
  (The old "if ALL dominated pick highest" rule is therefore untested/questionable.)
- ANTI-OVERFLOW METHOD (use every run): (1) do ONE sweep, read Points Got deltas
  for blue+red; (2) compute sweeps remaining to 5,000 from the measured delta;
  (3) re-measure after each sweep (batched sequence, ONE screenshot per sweep:
  the Point Count popup shows cumulative blue in "Points Got" + dim header);
  (4) near target, prefer the undominated tower whose full-sweep delta lands
  closest past 5,000 — do NOT hand-pick partial hero deploys (shuffled grid,
  ~150pt granularity gains vs misclick/screenshot cost). Stop at first >=5,000.
- BATCHED SWEEP SEQUENCE (desktop 1316x823 window fractions, verified):
  dismiss Point Count (0.115,0.500) -> deploy-panel X (0.870,0.275) -> tower
  (Lv65 0.817,0.450 / Lv62 0.403,0.620 pre-domination) -> Solo Sweep
  (0.703,0.815) -> Quick Deploy (0.619,0.800) -> Sweep (0.746,0.800) ->
  Confirm solo sweep? (0.575,0.665). Navigation: World Guild bottom-bar
  (0.760,0.910) -> Guild Event (0.855,0.905) -> GUILD WAR banner (0.502,0.285).
  NEVER Forfeit Round (bottom-left map button).
- WORKER REPLAY LESSON: a restarted worker replays the last pilot_cmd.json
  (lastId starts null) — today that re-clicked an old "back" command and opened
  Player Info. Park the worker by leaving a harmless capture-only command as
  the last cmd before stopping (done this run: guild24_park capture).
- RESULT 2026-12-15: start blue 0 / red 2,787, towers Lv60+Lv70 dominated,
  Lv62 95%, Lv65 55%, Lv68 50%. Sweeps: Lv62 x1 (+750, DOMINATED it) then
  Lv65 x5 (+900 each) = blue 5,250 (overshoot +250 only), red 8,037,
  Lv65 domination 80%. 6 sweeps total. Chances Left This Week was 1/2;
  sweeps cost 0 stamina (unchanged pattern). Screenshots:
  captures\guild0_world.png .. guild24_park.png. Worker stopped cleanly.

## Pending / next steps (in order)
1. Delete empty locked `<clone-dir>\New folder` once user's terminal/Explorer in it is closed. DONE (see above).
2. STEP 0: apply de-escalation shim (`scripts\setup_no_uac.ps1`), user launches game from
   `C:\langrisser\Langrisser.lnk` (no UAC under shim), logs in manually, reaches main screen;
   agent verifies with `scripts\check_elevation.ps1` before driving.
   DONE (repeatedly, both accounts; manual login + agent character pick via Choose Server).
3. Capture PC window screenshots at fixed resolution; map MaaLangrisser tasks to PC client screens.
   DONE for all routine screens (see Daily Routine V1 + Time Rift/Map Events sections).
4. Read-only: decompile Hotfix `ProjectLConfig.dll` / `ProjectLGame.dll` (ILSpy) to understand
   configdata structure; try AssetStudio/AssetRipper on `configdata_configdata_abs.en`.
   NOT DONE yet. CORRECTION: parse a full-size locale bundle (`.de`/`.ru`), not `.en` (stub).
5. Build supervised MVP PvE daily bot (manual login first): popups -> mail -> friendship summon ->
   one Secret Realm / daily sweep using in-game auto, ESC kill-switch, screenshot logging.
   User choices: supervised MVP first, manual login OK, any method that works (ban risk accepted).
   SUPERVISED PILOT MVP EXECUTED via elevated PowerShell worker sequences (see Routine V1);
   standalone template/OCR script is the next build step (user choices unchanged).
   UPDATE 2026-12-14: worker now runs de-escalated at normal integrity (Step 0, above;
   elevated = fallback), and template/check Phase 1 landed inside the worker
   (`assets\checks.json`, `scripts\lib_template.ps1`).
6. Expand daily checklist from MaaLangrisser pipeline list, one task at a time.
   IN PROGRESS: Laws via Deploy/Delegated Battle is the remaining discovery
   (round-robin law maps, 2 continuous battles via hourglass Deploy menu per user).
