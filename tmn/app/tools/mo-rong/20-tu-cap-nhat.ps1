# tools\mo-rong\20-tu-cap-nhat.ps1 - tu cap nhat qua mang khi mo app (ban USB 03/12, anh 12:24; 07/12 cho mang toi 10 phut, chay ca trong USB boot)
# Chay khi: USB cua hang (wifi\cho-phep-nho.txt) hoac tmn.ini tu_cap_nhat=1. Chay nen, khong hoi, khong mo trinh duyet.
# Nguon: GitHub Pages cua shop (capnhat\updater.ps1). Giu ban cu o TMN-old, quay lai bang QUAY-LAI-BAN-TRUOC.cmd.
$script:TmnUpd = Join-Path $Root 'capnhat\updater.ps1'
$tuCN = [bool]$script:TmnShop
try { if ((Get-IniVal 'tu_cap_nhat') -eq '1') { $tuCN = $true } } catch {}
if ($tuCN -and (Test-Path $script:TmnUpd) -and -not $env:LPCHECK_TEST) {
  $script:CnKq = Join-Path $Root 'capnhat\ket-qua.txt'; $script:CnN = 0
  $script:CnT = New-Object Windows.Forms.Timer; $script:CnT.Interval = 15000
  $script:CnT.Add_Tick({
      if ($script:CnN -eq 0) {
        $script:CnN = 1
        try { $net = [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable() } catch { $net = $false }
        # 07/12 (sep 10:14): trong USB boot Wi-Fi thuong noi sau 15 giay -> cho mang toi da 10 phut (40 lan x 15 giay) thay vi bo luon
        if ($net) { try { $net = @([Net.Dns]::GetHostAddresses('laptopplus247-afk.github.io')).Count -gt 0 } catch { $net = $false } }
        if (-not $net) { $script:CnW = 1 + [int]$script:CnW; $script:CnN = 0; if ($script:CnW -ge 40) { $script:CnT.Stop(); Write-AppLog 'tu cap nhat: 10 phut chua co mang, bo qua lan nay' }; return }
        try { Remove-Item $script:CnKq -Force -ErrorAction SilentlyContinue; Start-Process powershell -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$script:TmnUpd`"", '-Root', "`"$Root`"", '-Auto') -WindowStyle Hidden } catch { $script:CnT.Stop(); return }
        $script:CnT.Interval = 5000; return
      }
      $script:CnN++; if ($script:CnN -gt 240) { $script:CnT.Stop(); return }
      if (Test-Path $script:CnKq) {
        $script:CnT.Stop(); $t = "$(Get-Content $script:CnKq -Raw -Encoding UTF8)".Trim()
        if ($t -like 'Đã cập nhật*') { try { $status.Text = "$t. Đóng app rồi mở lại để dùng bản mới." } catch {} }
        if ($t -and $t -notlike 'Đang là bản mới nhất*') { Write-AppLog "tu cap nhat: $t" }
      }
    })
  $script:CnT.Start()
}
