# 06/12 09:50: + ghi nguyen van drvload, du phong pnputil, khoa chay 2 lan. 06/12 (D17): + buoc 0 nap do hoa Intel khi IPU thieu INT3480, + nap INF extension khop ma (truoc bo qua), + INT33BE (OV5693), + nguon drivers\camera-tu-may. 05/12: nap driver camera (Intel IPU / MIPI) CHI KHI tho bam Test camera, theo ma linh kien, moi thiet bi 1 lan.
# Sep 05/12 19:00 "Phai test duoc camera trong win mini"; 19:03 nap theo linh kien cho moi linh kien, moi may.
# Nguon driver, theo thu tu: (1) DriverStore cua Windows dang cai trong may (dung bo driver da chay tren chinh may nay, du tep, co chu ky)
#                            (2) <app>\drivers\pe10 (chi-muc.csv) khi may o trang.
# Khong nap luc boot vi nap camera IPU luc boot tung lam hong Wi-Fi AX201 (05/12 18:43). Ghi <app>\logs\camera.txt. Khong ghi serial/MAC.
param([int]$Vong = 6)
$ErrorActionPreference = 'Continue'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path; $Tmn = Split-Path -Parent $Here
$Log = Join-Path $Tmn 'logs\camera.txt'
function W($m) { try { New-Item -ItemType Directory -Force (Split-Path $Log) -ErrorAction SilentlyContinue | Out-Null; Add-Content $Log ("{0:yyyy-MM-dd HH:mm:ss} nap: {1}" -f (Get-Date), $m) -Encoding UTF8 } catch {} }
if ($env:SystemDrive -ne 'X:') { W 'khong phai Win mini, khong nap gi'; exit 0 }
$Khoa = 'X:\tmn-camera-nap.lock'
if (Test-Path $Khoa) { $tuoi = ((Get-Date) - (Get-Item $Khoa).LastWriteTime).TotalSeconds; if ($tuoi -lt 300) { W ("dang co luot nap khac chay ({0:N0}s), thoat" -f $tuoi); exit 0 } }
Set-Content $Khoa (Get-Date -Format s) -ErrorAction SilentlyContinue
W '===== nap driver camera theo linh kien ====='

function Wifi-TT { $w = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { "$($_.Name)" -match 'Wi-?Fi|Wireless|WLAN|802\.11' } | Select-Object -First 1); if ($w) { "$($w.Name) ma $($w.ConfigManagerErrorCode)" } else { 'khong co card' } }
# thiet bi thuoc chuoi camera: cam bien, dieu khien nguon (INT3472), IPU, ISP. Chi lay thiet bi CHUA co driver chay.
$MauCam = '(?i)^(ACPI\\(INT3472|INT33BE|INT33BF|OVTI|INT34[0-9A-F]{2}|HIMX|GCTI|SONY|SSLC|MSHW0(19|20)\d|INT0310)|PCI\\VEN_8086&DEV_(9A19|9A39|465D|462E|A75D|7D19|AE19|645D|4E19|34E1|8A19|A71D)|INTELCAMERA\\|IPU\\|IACAMERA\\|(VIDEO|DISPLAY)\\(INT3480|VEN_8086))'
function Thieu {
  @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object {
      $_.ConfigManagerErrorCode -ne 0 -and ((@($_.HardwareID) -join ' ') -match $MauCam.Replace('^', '(^|\s)') -or "$($_.PNPClass)" -in 'Camera', 'Image') })
}
# 05/12 21:55: lay ca CompatibleID (PCI ISP 9A19 chi khop iaisp64.inf qua ma VEN&DEV&REV o CompatibleID -> truoc bo sot, ISP con ma 28)
# Bo ma chung chung (PCI\VEN_8086, PCI\CC_..., ACPI\PNP...) de khong khop nham INF khac. So khop co bien: sau ma khong duoc la & hay chu/so.
function Ma-Cua($ds) { @($ds | ForEach-Object { @($_.HardwareID) + @($_.CompatibleID) } | Where-Object { $_ } | ForEach-Object { "$_".ToUpper() } |
    Where-Object { $_ -notmatch '^PCI\\(VEN_[0-9A-F]{4}(&CC_[0-9A-F]+)?|CC_[0-9A-F]+)$' -and $_ -notmatch '^ACPI\\PNP' -and $_ -ne '*' } | Select-Object -Unique) }
