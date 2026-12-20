# tools\mo-rong\55-cai-do-legacy.ps1 - NHAC RUT USB KHI MAY LEGACY CAI WINDOWS DO QUAY LAI BOOT TMN (X69 20/12).
# May Legacy (BIOS) de USB dung dau thu tu boot: Setup xong pha dau tu khoi dong lai thi may lai vao USB, khong vao Windows de cai tiep.
# Tu boot khong doi duoc thu tu boot cua BIOS, nen tep nay chi NHAC: thay o trong may co Windows vua cai do (chua co nguoi dung,
# nhat ky Setup moi ghi trong 90 phut) thi hien 1 hop: rut USB roi bam Khoi dong lai. Chi chay trong boot Legacy. Khong ghi gi len o nao.
function CDO-Tim {
  # tra ve @{ o = 'C:'; phut = so phut tu lan Setup ghi nhat ky } hoac $null
  try {
    $cdoGoc = ''; try { $cdoGoc = ([IO.Path]::GetPathRoot("$Root")).TrimEnd('\') } catch {}
    foreach ($cdoD in [IO.DriveInfo]::GetDrives()) {
      try {
        if ("$($cdoD.DriveType)" -ne 'Fixed' -or -not $cdoD.IsReady) { continue }
        $cdoL = $cdoD.Name.TrimEnd('\')
        if ($cdoL -eq 'X:' -or ($cdoGoc -and $cdoL -eq $cdoGoc)) { continue }
        if (Test-Path -LiteralPath "$cdoL\sources\boot.wim") { continue }                      # phan vung boot cua USB
        if (-not (Test-Path -LiteralPath "$cdoL\Windows\System32\winload.exe")) { continue }
        $cdoNk = "$cdoL\Windows\Panther\setupact.log"; if (-not (Test-Path -LiteralPath $cdoNk)) { continue }
        $cdoPhut = [math]::Abs([double]((Get-Date) - (Get-Item -LiteralPath $cdoNk -Force).LastWriteTime).TotalMinutes)
        if ($cdoPhut -gt [double]90) { continue }
        $cdoNg = @(Get-ChildItem -LiteralPath "$cdoL\Users" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch '^(Public|Default|Default User|All Users|defaultuser\d*)$' })
        if ($cdoNg.Count) { continue }                                                         # da co nguoi dung = cai xong roi
        return @{ o = $cdoL; phut = [int]$cdoPhut }
      } catch {}
    }
  } catch {}
  return $null
}
if ($script:InPE) {
  try {
    $cdoFw = 0; try { $cdoFw = [int](Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control' -Name PEFirmwareType -ErrorAction Stop).PEFirmwareType } catch {}
    if ($cdoFw -eq 1) {
      $script:cdoT = New-Object Windows.Forms.Timer; $script:cdoT.Interval = 4000
      $script:cdoT.Add_Tick({
          try {
            $script:cdoT.Stop()
            $cdoKq = CDO-Tim
            if (-not $cdoKq) { Write-AppLog 'cai do legacy: khong thay Windows cai do trong may'; return }
            Write-AppLog "cai do legacy: thay Windows vua cai do o $($cdoKq.o) (Setup ghi nhat ky $($cdoKq.phut) phut truoc) -> hien hop nhac rut USB"
            [TmnBox]::Labels = @('Khởi động lại máy', 'Ở lại TMN')
            $cdoBam = [TmnBox]::Show("Máy này vừa cài Windows xong bước đầu nhưng lại khởi động vào USB.`n`nĐể cài tiếp: RÚT USB ra trước, rồi bấm Khởi động lại máy. Máy sẽ tự vào Windows và cài nốt.`nKhi đã ra màn hình Windows thì cắm USB lại nếu cần.`n`nNếu anh/chị cố ý vào lại TMN thì bấm Ở lại TMN.", $AppName, 'YesNo', 'Information')
            if ($cdoBam -eq 'Yes') { Write-AppLog 'cai do legacy: tho bam Khoi dong lai may'; Tmn-Power 'reboot' } else { Write-AppLog 'cai do legacy: tho bam O lai TMN' }
          } catch { try { Write-AppLog "loi cai do legacy: $($_.Exception.Message)" } catch {} }
        })
      $script:cdoT.Start()
    }
  } catch { try { Write-AppLog "loi cai do legacy: $($_.Exception.Message)" } catch {} }
}
