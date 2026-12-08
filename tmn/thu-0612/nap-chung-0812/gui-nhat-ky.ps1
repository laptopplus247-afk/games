# capnhat\gui-nhat-ky.ps1 (06/12: tep moi nhat truoc + nap-boot/camera) - USB cua hang gui DU nhat ky ve sheet cua shop (ban USB 03/12, anh 12:24)
# Chi chay khi co wifi\cho-phep-nho.txt (USB cua hang). USB ban cho khach khong gui gi (luat dem luot dung).
# Gui tiep tu cho da gui (logs\da-gui-du.json), moi tin <= 15 dong, < 7 KB. Bo serial, MAC, IP, ten may, ten tai khoan, SSID, key.
# Dich: Apps Script dem luot dung (e=log, tab "Nhat ky loi"). Gioi han may chu: 20 tin/ID/ngay -> phan con lai gui hom sau.
param([string]$Root = $(Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)), [string]$V = '')
$ErrorActionPreference = 'Stop'
if (-not (Test-Path (Join-Path $Root 'wifi\cho-phep-nho.txt'))) { return }
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 } catch {}
$logs = Join-Path $Root 'logs'; if (-not (Test-Path $logs)) { return }
$lock = Join-Path $logs 'gui-nhat-ky.lock'
if ((Test-Path $lock) -and ((Get-Item $lock).LastWriteTime -gt (Get-Date).AddMinutes(-15))) { return }
Set-Content -LiteralPath $lock -Value (Get-Date -Format s)
try {
  # dia chi gui: ping.txt cua app, khong co thi dung dia chi chuan
  $url = 'https://script.google.com/macros/s/AKfycbxodejQEAXyNcVM8ALlfea0HbUxWNmYVObXZ0P1KHbuu_iNkCrnEzafy8GXN1Afbc15/exec'
  foreach ($p in @('ping.txt', 'capnhat\ping.txt', 'lib\ping.txt', 'tools\ping.txt')) { $f = Join-Path $Root $p; if (Test-Path $f) { $u = "$(Get-Content $f -Raw)".Trim(); if ($u -like 'https://script.google.com/*') { $url = $u; break } } }
  # ID an danh rieng cho USB nay
  $idF = Join-Path $logs 'id-nhat-ky-du.txt'
  if (Test-Path $idF) { $id = "$(Get-Content $idF -Raw)".Trim() } else { $id = [guid]::NewGuid().ToString('N'); Set-Content -LiteralPath $idF -Value $id }
  # thong tin may (chi hang + model + ma model, khong serial)
  function Wmi($c) { try { Get-CimInstance $c -ErrorAction Stop } catch { try { Get-WmiObject $c -ErrorAction Stop } catch { $null } } }
  $cs = Wmi 'Win32_ComputerSystem'; $bios = Wmi 'Win32_BIOS'; $bb = Wmi 'Win32_BaseBoard'
  $model = ("$($cs.Manufacturer) $($cs.Model)").Trim()
  $mcode = "$($cs.SystemSKUNumber)".Trim(); if (-not $mcode) { $mcode = "$($bb.Product)".Trim() }
  $inPE = (Test-Path 'X:\Windows\System32') -and ($env:SystemDrive -eq 'X:')
  $an = @()
  foreach ($x in @("$($bios.SerialNumber)", "$($bb.SerialNumber)")) { $x = $x.Trim(); if ($x.Length -ge 4 -and $x -notmatch '^(Default|To be filled|None|0+)') { $an += , @($x, '[serial]') } }
  foreach ($x in @($env:COMPUTERNAME)) { if ("$x".Length -ge 3 -and $x -notmatch '^MINWINPC$') { $an += , @($x, '[ten]') } }
  if ("$env:USERNAME".Length -ge 3 -and $env:USERNAME -notmatch '^(SYSTEM|Administrator)$') { $an += , @($env:USERNAME, '[user]') }
  function Sach([string]$s) {
    foreach ($a in $an) { $s = $s.Replace($a[0], $a[1]) }
    $s = $s -replace '(?i)([A-Z]:\\Users\\)[^\\\s]+', '$1[user]'
    $s = $s -replace '(?i)\b([0-9A-F]{2}[:-]){5}[0-9A-F]{2}\b', '[mac]'
    $s = $s -replace '\b(25[0-5]|2[0-4]\d|1?\d?\d)(\.(25[0-5]|2[0-4]\d|1?\d?\d)){3}\b', '[ip]'
    $s = $s -replace '(?i)(SSID\s*[:=]\s*)\S.*?(?=\s\||$)', '$1[wifi]'
    $s = $s -replace '(?i)\b[A-Z0-9]{5}(-[A-Z0-9]{5}){4}\b', '[key]'
    $s = $s -replace '[\w\.-]+@[\w-]+\.[\w\.]+', '[email]'
    $s = $s -replace '[\r\n\t]+', ' '
    if ($s.Length -gt 300) { $s = $s.Substring(0, 300) }
    $s
  }
  # cho da gui
  $curF = Join-Path $logs 'da-gui-du.json'; $cur = @{}
  if (Test-Path $curF) { try { $o = Get-Content $curF -Raw | ConvertFrom-Json; foreach ($pp in $o.PSObject.Properties) { $cur[$pp.Name] = [int]$pp.Value } } catch {} }
  $mau = 'app-loi-*.txt', 'nap-boot*.txt', 'moc-boot*.txt', 'camera*.txt', 'tmnboot-*.txt', 'khoi-dong*.txt', 'capnhat-*.txt', 'winlite-*.txt', 'cai-win-*.txt', 'linh-kien*.txt'   # 06/12: them nap-boot/moc-boot/camera
  $tep = @(foreach ($m in $mau) { Get-ChildItem -LiteralPath $logs -Filter $m -File -ErrorAction SilentlyContinue }) | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-7) } | Sort-Object LastWriteTime -Descending   # 06/12: tep MOI NHAT gui truoc (truoc gui tep cu truoc, het 20 tin/ngay chua toi ket qua hom nay)
  # 08/12: tep ghi TRUOC lan khoi dong nay (trong boot) la nhat ky cua may khac -> khong gan ten may dang gui (truoc day may HP bi ghi nham Latitude 5410)
  $luckd = (Get-Date).AddMilliseconds(-[double]([Environment]::TickCount -band 0x7FFFFFFF))
  $guiDuoc = 0; $dung = $false
  foreach ($t in $tep) {
    if ($dung) { break }
    $dong = @(Get-Content -LiteralPath $t.FullName -Encoding UTF8 -ErrorAction SilentlyContinue)
    $k = $t.Name; $tu = [int]$cur[$k]; if ($tu -gt $dong.Count) { $tu = 0 }; if (-not $cur.ContainsKey($k) -and $dong.Count -gt 45) { $tu = $dong.Count - 45 }   # 06/12: tep chua gui bao gio thi chi lay 45 dong cuoi (3 tin)
    while ($tu -lt $dong.Count) {
      if ($guiDuoc -ge 20) { $dung = $true; break }
      $lo = New-Object System.Collections.ArrayList; $j = $tu; $bytes = 600
      while ($j -lt $dong.Count -and $lo.Count -lt 15) { $s = Sach $dong[$j]; $j++; if (-not $s.Trim()) { continue }; $b = [Text.Encoding]::UTF8.GetByteCount($s) + 8; if ($bytes + $b -gt 7000 -and $lo.Count) { $j--; break }; [void]$lo.Add($s); $bytes += $b }
      if (-not $lo.Count) { $tu = $j; $cur[$k] = $tu; continue }
      $msg = [ordered]@{ e = 'log'; id = $id; m = $(if ($inPE) { 'usb' } else { 'win' }); v = "$V".Substring(0, [math]::Min(20, "$V".Length)); d = (Get-Date -Format 'yyyy-MM-dd'); model = $(if ($inPE -and $t.LastWriteTime -lt $luckd) { 'may khac (gui qua ' + $model + ')' } else { $model }); mcode = $(if ($inPE -and $t.LastWriteTime -lt $luckd) { '' } else { $mcode }); where = "du $k"; lines = @($lo); shop = 'USB cua hang' }
      $json = $msg | ConvertTo-Json -Compress
      try { $r = Invoke-RestMethod -Uri $url -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($json)) -ContentType 'text/plain; charset=utf-8' -TimeoutSec 20 -UseBasicParsing } catch { $dung = $true; break }
      $guiDuoc++
      if ($r.r -eq 'ok' -or $r.r -eq 'too big' -or $r.r -eq 'bad id') { $tu = $j; $cur[$k] = $tu } else { $dung = $true; break }
    }
  }
  # chi giu cho cua tep con ton tai
  $giu = [ordered]@{}; foreach ($t in $tep) { if ($cur.ContainsKey($t.Name)) { $giu[$t.Name] = $cur[$t.Name] } }
  ($giu | ConvertTo-Json -Compress) | Set-Content -LiteralPath $curF -Encoding UTF8
  Add-Content -LiteralPath (Join-Path $logs 'nhat-ky-du-da-gui.txt') -Value ("{0} nhat ky du: gui {1} tin" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $guiDuoc) -Encoding UTF8
} catch {
  try { Add-Content -LiteralPath (Join-Path $logs 'nhat-ky-du-da-gui.txt') -Value ("{0} nhat ky du loi: {1}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $_.Exception.Message) -Encoding UTF8 } catch {}
} finally { Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue }
