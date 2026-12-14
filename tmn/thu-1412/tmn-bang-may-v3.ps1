# TMN: ve hinh nen logo TMN + bang thong tin may o goc phai tren (loi PhoenixPE). PhoenixPE-UserConfig.au3 goi tep nay.
# Chi doc thong tin, khong ghi gi len o cua may. Du lieu lay tu ket qua quet cua app (%TEMP%\tmn-scan.json), chua co thi doc nhanh bang WMI.
# Thu tren may thuong: -Out anh.png [-ScanFile mau.json] [-W 1366 -H 768]  -> chi luu anh, KHONG doi hinh nen.
param([string]$Out, [string]$ScanFile = (Join-Path $env:TEMP 'tmn-scan.json'), [int]$W, [int]$H)
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type -TypeDefinition 'using System.Runtime.InteropServices; public static class TmnWall { [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern bool SystemParametersInfo(int a, int p, string s, int f); [DllImport("user32.dll")] public static extern bool SetProcessDPIAware(); }'
[void][TmnWall]::SetProcessDPIAware()
# 01/12 (sep): giu hinh nen cua loi PhoenixPE, chi ve them logo va bang thong tin len tren
$base = 'X:\Windows\Web\Wallpaper\Windows\img0.jpg'
if (-not (Test-Path $base)) { $cu = "$((Get-ItemProperty 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue).Wallpaper)"; if ($cu -and $cu -notmatch 'tmn-wall' -and (Test-Path $cu)) { $base = $cu } }
$ico = Join-Path $PSScriptRoot 'tmn.ico'
$VDISK = 'Arsenal|RAM ?disk|Virtual Disk'
$vn = [Globalization.CultureInfo]::GetCultureInfo('vi-VN')

