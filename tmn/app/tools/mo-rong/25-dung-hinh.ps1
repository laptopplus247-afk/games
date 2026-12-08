# tools\mo-rong\25-dung-hinh.ps1 - ghi lai luc app dung hinh (ban USB 08/12, nhan vien bao "thinh thoang bi do")
# Dong ho giao dien 1 giay/lan. Neu 2 lan lien tiep cach nhau qua 5 giay = giao dien vua bi chan -> ghi so giay + cua so dang mo. Chi ghi nhat ky, khong doi gi khac.
if (-not $env:LPCHECK_TEST) {
  $script:DhLan = [Environment]::TickCount; $script:DhSo = 0
  $script:DhT = New-Object Windows.Forms.Timer; $script:DhT.Interval = 1000
  $script:DhT.Add_Tick({
      try {
        $nay = [Environment]::TickCount; $ms = ($nay - $script:DhLan) -band 0x7FFFFFFF; $script:DhLan = $nay
        if ($ms -ge 5000 -and $ms -lt 3600000 -and $script:DhSo -lt 40) {
          $script:DhSo++
          $cs = ''; try { $af = [Windows.Forms.Form]::ActiveForm; if ($af) { $cs = "$($af.Text)" } } catch {}
          $ram = ''; try { $o = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop; $ram = "RAM trong $([int]($o.FreePhysicalMemory / 1024)) MB" } catch {}
          Write-AppLog ("dung hinh: {0:N1} giay | cua so: {1} | {2}" -f ($ms / 1000), $cs, $ram)
        }
      } catch {}
    })
  $script:DhT.Start()
}
