# tinh-kich-co-inf.ps1 - 08/12: tinh dung luong THAT cua tung INF (tong cac tep INF do khai trong SourceDisksFiles), khong phai ca thu muc.
# Ly do: luat boot "goi > 100MB phai vua o X:" dang do theo CA THU MUC (SST doi 8-11: 515-663MB) nen INF nho trong goi (bo dieu khien am thanh) cung bi bo qua.
# Chi doc; ghi ra tep -Ra (mac dinh <Goc>\kich-co.csv): thu-muc\tep.inf|MB|so tep|so tep thieu
param([Parameter(Mandatory = $true)][string]$Goc, [string]$Ra, [string]$Loc = '.')
$ErrorActionPreference = 'Stop'
if (-not $Ra) { $Ra = Join-Path $Goc 'kich-co.csv' }
$dong = New-Object Collections.ArrayList
foreach ($tm in Get-ChildItem -LiteralPath $Goc -Directory | Where-Object { $_.Name -match $Loc } | Sort-Object Name) {
  # bang ten tep (chu thuong) -> kich co, lay ca thu muc con
  $kc = @{}
  foreach ($f in Get-ChildItem -LiteralPath $tm.FullName -Recurse -File) { $k = $f.Name.ToLowerInvariant(); if (-not $kc.ContainsKey($k) -or $kc[$k] -lt $f.Length) { $kc[$k] = $f.Length } }
  foreach ($inf in Get-ChildItem -LiteralPath $tm.FullName -Filter '*.inf' -File | Sort-Object Name) {
    $trong = $false; $ten = @{}
    foreach ($d in [IO.File]::ReadAllLines($inf.FullName)) {
      $s = $d.Trim(); if (-not $s -or $s.StartsWith(';')) { continue }
      if ($s.StartsWith('[')) { $trong = ($s -match '^\[SourceDisksFiles(\.[^\]]+)?\]'); continue }
      if ($trong) { $t = ($s -split '=')[0].Trim().Trim('"').ToLowerInvariant(); if ($t) { $ten[$t] = 1 } }
    }
    $tong = [long]$inf.Length; $thieu = 0
    foreach ($t in $ten.Keys) { if ($kc.ContainsKey($t)) { $tong += $kc[$t] } else { $thieu++ } }
    [void]$dong.Add(('{0}\{1}|{2}|{3}|{4}' -f $tm.Name, $inf.Name, [math]::Ceiling($tong / 1MB), $ten.Count, $thieu))
  }
}
[IO.File]::WriteAllLines($Ra, $dong, (New-Object Text.ASCIIEncoding))
"da ghi $($dong.Count) dong -> $Ra"
$dong | Where-Object { [int]($_ -split '\|')[1] -ge 50 } | ForEach-Object { "  lon: $_" }