function Short($s) { $x = ("$s" -replace '\((R|TM|C)\)|®|™', '' -replace '@.*$|\bCPU\b|\d+th Gen\b', ''); $x = ($x -replace '\bIntel\b|\bCore\b|\bWireless Network Adapter\b|\bNetwork Adapter\b|\bAdapter\b|\bController\b|\bFamily\b|\(.*?\)', '' -replace '\s+', ' ').Trim(); if ($x.Length -gt 44) { $x = $x.Substring(0, 43) + '…' }; $x }
function BootMode { $v = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control' -ErrorAction SilentlyContinue).PEFirmwareType; if ($v -eq 2) { 'UEFI' } elseif ($v -eq 1) { 'Legacy (BIOS)' } elseif ("$env:firmware_type") { "$env:firmware_type" } else { 'không đọc được' } }

function Get-Rows($d) {
  $R = New-Object Collections.ArrayList
  $add = { param($k, $v, $st) if ("$v".Trim()) { [void]$R.Add(@{ k = $k; v = "$v".Trim(); st = $st }) } }
  if (-not $d) {
    $cs = Get-CimInstance Win32_ComputerSystem; $bios = Get-CimInstance Win32_BIOS; $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    & $add 'Model' "$($cs.Manufacturer) $($cs.Model)"; & $add 'Serial' $bios.SerialNumber
    & $add 'CPU' ((Short $cpu.Name) + " · $($cpu.NumberOfCores)C/$($cpu.NumberOfLogicalProcessors)T")
    $mm = @(Get-CimInstance Win32_PhysicalMemory)
    & $add 'RAM' ("$([math]::Round(($mm | Measure-Object Capacity -Sum).Sum / 1GB)) GB · " + (($mm | ForEach-Object { "$([math]::Round($_.Capacity / 1GB))G bus $($_.ConfiguredClockSpeed)" }) -join ' | '))
    # 04/12: hien ngay o cung, pin, VGA doc nhanh bang WMI; quet day du chay ngam se ghi de sau
    try { foreach ($k in @(Get-CimInstance Win32_DiskDrive -ErrorAction Stop | Where-Object { $_.Size -and "$($_.InterfaceType)" -ne 'USB' -and "$($_.MediaType)" -notmatch 'Removable|External' -and "$($_.Model)" -notmatch $VDISK })) { & $add 'Ổ cứng' "$(Short $k.Model) · $([math]::Round($k.Size / 1e9)) GB" } } catch {}
    try { $bd = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop)[0].DesignedCapacity; $bf = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop)[0].FullChargedCapacity
      if ($bd -gt 0 -and $bf -gt 0) { $hp = [math]::Min(100, [math]::Round($bf * 100 / $bd)); & $add 'Pin' "chai $(100 - $hp)% (còn $hp%)" $(if ($hp -ge 80) { 'ok' } elseif ($hp -ge 60) { 'warn' } else { 'bad' }) } } catch {}
    try { foreach ($g in @(Get-CimInstance Win32_VideoController -ErrorAction Stop | Where-Object { "$($_.Name)" -notmatch 'Basic' })) { & $add 'VGA' (Short $g.Name) } } catch {}
    & $add 'Boot' (BootMode)
    & $add '' 'App đang quét máy, bảng sẽ tự đầy đủ…'
    return $R
  }
  & $add 'Model' $(if ("$($d.model)" -like "$($d.maker)*") { $d.model } else { "$($d.maker) $($d.model)" })
  & $add 'Serial' $d.serial
  & $add 'CPU' ((Short $d.cpu) + $(if ($d.cores) { " · $($d.cores)C/$($d.threads)T" }))
  $rams = @($d.ram | Where-Object { $_ }); $slots = [math]::Max([int]@($d.ramSlots)[0], $rams.Count)
  # B02/12 (sep: anh Tien, anh Surface Pro 7+): RAM han chip (LPDDR, FormFactor khong phai DIMM/SODIMM) -> ghi "han lien", khong liet ke tung "khe" (gay hieu nham co the nang cap)
  $ramHan = ($rams.Count -gt 0 -and -not @($rams | Where-Object { -not $_.onboard }).Count -and ([int]$d.ramSlots - $rams.Count) -le 0)
  if ($ramHan) {
    & $add 'RAM' "$($d.ramGB) GB $(@($rams)[0].type) · hàn liền (không nâng cấp)"
  } else {
    & $add 'RAM' "$($d.ramGB) GB $(@($rams)[0].type) · $($rams.Count)/$slots khe"
    for ($i = 0; $i -lt $slots; $i++) { & $add "  Khe $($i + 1)" $(if ($i -lt $rams.Count) { "$($rams[$i].gb) GB · bus $(@($rams[$i].mhz)[0])" } else { 'trống' }) }
  }
  $sm = @($d.smart | Where-Object { $_ -and "$($_.name)" -notmatch $VDISK })
  $seen = @()
  foreach ($k in $sm) {
    $h = $(if ($null -ne $k.cdiHealth) { $k.cdiHealth } else { $k.health })
    $seen += "$($k.name)".Trim()
    & $add 'Ổ cứng' ("$(Short $k.name) · $($k.gb) GB" + $(if ($null -ne $h) { " · sức khoẻ $h%" })) $(if ($null -eq $h) { $null } elseif ($h -ge 80) { 'ok' } elseif ($h -ge 50) { 'warn' } else { 'bad' })
  }
  if (-not $sm.Count) {
    foreach ($k in @($d.disks | Where-Object { $_ -and "$($_.bus)" -notmatch 'USB|Virtual' -and "$($_.name)" -notmatch $VDISK })) { & $add 'Ổ cứng' "$(Short $k.name) · $($k.gb) GB · chưa đọc được sức khoẻ" }
  }
  $b = @($d.bat | Where-Object { $_.design }) | Select-Object -First 1
  if ($b) {
    $hp = [math]::Min(100, [math]::Round($b.full * 100 / $b.design))
    & $add 'Pin' "chai $(100 - $hp)% (còn $hp%)" $(if ($hp -ge 80) { 'ok' } elseif ($hp -ge 60) { 'warn' } else { 'bad' })
    & $add '' "thực tế $(([double]$b.full).ToString('N0', $vn)) / thiết kế $(([double]$b.design).ToString('N0', $vn)) mWh"
  } else { & $add 'Pin' 'không đọc được' }
  $gl = @($d.gpu | Where-Object { $_ -and ($_.label -or $_.name) } | ForEach-Object { Short $(if ($_.label) { $_.label } else { $_.name }) })
  & $add 'VGA' $(if ($gl.Count) { $gl -join ' | ' } else { 'không đọc được' })
  & $add 'Màn' "$($script:SW) x $($script:SH)"
  $nic = @($d.nics | Where-Object { $_.name } | Sort-Object { if ("$($_.status)" -eq 'Up') { 0 } else { 1 } } | ForEach-Object { Short $_.name }) | Select-Object -First 1
  $net = [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable()
  & $add 'Mạng' ($(if ($nic) { "$nic · " }) + $(if ($net) { 'có mạng' } else { 'chưa có mạng' }))
  $bl = $d.biosLock
  if ($bl -and $bl.src) { if ($bl.admin -or $bl.power -or $bl.hdd) { & $add 'BIOS' 'CÓ mật khẩu' 'bad' } else { & $add 'BIOS' 'không đặt mật khẩu' 'ok' } } else { & $add 'BIOS' 'không đọc được mật khẩu' }
  & $add 'Boot' (BootMode)
  return $R
}

