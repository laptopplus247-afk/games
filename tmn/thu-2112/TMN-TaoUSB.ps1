# TMN - Tao USB cuu ho theo muc, tai online (ban USB viet 06/12). Khach chi tai app nhe nay; bam Tao moi tai goi cua muc da chon.
# Muc 1 = boot test may; Muc 2 = + cai Windows; Muc 3 = full. Tao moi: XOA SACH USB (hoi 2 lan). Nang muc: giu du lieu, chi tai goi con thieu.
# Chi lam tren o BusType USB, khong bao gio o trong may. Khong ghi serial/MAC/IP vao log.
param([string]$Manifest = '', [switch]$ChiDo, [switch]$SuaLai, [int]$TuDongDisk = -1, [int]$TuDongMuc = 1, [string]$XacNhan = '', [switch]$NangMuc)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.IO.Compression.FileSystem, Microsoft.VisualBasic
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
$Goc = Join-Path $env:LOCALAPPDATA 'TMN-TaoUSB'; $Cache = Join-Path $Goc 'cache'; New-Item -ItemType Directory -Force $Cache | Out-Null
$LogF = Join-Path $Goc "tao-usb-$(Get-Date -Format 'yyyyMMdd-HHmm').log"
$NguonMf = @('https://laptopplus247-afk.github.io/games/tmn/tao-usb/goi.json', 'https://raw.githubusercontent.com/laptopplus247-afk/games/main/tmn/tao-usb/goi.json', 'https://cdn.jsdelivr.net/gh/laptopplus247-afk/games@main/tmn/tao-usb/goi.json')
if ($Manifest) { $NguonMf = @($Manifest) }
$script:Net = 0.0; $script:Ghi = 0.0; $script:Dung = $false

function Get-TenKhongDau([string]$s) { $n = $s.Normalize([Text.NormalizationForm]::FormD); (-join ($n.ToCharArray() | Where-Object { [Globalization.CharUnicodeInfo]::GetUnicodeCategory($_) -ne 'NonSpacingMark' })) -replace 'đ', 'd' -replace 'Đ', 'D' }
function L([string]$m) { $t = "$(Get-Date -Format 'HH:mm:ss') $m"; Add-Content -LiteralPath $LogF (Get-TenKhongDau $t) -Encoding UTF8; if ($script:TxtLog) { $script:TxtLog.AppendText($t + "`r`n"); [Windows.Forms.Application]::DoEvents() } else { Write-Host $t } }
function Get-Co([double]$b) { if ($b -ge 1GB) { '{0:N1} GB' -f ($b / 1GB) } else { '{0:N0} MB' -f ($b / 1MB) } }
function Get-Phut([double]$giay) { $p = [math]::Ceiling($giay / 60); if ($p -lt 60) { "$p phút" } else { '{0} giờ {1} phút' -f [math]::Floor($p / 60), ($p % 60) } }

function Read-Manifest {
  foreach ($u in $NguonMf) {
    try {
      if (Test-Path -LiteralPath $u) { $j = Get-Content -LiteralPath $u -Raw -Encoding UTF8 } else { $wc = New-Object Net.WebClient; $wc.Encoding = [Text.Encoding]::UTF8; $j = $wc.DownloadString($u + '?t=' + [DateTime]::UtcNow.Ticks) }
      $m = $j | ConvertFrom-Json; if ($m.goi) { L "Mục lục $($m.phienban) từ $u"; return $m }
    } catch { L "Không đọc được mục lục $u : $($_.Exception.Message)" }
  }
  throw 'Không tải được mục lục gói (kiểm tra mạng rồi mở lại).'
}
function Get-GoiMuc($m, [int]$muc) { @($m.goi | Where-Object { [int]$_.muc -le $muc }) }
function Get-ByteTai($ds) { ($ds | Where-Object { $_.loai -ne 'iso-trang' } | Measure-Object byte -Sum).Sum }

