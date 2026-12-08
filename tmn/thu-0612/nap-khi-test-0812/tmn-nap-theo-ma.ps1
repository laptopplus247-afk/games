# tmn-nap-theo-ma.ps1 - 08/12: nap driver theo ma linh kien LUC BAM TEST (chi chay trong USB boot).
# Dung khi bai test khong thay thiet bi (vd loa/micro 0 thiet bi): tim ma cua thiet bi thuoc nhom, tra chi-muc.csv, drvload goi khop.
# Chi doc registry + drvload driver co san tren USB. Khong ghi serial/MAC: chi ghi ma phan cung (VEN/DEV/SUBSYS).
param([string]$Goc, [string]$Nhom = 'am-thanh', [string]$Log, [int]$Vong = 3, [switch]$ChiXem)
$ErrorActionPreference = 'SilentlyContinue'
if (-not (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') -and -not $ChiXem) { 'khong phai USB boot: bo qua'; exit 2 }
if (-not $Goc) { $Goc = Join-Path (Split-Path $PSScriptRoot -Parent) 'drivers\pe10' }
if (-not $Log) { $Log = Join-Path (Split-Path $PSScriptRoot -Parent) 'logs\nap-khi-test.txt' }
function GhiNK($m) { $d = '{0} [{1}] {2}' -f (Get-Date).ToString('HH:mm:ss'), $Nhom, $m; $d; try { Add-Content -LiteralPath $Log -Value $d -Encoding UTF8 } catch {} }
# nhom -> bieu thuc ten thu muc goi + bieu thuc ma thiet bi + INF chung duoc phep nang cap
$BangNhom = @{
  'am-thanh' = @{ ThuMuc = '(?i)^(audio|am-thanh|catalog-.*(audio|sst|am-thanh))'; Ma = '^(HDAUDIO|INTELAUDIO)\\|CC_0403|CC_0401'; Chung = @('hdaudio.inf', 'hdaudbus.inf') }
  'cam-ung'  = @{ ThuMuc = '(?i)^(touch|cam-ung|serialio|s-sio|catalog-.*(touch|hid|serial))'; Ma = '^ACPI\\(VEN_)?(ELAN|SYNA|WCOM|ALPS|GDIX|FTSC|MSFT|INT3)|^HID\\'; Chung = @() }
}
$cau = $BangNhom[$Nhom]; if (-not $cau) { GhiNK "nhom la: $Nhom"; exit 3 }
$chiMuc = Join-Path $Goc 'chi-muc.csv'
if (-not (Test-Path -LiteralPath $chiMuc)) { GhiNK "khong co chi-muc.csv o $Goc"; exit 4 }
# bang tra: MA (chu hoa) -> danh sach thu-muc\tep.inf thuoc nhom
$tra = @{}
foreach ($dong in [IO.File]::ReadAllLines($chiMuc)) {
  $o = $dong.Split('|'); if ($o.Count -lt 2) { continue }
  $thuMuc = ($o[0] -split '\\')[0]; if ($thuMuc -notmatch $cau.ThuMuc) { continue }
  for ($i = 1; $i -lt $o.Count; $i++) { $ma = $o[$i].Trim().ToUpperInvariant(); if (-not $ma) { continue }; if (-not $tra.ContainsKey($ma)) { $tra[$ma] = New-Object Collections.ArrayList }; [void]$tra[$ma].Add($o[0]) }
}
# INF da nap luc boot (nap-boot.txt: "drvload <khoa> ma 0") + da nap trong tep nay
$daNap = @{}
foreach ($tepNK in @((Join-Path (Split-Path $Log -Parent) 'nap-boot.txt'), $Log)) {
  if (Test-Path -LiteralPath $tepNK) { foreach ($d in [IO.File]::ReadAllLines($tepNK)) { if ($d -match 'drvload (\S+\\\S+\.inf) ma (-?\d+)') { $daNap[$Matches[1].ToLowerInvariant()] = $Matches[2] } } }
}
function MaNhom {
  # moi thiet bi dang co: lay ma neu (chua co driver) hoac (dang chay INF chung cua nhom) va ma thuoc nhom
  $kq = New-Object Collections.ArrayList
  $enum = 'HKLM:\SYSTEM\CurrentControlSet\Enum'
  foreach ($bus in Get-ChildItem -LiteralPath $enum) { foreach ($dev in Get-ChildItem -LiteralPath $bus.PSPath) { foreach ($ban in Get-ChildItem -LiteralPath $dev.PSPath) {
    $p = Get-ItemProperty -LiteralPath $ban.PSPath
    $ids = @($p.HardwareID) + @($p.CompatibleIDs) | Where-Object { $_ }
    if (-not $ids -or -not ($ids | Where-Object { $_ -match $cau.Ma })) { continue }
    $inf = ''
    if ($p.Driver) { $inf = "$((Get-ItemProperty -LiteralPath ('HKLM:\SYSTEM\CurrentControlSet\Control\Class\' + $p.Driver)).InfPath)".ToLowerInvariant(); if ($inf -and $cau.Chung -notcontains $inf) { continue } }
    $tenTb = ("$($p.DeviceDesc)" -replace '^.*;', ''); $maTb = @($ids | ForEach-Object { $_.ToUpperInvariant() })
    [void]$kq.Add([pscustomobject]@{ Ten = $tenTb; Inf = $inf; Ma = $maTb })
  } } }
  $kq
}
$tong = 0
for ($v = 1; $v -le $Vong; $v++) {
  $tb = @(MaNhom); $moi = 0
  if ($v -eq 1) { GhiNK ("thiet bi can driver dung hang: {0}" -f $tb.Count); foreach ($t in $tb) { GhiNK ("  {0} | dang chay: {1} | ma: {2}" -f $t.Ten, $(if ($t.Inf) { $t.Inf } else { 'chua co' }), $t.Ma[0]) } }
  foreach ($t in $tb) {
    $khoa = $null
    foreach ($ma in $t.Ma) { if ($tra.ContainsKey($ma)) { $khoa = $tra[$ma] | Where-Object { -not $daNap.ContainsKey($_.ToLowerInvariant()) } | Select-Object -First 1; if ($khoa) { break } } }
    if (-not $khoa) { if ($v -eq 1) { GhiNK ("  khong co goi khop tren USB cho: {0}" -f $t.Ma[0]) }; continue }
    $daNap[$khoa.ToLowerInvariant()] = 'dang'
    # goi lon: chi nap khi X: va RAM con du (giong luat luc boot)
    $kt = [math]::Round(((Get-ChildItem -LiteralPath (Join-Path $Goc ($khoa -split '\\')[0]) -Recurse -File | Measure-Object Length -Sum).Sum) / 1MB)
    if ($kt -gt 100) {
      $trongX = [math]::Round((New-Object IO.DriveInfo 'X:\').AvailableFreeSpace / 1MB); $trongRam = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
      if ($kt + 100 -gt $trongX -or $kt + 512 -gt $trongRam) { GhiNK "bo qua ${khoa}: goi $kt MB, X: trong $trongX MB, RAM trong $trongRam MB"; continue }
    }
    if ($ChiXem) { GhiNK "se nap (chi xem): $khoa"; continue }
    GhiNK "bat dau drvload $khoa"
    $pr = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\drvload.exe') -ArgumentList ('"' + (Join-Path $Goc $khoa) + '"') -WindowStyle Hidden -Wait -PassThru
    GhiNK "drvload $khoa ma $($pr.ExitCode)"; $moi++; $tong++
  }
  if (-not $moi) { break }
  Start-Sleep -Seconds 3   # thiet bi con (codec, diem cuoi am thanh) hien sau khi bo dieu khien chay
}
GhiNK "xong: nap $tong goi"
exit $(if ($tong) { 0 } else { 1 })