function Draw-Wall($rows, $path, $format) {
  $bm = New-Object Drawing.Bitmap($script:SW, $script:SH)
  $g = [Drawing.Graphics]::FromImage($bm); $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'; $g.InterpolationMode = 'HighQualityBicubic'
  if (Test-Path $base) {
    $img = [Drawing.Image]::FromFile($base)
    $s = [math]::Max($script:SW / $img.Width, $script:SH / $img.Height)
    $dw = [int]($img.Width * $s); $dh = [int]($img.Height * $s)
    $g.DrawImage($img, [int](($script:SW - $dw) / 2), [int](($script:SH - $dh) / 2), $dw, $dh); $img.Dispose()
  } else { $g.Clear([Drawing.Color]::FromArgb(8, 16, 28)) }
  $u = [math]::Max(1.0, $script:SH / 900.0)
  $cyan = [Drawing.Color]::FromArgb(64, 210, 230)
  # logo TMN BOOT giua hinh nen, ve giong loi cu (desktop\deskstyle.ps1)
  $Hh = [float]($script:SH * 0.085); $cx = [float]($script:SW / 2); $cy = [float]($script:SH * $(if ($script:SH -lt 900) { 0.48 } else { 0.44 }))
  $day = 24 * $u + 44 * $u + [int](23 * $u) * $rows.Count + 10 * $u; $cy = [float][math]::Max($cy, $day + $Hh * 0.62 + 16)   # logo luon nam duoi bang thong tin, khong bi bang che
  $lc = [Drawing.Color]::FromArgb(225, 0, 200, 255); $lgW = [Drawing.Color]::FromArgb(240, 255, 255, 255)
  $f1 = New-Object Drawing.Font('Segoe UI', [float]($Hh * 0.95), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel); $f2 = New-Object Drawing.Font('Segoe UI Light', [float]($Hh * 0.95), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
  $w1 = $g.MeasureString('TMN', $f1).Width; $w2 = $g.MeasureString('BOOT', $f2).Width; $hexR = $Hh * 0.62; $total = $hexR * 2 + $Hh * 0.35 + $w1 - $Hh * 0.18 + $w2; $x0 = $cx - $total / 2
  if ($script:IconPhai -gt 0 -and $x0 -lt ($script:IconPhai + 16 * $u)) { $x0 = [float][math]::Min($script:IconPhai + 16 * $u, [math]::Max(0, $script:SW - $total - 16 * $u)) }   # 14/12: logo khong nam duoi cot bieu tuong
  $hc = New-Object Drawing.PointF([float]($x0 + $hexR), $cy)
  $hex = [Drawing.PointF[]]@(foreach ($i in 0..5) { $a = [math]::PI / 3 * $i - [math]::PI / 2; New-Object Drawing.PointF([float]($hc.X + $hexR * [math]::Cos($a)), [float]($hc.Y + $hexR * [math]::Sin($a))) })
  $g.FillPolygon((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(40, $lc.R, $lc.G, $lc.B))), $hex); $g.DrawPolygon((New-Object Drawing.Pen($lc, [float]([math]::Max(2, $Hh * 0.05)))), $hex)
  $cs = $hexR * 0.72; $chip = New-Object Drawing.Pen($lgW, [float]([math]::Max(2, $Hh * 0.04))); $g.DrawRectangle($chip, [float]($hc.X - $cs / 2), [float]($hc.Y - $cs / 2), [float]$cs, [float]$cs)
  foreach ($i in -1, 0, 1) { $lx = [float]($hc.X + $i * $cs * 0.3); $g.DrawLine($chip, $lx, [float]($hc.Y - $cs / 2 - $cs * 0.18), $lx, [float]($hc.Y - $cs / 2)); $g.DrawLine($chip, $lx, [float]($hc.Y + $cs / 2), $lx, [float]($hc.Y + $cs / 2 + $cs * 0.18)) }
  $tx = $x0 + $hexR * 2 + $Hh * 0.35; $ty = $cy - $g.MeasureString('TMN', $f1).Height / 2
  $g.DrawString('TMN', $f1, (New-Object Drawing.SolidBrush($lgW)), [float]$tx, [float]$ty); $g.DrawString('BOOT', $f2, (New-Object Drawing.SolidBrush($lc)), [float]($tx + $w1 - $Hh * 0.18), [float]$ty)
  # dong ghi cong goc phai duoi, tren thanh tac vu
  $fC = New-Object Drawing.Font('Segoe UI', [float](14 * $u), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
  $ct = 'Phát triển bởi laptopplus.vn'; $g.DrawString($ct, $fC, [Drawing.Brushes]::White, [float]($script:SW - $g.MeasureString($ct, $fC).Width - 24 * $u), [float]($script:SH - 76 * $u))
  # bang thong tin goc phai tren
  $fK = New-Object Drawing.Font('Segoe UI', [float](14 * $u), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
  $fV = New-Object Drawing.Font('Segoe UI', [float](15 * $u), [Drawing.FontStyle]::Regular, [Drawing.GraphicsUnit]::Pixel)
  $fH = New-Object Drawing.Font('Segoe UI', [float](15 * $u), [Drawing.FontStyle]::Bold, [Drawing.GraphicsUnit]::Pixel)
  $rowH = [int](23 * $u); $keyW = [int](84 * $u); $vw = 0
  foreach ($r in $rows) { $q = $g.MeasureString($r.v, $fV).Width; if ($q -gt $vw) { $vw = $q } }
  $pw = [int][math]::Min($script:SW * 0.5, [math]::Max(340 * $u, $keyW + $vw + 52 * $u))
  $ph = [int](44 * $u + $rowH * $rows.Count + 10 * $u)
  $px = $script:SW - $pw - [int](24 * $u); $py = [int](24 * $u)
  $script:BangX = $px
  if (-not $Out) { $giu = [int][math]::Max($pw, 520 * $u); try { Set-Content (Join-Path $env:TEMP 'tmn-infobox.txt') "$($script:SW - $giu - [int](24 * $u)),$py,$giu,$ph" -Encoding ASCII } catch {} }
  $gp = New-Object Drawing.Drawing2D.GraphicsPath; $d = [int](20 * $u)
  $gp.AddArc($px, $py, $d, $d, 180, 90); $gp.AddArc($px + $pw - $d, $py, $d, $d, 270, 90); $gp.AddArc($px + $pw - $d, $py + $ph - $d, $d, $d, 0, 90); $gp.AddArc($px, $py + $ph - $d, $d, $d, 90, 90); $gp.CloseFigure()
  $g.FillPath((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(185, 6, 14, 22))), $gp)
  $g.DrawPath((New-Object Drawing.Pen([Drawing.Color]::FromArgb(90, 140, 230, 240), 1)), $gp)
  $g.DrawString('THÔNG TIN MÁY', $fH, (New-Object Drawing.SolidBrush($cyan)), ($px + 14 * $u), ($py + 10 * $u))
  $y = $py + [int](40 * $u)
  $mut = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(160, 180, 195))
  $sf = New-Object Drawing.StringFormat; $sf.Trimming = 'EllipsisCharacter'; $sf.FormatFlags = 'NoWrap'
  $col = @{ ok = [Drawing.Color]::FromArgb(46, 204, 113); warn = [Drawing.Color]::FromArgb(255, 184, 0); bad = [Drawing.Color]::FromArgb(255, 90, 90) }
  foreach ($r in $rows) {
    $g.DrawString($r.k, $fK, $mut, [float]($px + 14 * $u), [float]($y + 1))
    $br = $(if ($r.st) { New-Object Drawing.SolidBrush($col[$r.st]) } else { [Drawing.Brushes]::White })
    $rc = New-Object Drawing.RectangleF([float]($px + 14 * $u + $keyW), [float]$y, [float]($pw - $keyW - 24 * $u), [float]$rowH)
    $g.DrawString($r.v, $fV, $br, $rc, $sf)
    $y += $rowH
  }
  $g.Dispose(); $bm.Save($path, $format); $bm.Dispose()
}

