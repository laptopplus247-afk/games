# tools\mo-rong\50-tat-may.ps1 - nut "Khởi động lại" va "Tắt máy" trong boot (sep 15/12 09:10: nut Start cua boot khong bam duoc, khong restart/shutdown duoc).
# Dung wpeutil co san cua WinPE (ghi xong du lieu ra USB roi moi tat). Chi chay trong boot. Hoi 1 lan.
function TMY-Lam([string]$tmyViec) {
  $tmyChu = $(if ($tmyViec -eq 'reboot') { 'KHỞI ĐỘNG LẠI' } else { 'TẮT' })
  if ([TmnBox]::Show("$tmyChu máy ngay bây giờ?`r`n`r`nViệc đang chạy dở (cài Windows, sao lưu, sao chép ổ) sẽ bị ngắt.", 'Tắt máy', 'YesNo', 'Warning') -ne 'Yes') { return }
  Write-AppLog "tat may: $tmyViec"
  $tmyExe = Join-Path $env:SystemRoot 'System32\wpeutil.exe'
  if (Test-Path -LiteralPath $tmyExe) { Start-Process -FilePath $tmyExe -ArgumentList $tmyViec -WindowStyle Hidden }
  else { Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\shutdown.exe') -ArgumentList $(if ($tmyViec -eq 'reboot') { '/r' } else { '/s' }), '/t', '0' -WindowStyle Hidden }
}
if ($script:InPE) {
  try {
    $bKhoiDongLai = Btn 'Khởi động lại' 120; $bar.Controls.Add($bKhoiDongLai)
    $bKhoiDongLai.Add_Click({ try { TMY-Lam 'reboot' } catch { Write-AppLog "loi tat may: $($_.Exception.Message)"; Msg 'Chưa khởi động lại được. Giữ nút nguồn 10 giây để tắt máy.' } })
    $bTatMay = Btn 'Tắt máy' 90; $bar.Controls.Add($bTatMay)
    $bTatMay.Add_Click({ try { TMY-Lam 'shutdown' } catch { Write-AppLog "loi tat may: $($_.Exception.Message)"; Msg 'Chưa tắt được. Giữ nút nguồn 10 giây để tắt máy.' } })
  } catch { try { Write-AppLog "loi tat may: them nut: $($_.Exception.Message)" } catch {} }
}
