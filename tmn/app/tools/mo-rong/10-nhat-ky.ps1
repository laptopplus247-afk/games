# tools\mo-rong\10-nhat-ky.ps1 - USB cua hang: nhat ky day du, khong cat, gui ve sheet shop (ban USB 03/12, anh 12:24)
# Nap boi TestMayNhanh.ps1 (vong mo-rong, ngay truoc khi hien cua so). Chi tac dung khi co wifi\cho-phep-nho.txt.
$script:TmnShop = [bool](Test-Path (Join-Path $Root 'wifi\cho-phep-nho.txt'))
if ($script:TmnShop) {
  $script:LogUsb = Join-Path $Root 'logs'
  if (-not (Test-Path $script:LogUsb)) { try { New-Item -ItemType Directory $script:LogUsb -Force | Out-Null } catch {} }
  # ghi khong cat 400 -> 300 dong; ngoai PE ghi them 1 ban len USB (logs\app-loi-<ngay>.txt) de doc tai shop
  function Write-AppLog($msg) {
    $l = "{0} v{1} {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Version, $msg
    try { Add-Content $script:LogF $l -Encoding UTF8 } catch {}
    if (-not $script:InPE) { try { Add-Content (Join-Path $script:LogUsb ("app-loi-{0}.txt" -f (Get-Date -Format 'MMdd'))) $l -Encoding UTF8 } catch {} }
  }
  $script:GuiNk = Join-Path $Root 'capnhat\gui-nhat-ky.ps1'
  function Tmn-GuiNhatKy {
    if ($env:LPCHECK_TEST -or -not (Test-Path $script:GuiNk)) { return }
    try { if (-not [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable()) { return } } catch { return }
    try { Start-Process powershell -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$script:GuiNk`"", '-Root', "`"$Root`"", '-V', "`"$Version`"") -WindowStyle Hidden } catch {}
  }
  # gui lan dau sau 20 giay, sau do 10 phut/lan khi app con mo
  $script:NkT = New-Object Windows.Forms.Timer; $script:NkT.Interval = 20000
  $script:NkT.Add_Tick({ $script:NkT.Interval = 600000; Tmn-GuiNhatKy }); $script:NkT.Start()
  Write-AppLog 'mo-rong nhat-ky: USB cua hang, ghi du + gui nhat ky'
}
