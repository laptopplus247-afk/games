# 27-nap-khi-test.ps1 - 08/12: USB boot, bam test Loa/Micro ma KHONG thay thiet bi am thanh -> nap goi dung ma roi moi test.
# Khong sua app: gan MouseDown (chay truoc Click) vao nut test. Ap moi may, khong theo hang.
if ($script:InPE) {
  $script:NapKhiTestDaChay = @{}
  $script:NapKhiTest = {
    param($s, $e)
    try {
      $id = "$($s.Tag)"; $nhom = 'am-thanh'
      if ($script:NapKhiTestDaChay[$nhom]) { return }
      $thieu = if ($id -eq 'spk') { [LPAudio]::waveOutGetNumDevs() -eq 0 } else { [LPAudio]::waveInGetNumDevs() -eq 0 }
      if (-not $thieu) { return }
      $script:NapKhiTestDaChay[$nhom] = $true
      $tep = Join-Path $Root 'tools\tmn-nap-theo-ma.ps1'; if (-not (Test-Path $tep)) { return }
      $status.Text = 'Chưa thấy thiết bị âm thanh, đang nạp driver đúng mã (tối đa khoảng 1 phút)...'; $form.Refresh()
      $kq = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $tep -Nhom $nhom 2>&1
      Start-Sleep -Seconds 2
      Write-AppLog ("nap khi test [{0}]: ma thoat {1} | phat {2} thu {3} | {4}" -f $id, $LASTEXITCODE, [LPAudio]::waveOutGetNumDevs(), [LPAudio]::waveInGetNumDevs(), (@($kq) | Select-Object -Last 1))
    } catch { Write-AppLog "nap khi test loi: $($_.Exception.Message)" }
  }
  $timNut = { param($c) foreach ($x in $c.Controls) { if ($x -is [Windows.Forms.Button] -and @('spk', 'mic') -contains "$($x.Tag)") { $x.Add_MouseDown($script:NapKhiTest) }; if ($x.Controls.Count) { & $timNut $x } } }
  try { & $timNut $form } catch { Write-AppLog "nap khi test gan nut: $($_.Exception.Message)" }
}
