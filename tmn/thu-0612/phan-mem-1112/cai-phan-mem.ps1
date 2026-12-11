# lib\cai-phan-mem.ps1 - tien trinh quyen admin cai phan mem cho app TMN (ban USB 11/12, thay ban 13/11)
# Giu nguyen cach noi chuyen voi app: -hd <thu muc tam> -wg <duong winget hoac rong>; app ghi NNN.req (1 dong ma goi), ban nay ghi NNN.res; tep 'stop' = xong dot.
# Moi so voi ban 13/11:
#   1. Co bo cai san tren USB (phan-mem-offline\danh-muc.json) thi cai tu USB truoc, khong can winget.
#   2. Chi chuan bi winget khi co goi can den no. App Installer lay tu USB truoc (phan-mem-offline\winget), khong co moi tai (curl, tu noi lai khi rot).
#   3. Loi nao cung ghi ro ly do ra .res (app hien "Loi (ma <ly do>)") va chep nhat ky vao logs\cai-phan-mem.txt tren USB/thu muc app.
# -ChiXem: chi ghi se lam gi, KHONG cai, KHONG tai (de thu).
param([string]$hd, [string]$wg = '', [switch]$ChiXem)
$ErrorActionPreference = 'Continue'; $ProgressPreference = 'SilentlyContinue'
if (-not $hd -or -not (Test-Path $hd)) { exit 2 }
$LogTam = Join-Path $hd 'cai-log.txt'
$Goc = Split-Path $PSScriptRoot -Parent
$LogUsb = $null; try { $ld = Join-Path $Goc 'logs'; if (Test-Path $ld) { $LogUsb = Join-Path $ld 'cai-phan-mem.txt' } } catch {}
$BoTen = @("$env:USERPROFILE", "$env:USERNAME") | Where-Object { $_ -and $_.Length -ge 3 }

function Ghi([string]$s) {
  foreach ($x in $BoTen) { $s = $s.Replace($x, '~') }
  $d = '{0} {1}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $s
  try { Add-Content $LogTam $d -Encoding UTF8 } catch {}
  if ($LogUsb) { try { Add-Content $LogUsb $d -Encoding UTF8 } catch {} }
}
function Buoc([string]$b) { try { Set-Content (Join-Path $hd 'buoc.txt') $b -Encoding ASCII } catch {} }
function Tra([string]$rq, [string]$kq) {
  $rs = $rq -replace '\.req$', '.res'; $tam = "$rs.tmp"
  try { [IO.File]::WriteAllText($tam, $kq, (New-Object Text.UTF8Encoding($true))); Move-Item $tam $rs -Force } catch { try { Set-Content $rs $kq -Encoding UTF8 } catch {} }
}
function Ma16($n) { try { '0x{0:X8}' -f ([int]$n) } catch { "$n" } }