# 06/12 09:50: drvload tra ma 3 cho iigd + extension (log cu nuot thong bao). Ham chung: ghi nguyen van drvload, ma khac 0 thi thu pnputil /add-driver /install.
function Nap-Inf($inf, $nhan) {
  $o = @(& drvload.exe $inf 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ }); $rc = $LASTEXITCODE
  W ("{0}: drvload ma {1} | {2}" -f $nhan, $rc, (($o | Select-Object -Last 3) -join ' / '))
  if ($rc -ne 0 -and (Get-Command pnputil.exe -ErrorAction SilentlyContinue)) {
    $o2 = @(& pnputil.exe /add-driver $inf /install 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ }); $rc2 = $LASTEXITCODE
    W ("{0}: pnputil ma {1} | {2}" -f $nhan, $rc2, (($o2 | Select-Object -Last 4) -join ' / ')); if ($rc2 -eq 0 -or $rc2 -eq 3010) { $rc = 0 }
  }
  return $rc
}
function Khop($t, $id) { $t -match ([regex]::Escape($id) + '(?![&\w])') }

W ("Wi-Fi truoc khi nap: {0}" -f (Wifi-TT))
$dau = Thieu
foreach ($d in $dau) { W ("thiet bi camera thieu driver: {0} | ma loi {1} | {2}" -f $d.Name, $d.ConfigManagerErrorCode, (@($d.HardwareID) | Select-Object -First 1)) }
if (-not $dau.Count) { W 'khong co thiet bi camera nao thieu driver (van kiem extension cho thiet bi da co driver)' }

# nguon 1: DriverStore cua Windows trong may (chi doc)
$kho = @(foreach ($c in [char[]](67..90)) { $p = "$($c):\Windows\System32\DriverStore\FileRepository"; if ($c -ne 'X' -and (Test-Path $p)) { $p } })
$ung = @()   # danh sach INF ung vien: duong dan + text in hoa
$ext = @()   # 06/12: INF phan mo rong (Class=Extension: cau hinh cam bien, DMFT, nhom cam bien). Truoc bo qua -> cong KS khong bat.
foreach ($k in $kho) {
  foreach ($dir in Get-ChildItem $k -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)^(ia|ov|hi|gc|imx|s5k|camera|sensor|ipu|cvf|usf|intc|surface.*cam|mshw|ctrllogic|iactrl|ivsc)' }) {
    foreach ($inf in Get-ChildItem $dir.FullName -Filter *.inf -ErrorAction SilentlyContinue) {
      $t = ([IO.File]::ReadAllText($inf.FullName)).ToUpper()
      if ($t -match 'CLASS\s*=\s*EXTENSION') { $ext += [pscustomobject]@{ P = $inf.FullName; T = $t; N = "windows:" + $dir.Name }; continue }
      $ung += [pscustomobject]@{ P = $inf.FullName; T = $t; N = "windows:" + $dir.Name }
    }
  }
}
W ("nguon Windows trong may: {0} kho, {1} INF ung vien" -f $kho.Count, $ung.Count)
# nguon 2: USB drivers\pe10 (theo chi-muc.csv), dung khi khong co Windows hoac Windows thieu
$pe10 = Join-Path $Tmn 'drivers\pe10'
if (Test-Path $pe10) {
  foreach ($dir in Get-ChildItem $pe10 -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)cam|ipu|cambien' }) {
    foreach ($inf in Get-ChildItem $dir.FullName -Filter *.inf -ErrorAction SilentlyContinue) {
      $t = ([IO.File]::ReadAllText($inf.FullName)).ToUpper(); if ($t -match 'CLASS\s*=\s*EXTENSION') { $ext += [pscustomobject]@{ P = $inf.FullName; T = $t; N = "usb:" + $dir.Name }; continue }
      $ung += [pscustomobject]@{ P = $inf.FullName; T = $t; N = "usb:" + $dir.Name }
    }
  }
}
# nguon 3 (06/12): <app>\drivers\camera-tu-may\<model>\ = goi lay tu Windows cua may cung dong (tmn-camera-lay-goi.ps1), du extension. Khop theo ma, khong theo ten may.
$tuMay = Join-Path $Tmn 'drivers\camera-tu-may'
if (Test-Path $tuMay) {
  foreach ($inf in Get-ChildItem $tuMay -Recurse -Filter *.inf -ErrorAction SilentlyContinue) {
    $t = ([IO.File]::ReadAllText($inf.FullName)).ToUpper(); $nn = "usb-tu-may:" + $inf.Directory.Name
    if ($t -match 'CLASS\s*=\s*EXTENSION') { $ext += [pscustomobject]@{ P = $inf.FullName; T = $t; N = $nn } } else { $ung += [pscustomobject]@{ P = $inf.FullName; T = $t; N = $nn } }
  }
}
W ("INF phan mo rong (extension): {0}" -f $ext.Count)
$daExt = @{}
function Nap-Ext($ids, $v, $ten) {
  # nap extension khop ma thiet bi TRUOC driver chinh (Windows chon extension luc cai thiet bi). Moi INF 1 lan, moi ten goi 1 ban.
  $daTen = @{}; foreach ($k in $daExt.Keys) { $daTen[(Split-Path (Split-Path $k -Parent) -Leaf) -replace '\.inf_amd64_.*$', ''] = 1 }
  foreach ($e in $ext) {
    if ($daExt.ContainsKey($e.P)) { continue }
    $goiTen = (Split-Path (Split-Path $e.P -Parent) -Leaf) -replace '\.inf_amd64_.*$', ''
    if ($daTen.ContainsKey($goiTen)) { continue }
    $hit = $false; foreach ($id in $ids) { if (Khop $e.T $id) { $hit = $true; break } }
    if (-not $hit) { continue }
    $daExt[$e.P] = 1; $daTen[$goiTen] = 1
    W ("vong {0}: BAT DAU nap extension {1}\{2} cho {3}" -f $v, $e.N, (Split-Path $e.P -Leaf), $ten)
    $null = Nap-Inf $e.P ("vong {0}: extension {1}" -f $v, (Split-Path $e.P -Leaf))
  }
}

