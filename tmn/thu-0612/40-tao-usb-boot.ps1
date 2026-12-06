# tools\mo-rong\40-tao-usb-boot.ps1 - nut "Tạo USB boot" trong app TMN chay tren Windows (ban USB 06/12, sep 22:00)
# Mo tools\tao-usb\TMN-TaoUSB.ps1 bang quyen quan tri. Co goi cua shop (goi\goi.json canh app hoac tren o D:\TMN-PE\tao-usb-0612) thi tao tu goi, khong can mang.
if (-not $script:InPE) {
  $script:TuPs = Join-Path $Root 'tools\tao-usb\TMN-TaoUSB.ps1'
  if (Test-Path $script:TuPs) {
    $bTaoBoot = Btn 'Tạo USB boot' 150; $bar.Controls.Add($bTaoBoot)
    $bTaoBoot.Add_Click({
        try {
          $mf = @((Join-Path $Root 'goi\goi.json'), (Join-Path (Split-Path $Root) 'goi\goi.json'), 'D:\TMN-PE\tao-usb-0612\goi\goi.json') | Where-Object { Test-Path $_ } | Select-Object -First 1
          $arg = "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$script:TuPs`"" + $(if ($mf) { " -Manifest `"$mf`"" } else { '' })
          Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $arg | Out-Null
          Write-AppLog "tao usb boot: mo ($(if ($mf) { 'goi tren may' } else { 'tai online' }))"
        } catch { [void][TmnBox]::Show('Chưa cấp quyền quản trị, chưa mở được Tạo USB boot.', 'Tạo USB boot') }
      })
  }
}