# ---------- bo cai san tren USB ----------
function Tim-Kho {
  $ds = New-Object Collections.ArrayList
  [void]$ds.Add((Join-Path $Goc 'phan-mem-offline')); try { [void]$ds.Add((Join-Path (Split-Path $Goc -Qualifier) 'phan-mem-offline')) } catch {}
  foreach ($o in @([IO.DriveInfo]::GetDrives() | Where-Object { $_.IsReady -and $_.DriveType -in 'Removable', 'Fixed' })) {
    foreach ($p in 'TMN-thu-re11\phan-mem-offline', 'TMN-Boot\phan-mem-offline', 'TMN\phan-mem-offline', 'phan-mem-offline') { [void]$ds.Add((Join-Path $o.Name $p)) } }
  foreach ($d in $ds) { try { if (Test-Path (Join-Path $d 'danh-muc.json')) { return $d } } catch {} }
  foreach ($d in $ds) { try { if (Test-Path (Join-Path $d 'winget')) { return $d } } catch {} }
  return $null
}
function Cai-TuUsb($muc, [string]$kho) {
  $tep = Join-Path $kho "$($muc.tep)"
  if (-not (Test-Path $tep)) { return @{ ok = $false; ghi = 'thiếu tệp trên USB' } }
  $sha = (Get-FileHash $tep -Algorithm SHA256).Hash
  if ("$($muc.sha256)" -and $sha -ne "$($muc.sha256)") { return @{ ok = $false; ghi = 'tệp trên USB hỏng' } }
  $sw = "$($muc.congTacIm)"; $loai = "$($muc.loai)".ToLower()
  if ($ChiXem) { return @{ ok = $true; ghi = "se cai tu USB ($loai)" } }
  $p = $null
  if ($loai -in 'msi', 'wix') { $p = Start-Process msiexec.exe -ArgumentList "/i `"$tep`" $(if ($sw) { $sw } else { '/qn /norestart' })" -PassThru -WindowStyle Hidden; $null = $p.Handle }
  elseif ($loai -in 'msix', 'appx') { try { Add-AppxPackage -Path $tep -ErrorAction Stop; return @{ ok = $true; ghi = 'da cai tu USB' } } catch { return @{ ok = $false; ghi = "goi appx loi $(Ma16 $_.Exception.HResult)" } } }
  elseif ($loai -eq 'zip') { return @{ ok = $false; ghi = 'gói zip, không tự cài được' } }
  else { if (-not $sw) { return @{ ok = $false; ghi = 'bộ cài USB không tự cài được' } }; $p = Start-Process $tep -ArgumentList $sw -PassThru -WindowStyle Hidden; $null = $p.Handle }
  if (-not $p.WaitForExit(15 * 60 * 1000)) { try { $p.Kill() } catch {}; return @{ ok = $false; ghi = 'bộ cài USB quá 15 phút' } }
  $ma = $p.ExitCode
  if ($ma -in 0, 3010, 1641) { return @{ ok = $true; ghi = "da cai tu USB (ma $ma)" } }
  return @{ ok = $false; ghi = "bộ cài USB báo mã $ma" }
}

# ---------- winget ----------
function Tim-Winget {
  $c = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source; if ($c) { return $c }
  $c = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'; if (Test-Path $c) { return $c }
  $c = @(Get-ChildItem "$env:ProgramFiles\WindowsApps\Microsoft.DesktopAppInstaller_*_x64__8wekyb3d8bbwe\winget.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName)[0]
  return $c
}
function Chu-Ky-MS([string]$tep) {
  try { $s = Get-AuthenticodeSignature $tep; return ($s.Status -eq 'Valid' -and "$($s.SignerCertificate.Subject)" -match 'O=Microsoft Corporation') } catch { return $false }
}
function Tai([string]$url, [string]$dich) {
  # tra '' neu dat, nguoc lai tra ly do. curl.exe co san tu Windows 10 1803; tu noi lai khi rot (-C -), thu lai 4 lan
  $curl = Join-Path $env:SystemRoot 'System32\curl.exe'
  if (Test-Path $curl) {
    $ma = -1
    for ($i = 1; $i -le 3; $i++) {
      $p = Start-Process $curl -ArgumentList "-L --fail --silent --show-error --connect-timeout 20 --retry 4 --retry-delay 3 --speed-limit 2000 --speed-time 60 -C - -o `"$dich`" `"$url`"" -PassThru -WindowStyle Hidden; $null = $p.Handle
      if (-not $p.WaitForExit(20 * 60 * 1000)) { try { $p.Kill() } catch {}; $ma = 28 } else { $ma = $p.ExitCode }
      if ($ma -eq 0) { return '' }
      if ($ma -eq 33 -or $ma -eq 36) { try { Remove-Item $dich -Force -ErrorAction SilentlyContinue } catch {} }   # may chu khong cho noi lai -> tai lai tu dau
      Ghi "tai lan $i loi curl ma $ma"
      if ($ma -in 6, 35, 60, 23) { break }
    }
    switch ($ma) {
      6 { return 'mạng chặn hoặc chưa vào được Internet' }
      7 { return 'không nối được máy chủ tải' }
      22 { return 'máy chủ tải báo lỗi' }
      23 { return 'không ghi được tệp, ổ C đầy?' }
      28 { return 'mạng quá chậm, tải chưa xong' }
      35 { return 'sai ngày giờ máy nên không tải được' }
      60 { return 'sai ngày giờ máy nên không tải được' }
      default { return "tải trình cài lỗi (curl $ma)" }
    }
  }
  try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; Invoke-WebRequest $url -OutFile $dich -UseBasicParsing -TimeoutSec 900 -ErrorAction Stop; return '' }
  catch { return "tải trình cài lỗi $(Ma16 $_.Exception.HResult)" }
}
$script:WgLyDo = ''
function Chuan-Bi-Winget([string]$kho) {
  # tra duong winget hoac $null; ly do loi nam o $script:WgLyDo
  $w = $(if ($wg -and (Test-Path $wg)) { $wg } else { Tim-Winget }); if ($w) { return $w }
  try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop; Start-Sleep 2; $w = Tim-Winget; if ($w) { Ghi 'winget: dang ky lai goi co san trong may = duoc'; return $w } } catch {}
  $ban = [Environment]::OSVersion.Version.Build
  if ($ban -lt 17763) { $script:WgLyDo = "Windows quá cũ (bản $ban), cần 1809 trở lên"; return $null }
  if ($ChiXem) { $script:WgLyDo = 'chỉ xem: máy chưa có winget'; return $null }
  $tm = Join-Path $hd 'wg'; New-Item -ItemType Directory -Force $tm | Out-Null
  $goi = Join-Path $tm 'AppInstaller.msixbundle'; $phu = Join-Path $tm 'phu.zip'; $nguon = 'mang'
  # 1) lay tu USB neu co san (phan-mem-offline\winget\*.msixbundle + *Dependencies*.zip), phai dung chu ky Microsoft
  if ($kho) { try { $wd = Join-Path $kho 'winget'
      $b = @(Get-ChildItem $wd -Filter '*.msixbundle' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)[0]; $z = @(Get-ChildItem $wd -Filter '*.zip' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)[0]
      if ($b -and $z -and (Chu-Ky-MS $b.FullName)) { Buoc 'winget-dangky'; Copy-Item $b.FullName $goi -Force; Copy-Item $z.FullName $phu -Force; $nguon = 'USB'; Ghi 'winget: lay App Installer tu USB' } } catch { Ghi "winget: doc USB loi $($_.Exception.Message)" } }
  # 2) khong co thi tai tu trang phat hanh cua Microsoft (khoang 315 MB)
  if ($nguon -eq 'mang') {
    Buoc 'winget-tai'; $t0 = Get-Date
    $trong = 0; try { $trong = [int]((New-Object IO.DriveInfo((Split-Path $tm -Qualifier))).AvailableFreeSpace / 1MB) } catch {}
    if ($trong -gt 0 -and $trong -lt 1500) { $script:WgLyDo = "ổ C còn $trong MB, không đủ chỗ"; return $null }
    $ld = Tai 'https://github.com/microsoft/winget-cli/releases/latest/download/Microsoft.DesktopAppInstaller_8wekyb3d8bbwe.msixbundle' $goi
    if ($ld) { $ld2 = Tai 'https://aka.ms/getwinget' $goi; if ($ld2) { $script:WgLyDo = $ld; return $null } }
    $ld = Tai 'https://github.com/microsoft/winget-cli/releases/latest/download/DesktopAppInstaller_Dependencies.zip' $phu
    if ($ld) { $script:WgLyDo = $ld; return $null }
    Ghi ("winget: tai xong {0} MB trong {1} giay" -f [int](((Get-Item $goi).Length + (Get-Item $phu).Length) / 1MB), [int]((Get-Date) - $t0).TotalSeconds)
  }
  if (-not (Chu-Ky-MS $goi)) { $script:WgLyDo = 'tệp trình cài sai chữ ký Microsoft'; return $null }
  Buoc 'winget-dangky'
  $dep = @(); try { $gd = Join-Path $tm 'phu'; Expand-Archive $phu $gd -Force; $kt = $(if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') { 'arm64' } elseif ([Environment]::Is64BitOperatingSystem) { 'x64' } else { 'x86' })
    $dep = @(Get-ChildItem (Join-Path $gd $kt) -Include '*.appx', '*.msix' -Recurse -File -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName) } catch { Ghi "winget: giai nen goi phu loi $($_.Exception.Message)" }
  foreach ($d in $dep) { try { Add-AppxPackage -Path $d -ErrorAction Stop } catch { Ghi "winget: goi phu $(Split-Path $d -Leaf) $(Ma16 $_.Exception.HResult)" } }
  try { Add-AppxPackage -Path $goi -ForceApplicationShutdown -ErrorAction Stop }
  catch { $h = Ma16 $_.Exception.HResult; Ghi "winget: cai App Installer loi $h $($_.Exception.Message)"
    $script:WgLyDo = $(switch ($h) { '0x80073CF3' { 'Windows thiếu gói phụ của trình cài' } '0x80073D02' { 'trình cài đang bận, khởi động lại máy' } '0x80073CF9' { 'Windows từ chối cài trình cài' } '0x80073CFD' { 'Windows quá cũ cho trình cài' } default { "cài trình cài lỗi $h" } }); return $null }
  Start-Sleep 3; $w = Tim-Winget
  if (-not $w) { $script:WgLyDo = 'đã cài trình cài nhưng chưa dùng được, khởi động lại máy'; return $null }
  Ghi "winget: san sang (nguon $nguon)"; return $w
}
function Chay-Winget([string]$w, [string]$id) {
  $a = "install --id $id -e --silent --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity"
  $p = Start-Process $w -ArgumentList $a -PassThru -WindowStyle Hidden; $null = $p.Handle
  if (-not $p.WaitForExit(20 * 60 * 1000)) { try { $p.Kill() } catch {}; return 'timeout' }
  return "$($p.ExitCode)"
}
function Ly-Do-Winget([string]$ma) {
  switch ($ma) {
    'timeout' { 'quá 20 phút' }
    '-1978335224' { 'tải bộ cài lỗi, xem lại mạng' }
    '-1978335217' { 'chưa tải được danh sách kho, xem lại mạng' }
    '-1978335216' { 'không có bản hợp máy này' }
    '-1978335215' { 'hãng vừa đổi bản, thử lại sau' }
    '-1978335212' { 'không có trong kho' }
    '-1978335226' { 'bộ cài của hãng báo lỗi' }
    '-1978335173' { 'kho phần mềm đang lỗi' }
    '-1978334975' { 'phần mềm đang mở, đóng rồi cài lại' }
    '-1978334974' { 'máy đang cài thứ khác, chờ rồi cài lại' }
    '-1978334973' { 'tệp đang bị dùng, đóng phần mềm rồi cài lại' }
    '-1978334967' { 'cần khởi động lại máy để xong' }
    default { '' }
  }
}