# 06/12 09:45 (D17): camera IPU doi Intel (TGL...) chay tren thiet bi con DISPLAY\INT3480 do DRIVER DO HOA INTEL tao ra.
# Boot chi co do hoa co ban (BasicRender) -> khong co INT3480 -> camera nap ma 0 nhung 0 cong bat. Buoc 0: neu co IPU ma chua co INT3480
# thi nap driver do hoa Intel tu DriverStore Windows trong may (dung ban dang chay tren may), chi khi tho bam Test camera. Man hinh co the nhay/den vai giay.
function Co-Int3480 { @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { (@($_.HardwareID) -join ' ') -match '(?i)\\INT3480' }).Count }
$ipu = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { (@($_.HardwareID) -join ' ') -match '(?i)PCI\\VEN_8086&DEV_(9A19|9A39|465D|462E|A75D|7D19|AE19|645D|4E19|34E1|8A19|A71D)' })
$gpu = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue)
foreach ($g in $gpu) { W ("do hoa: {0} | driver {1}" -f $g.Name, $g.InfFilename) }
# 08/12: buoc 0 (nap do hoa Intel ~2 phut, chua tung ra hinh) chi chay tren USB thu co tep lib\thu-camera-ipu.txt; USB nhan vien bo qua de khong dung hinh (Latitude 5411 06/12 dung 2 phut)
if ($ipu.Count -and -not (Co-Int3480) -and -not (Test-Path (Join-Path $Tmn 'lib\thu-camera-ipu.txt'))) { W 'buoc 0: bo qua nap do hoa Intel (khong phai USB thu camera)' }
elseif ($ipu.Count -and -not (Co-Int3480)) {
  $gd = Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { "$($_.PNPClass)" -eq 'Display' -and (@($_.HardwareID) -join ' ') -match '(?i)PCI\\VEN_8086' } | Select-Object -First 1
  $iigd = $null
  if ($gd) {
    $gids = Ma-Cua @($gd)
    $dsGd = @(foreach ($k in $kho) { Get-ChildItem $k -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '(?i)^(iigd|igdlh|cui_dch|ki\d+)' } | ForEach-Object { Get-ChildItem $_.FullName -Filter *.inf -ErrorAction SilentlyContinue } })
    if (Test-Path $tuMay) { $dsGd += @(Get-ChildItem $tuMay -Recurse -Filter 'iigd*.inf' -ErrorAction SilentlyContinue) }
    foreach ($f in ($dsGd | Sort-Object LastWriteTime -Descending)) { $t = ([IO.File]::ReadAllText($f.FullName)).ToUpper(); if ($t -match 'CLASS\s*=\s*EXTENSION') { continue }; foreach ($id in $gids) { if (Khop $t $id) { $iigd = $f.FullName; break } }; if ($iigd) { break } }
  }
  if ($iigd) {
    W ("buoc 0: IPU co ma chua co INT3480 -> BAT DAU nap do hoa Intel {0}" -f $iigd)
    $null = Nap-Inf $iigd 'buoc 0: do hoa Intel'
    for ($i = 0; $i -lt 10 -and -not (Co-Int3480); $i++) { Start-Sleep 2 }
    W ("buoc 0: INT3480 sau nap do hoa: {0} thiet bi" -f (Co-Int3480))
  } else { W 'buoc 0: IPU co ma chua co INT3480, KHONG tim thay driver do hoa Intel khop (Windows trong may / camera-tu-may)' }
} else { W ("buoc 0: IPU {0}, INT3480 {1} -> khong can nap do hoa" -f $ipu.Count, (Co-Int3480)) }

$daNap = @{}; $daTB = @{}
for ($v = 1; $v -le $Vong; $v++) {
  $th = Thieu; if (-not $th.Count) { W "vong $($v): het thiet bi camera thieu driver"; break }
  $moi = 0
  foreach ($d in $th) {
    if ($daTB.ContainsKey($d.PNPDeviceID)) { continue }
    $ids = Ma-Cua @($d)
    # INF da nap o vong truoc khop thiet bi nay (vd 3 thiet bi INT3472 cung 1 INF) thi khong nap them goi khac
    $daCo = $null; foreach ($u in $ung) { if (-not $daNap.ContainsKey($u.P)) { continue }; foreach ($id in $ids) { if ((Khop $u.T $id)) { $daCo = $u; break } }; if ($daCo) { break } }
    if ($daCo) { $daTB[$d.PNPDeviceID] = 1; W ("vong {0}: {1} dung chung INF da nap {2}" -f $v, (@($d.HardwareID) | Select-Object -First 1), (Split-Path $daCo.P -Leaf)); continue }
    # uu tien nguon Windows trong may (dung ban dang chay tren may nay), roi moi den USB
    $chon = $null
    foreach ($u in $ung) { if ($daNap.ContainsKey($u.P)) { continue }; foreach ($id in $ids) { if ((Khop $u.T $id)) { $chon = $u; break } }; if ($chon) { break } }
    if (-not $chon) { continue }
    $daNap[$chon.P] = 1; $daTB[$d.PNPDeviceID] = 1; $moi++
    Nap-Ext $ids $v $d.Name
    W ("vong {0}: BAT DAU nap {1}\{2} cho {3}" -f $v, $chon.N, (Split-Path $chon.P -Leaf), $d.Name)
    $rc = Nap-Inf $chon.P ("vong {0}: {1}" -f $v, (Split-Path $chon.P -Leaf))
    W ("vong {0}: {1} -> {2}\{3} ma {4}" -f $v, $d.Name, $chon.N, (Split-Path $chon.P -Leaf), $rc)
  }
  if (-not $moi) { W "vong $($v): khong con INF khop"; break }
  Start-Sleep 3   # cho cam bien (thiet bi con) hien ra sau khi IPU/INT3472 co driver
}
# 06/12: thiet bi camera DA co driver (vd ban truoc nap thieu extension) -> nap extension khop roi khoi dong lai thiet bi do
$ok = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -eq 0 -and ((@($_.HardwareID) -join ' ') -match $MauCam.Replace('^', '(^|\s)') -or "$($_.PNPClass)" -in 'Camera', 'Image') })
foreach ($d in $ok) {
  $truoc = $daExt.Count; Nap-Ext (Ma-Cua @($d)) 'sau' $d.Name
  if ($daExt.Count -gt $truoc) {
    W ("khoi dong lai thiet bi sau extension: {0}" -f $d.Name)
    try { $pr = Start-Process pnputil.exe -ArgumentList '/restart-device', ('"{0}"' -f $d.PNPDeviceID) -WindowStyle Hidden -PassThru; if (-not $pr.WaitForExit(20000)) { W 'pnputil restart qua 20s, bo qua' } else { W ("pnputil restart ma {0}" -f $pr.ExitCode) } } catch { W ("pnputil restart loi: {0}" -f $_.Exception.Message) }
  }
}
foreach ($d in Thieu) { W ("con thieu: {0} | ma loi {1} | {2}" -f $d.Name, $d.ConfigManagerErrorCode, (@($d.HardwareID) | Select-Object -First 1)) }
$cam = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { "$($_.PNPClass)" -in 'Camera', 'Image' })
foreach ($c in $cam) { W ("thiet bi lop camera: {0} | ma loi {1} | driver {2}" -f $c.Name, $c.ConfigManagerErrorCode, $c.Service) }
W ("Wi-Fi sau khi nap: {0}" -f (Wifi-TT))
Remove-Item $Khoa -ErrorAction SilentlyContinue
exit 0