$scr = [Windows.Forms.Screen]::PrimaryScreen.Bounds
$script:SW = $(if ($W) { $W } else { $scr.Width }); $script:SH = $(if ($H) { $H } else { $scr.Height })
# 14/12 (sep: bieu tuong va giao dien phai tu nhan theo do phan giai): tinh lai khoang cach luoi bieu tuong desktop theo man hinh that,
# de moi bieu tuong nam gon thanh cot ben trai, khong de len bang thong tin may. Chi gui lenh sap xep cho desktop, khong doi tep nao.
try { Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class TmnDesk { [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t); [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t); [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l); [DllImport("user32.dll")] public static extern bool RedrawWindow(IntPtr h, IntPtr r, IntPtr g, uint f); public static IntPtr List() { IntPtr pm = FindWindow("Progman", null); IntPtr dv = FindWindowEx(pm, IntPtr.Zero, "SHELLDLL_DefView", null); if (dv == IntPtr.Zero) { IntPtr w = IntPtr.Zero; for (int i = 0; i < 64; i++) { w = FindWindowEx(IntPtr.Zero, w, "WorkerW", null); if (w == IntPtr.Zero) break; dv = FindWindowEx(w, IntPtr.Zero, "SHELLDLL_DefView", null); if (dv != IntPtr.Zero) break; } } if (dv == IntPtr.Zero) return IntPtr.Zero; return FindWindowEx(dv, IntPtr.Zero, "SysListView32", null); } }' } catch {}
$script:XepGhi = ''; $script:IconPhai = 0
function Xep-BieuTuong {
  try {
    $lv = [TmnDesk]::List(); if ($lv -eq [IntPtr]::Zero) { return }
    $n = [TmnDesk]::SendMessage($lv, 0x1004, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64(); if ($n -lt 1) { return }
    $wa = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
    $tl = 1.0; try { $gx = [Drawing.Graphics]::FromHwnd([IntPtr]::Zero); $tl = [math]::Max(1.0, $gx.DpiX / 96.0); $gx.Dispose() } catch {}
    $cy = [int](84 * $tl); $hang = [int][math]::Max(1, [math]::Floor(($wa.Height - 8) / $cy)); $cot = [int][math]::Ceiling($n / $hang)
    $rong = $(if ($script:BangX -gt 0) { $script:BangX - 12 } else { [int]($wa.Width * 0.5) })
    $cx = [int][math]::Max(76 * $tl, [math]::Min(124 * $tl, [math]::Floor($rong / $cot)))
    $script:IconPhai = [int]($cot * $cx)
    $cu = [TmnDesk]::SendMessage($lv, 0x1033, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64(); $cuX = $cu -band 0xFFFF; $cuY = ($cu -shr 16) -band 0xFFFF
    if ([math]::Abs($cuX - $cx) -le 2 -and [math]::Abs($cuY - $cy) -le 2) { return }
    [void][TmnDesk]::SendMessage($lv, 0x1035, [IntPtr]::Zero, [IntPtr](($cy -shl 16) -bor $cx))
    [void][TmnDesk]::SendMessage($lv, 0x1016, [IntPtr]::Zero, [IntPtr]::Zero)
    [void][TmnDesk]::RedrawWindow($lv, [IntPtr]::Zero, [IntPtr]::Zero, 0x185)   # ve lai ngay, khong thi man hinh con giu vi tri cu
    $ghi = "$($wa.Width)x$($wa.Height) dpi $([math]::Round($tl * 96)) | $n bieu tuong | luoi cu ${cuX}x${cuY} -> ${cx}x${cy} | $cot cot x $hang hang | bang x=$($script:BangX)"
    if ($ghi -ne $script:XepGhi) { $script:XepGhi = $ghi; Add-Content (Join-Path $env:TEMP 'tmn-bang-may.log') "$(Get-Date -Format HH:mm:ss) xep bieu tuong: $ghi" }
  } catch { try { Add-Content (Join-Path $env:TEMP 'tmn-bang-may.log') "$(Get-Date -Format HH:mm:ss) xep bieu tuong loi: $($_.Exception.Message)" } catch {} }
}
# 14/12: mo lai app bang loi tat thi app ghi tmn-scan.json sang thu muc tam khac (vd B:\Temp) -> canh moi noi, lay tep moi nhat
$script:ScanCoDinh = $PSBoundParameters.ContainsKey('ScanFile'); $script:ScanGoc = $ScanFile
function Tim-Scan {
  if ($script:ScanCoDinh) { return $script:ScanGoc }
  $ds = @($script:ScanGoc)
  foreach ($t in @($env:TEMP, $env:TMP, [Environment]::GetEnvironmentVariable('TEMP', 'User'), [Environment]::GetEnvironmentVariable('TEMP', 'Machine'), (Join-Path $env:SystemRoot 'Temp'), 'B:\Temp')) { if ("$t".Trim()) { try { $ds += (Join-Path ([Environment]::ExpandEnvironmentVariables("$t")) 'tmn-scan.json') } catch {} } }
  $moi = $null
  foreach ($p in ($ds | Select-Object -Unique)) { try { if (Test-Path -LiteralPath $p) { $f = Get-Item -LiteralPath $p; if (-not $moi -or $f.LastWriteTimeUtc -gt $moi.LastWriteTimeUtc) { $moi = $f } } } catch {} }
  if ($moi) { $moi.FullName } else { $script:ScanGoc }
}
function Read-Scan { $ScanFile = Tim-Scan; if (Test-Path $ScanFile) { try { Get-Content $ScanFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $null } } else { $null } }

if ($Out) { Draw-Wall @(Get-Rows (Read-Scan)) $Out ([Drawing.Imaging.ImageFormat]::Png); return }

# chay that trong loi boot: chi chay trong WinPE
if (-not (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT')) { return }
# 01/12 (sep: rut USB thi khong khoi dong lai / tat may duoc): hai bieu tuong goi thang wpeutil.exe nam trong RAM (X:), khong can USB
function Add-TmnPowerLinks([string]$dir, [string]$exe) {
  if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
  $ws = New-Object -ComObject WScript.Shell
  foreach ($b in @(@('Khởi động lại', 'reboot', 238, 'tmn-kdl'), @('Tắt máy', 'shutdown', 27, 'tmn-tm'))) {
    $tam = Join-Path $dir "$($b[3]).lnk"   # WScript.Shell khong luu duoc ten co dau: luu ten tam roi doi ten
    $s = $ws.CreateShortcut($tam); $s.TargetPath = $exe; $s.Arguments = $b[1]; $s.WorkingDirectory = Split-Path $exe
    $s.IconLocation = "$(Split-Path $exe)\shell32.dll,$($b[2])"; $s.WindowStyle = 7; $s.Save()
    Move-Item -LiteralPath $tam -Destination (Join-Path $dir "$($b[0]).lnk") -Force
  }
}
try {
  $dk = [Environment]::GetFolderPath('CommonDesktopDirectory'); if (-not $dk) { $dk = Join-Path $env:PUBLIC 'Desktop' }
  Add-TmnPowerLinks $dk (Join-Path $env:SystemRoot 'System32\wpeutil.exe')
} catch { Add-Content (Join-Path $env:TEMP 'tmn-bang-may.log') "$(Get-Date -Format HH:mm:ss) bieu tuong nguon: $($_.Exception.Message)" }
$wall =Join-Path $env:TEMP 'tmn-wall.bmp'
$stamp = ''; $lan = 0; $t0 = Get-Date; $daQuet = $false   # lan 5 (khoang 20 giay) dat lai hinh nen, phong khi man hinh cua loi boot len sau va de hinh mac dinh
while ($true) {
  try {
    $scr = [Windows.Forms.Screen]::PrimaryScreen.Bounds; $ScanFile = Tim-Scan
    $now = "$($scr.Width)x$($scr.Height)|$([Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable())|$(if (Test-Path $ScanFile) { (Get-Item $ScanFile).LastWriteTimeUtc.Ticks })|$($script:IconPhai)"
    $lan++; if ($now -ne $stamp -or $lan -eq 5) {
      $script:SW = $scr.Width; $script:SH = $scr.Height
      Draw-Wall @(Get-Rows (Read-Scan)) $wall ([Drawing.Imaging.ImageFormat]::Bmp)
      $k = 'HKCU:\Control Panel\Desktop'; Set-ItemProperty $k WallpaperStyle '10'; Set-ItemProperty $k TileWallpaper '0'
      [void][TmnWall]::SystemParametersInfo(20, 0, $wall, 3)
      $stamp = $now
    }
  } catch { Add-Content (Join-Path $env:TEMP 'tmn-bang-may.log') "$(Get-Date -Format HH:mm:ss) $($_.Exception.Message)" }
  # 05/12: app chinh tu quet va ghi tmn-scan.json sau ~4 giay; sau 75 giay van chua co thi quet ngam 1 lan (khong chay 2 ban app cung luc tren may 4GB). TMN_BANG_CHO de doi so giay
  try { $cho = $(if ($env:TMN_BANG_CHO) { [int]$env:TMN_BANG_CHO } else { 75 })
    if (-not $daQuet -and -not (Test-Path $ScanFile) -and ((Get-Date) - $t0).TotalSeconds -ge $cho) { $daQuet = $true
      $app = Join-Path (Split-Path -Parent $PSScriptRoot) 'TestMayNhanh.ps1'
      $env:TMN_SCANONLY = '1'; try { Start-Process powershell -ArgumentList '-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$app`"" -WindowStyle Hidden } finally { $env:TMN_SCANONLY = $null }
      Add-Content (Join-Path $env:TEMP 'tmn-bang-may.log') "$(Get-Date -Format HH:mm:ss) quet ngam: da goi" } } catch { Add-Content (Join-Path $env:TEMP 'tmn-bang-may.log') "$(Get-Date -Format HH:mm:ss) quet ngam loi: $($_.Exception.Message)" }
  Xep-BieuTuong
  Start-Sleep -Seconds 4
}
