# harvest_templates.ps1 — one-time: crop reference templates (canonical 1280x720 client coords)
# from existing full-window captures. Prints measured centre colours for probe templates.
# Offsets are the client-origin inside a full-window capture for the SOURCE machine:
# laptop 1302x776 @150% DPI = (11,45); desktop 1316x823 = (18,85). Pass -OffX/-OffY to match the source.
param([int]$OffX = 11, [int]$OffY = 45)
. "$PSScriptRoot\lib_template.ps1"
$repoRoot = Split-Path $PSScriptRoot -Parent
$capDir = Join-Path $repoRoot "captures"
$tplRoot = Join-Path $repoRoot "assets\templates"
$OFFX = $OffX; $OFFY = $OffY

$defs = @(
  @{ Name = "mail/eagle.png";            Src = "hans2_mail_list.png";         Cx = 639;  Cy = 345; W = 220; H = 170; Probe = $false },
  @{ Name = "mail/quickclaim.png";      Src = "hans2_mail_list.png";         Cx = 1194; Cy = 620; W = 100; H = 80;  Probe = $true },
  @{ Name = "mail/item_claimed.png";    Src = "hans2_mail_claim.png";        Cx = 639;  Cy = 255; W = 340; H = 90;  Probe = $false },
  @{ Name = "summon/summonx1.png";      Src = "hans2_friendship_screen.png"; Cx = 379;  Cy = 610; W = 180; H = 70;  Probe = $true },
  @{ Name = "secret/blessing_owl.png";  Src = "hans2_jones_globe.png";       Cx = 394;  Cy = 295; W = 80;  H = 80;  Probe = $false },
  @{ Name = "secret/sweep_button.png";  Src = "hans2_jones_globe.png";       Cx = 789;  Cy = 630; W = 130; H = 55;  Probe = $true },
  @{ Name = "secret/confirm_button.png";Src = "hans2_eternal_confirm.png";   Cx = 759;  Cy = 460; W = 150; H = 65;  Probe = $true },
  @{ Name = "secret/blessing_title.png";Src = "hans2_jones_globe.png";        Cx = 639;  Cy = 290; W = 340; H = 70;  Probe = $false },
  # Missions screen (daily progress check; desktop capture, canonical = window px - (18,85)).
  # daily_tab crop excludes the red claim-count badge at its left edge (count varies).
  @{ Name = "missions/daily_tab.png";   Src = "dailycheck5_missions.png";     Cx = 1200; Cy = 200; W = 120; H = 56;  Probe = $true },
  @{ Name = "missions/quickclaim.png";  Src = "dailycheck5_missions.png";     Cx = 1157; Cy = 620; W = 140; H = 70;  Probe = $true }
)

$canonCache = @{}
foreach ($d in $defs) {
  $srcPath = Join-Path $capDir $d.Src
  if (-not (Test-Path $srcPath)) { Write-Output "SKIP missing source $($d.Src)"; continue }
  if (-not $canonCache.ContainsKey($d.Src)) {
    $bmp = [System.Drawing.Bitmap]::FromFile($srcPath)
    $canonCache[$d.Src] = ConvertTo-Canonical $bmp $OFFX $OFFY 1280 720
    $bmp.Dispose()
  }
  $canon = $canonCache[$d.Src]
  $x = [Math]::Max(0, $d.Cx - [int]($d.W/2)); $y = [Math]::Max(0, $d.Cy - [int]($d.H/2))
  $rect = New-Object System.Drawing.Rectangle $x, $y, $d.W, $d.H
  $tpl = $canon.Clone($rect, $canon.PixelFormat)
  $outPath = Join-Path $tplRoot $d.Name
  $outDir = Split-Path $outPath -Parent
  if (-not (Test-Path $outDir)) { New-Item -ItemType Directory -Path $outDir -Force | Out-Null }
  $tpl.Save($outPath, [System.Drawing.Imaging.ImageFormat]::Png)
  $tpl.Dispose()
  if ($d.Probe) {
    $col = Get-CenterColor $canon $d.Cx $d.Cy
    Write-Output ("TEMPLATE {0} probe_center=({1},{2}) rgb=({3},{4},{5})" -f $d.Name, $d.Cx, $d.Cy, $col.R, $col.G, $col.B)
  } else {
    Write-Output ("TEMPLATE {0} center=({1},{2})" -f $d.Name, $d.Cx, $d.Cy)
  }
}
foreach ($k in $canonCache.Keys) { $canonCache[$k].Dispose() }
Write-Output "HARVEST DONE -> $tplRoot"
