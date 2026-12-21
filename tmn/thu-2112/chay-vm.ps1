# chay-vm.ps1 - CHI DUNG TRONG MAY AO thu Tao USB (ban USB 06/12). Tai TMN-TaoUSB tu may chu (10.0.2.2:8000), tao USB muc 1 tren o USB ao, chep log len TMN-DATA, tat may ao.
$ErrorActionPreference = 'Continue'
$h = 'http://10.0.2.2:8000'; $t = Join-Path $env:TEMP 'TMN-TaoUSB.ps1'; $kq = Join-Path $env:TEMP 'chay-vm.txt'
"bat dau $(Get-Date -Format s)" | Set-Content $kq
try {
  Invoke-WebRequest "$h/TMN-TaoUSB.ps1" -UseBasicParsing -OutFile $t
  $d = @(Get-Disk | Where-Object { $_.BusType -eq 'USB' })
  "o USB: $(@($d | ForEach-Object { "$($_.Number) $($_.FriendlyName) $([math]::Round($_.Size/1GB,1))GB" }) -join '; ')" | Add-Content $kq
  if ($d.Count -ne 1) { 'DUNG: so o USB khac 1' | Add-Content $kq } else {
    $sw = [Diagnostics.Stopwatch]::StartNew()
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File $t -Manifest "$h/goi.json" -TuDongDisk $d[0].Number -TuDongMuc 1 -XacNhan XOA
    "TaoUSB ma thoat $LASTEXITCODE, $([int]$sw.Elapsed.TotalSeconds) giay" | Add-Content $kq
  }
} catch { "LOI: $($_.Exception.Message)" | Add-Content $kq }
$lg = Get-ChildItem (Join-Path $env:LOCALAPPDATA 'TMN-TaoUSB') -Filter 'tao-usb-*.log' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime | Select-Object -Last 1
$v = Get-Volume -ErrorAction SilentlyContinue | Where-Object FileSystemLabel -eq 'TMN-DATA' | Select-Object -First 1
if ($v -and $v.DriveLetter) { $r = "$($v.DriveLetter):\"; Copy-Item $kq (Join-Path $r 'chay-vm.txt') -Force; if ($lg) { Copy-Item $lg.FullName (Join-Path $r 'tao-usb-log.txt') -Force }
  & icacls.exe $r 2>&1 | Out-File (Join-Path $r 'acl-goc.txt') -Encoding utf8 }
Start-Sleep -Seconds 5
Stop-Computer -Force