# do toc do mang: tai thu toi da 16MB dau cua goi lon nhat muc 1 (Range), toi da 12 giay
function Test-Mang($m) {
  $g = @($m.goi | Where-Object { [int]$_.muc -eq 1 -and $_.loai -ne 'iso-trang' } | Sort-Object { [long]$_.byte } -Descending)[0]
  foreach ($u in @($g.url)) {
    if ($u -notmatch '^https?://') { $script:Net = 100MB; L 'Gói nằm trên máy (thử nội bộ), bỏ đo mạng'; return }
    try {
      $rq = [Net.HttpWebRequest]::Create($u); $rq.AddRange(0, 16MB - 1); $rq.Timeout = 15000; $rs = $rq.GetResponse(); $st = $rs.GetResponseStream()
      $buf = New-Object byte[] 262144; $tong = 0; $sw = [Diagnostics.Stopwatch]::StartNew()
      while ($sw.Elapsed.TotalSeconds -lt 12) { $n = $st.Read($buf, 0, $buf.Length); if ($n -le 0) { break }; $tong += $n; [Windows.Forms.Application]::DoEvents() }
      $rs.Close(); if ($tong -gt 1MB) { $script:Net = $tong / $sw.Elapsed.TotalSeconds; L ("Tốc độ mạng: {0:N1} MB/s" -f ($script:Net / 1MB)); return }
    } catch { L "Đo mạng lỗi ($u): $($_.Exception.Message)" }
  }
  $script:Net = 2MB; L 'Không đo được mạng, tạm tính 2 MB/s'
}
# do toc do ghi USB: ghi thu 64MB vao 1 o co chu tren USB (khong co thi tam tinh 15MB/s)
function Test-Ghi($disk) {
  $lt = @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter } | ForEach-Object { "$($_.DriveLetter):\" })
  foreach ($r in $lt) {
    try {
      $f = Join-Path $r 'tmn-do-ghi.tmp'; $buf = New-Object byte[] 4194304; (New-Object Random).NextBytes($buf)
      $sw = [Diagnostics.Stopwatch]::StartNew(); $fs = New-Object IO.FileStream($f, 'Create', 'Write', 'None', 4194304, [IO.FileOptions]::WriteThrough)
      for ($i = 0; $i -lt 16; $i++) { $fs.Write($buf, 0, $buf.Length); [Windows.Forms.Application]::DoEvents() }; $fs.Close(); $s = $sw.Elapsed.TotalSeconds; Remove-Item -LiteralPath $f -Force
      $script:Ghi = 64MB / $s; L ("Tốc độ ghi USB: {0:N1} MB/s" -f ($script:Ghi / 1MB)); return
    } catch { L "Đo ghi lỗi ($r): $($_.Exception.Message)" }
  }
  $script:Ghi = 15MB; L 'USB chưa có ổ ghi được, tạm tính ghi 15 MB/s'
}
function Get-Uoc($ds, [double]$daCo = 0) {
  $tai = [math]::Max(0, (Get-ByteTai $ds) - $daCo); $net = if ($script:Net -gt 0) { $script:Net } else { 2MB }; $ghi = if ($script:Ghi -gt 0) { $script:Ghi } else { 15MB }
  $s = $tai / $net + $tai / $ghi + 60; @{ tai = $tai; giayMin = $s; giayMax = $s * 1.4 }
}