# ---------- vong nhan viec ----------
$kho = Tim-Kho; $dm = @{}
if ($kho -and (Test-Path (Join-Path $kho 'danh-muc.json'))) { try { $dmJ = Get-Content (Join-Path $kho 'danh-muc.json') -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($m in @($dmJ)) { if ($m.id) { $dm["$($m.id)"] = $m } } } catch { Ghi "khong doc duoc danh-muc.json: $($_.Exception.Message)" } }
Ghi ("bat dau: Windows ban {0}, bo cai USB {1} goi, winget app dua {2}{3}" -f [Environment]::OSVersion.Version.Build, $dm.Count, $(if ($wg) { 'co' } else { 'khong' }), $(if ($ChiXem) { ', CHI XEM' } else { '' }))
$wgSan = $null; $wgThu = $false; $xong = @{}; $nghi = Get-Date
Buoc 'san-sang'
while ($true) {
  $rqs = @(Get-ChildItem $hd -Filter '*.req' -File -ErrorAction SilentlyContinue | Sort-Object Name | Where-Object { -not $xong[$_.Name] })
  if (-not $rqs.Count) {
    if (Test-Path (Join-Path $hd 'stop')) { break }
    if (((Get-Date) - $nghi).TotalMinutes -gt 30) { Ghi 'khong co viec 30 phut, thoat'; break }
    Start-Sleep -Milliseconds 300; continue
  }
  foreach ($f in $rqs) {
    $xong[$f.Name] = $true; $nghi = Get-Date
    $id = ''; for ($i = 0; $i -lt 10 -and -not $id; $i++) { try { $id = "$(Get-Content $f.FullName -Raw -ErrorAction Stop)".Trim() } catch {}; if (-not $id) { Start-Sleep -Milliseconds 100 } }
    if ($id -notmatch '^[A-Za-z0-9][A-Za-z0-9.+_-]{1,99}$') { Ghi "bo qua ma goi la"; Tra $f.FullName 'mã gói không hợp lệ'; continue }
    Buoc 'cai'
    # 1) USB truoc
    $lyUsb = ''
    if ($dm.ContainsKey($id)) { $r = $null; try { $r = Cai-TuUsb $dm[$id] $kho } catch { $r = @{ ok = $false; ghi = "loi $(Ma16 $_.Exception.HResult)" } }
      Ghi "$id USB: $($r.ghi)"; if ($r.ok) { Tra $f.FullName '0'; continue }; $lyUsb = $r.ghi }
    # 2) winget (chi chuan bi khi can, 1 lan cho ca dot)
    if (-not $wgThu) { $wgThu = $true; try { $wgSan = Chuan-Bi-Winget $kho } catch { $script:WgLyDo = "loi $(Ma16 $_.Exception.HResult)"; Ghi "winget: $($_.Exception.Message)" }; if (-not $wgSan) { Ghi "winget khong dung duoc: $($script:WgLyDo)" }; Buoc 'cai' }
    if (-not $wgSan) { Tra $f.FullName $(if ($script:WgLyDo) { $script:WgLyDo } else { 'nowinget' }); continue }
    if ($ChiXem) { Ghi "$id winget: se cai (chi xem)"; Tra $f.FullName '0'; continue }
    $ma = Chay-Winget $wgSan $id
    if ($ma -eq '-1978335217') { Ghi "$id winget ma $ma -> lam moi kho roi thu lai"; try { $p = Start-Process $wgSan -ArgumentList 'source reset --force' -PassThru -WindowStyle Hidden; $null = $p.Handle; [void]$p.WaitForExit(120000) } catch {}; $ma = Chay-Winget $wgSan $id }
    $ly = Ly-Do-Winget $ma
    Ghi ("{0} winget: ma {1} {2}{3}" -f $id, $ma, $ly, $(if ($lyUsb) { " | USB truoc do: $lyUsb" } else { '' }))
    if ($ma -eq '0' -or $ma -eq '-1978335189') { Tra $f.FullName '0' } elseif ($ly) { Tra $f.FullName $ly } else { Tra $f.FullName $ma }
  }
}
Ghi 'ket thuc dot'
