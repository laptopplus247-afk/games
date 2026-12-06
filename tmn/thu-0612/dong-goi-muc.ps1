# Dong goi USB TMN thanh cac goi theo muc cho TMN-TaoUSB (ban USB viet 06/12). Chi DOC nguon, ghi vao thu muc Ra. Khong can quyen quan tri.
# Moi goi la .zip luu thang (khong nen lai), toi da ~1.9GB de dat duoc len GitHub Releases. Ra goi.json (url = duong dan tren may de thu noi bo).
param([string]$Boot = 'H:\', [string]$Data = 'F:\TMN-thu-re11', [string]$Ra = 'D:\TMN-PE\tao-usb-0612\goi', [string]$Z = 'D:\TMN-PE\dat-0612\TMN-USB-0612\7z.exe', [string]$PhienBan = "t$(Get-Date -Format 'ddMM-HHmm')", [string]$UrlGoc = '')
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
foreach ($mu in 1..3) { $s = ($goi | Where-Object { $_.muc -le $mu } | Measure-Object byte -Sum).Sum; "Muc {0}: tai {1:N2} GB" -f $mu, ($s / 1GB) }
"Da ghi $out"