# tai 1 goi vao cache, tai tiep khi dut (Range), kiem SHA256; sai thi xoa va thu nguon sau
function Get-Goi($g, $bar) {
  $dich = Join-Path $Cache ("$($g.id)-$($g.sha256.Substring(0,8))" + [IO.Path]::GetExtension("$(@($g.url)[0])"))
  if ((Test-Path -LiteralPath $dich) -and (Get-Item -LiteralPath $dich).Length -eq [long]$g.byte) { if ((Get-FileHash -LiteralPath $dich).Hash -eq $g.sha256.ToUpper()) { L "  có sẵn trong bộ nhớ tạm: $($g.ten)"; return $dich } else { Remove-Item -LiteralPath $dich -Force } }
  $part = "$dich.part"
  foreach ($u in @($g.url)) { if ($u -notmatch '^https?://' -and (Test-Path -LiteralPath $u)) { L "  lấy từ máy: $u"; Copy-Item -LiteralPath $u $part -Force; if ((Get-FileHash -LiteralPath $part).Hash -eq $g.sha256.ToUpper()) { Move-Item -LiteralPath $part $dich -Force; return $dich }; Remove-Item -LiteralPath $part -Force; L '  tệp trên máy sai SHA256, bỏ qua' } }
  foreach ($u in @($g.url | Where-Object { $_ -match '^https?://' })) {
    for ($lan = 1; $lan -le 3; $lan++) {
      if ($script:Dung) { throw 'Đã dừng theo yêu cầu' }
      try {
        $co = if (Test-Path -LiteralPath $part) { (Get-Item -LiteralPath $part).Length } else { 0 }
        $rq = [Net.HttpWebRequest]::Create($u); $rq.Timeout = 30000; $rq.ReadWriteTimeout = 60000; if ($co -gt 0) { $rq.AddRange([long]$co) }
        $rs = $rq.GetResponse(); if ($co -gt 0 -and [int]$rs.StatusCode -ne 206) { $co = 0; Remove-Item -LiteralPath $part -Force }
        $st = $rs.GetResponseStream(); $fs = New-Object IO.FileStream($part, $(if ($co -gt 0) { 'Append' } else { 'Create' }), 'Write'); $buf = New-Object byte[] 1048576; $tong = [long]$co; $t0 = [DateTime]::Now
        try { while (($n = $st.Read($buf, 0, $buf.Length)) -gt 0) { $fs.Write($buf, 0, $n); $tong += $n; if (([DateTime]::Now - $t0).TotalMilliseconds -gt 400) { $t0 = [DateTime]::Now; $bar.Value = [int](1000 * $tong / [long]$g.byte); [Windows.Forms.Application]::DoEvents(); if ($script:Dung) { throw 'Đã dừng theo yêu cầu' } } } } finally { $fs.Close(); $rs.Close() }
        if ((Get-Item -LiteralPath $part).Length -ne [long]$g.byte) { throw "thiếu byte ($((Get-Item -LiteralPath $part).Length)/$($g.byte))" }
        if ((Get-FileHash -LiteralPath $part).Hash -ne $g.sha256.ToUpper()) { Remove-Item -LiteralPath $part -Force; throw 'sai SHA256, tải lại' }
        Move-Item -LiteralPath $part $dich -Force; return $dich
      } catch { if ("$_" -match 'dừng theo yêu cầu') { throw }; L "  lỗi tải lần $lan ($([Uri]$u).Host): $($_.Exception.Message)"; Start-Sleep -Seconds (2 * $lan) }
    }
  }
  throw "Không tải được gói $($g.ten)"
}
function Install-Goi($g, [string]$tep, [string]$B, [string]$D, $bar) {
  $goc = if ($g.phan -eq 'BOOT') { $B } else { $D }; $dich = if ($g.dich) { Join-Path $goc $g.dich } else { $goc }
  if (-not (Test-Path -LiteralPath $dich)) { New-Item -ItemType Directory -Force $dich | Out-Null }
  switch ($g.loai) {
    'zip' {
      $z = [IO.Compression.ZipFile]::OpenRead($tep); $i = 0
      try { foreach ($e in $z.Entries) { $i++; $p = Join-Path $dich ($e.FullName -replace '/', '\'); if ($e.FullName.EndsWith('/')) { New-Item -ItemType Directory -Force $p | Out-Null; continue }
          $pd = Split-Path $p; if (-not (Test-Path -LiteralPath $pd)) { New-Item -ItemType Directory -Force $pd | Out-Null }; [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $p, $true); if ($i % 20 -eq 0) { $bar.Value = [int](1000 * $i / $z.Entries.Count); [Windows.Forms.Application]::DoEvents() } } } finally { $z.Dispose() }
    }
    'cab' { $o = & expand.exe -F:* "$tep" "$dich" 2>&1; if ($LASTEXITCODE -ne 0) { throw "expand lỗi $LASTEXITCODE" }
      if ($g.chimuc) { $cm = Join-Path (Split-Path $dich) 'chi-muc.csv'; $cu = @(); if (Test-Path -LiteralPath $cm) { $cu = [IO.File]::ReadAllLines($cm) }
        $moi = @($g.chimuc | Where-Object { $cu -notcontains $_ }); if ($moi.Count) { [IO.File]::WriteAllLines($cm, [string[]]($cu + $moi), (New-Object Text.UTF8Encoding($false))) } } }
    default { Copy-Item -LiteralPath $tep (Join-Path $dich $g.ten_tep) -Force }
  }
}
function Get-Iso([string]$D, $g) {
  [Windows.Forms.MessageBox]::Show("Tải ISO Windows ở trang Microsoft vừa mở (hoặc dùng ISO có sẵn), xong bấm OK rồi chọn file.", 'Bộ cài Windows') | Out-Null
  Start-Process $g.trang
  $dlg = New-Object Windows.Forms.OpenFileDialog; $dlg.Filter = 'File ISO (*.iso)|*.iso'; $dlg.Title = 'Chọn file ISO Windows vừa tải'
  if ($dlg.ShowDialog() -ne 'OK') { L '  bỏ qua bộ cài Windows (chưa chọn ISO), có thể nâng mức lại sau'; return $false }
  $to = Join-Path $D 'ISO'; New-Item -ItemType Directory -Force $to | Out-Null; L "  chép $([IO.Path]::GetFileName($dlg.FileName)) lên USB..."
  & robocopy.exe (Split-Path $dlg.FileName) $to ([IO.Path]::GetFileName($dlg.FileName)) /J /R:1 /W:1 /NFL /NDL /NJH /NJS | Out-Null; if ($LASTEXITCODE -ge 8) { throw "chép ISO lỗi $LASTEXITCODE" }; return $true
}
function Get-UsbDisk { @(Get-Disk | Where-Object { $_.BusType -eq 'USB' -and -not $_.IsBoot -and -not $_.IsSystem }) }
function Get-OTmn($disk) {
  $r = @{}; foreach ($p in @(Get-Partition -DiskNumber $disk.Number -ErrorAction SilentlyContinue | Where-Object DriveLetter)) { $v = Get-Volume -DriveLetter $p.DriveLetter -ErrorAction SilentlyContinue; if ($v.FileSystemLabel -eq 'TMN-BOOT') { $r.B = "$($p.DriveLetter):\" } elseif ($v.FileSystemLabel -eq 'TMN-DATA') { $r.D = "$($p.DriveLetter):\" } }; $r
}
function Read-MucUsb([string]$D) { $f = Join-Path $D 'tmn-muc.json'; if (Test-Path -LiteralPath $f) { try { return (Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {} }; $null }
function New-UsbTrang($disk, [long]$bootByte) {
  L "Xoá và chia ổ USB [$($disk.Number)] $($disk.FriendlyName)"
  $n = $disk.Number
  Clear-Disk -Number $n -RemoveData -RemoveOEM -Confirm:$false -ErrorAction SilentlyContinue
  Initialize-Disk -Number $n -PartitionStyle MBR -ErrorAction SilentlyContinue; if ((Get-Disk -Number $n).PartitionStyle -ne 'MBR') { Set-Disk -Number $n -PartitionStyle MBR -ErrorAction SilentlyContinue }
  Update-HostStorageCache -ErrorAction SilentlyContinue; Update-Disk -Number $n -ErrorAction SilentlyContinue; Start-Sleep -Seconds 2
  $dk = Get-Disk -Number $n
  $mb = [math]::Max(4096, [math]::Ceiling($bootByte / 1MB) + 1024); if ($mb -gt 30000) { $mb = 30000 }
  $tron = [math]::Floor($dk.Size / 1MB); if ($mb -gt ($tron - 2048)) { $mb = [math]::Max(1024, $tron - 2048) }
  L ("  ổ {0}, kiểu {1}, chỗ trống liền {2}, phân vùng boot {3} MB" -f (Get-Co $dk.Size), $dk.PartitionStyle, (Get-Co $dk.LargestFreeExtent), $mb)
  try {
    $p1 = New-Partition -DiskNumber $n -Size ($mb * 1MB) -IsActive -AssignDriveLetter -ErrorAction Stop; Format-Volume -Partition $p1 -FileSystem FAT32 -NewFileSystemLabel 'TMN-BOOT' -Confirm:$false -ErrorAction Stop | Out-Null
    $p2 = New-Partition -DiskNumber $n -UseMaximumSize -AssignDriveLetter -ErrorAction Stop; Format-Volume -Partition $p2 -FileSystem NTFS -NewFileSystemLabel 'TMN-DATA' -Confirm:$false -ErrorAction Stop | Out-Null
  } catch {
    L "  chia bằng Storage lỗi ($($_.Exception.Message.Trim())), chia lại bằng diskpart"
    $sc = Join-Path $env:TEMP 'tmn-diskpart.txt'
    @("select disk $n", 'clean', 'convert mbr', "create partition primary size=$mb", 'active', 'format fs=fat32 quick label=TMN-BOOT', 'assign', 'create partition primary', 'format fs=ntfs quick label=TMN-DATA', 'assign', 'exit') | Set-Content -Path $sc -Encoding ASCII
    $o = & diskpart.exe /s $sc 2>&1; $rc = $LASTEXITCODE; Remove-Item $sc -ErrorAction SilentlyContinue
    L ("  diskpart mã {0}: {1}" -f $rc, ((@($o) | Where-Object { "$_".Trim() } | Select-Object -Last 3) -join ' / '))
    if ($rc -ne 0) { throw "chia ổ USB lỗi (diskpart mã $rc)" }
  }
  Start-Sleep -Seconds 2; Get-OTmn $disk
}
function Set-UsbBaoVe($m, $o) {
  $ErrorActionPreference = 'Continue'
  # Biểu tượng + tên ổ (autorun.inf chỉ icon/label, không tự chạy) và khoá ghi ACL phân vùng dữ liệu
  $app = @($m.goi | Where-Object id -eq 'app')[0]; $appDir = if ($app -and $app.dich) { $app.dich } else { 'TMN-Boot' }
  $ico = Join-Path $o.D "$appDir\desktop\tmn.ico"
  foreach ($r in @(@($o.B, 'TMN-BOOT'), @($o.D, 'TMN-DATA'))) {
    try {
      $goc = $r[0]; $ai = Join-Path $goc 'autorun.inf'; $ic = Join-Path $goc 'tmn.ico'
      foreach ($f in @($ai, $ic)) { if (Test-Path -LiteralPath $f) { (Get-Item -LiteralPath $f -Force).Attributes = 'Normal' } }
      if (Test-Path -LiteralPath $ico) { Copy-Item -LiteralPath $ico -Destination $ic -Force }
      [IO.File]::WriteAllText($ai, "[autorun]`r`nicon=tmn.ico`r`nlabel=$($r[1])`r`n", (New-Object Text.ASCIIEncoding))
      foreach ($f in @($ai, $ic)) { if (Test-Path -LiteralPath $f) { (Get-Item -LiteralPath $f -Force).Attributes = 'ReadOnly, Hidden, System' } }
    } catch { L "  Biểu tượng ổ $($r[1]): $($_.Exception.Message)" }
  }
  $goi = [ordered]@{ boot = @(Get-ChildItem -LiteralPath $o.B -Force | ForEach-Object Name); data = @(Get-ChildItem -LiteralPath $o.D -Force | ForEach-Object Name) }
  [IO.File]::WriteAllText((Join-Path $o.D 'tmn-goc.json'), ($goi | ConvertTo-Json -Depth 3), (New-Object Text.UTF8Encoding($false)))
  # SID chung mọi máy: 544 Administrators, 18 SYSTEM, 545 Users, 11 Authenticated Users
  $d = $o.D.TrimEnd('\'); $logs = Join-Path $o.D "$appDir\logs"; New-Item -ItemType Directory -Force -Path $logs | Out-Null
  $a = & icacls.exe "$d\" /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' '*S-1-5-11:(OI)(CI)RX' /C /Q 2>&1
  $e = & icacls.exe "$d\" /remove:g '*S-1-1-0' /C /Q 2>&1
  $r = & icacls.exe "$d\*" /reset /T /C /Q 2>&1
  $b = & icacls.exe $logs /grant '*S-1-5-32-545:(OI)(CI)M' '*S-1-5-11:(OI)(CI)M' /C /Q 2>&1
  L "Khoá ghi TMN-DATA (chỉ $appDir\logs ghi được khi không quyền admin): mã $LASTEXITCODE"
}
function Invoke-Tao($m, $disk, [int]$muc, [bool]$moi, $bar, $barTong) {
  $ds = Get-GoiMuc $m $muc
  if ($moi) {
    $can = (Get-ByteTai $ds) + $(if ($muc -ge 2) { 7GB } else { 0 }) + 1GB
    if ($disk.Size -lt $can) { throw ("USB {0} không đủ cho mức {1} (cần tối thiểu {2})" -f (Get-Co $disk.Size), $muc, (Get-Co $can)) }
    if ($script:TuDong) { if ($XacNhan -cne 'XOA') { L 'Tự động: thiếu -XacNhan XOA, không xoá USB.'; return } } else {
    $xn = [Microsoft.VisualBasic.Interaction]::InputBox("SẼ XOÁ SẠCH USB [$($disk.Number)] $($disk.FriendlyName) $(Get-Co $disk.Size).`r`nGõ chữ XOA (in hoa) để đồng ý:", 'Xác nhận xoá USB', '')
    if ($xn -cne 'XOA') { L 'Huỷ, không làm gì.'; return }
    if ([Windows.Forms.MessageBox]::Show('Chắc chắn? Dữ liệu trên USB này mất hết.', 'Xác nhận lần 2', 'YesNo', 'Warning') -ne 'Yes') { L 'Huỷ, không làm gì.'; return }
    }
    $o = New-UsbTrang $disk (($ds | Where-Object phan -eq 'BOOT' | Measure-Object byte -Sum).Sum * 1.1); $daCai = @{}
  } else {
    $o = Get-OTmn $disk; if (-not $o.B -or -not $o.D) { throw 'USB này chưa phải USB TMN (không thấy ổ TMN-BOOT và TMN-DATA). Dùng "Tạo mới".' }
    $cu = Read-MucUsb $o.D; $daCai = @{}; if ($cu -and $cu.goi) { foreach ($p in $cu.goi.PSObject.Properties) { $daCai[$p.Name] = $p.Value } }
    if ($SuaLai) { $daCai = @{}; L 'Sửa lại USB: ghi đè lại mọi gói từ bản gốc (dữ liệu khác giữ nguyên)' }
  }
  if (-not $o.B -or -not $o.D) { throw 'Không thấy 2 ổ TMN-BOOT/TMN-DATA sau khi chia' }
  L "TMN-BOOT = $($o.B), TMN-DATA = $($o.D)"
  $lam = @($ds | Where-Object { $daCai[$_.id] -ne $_.sha256 }); L "Mức $muc : $($lam.Count)/$($ds.Count) gói cần làm"
  $k = 0; $loi = 0
  foreach ($g in $lam) {
    $k++; $barTong.Value = [int](1000 * ($k - 1) / [math]::Max(1, $lam.Count)); L "[$k/$($lam.Count)] $($g.ten) ($(Get-Co ([long]$g.byte)))"
    try {
      if ($g.loai -eq 'iso-trang') { if (Get-Iso $o.D $g) { $daCai[$g.id] = $g.sha256 } ; continue }
      $tep = Get-Goi $g $bar; $bar.Value = 0; L '  đang ghi lên USB...'; Install-Goi $g $tep $o.B $o.D $bar; $daCai[$g.id] = $g.sha256
      $ra = [ordered]@{ muc = [math]::Max($muc, [int]$(if ($cu) { $cu.muc } else { 0 })); phienban = $m.phienban; ngay = (Get-Date -Format 's'); goi = $daCai }
      [IO.File]::WriteAllText((Join-Path $o.D 'tmn-muc.json'), ($ra | ConvertTo-Json -Depth 4), (New-Object Text.UTF8Encoding($false)))
    } catch { $loi++; L "  LỖI: $($_.Exception.Message)"; if ("$_" -match 'dừng theo yêu cầu') { break } }
  }
  $bs = Join-Path $o.B 'boot\bootsect.exe'; if (Test-Path -LiteralPath $bs) { & $bs /nt60 $o.B.TrimEnd('\') /mbr | Out-Null; L "Ghi mã khởi động cho máy BIOS cũ (Legacy): mã $LASTEXITCODE" }
  try { Set-UsbBaoVe $m $o } catch { L "Bảo vệ USB: $($_.Exception.Message)" }
  $barTong.Value = 1000
  $script:LoiTao = $loi; if ($script:TuDong) { L "TỰ ĐỘNG XONG: mức $muc, gói lỗi $loi"; return }
  if ($loi) { L "XONG NHƯNG CÒN $loi GÓI LỖI. Bấm Nâng mức để tải tiếp phần lỗi."; [Windows.Forms.MessageBox]::Show("Còn $loi gói lỗi. Bấm Nâng mức để tải tiếp.", 'TMN') | Out-Null }
  else { L "TẠO USB MỨC $muc XONG. Tháo USB bằng Eject rồi dùng."; [Windows.Forms.MessageBox]::Show("Tạo USB mức $muc xong.", 'TMN') | Out-Null }
}

# ---------- giao dien ----------
if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { [Windows.Forms.MessageBox]::Show('Cần chạy bằng quyền quản trị (mở bằng TMN-TaoUSB.cmd).', 'TMN') | Out-Null; exit 1 }
$m = Read-Manifest
if ($TuDongDisk -ge 0) {
  # chay khong giao dien (thu may ao / tho dung lenh): -TuDongDisk <so dia USB> -TuDongMuc 1..3 -XacNhan XOA (tao moi) hoac -NangMuc
  $script:TuDong = $true; $d = @(Get-UsbDisk | Where-Object { $_.Number -eq $TuDongDisk })[0]; if (-not $d) { L "Tự động: không thấy USB số $TuDongDisk"; exit 2 }
  $b1 = New-Object Windows.Forms.ProgressBar; $b1.Maximum = 1000; $b2 = New-Object Windows.Forms.ProgressBar; $b2.Maximum = 1000
  try { Test-Mang $m; Invoke-Tao $m $d $TuDongMuc (-not $NangMuc) $b1 $b2 } catch { L "LỖI: $($_.Exception.Message)"; exit 3 }
  if ($script:LoiTao) { exit 4 }; exit 0
}
if ($ChiDo) { foreach ($mu in 1..3) { $ds = Get-GoiMuc $m $mu; "Muc {0}: {1} goi, tai {2}" -f $mu, $ds.Count, (Get-Co (Get-ByteTai $ds)) }; exit 0 }
$bg = [Drawing.Color]::FromArgb(22, 26, 32); $fg = [Drawing.Color]::FromArgb(236, 242, 248); $ac = [Drawing.Color]::FromArgb(0, 160, 210)
$f = New-Object Windows.Forms.Form; $f.Text = "TMN Boot - Tạo USB ($($m.phienban))"; $f.Size = New-Object Drawing.Size(760, 640); $f.BackColor = $bg; $f.ForeColor = $fg; $f.Font = New-Object Drawing.Font('Segoe UI', 10); $f.StartPosition = 'CenterScreen'
$lb = New-Object Windows.Forms.Label; $lb.Text = 'Ổ USB:'; $lb.Location = '16,16'; $lb.AutoSize = $true; $f.Controls.Add($lb)
$cb = New-Object Windows.Forms.ComboBox; $cb.DropDownStyle = 'DropDownList'; $cb.Location = '80,12'; $cb.Width = 520; $f.Controls.Add($cb)
$bR = New-Object Windows.Forms.Button; $bR.Text = 'Làm mới'; $bR.Location = '610,10'; $bR.Width = 110; $f.Controls.Add($bR)
$rad = @(); $y = 54
foreach ($mu in $m.muc) { $r = New-Object Windows.Forms.RadioButton; $r.Location = "16,$y"; $r.Size = New-Object Drawing.Size(710, 48); $r.Tag = [int]$mu.so; $r.Font = New-Object Drawing.Font('Segoe UI', 10); $f.Controls.Add($r); $rad += $r; $y += 52 }
$rad[0].Checked = $true
$lbU = New-Object Windows.Forms.Label; $lbU.Location = "16,$y"; $lbU.Size = New-Object Drawing.Size(710, 24); $lbU.ForeColor = $ac; $f.Controls.Add($lbU); $y += 30
$bDo = New-Object Windows.Forms.Button; $bDo.Text = 'Đo tốc độ'; $bDo.Location = "16,$y"; $bDo.Width = 130; $f.Controls.Add($bDo)
$bTao = New-Object Windows.Forms.Button; $bTao.Text = 'Tạo mới (xoá USB)'; $bTao.Location = "156,$y"; $bTao.Width = 180; $f.Controls.Add($bTao)
$bNang = New-Object Windows.Forms.Button; $bNang.Text = 'Nâng mức (giữ dữ liệu)'; $bNang.Location = "346,$y"; $bNang.Width = 200; $f.Controls.Add($bNang)
$bDung = New-Object Windows.Forms.Button; $bDung.Text = 'Dừng'; $bDung.Location = "556,$y"; $bDung.Width = 80; $bDung.Enabled = $false; $f.Controls.Add($bDung); $y += 40
$bar = New-Object Windows.Forms.ProgressBar; $bar.Location = "16,$y"; $bar.Size = New-Object Drawing.Size(710, 16); $bar.Maximum = 1000; $f.Controls.Add($bar); $y += 22
$barT = New-Object Windows.Forms.ProgressBar; $barT.Location = "16,$y"; $barT.Size = New-Object Drawing.Size(710, 16); $barT.Maximum = 1000; $f.Controls.Add($barT); $y += 26
$script:TxtLog = New-Object Windows.Forms.TextBox; $script:TxtLog.Multiline = $true; $script:TxtLog.ScrollBars = 'Vertical'; $script:TxtLog.ReadOnly = $true; $script:TxtLog.Location = "16,$y"; $script:TxtLog.Size = New-Object Drawing.Size(710, (590 - $y)); $script:TxtLog.BackColor = [Drawing.Color]::FromArgb(14, 17, 22); $script:TxtLog.ForeColor = $fg; $f.Controls.Add($script:TxtLog)
$script:Dia = @()
function Update-Usb { $cb.Items.Clear(); $script:Dia = Get-UsbDisk; foreach ($d in $script:Dia) { $o = Get-OTmn $d; $mt = ''; if ($o.D) { $x = Read-MucUsb $o.D; $mt = if ($x) { " - USB TMN mức $($x.muc)" } else { ' - USB TMN' } }; [void]$cb.Items.Add(("[{0}] {1}  {2}{3}" -f $d.Number, $d.FriendlyName, (Get-Co $d.Size), $mt)) }; if ($cb.Items.Count) { $cb.SelectedIndex = 0 } else { $lbU.Text = 'Chưa thấy USB. Cắm USB rồi bấm Làm mới.' } }
function Update-Muc {
  $daCo = 0; $d = if ($cb.SelectedIndex -ge 0) { $script:Dia[$cb.SelectedIndex] }
  if ($d) { $o = Get-OTmn $d; if ($o.D) { $x = Read-MucUsb $o.D; if ($x -and $x.goi) { foreach ($p in $x.goi.PSObject.Properties) { $g = $m.goi | Where-Object { $_.id -eq $p.Name -and $_.sha256 -eq $p.Value }; if ($g) { $daCo += [long]$g.byte } } } } }
  foreach ($r in $rad) { $mu = $m.muc | Where-Object { [int]$_.so -eq $r.Tag }; $ds = Get-GoiMuc $m $r.Tag; $u = Get-Uoc $ds
    $tg = if ($script:Net -gt 0) { "khoảng $(Get-Phut $u.giayMin) - $(Get-Phut $u.giayMax)" } else { 'bấm Đo tốc độ' }
    $them = if ($r.Tag -ge 2) { ' + ISO Microsoft' } else { '' }
    $r.Text = "Mức $($r.Tag): $($mu.ten) - tải $(Get-Co $u.tai)$them - $tg`r`n      $($mu.mota)" }
  if ($daCo) { $lbU.Text = "USB đã có $(Get-Co $daCo). Nâng mức: chỉ tải phần thiếu." } elseif ($d) { $lbU.Text = "USB $(Get-Co $d.Size)." }
}
function Set-Ban([bool]$ban) { foreach ($c in @($bR, $bDo, $bTao, $bNang, $cb)) { $c.Enabled = -not $ban }; foreach ($r in $rad) { $r.Enabled = -not $ban }; $bDung.Enabled = $ban; $script:Dung = $false }
$bR.Add_Click({ Update-Usb; Update-Muc })
$cb.Add_SelectedIndexChanged({ Update-Muc })
$bDo.Add_Click({ Set-Ban $true; try { Test-Mang $m; if ($cb.SelectedIndex -ge 0) { Test-Ghi $script:Dia[$cb.SelectedIndex] }; Update-Muc } finally { Set-Ban $false } })
$bDung.Add_Click({ $script:Dung = $true; L 'Đang dừng sau khối hiện tại...' })
$chay = { param([bool]$moi) if ($cb.SelectedIndex -lt 0) { return }; $muc = ($rad | Where-Object Checked).Tag; Set-Ban $true; try { if ($script:Net -le 0) { Test-Mang $m }; Invoke-Tao $m $script:Dia[$cb.SelectedIndex] $muc $moi $bar $barT } catch { L "LỖI: $($_.Exception.Message)"; [Windows.Forms.MessageBox]::Show("$($_.Exception.Message)", 'TMN') | Out-Null } finally { Set-Ban $false; Update-Usb; Update-Muc } }
$bTao.Add_Click({ & $chay $true })
$bNang.Add_Click({ & $chay $false })
if ($SuaLai) { $bNang.Text = 'Sửa lại USB (bản gốc)' }
$f.Add_Shown({ Update-Usb; Update-Muc; L "Nhật ký: $LogF" })
[void]$f.ShowDialog()
