# tools\mo-rong\20-tu-cap-nhat.ps1 - tu cap nhat qua mang khi mo app (ban USB 03/12, anh 12:24)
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
        if (-not $net) { $script:CnN = 0; $script:CnCho = [int]$script:CnCho + 1; if ($script:CnCho -gt 40) { $script:CnT.Stop() }; return }   # 08/12: trong boot Wi-Fi noi sau khi mo app ~1-2 phut -> cho mang toi 10 phut (truoc day bo cuoc sau 15 giay nen USB 1 khong bao gio tu cap nhat)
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
