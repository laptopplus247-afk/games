# Dong goi USB TMN thanh cac goi theo muc cho TMN-TaoUSB (ban USB viet 06/12). Chi DOC nguon, ghi vao thu muc Ra. Khong can quyen quan tri.
# Moi goi la .zip luu thang (khong nen lai), toi da ~1.9GB de dat duoc len GitHub Releases. Ra goi.json (url = duong dan tren may de thu noi bo).
param([string]$Boot = 'H:\', [string]$Data = 'F:\TMN-thu-re11', [string]$Ra = 'D:\TMN-PE\tao-usb-0612\goi', [string]$Z = 'D:\TMN-PE\dat-0612\TMN-USB-0612\7z.exe', [string]$PhienBan = "t$(Get-Date -Format 'ddMM-HHmm')", [string]$UrlGoc = '', [switch]$BanKhach, [string]$Map = (Join-Path $PSScriptRoot 'doi-ten-driver.csv'), [string]$Stage = 'D:\TMN-PE\tao-usb-0612\stage-khach', [string]$DeLen = '')
$ErrorActionPreference = 'Stop'
if (-not (Test-Path -LiteralPath $Z)) { throw "Khong thay 7z.exe: $Z" }
New-Item -ItemType Directory -Force $Ra | Out-Null
$tam = Join-Path $Ra '_ds'; New-Item -ItemType Directory -Force $tam | Out-Null
$GioiHan = 1900MB
# moi muc: id, muc, ten, phan, dich, goc (thu muc nguon), chon (duong tuong doi trong goc, * = tat ca), bo (mau bo qua)
$KeHoach = @(
  @{ id = 'boot'; muc = 1; ten = 'Lõi khởi động (Win mini)'; phan = 'BOOT'; dich = ''; goc = $Boot; chon = @('bootmgr', 'bootmgr.efi', 'Boot', 'EFI', 'sources\boot.wim', 'PhoenixPE-UserConfig.au3'); bo = @() }
  @{ id = 'app'; muc = 1; ten = 'App TMN và công cụ test'; phan = 'DATA'; dich = 'TMN-thu-re11'; goc = $Data; chon = @('*'); bo = @('drivers', 'mac', 'surface', 'tools\sdio', 'logs', '*.bak*', 'wifi\cho-phep-nho.txt', 'TestMayNhanh.ps1.*') }
  @{ id = 'drv-pe10'; muc = 1; ten = 'Driver boot theo linh kiện'; phan = 'DATA'; dich = 'TMN-thu-re11\drivers\pe10'; goc = (Join-Path $Data 'drivers\pe10'); chon = @('*'); bo = @('*.bak-*') }
  @{ id = 'drv-wifi'; muc = 2; ten = 'Driver Wi-Fi sau cài Win'; phan = 'DATA'; dich = 'TMN-thu-re11\drivers\wifi'; goc = (Join-Path $Data 'drivers\wifi'); chon = @('*'); bo = @() }
  @{ id = 'drv-amthanh'; muc = 3; ten = 'Kho driver âm thanh đầy đủ'; phan = 'DATA'; dich = 'TMN-thu-re11\drivers\am-thanh'; goc = (Join-Path $Data 'drivers\am-thanh'); chon = @('*'); bo = @() }
  @{ id = 'sdio'; muc = 3; ten = 'Bộ cài driver ngoại tuyến (SDIO)'; phan = 'DATA'; dich = 'TMN-thu-re11\tools\sdio'; goc = (Join-Path $Data 'tools\sdio'); chon = @('*'); bo = @() }
)
# Ban khach (sep 21:53/22:26): thu muc chinh TMN-Boot, driver pe10 doi ten phang loai-hang-doi theo doi-ten-driver.csv, chi-muc viet lai; bo cong cu cam phan phoi lai
if ($BanKhach) {
  if (-not (Test-Path -LiteralPath $Map)) { throw "Khong thay bang doi ten: $Map" }
  $bang = @{}; foreach ($l in [IO.File]::ReadAllLines($Map)) { if ($l -match '^\s*#' -or $l -notmatch '\|') { continue }; $a = $l.Split('|'); $bang[$a[0].Trim()] = $a[1].Trim() }
  $pe = Join-Path $Data 'drivers\pe10'; $sp = Join-Path $Stage 'pe10'
  if (Test-Path -LiteralPath $sp) { Remove-Item -LiteralPath $sp -Recurse -Force }; New-Item -ItemType Directory -Force $sp | Out-Null
  $doi = @{}; $thieu = @()
  foreach ($d in @(Get-ChildItem -LiteralPath $pe -Directory)) { $n = $d.Name; $k2 = $n -replace '^catalog-', ''
    $moi = if ($bang.ContainsKey($n)) { $bang[$n] } elseif ($bang.ContainsKey($k2)) { $bang[$k2] } else { $null }
    if ($moi -eq '-') { continue }; if (-not $moi) { $thieu += $n; continue }; $doi[$n] = $moi
    & robocopy.exe $d.FullName (Join-Path $sp $moi) /E /R:1 /W:1 /NFL /NDL /NJH /NJS /NP | Out-Null; if ($LASTEXITCODE -ge 8) { throw "robocopy loi $LASTEXITCODE ($n)" } }
  if ($thieu.Count) { throw ("Thu muc driver chua co ten moi trong bang: " + ($thieu -join ', ')) }
  $cm = @(); foreach ($l in [IO.File]::ReadAllLines((Join-Path $pe 'chi-muc.csv'))) { if (-not $l.Trim()) { continue }; $i = $l.IndexOf('\'); $f = $l.Substring(0, $i)
    if (-not $doi.ContainsKey($f)) { throw "chi-muc tro thu muc khong co: $f" }; $cm += $doi[$f] + $l.Substring($i) }
  [IO.File]::WriteAllLines((Join-Path $sp 'chi-muc.csv'), [string[]]$cm, (New-Object Text.UTF8Encoding($false)))
  [IO.File]::WriteAllLines((Join-Path $Stage 'doi-ten-da-lam.txt'), [string[]]@($doi.Keys | Sort-Object | ForEach-Object { "$_|$($doi[$_])" }), (New-Object Text.UTF8Encoding($false)))
  Write-Host "BAN KHACH: $($doi.Count) thu muc driver doi ten, chi-muc $($cm.Count) dong"
  foreach ($k in $KeHoach) { if ($k.dich) { $k.dich = $k.dich -replace '^TMN-thu-re11', 'TMN-Boot' }; if ($k.id -eq 'drv-pe10') { $k.goc = $sp; $k.bo = @() }; if ($k.id -eq 'app') { $k.bo += @('*FurMark*', '*HWMonitor*', '*cho-phep-nho*', 'tam-cai', 'tools\ca-nhan', '*DiskGenius*', '*OCCT*', '*HWiNFO*', 'sao-luu*', '*.tmn-bak') } }
}
function Test-Bo([string]$rel, $bo) { foreach ($b in $bo) { if ($rel -like $b -or $rel -like "$b\*") { return $true } }; $false }
$goi = @()
foreach ($k in $KeHoach) {
  if (-not (Test-Path -LiteralPath $k.goc)) { Write-Host "BO QUA $($k.id): khong co $($k.goc)"; continue }
  $goc = (Resolve-Path -LiteralPath $k.goc).Path.TrimEnd('\') + '\'
  $tep = @()
  foreach ($c in $k.chon) {
    $p = if ($c -eq '*') { $goc } else { Join-Path $goc $c }
    if (-not (Test-Path -LiteralPath $p)) { Write-Host "  thieu $p"; continue }
    $it = Get-Item -LiteralPath $p -Force
    if ($it.PSIsContainer) { $tep += @(Get-ChildItem -LiteralPath $p -Recurse -File -Force) } else { $tep += $it }
  }
  $tep = @($tep | Where-Object { -not (Test-Bo $_.FullName.Substring($goc.Length) $k.bo) } | Sort-Object FullName)
  # chia nhom <= GioiHan theo thu tu duong dan (giu ca thu muc driver trong 1 goi neu duoc)
  $nhom = @(); $cur = New-Object Collections.ArrayList; $sz = 0
  foreach ($t in $tep) { if ($sz + $t.Length -gt $GioiHan -and $cur.Count) { $nhom += , @($cur); $cur = New-Object Collections.ArrayList; $sz = 0 }; [void]$cur.Add($t); $sz += $t.Length }
  if ($cur.Count) { $nhom += , @($cur) }
  $i = 0
  foreach ($n in $nhom) {
    $i++; $id = if ($nhom.Count -gt 1) { "$($k.id)-$i" } else { $k.id }
    $zip = Join-Path $Ra "$id.zip"; $ds = Join-Path $tam "$id.txt"
    [IO.File]::WriteAllLines($ds, [string[]]@($n | ForEach-Object { $_.FullName.Substring($goc.Length) }), (New-Object Text.UTF8Encoding($false)))
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Push-Location -LiteralPath $goc
    try { & $Z a -tzip -mx0 -scsUTF-8 -bd -bb0 $zip "@$ds" | Out-Null; if ($LASTEXITCODE -gt 1) { throw "7z loi $LASTEXITCODE ($id)" } } finally { Pop-Location }
    if ($BanKhach -and $DeLen -and (Test-Path -LiteralPath (Join-Path $DeLen $k.id))) {
      if ($nhom.Count -gt 1) { throw "Goi $($k.id) bi chia nhieu phan, khong de tep ban khach len duoc" }
      Push-Location -LiteralPath (Join-Path $DeLen $k.id); try { & $Z a -tzip -mx0 -scsUTF-8 -bd -bb0 $zip '*' | Out-Null; if ($LASTEXITCODE -gt 1) { throw "7z de tep loi $LASTEXITCODE ($id)" } } finally { Pop-Location }
      Write-Host "  de tep ban khach tu $DeLen\$($k.id)"
    }
    $f = Get-Item -LiteralPath $zip; $h = (Get-FileHash -LiteralPath $zip).Hash
    $url = @($zip); if ($UrlGoc) { $url = @("$UrlGoc/$id.zip", $zip) }
    $ten = if ($nhom.Count -gt 1) { "$($k.ten) (phần $i/$($nhom.Count))" } else { $k.ten }
    $goi += [ordered]@{ id = $id; muc = $k.muc; ten = $ten; loai = 'zip'; phan = $k.phan; dich = $k.dich; byte = $f.Length; sha256 = $h; url = $url; so_tep = $n.Count }
    "{0,-16} muc {1}  {2,6:N0} MB  {3,5} tep  {4}" -f $id, $k.muc, ($f.Length / 1MB), $n.Count, $h.Substring(0, 8)
  }
}
$goi += [ordered]@{ id = 'iso-windows'; muc = 2; ten = 'Bộ cài Windows (tải từ Microsoft)'; loai = 'iso-trang'; phan = 'DATA'; dich = 'ISO'; byte = 0; sha256 = 'MICROSOFT'; url = @(); trang = 'https://www.microsoft.com/software-download/windows11' }
$mf = [ordered]@{
  phienban = $PhienBan; tao = (Get-Date -Format 's')
  muc = @(
    [ordered]@{ so = 1; ten = 'Chỉ boot test máy'; mota = 'Win mini + app test máy. USB từ 8GB.' }
    [ordered]@{ so = 2; ten = 'Boot + cài Windows'; mota = 'Thêm cài Windows tự động. USB từ 16GB.' }
    [ordered]@{ so = 3; ten = 'Đầy đủ'; mota = 'Thêm kho driver đầy đủ. USB từ 32GB.' }
  )
  goi = $goi
}
$out = Join-Path $Ra 'goi.json'; [IO.File]::WriteAllText($out, ($mf | ConvertTo-Json -Depth 6), (New-Object Text.UTF8Encoding($false)))
foreach ($mu in 1..3) { $s = 0; foreach ($g in $goi) { if ([int]$g['muc'] -le $mu) { $s += [long]$g['byte'] } }; "Muc {0}: tai {1:N2} GB" -f $mu, ($s / 1GB) }
"Da ghi $out"
