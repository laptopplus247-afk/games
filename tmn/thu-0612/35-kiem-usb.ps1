# tools\mo-rong\35-kiem-usb.ps1 - kiem USB TMN cua khach khi mo app trong Windows (ban USB 06/12, sep 22:19 "chong virus tu may khach")
# Chi DOC: tim o TMN-BOOT/TMN-DATA dang cam, so goc USB voi tmn-goc.json (Tao USB ghi), bao tep la (.lnk/.exe/.vbs...), autorun.inf bi sua, thu muc bi an.
# Xu ly chi khi khach bam: chuyen tep la vao cach ly tren may (khong xoa), bo an thu muc, mo Tao USB o che do Sua lai (tai lai ban goc).
if (-not $script:InPE -and -not $env:LPCHECK_TEST -and -not $env:LPCHECK_STRESS) {
  function Get-KuLoi {
    $ds = New-Object Collections.ArrayList
    $nguy = '\.(lnk|exe|scr|pif|com|bat|cmd|vbs|vbe|js|jse|wsf|hta|ps1|dll)$'
    $vol = @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and $_.FileSystemLabel -in 'TMN-BOOT', 'TMN-DATA' })
    $goc = $null
    foreach ($v in $vol) { $f = "$($v.DriveLetter):\tmn-goc.json"; if (Test-Path -LiteralPath $f) { try { $goc = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json } catch {} } }
    foreach ($v in $vol) {
      $r = "$($v.DriveLetter):\"; $chuan = if (-not $goc) { @() } elseif ($v.FileSystemLabel -eq 'TMN-BOOT') { @($goc.boot) } else { @($goc.data) }
      foreach ($it in @(Get-ChildItem -LiteralPath $r -Force -ErrorAction SilentlyContinue)) {
        if ($it.Name -in 'System Volume Information', '$RECYCLE.BIN') { continue }
        $la = ($goc -and $it.Name -notin $chuan)
        if ($la -and ($it.PSIsContainer -or $it.Name -notmatch $nguy)) { [void]$ds.Add([pscustomobject]@{ loai = 'la'; duong = $it.FullName; ten = "Thư mục/tệp mới ở gốc ổ $($v.FileSystemLabel): $($it.Name)" }) }
        elseif ($la -or (-not $goc -and -not $it.PSIsContainer -and $it.Name -match $nguy)) { [void]$ds.Add([pscustomobject]@{ loai = 'nguy'; duong = $it.FullName; ten = "Tệp chạy được lạ ở gốc ổ $($v.FileSystemLabel): $($it.Name) (dấu hiệu virus USB)" }) }
        elseif ($it.PSIsContainer -and ($it.Attributes -band [IO.FileAttributes]::Hidden) -and ($it.Attributes -band [IO.FileAttributes]::System)) { [void]$ds.Add([pscustomobject]@{ loai = 'an'; duong = $it.FullName; ten = "Thư mục bị ẩn: $($it.Name) (virus shortcut hay làm vậy)" }) }
      }
      $ai = Join-Path $r 'autorun.inf'
      if (Test-Path -LiteralPath $ai -PathType Leaf) { $nd = (Get-Content -LiteralPath $ai -Raw -ErrorAction SilentlyContinue); if ($nd -match '(?im)^\s*(open|shellexecute|shell\\|action)\s*=') { [void]$ds.Add([pscustomobject]@{ loai = 'nguy'; duong = $ai; ten = "autorun.inf ổ $($v.FileSystemLabel) bị sửa để tự chạy chương trình" }) } }
    }
    , $ds
  }
  $script:KuT = New-Object Windows.Forms.Timer; $script:KuT.Interval = 5000
  $script:KuT.Add_Tick({
      $script:KuT.Stop()
      try {
        $ds = Get-KuLoi; if (-not $ds.Count) { return }
        Write-AppLog "kiem usb: $($ds.Count) dau hieu"
        $tx = "USB TMN đang cắm có $($ds.Count) dấu hiệu lạ:`r`n`r`n" + ((@($ds | Select-Object -First 8 | ForEach-Object { '- ' + $_.ten })) -join "`r`n") + "`r`n`r`nYes: chuyển tệp lạ vào thư mục cách ly trên máy và bỏ ẩn thư mục (cần quyền quản trị).`r`nNo: để nguyên. Nên quét USB bằng Windows Security."
        $tl = [Windows.Forms.MessageBox]::Show($form, $tx, "$AppName - kiểm USB", 'YesNo', 'Warning')
        if ("$tl" -ne 'Yes') { return }
        $cl = Join-Path $env:LOCALAPPDATA ("LaptopPlus-TMN\cach-ly\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
        $lenh = New-Object Collections.ArrayList
        [void]$lenh.Add("New-Item -ItemType Directory -Force -Path '$cl' | Out-Null")
        foreach ($x in $ds) { $p = $x.duong -replace "'", "''"
          if ($x.loai -eq 'an') { [void]$lenh.Add("try { (Get-Item -LiteralPath '$p' -Force).Attributes = 'Directory' } catch {}") }
          else { [void]$lenh.Add("try { Get-Item -LiteralPath '$p' -Force | ForEach-Object { `$_.Attributes = 'Normal' }; Move-Item -LiteralPath '$p' -Destination '$cl' -Force } catch {}") } }
        $b64 = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes(($lenh -join "`r`n")))
        Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -Wait -ArgumentList "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $b64" | Out-Null
        $con = Get-KuLoi
        Write-AppLog "kiem usb: da xu ly, con $($con.Count)"
        $tps = Join-Path $Root 'tools\tao-usb\TMN-TaoUSB.ps1'
        $hoi = if ($con.Count) { "Còn $($con.Count) dấu hiệu chưa gỡ được." } else { "Đã chuyển tệp lạ vào:`r`n$cl" }
        if ((Test-Path $tps) -and ([Windows.Forms.MessageBox]::Show($form, "$hoi`r`n`r`nTải lại bản gốc cho USB (Sửa lại USB)? Dữ liệu khác trên USB giữ nguyên.", "$AppName - kiểm USB", 'YesNo', 'Question') -eq 'Yes')) {
          Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File `"$tps`" -SuaLai" | Out-Null
        } elseif (-not (Test-Path $tps)) { [void][TmnBox]::Show($hoi, 'Kiểm USB') }
      } catch { try { Write-AppLog "kiem usb loi: $($_.Exception.Message)" } catch {} }
    })
  $script:KuT.Start()
}
