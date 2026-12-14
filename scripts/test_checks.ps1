# test_checks.ps1 — offline validation of templates/probes in assets\templates against captures\.
# Prints text only (token-light). Missing captures are SKIPped (fresh clones have no captures/).
. "$PSScriptRoot\lib_template.ps1"
$repoRoot = Split-Path $PSScriptRoot -Parent
$capDir = Join-Path $repoRoot "captures"
$tplRoot = Join-Path $repoRoot "assets\templates"
$cache = @{}

function Get-Canon($name) {
  if ($cache.ContainsKey($name)) { return $cache[$name] }
  $p = Join-Path $capDir $name
  if (-not (Test-Path $p)) { return $null }
  $bmp = [System.Drawing.Bitmap]::FromFile($p)
  $canon = ConvertTo-Canonical $bmp 11 45 1280 720
  $bmp.Dispose()
  $cache[$name] = $canon
  return $canon
}

$cases = @(
  @{ Name="eagle@mail_list";        Kind="tpl";   Tpl="mail/eagle.png";            Img="hans2_mail_list.png";        Roi=@(450,180,400,340); Min=0.85; Expect="pass" },
  @{ Name="eagle@home(neg)";        Kind="tpl";   Tpl="mail/eagle.png";            Img="hans2_home_clean.png";       Roi=@(450,180,400,340); Min=0.85; Expect="fail" },
  @{ Name="itemclaimed@mail_claim"; Kind="tpl";   Tpl="mail/item_claimed.png";    Img="hans2_mail_claim.png";       Roi=@(350,150,600,250); Min=0.85; Expect="pass" },
  @{ Name="itemclaimed@mail_list";  Kind="tpl";   Tpl="mail/item_claimed.png";    Img="hans2_mail_list.png";        Roi=@(350,150,600,250); Min=0.85; Expect="fail" },
  @{ Name="owl@jones_globe";        Kind="tpl";   Tpl="secret/blessing_owl.png";  Img="hans2_jones_globe.png";      Roi=@(300,200,250,250); Min=0.85; Expect="pass" },
  @{ Name="owl@goddess_globe";      Kind="tpl";   Tpl="secret/blessing_owl.png";  Img="hans2_goddess_globe.png";    Roi=@(300,200,250,250); Min=0.75; Expect="pass" },
  @{ Name="owl@mail_list(neg)";     Kind="tpl";   Tpl="secret/blessing_owl.png";  Img="hans2_mail_list.png";        Roi=@(300,200,250,250); Min=0.85; Expect="fail" },
  @{ Name="confirm@eternal";        Kind="tpl";   Tpl="secret/confirm_button.png";Img="hans2_eternal_confirm.png";  Roi=@(650,380,300,180); Min=0.85; Expect="pass" },
  @{ Name="confirm@jones_globe";    Kind="tpl";   Tpl="secret/confirm_button.png";Img="hans2_jones_globe.png";      Roi=@(650,380,300,180); Min=0.85; Expect="fail" },
  @{ Name="sweepbtn@jones_globe";   Kind="tpl";   Tpl="secret/sweep_button.png";  Img="hans2_jones_globe.png";      Roi=@(650,550,300,180); Min=0.80; Expect="pass" },
  @{ Name="sweepbtn@goddess_globe"; Kind="tpl";   Tpl="secret/sweep_button.png";  Img="hans2_goddess_globe.png";    Roi=@(650,550,300,180); Min=0.80; Expect="pass" },
  @{ Name="blesstitle@goddess";     Kind="tpl";   Tpl="secret/blessing_title.png";Img="hans2_goddess_globe.png";    Roi=@(400,180,600,300); Min=0.85; Expect="pass" },
  @{ Name="blesstitle@mail(neg)";   Kind="tpl";   Tpl="secret/blessing_title.png";Img="hans2_mail_list.png";        Roi=@(400,180,600,300); Min=0.85; Expect="fail" },
  @{ Name="quickclaim_pixel@mail";  Kind="probe"; Img="hans2_mail_list.png";      X=1194; Y=620; R=76;  G=144; B=205; Tol=60; Expect="pass" },
  @{ Name="quickclaim_pixel@home";  Kind="probe"; Img="hans2_home_clean.png";     X=1194; Y=620; R=76;  G=144; B=205; Tol=60; Expect="fail" },
  @{ Name="summonx1_pixel@friend";  Kind="probe"; Img="hans2_friendship_screen.png"; X=379; Y=610; R=55; G=97;  B=149; Tol=60; Expect="pass" },
  @{ Name="summonx1_pixel@mail";    Kind="probe"; Img="hans2_mail_list.png";      X=379; Y=610; R=55; G=97;  B=149; Tol=60; Expect="fail" }
)

$pass = 0; $fail = 0; $skip = 0
foreach ($c in $cases) {
  $canon = Get-Canon $c.Img
  if ($null -eq $canon) { Write-Output "SKIP $($c.Name) (missing $($c.Img))"; $skip++; continue }
  if ($c.Kind -eq "tpl") {
    $tplPath = Join-Path $tplRoot $c.Tpl
    if (-not (Test-Path $tplPath)) { Write-Output "SKIP $($c.Name) (missing template $($c.Tpl))"; $skip++; continue }
    $r = Test-Template $canon $tplPath $c.Roi[0] $c.Roi[1] $c.Roi[2] $c.Roi[3]
    $got = if ($r.Score -ge $c.Min) { "pass" } else { "fail" }
    $ok = ($got -eq $c.Expect)
    if ($ok) { $pass++ } else { $fail++ }
    Write-Output ("{0} expect={1} got={2} score={3:N3} at=({4},{5}) {6}" -f $c.Name, $c.Expect, $got, $r.Score, $r.X, $r.Y, $(if($ok){"OK"}else{"MISMATCH"}))
  } else {
    $r = Test-PixelProbe $canon $c.X $c.Y $c.R $c.G $c.B $c.Tol
    $got = if ($r.Pass) { "pass" } else { "fail" }
    $ok = ($got -eq $c.Expect)
    if ($ok) { $pass++ } else { $fail++ }
    Write-Output ("{0} expect={1} got={2} avg=({3},{4},{5}) dist={6:N1} {7}" -f $c.Name, $c.Expect, $got, $r.AvgR, $r.AvgG, $r.AvgB, $r.Distance, $(if($ok){"OK"}else{"MISMATCH"}))
  }
}
foreach ($k in $cache.Keys) { $cache[$k].Dispose() }
Write-Output ("SUMMARY pass={0} fail={1} skip={2}" -f $pass, $fail, $skip)
