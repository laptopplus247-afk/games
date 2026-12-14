# tools\mo-rong\45-dinh-dang-o.ps1 - nut "Định dạng ổ cứng" trong boot (sep 14/12 14:51).
# Dung diskpart co san cua WinPE: chon o trong may -> xoa sach -> GPT/MBR -> 1 hoac 2 phan vung NTFS.
# An toan: KHONG bao gio hien o dang boot (USB TMN), o USB/the nho, o ao trong RAM; hoi xac nhan 2 lan; kiem lai o ngay truoc khi xoa.
# Chi chay trong boot. Khong ghi serial vao nhat ky.
function DDO-OBoot {
  $ddoN = @()
  $ddoGoc = @("$Root", "$PSScriptRoot", "$env:SystemDrive\")
  foreach ($ddoP in $ddoGoc) { try { if ("$ddoP" -match '^([A-Za-z]):') { $ddoN += (Get-Partition -DriveLetter $Matches[1] -ErrorAction Stop).DiskNumber } } catch {} }
  foreach ($ddoL in [char[]](67..90)) {
    foreach ($ddoD in 'TMN-thu-re11', 'TMN-Boot', 'TMN', 'ventoy\ventoy.json', 'PhoenixPE-UserConfig.au3', 'sources\boot.wim') {
      try { if (Test-Path -LiteralPath "$($ddoL):\$ddoD") { $ddoN += (Get-Partition -DriveLetter $ddoL -ErrorAction Stop).DiskNumber; break } } catch {}
    }
  }
  try { foreach ($ddoV in @(Get-Volume -ErrorAction Stop | Where-Object { "$($_.FileSystemLabel)" -match '^TMN-(BOOT|DATA|CAM)$' })) { try { $ddoN += ($ddoV | Get-Partition -ErrorAction Stop).DiskNumber } catch {} } } catch {}
  @($ddoN | Where-Object { $null -ne $_ } | Select-Object -Unique)
}
function DDO-DanhSach {
  $ddoBoot = @(DDO-OBoot); $ddoOut = @()
  foreach ($ddoD in @(Get-Disk -ErrorAction Stop | Sort-Object Number)) {
    if ("$($ddoD.FriendlyName)" -match 'Arsenal|ImDisk|RAM ?disk|Virtual Disk') { continue }
    if ($ddoBoot -contains $ddoD.Number) { continue }
    if ("$($ddoD.BusType)" -in 'USB', 'SD', 'MMC', 'File Backed Virtual', 'Virtual') { continue }
    if (-not $ddoD.Size) { continue }
    $ddoPd = $null; try { $ddoPd = Get-PhysicalDisk -ErrorAction Stop | Where-Object { $_.DeviceId -eq "$($ddoD.Number)" } | Select-Object -First 1 } catch {}
    $ddoKieu = $(if ($ddoPd -and "$($ddoPd.MediaType)" -eq 'SSD') { 'SSD' } elseif ($ddoPd -and "$($ddoPd.MediaType)" -eq 'HDD') { 'HDD' } else { '' })
    $ddoBus = "$($ddoD.BusType)"
    $ddoTT = 'trống'; $ddoWin = $false; $ddoDung = 0; $ddoKhoa = $false; $ddoSoPV = 0
    foreach ($ddoP in @(Get-Partition -DiskNumber $ddoD.Number -ErrorAction SilentlyContinue)) {
      $ddoSoPV++
      $ddoV = $null; try { $ddoV = $ddoP | Get-Volume -ErrorAction Stop } catch {}
      if ($ddoV) { if ("$($ddoV.FileSystem)" -eq '' -and $ddoP.Size -gt 1GB) { $ddoKhoa = $true }; if ($ddoV.Size) { $ddoDung += ($ddoV.Size - $ddoV.SizeRemaining) } }
      $ddoL = $ddoP.DriveLetter; if ($ddoL -and "$ddoL" -match '[A-Z]' -and (Test-Path "$($ddoL):\Windows\System32\config\SYSTEM")) { $ddoWin = $true }
    }
    if ($ddoWin) { $ddoTT = 'ĐANG CÓ WINDOWS' } elseif ($ddoKhoa) { $ddoTT = 'có phân vùng mã hoá / không đọc được' } elseif ($ddoDung -gt 1GB) { $ddoTT = "có dữ liệu, đã dùng $([math]::Round($ddoDung / 1GB)) GB" } elseif ($ddoSoPV) { $ddoTT = "có $ddoSoPV phân vùng, gần như trống" }
    $ddoOut += [pscustomobject]@{ n = [int]$ddoD.Number; model = "$($ddoD.FriendlyName)".Trim(); gb = [math]::Round($ddoD.Size / 1GB); size = [long]$ddoD.Size; kieu = ((@($ddoBus, $ddoKieu) | Where-Object { $_ }) -join ' '); tt = $ddoTT; win = $ddoWin; coDuLieu = ($ddoWin -or $ddoKhoa -or $ddoDung -gt 1GB) }
  }
  $ddoOut
}
function DDO-Uefi { $ddoF = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control' -ErrorAction SilentlyContinue).PEFirmwareType; return ($ddoF -ne 1) }
function DDO-Chay($ddoO, [bool]$ddoGpt, [int]$ddoGB1, [string]$ddoNhan) {
  # kiem lai ngay truoc khi xoa: o con dung so, dung ten, dung dung luong, va khong phai o boot
  $ddoNay = @(DDO-DanhSach) | Where-Object { $_.n -eq $ddoO.n } | Select-Object -First 1
  if (-not $ddoNay -or $ddoNay.model -ne $ddoO.model -or $ddoNay.size -ne $ddoO.size) { return 'DUNG: danh sách ổ đã đổi (vừa cắm/rút ổ?). Chưa xoá gì. Bấm lại để chọn.' }
  $ddoNhan = ("$ddoNhan" -replace '[^A-Za-z0-9 _-]', '').Trim(); if (-not $ddoNhan) { $ddoNhan = 'Windows' }; if ($ddoNhan.Length -gt 30) { $ddoNhan = $ddoNhan.Substring(0, 30) }
  $ddoL = @("select disk $($ddoO.n)", 'clean', $(if ($ddoGpt) { 'convert gpt' } else { 'convert mbr' }))
  if ($ddoGB1 -gt 0) {
    $ddoL += "create partition primary size=$($ddoGB1 * 1024)"; $ddoL += "format quick fs=ntfs label=`"$ddoNhan`""; $ddoL += 'assign'
    $ddoL += 'create partition primary'; $ddoL += 'format quick fs=ntfs label="Du lieu"'; $ddoL += 'assign'
  } else { $ddoL += 'create partition primary'; $ddoL += "format quick fs=ntfs label=`"$ddoNhan`""; $ddoL += 'assign' }
  $ddoL += 'exit'
  $ddoS = Join-Path $env:TEMP 'tmn-dinh-dang.txt'; $ddoR = Join-Path $env:TEMP 'tmn-dinh-dang-kq.txt'
  Set-Content -LiteralPath $ddoS -Value $ddoL -Encoding ASCII
  Write-AppLog ("dinh dang o: bat dau | o $($ddoO.n) $($ddoO.model) $($ddoO.gb) GB $($ddoO.kieu) | $(if ($ddoGpt) { 'GPT' } else { 'MBR' }) | $(if ($ddoGB1 -gt 0) { "2 phan vung, dau $ddoGB1 GB" } else { '1 phan vung' })")
  $ddoPr = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\diskpart.exe') -ArgumentList '/s', "`"$ddoS`"" -WindowStyle Hidden -PassThru -RedirectStandardOutput $ddoR
  $null = $ddoPr.Handle   # giu Handle, khong thi ExitCode rong tren PS 5.1
  $ddoT0 = Get-Date
  while (-not $ddoPr.HasExited) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 150; if (((Get-Date) - $ddoT0).TotalSeconds -gt 300) { try { $ddoPr.Kill() } catch {}; Write-AppLog 'loi dinh dang o: qua 5 phut, da dung diskpart'; return 'LỖI: diskpart chạy quá 5 phút, đã dừng. Kiểm tra lại ổ cứng.' } }
  try { $ddoPr.WaitForExit() } catch {}; $ddoMa = $ddoPr.ExitCode
  $ddoKq = ''; try { $ddoKq = (Get-Content -LiteralPath $ddoR -ErrorAction Stop | Where-Object { "$_".Trim() }) -join ' | ' } catch {}
  Remove-Item -LiteralPath $ddoS -Force -ErrorAction SilentlyContinue
  # kiem ket qua that: phai co phan vung NTFS tren o do
  $ddoSau = @(); try { $ddoSau = @(Get-Partition -DiskNumber $ddoO.n -ErrorAction Stop | Where-Object { $_.Type -notmatch 'Reserved' -and $_.Size -gt 100MB } | ForEach-Object { $ddoVv = $null; try { $ddoVv = $_ | Get-Volume -ErrorAction Stop } catch {}; "$(if ($_.DriveLetter -and "$($_.DriveLetter)" -match '[A-Z]') { "$($_.DriveLetter):" } else { '(chưa có chữ ổ)' }) $([math]::Round($_.Size / 1GB)) GB $(if ($ddoVv) { $ddoVv.FileSystem })" }) } catch {}
  $ddoDat = ($ddoMa -eq 0 -and $ddoSau.Count -ge $(if ($ddoGB1 -gt 0) { 2 } else { 1 }) -and -not (@($ddoSau) -notmatch 'NTFS').Count)
  if ($ddoDat) {
    # 14/12 (sep: o loi phai bao ro): ghi thu 1 MB len tung phan vung moi roi doc lai; o hong kieu 'dinh dang duoc nhung khong giu du lieu' se lo o day
    $ddoGhiLoi = ''
    try {
      foreach ($ddoPt in @(Get-Partition -DiskNumber $ddoO.n -ErrorAction Stop | Where-Object { $_.DriveLetter -and "$($_.DriveLetter)" -match '[A-Z]' })) {
        $ddoTf = "$($ddoPt.DriveLetter):\tmn-thu-ghi.tmp"; $ddoB1 = New-Object byte[] (1MB); (New-Object Random).NextBytes($ddoB1)
        [IO.File]::WriteAllBytes($ddoTf, $ddoB1); $ddoB2 = [IO.File]::ReadAllBytes($ddoTf); Remove-Item -LiteralPath $ddoTf -Force -ErrorAction SilentlyContinue
        if ($ddoB2.Length -ne $ddoB1.Length -or [Convert]::ToBase64String($ddoB2) -ne [Convert]::ToBase64String($ddoB1)) { $ddoGhiLoi = "ổ $($ddoPt.DriveLetter): đọc lại không khớp dữ liệu vừa ghi"; break }
      }
    } catch { $ddoGhiLoi = "không ghi/đọc thử được: $($_.Exception.Message)" }
    if ($ddoGhiLoi) { Write-AppLog "loi dinh dang o: dinh dang xong nhung ghi thu loi | $ddoGhiLoi"; return ("Ổ CỨNG LỖI: định dạng được nhưng ghi thử không đạt ($ddoGhiLoi).`r`nỔ này không dùng để cài Windows được, cần thay ổ.") }
    Write-AppLog ("dinh dang o: xong, ghi thu dat | " + ($ddoSau -join ' ; ')); return ("XONG. Ổ $($ddoO.model) đã định dạng lại, ghi thử đạt:`r`n" + ($ddoSau -join "`r`n"))
  }
  $ddoNgan = $ddoKq; if ($ddoNgan.Length -gt 260) { $ddoNgan = $ddoNgan.Substring($ddoNgan.Length - 260) }
  Write-AppLog ("loi dinh dang o: ma $ddoMa | sau: " + ($ddoSau -join ' ; ') + " | $ddoNgan")
  $ddoChiDoc = $false; try { $ddoChiDoc = [bool](Get-Disk -Number $ddoO.n -ErrorAction Stop).IsReadOnly } catch {}
  $ddoVi = $(if ($ddoChiDoc -or $ddoKq -match '(?i)write.protect|read.only') { 'Ổ đang bị KHOÁ GHI (chỉ đọc). Ổ SSD hỏng thường tự khoá như vậy: cần thay ổ.' }
    elseif ($ddoKq -match '(?i)I/O device error|cyclic redundancy|CRC|not ready|not functioning|device error|hardware') { 'Ổ báo lỗi đọc/ghi phần cứng: ổ hỏng, cần thay ổ (hoặc kiểm tra lại khe cắm, cáp ổ).' }
    else { 'Chưa định dạng được ổ này. Bấm Định dạng lại một lần; vẫn lỗi thì ổ có vấn đề, nên thay ổ.' })
  Write-AppLog "loi dinh dang o: bao tho | chi doc=$ddoChiDoc | $ddoVi"
  return ("Ổ CỨNG LỖI (mã $ddoMa). $ddoVi`r`nChi tiết: " + $(if ($ddoNgan.Length -gt 140) { $ddoNgan.Substring($ddoNgan.Length - 140) } else { $ddoNgan }))
}
function DDO-Mo {
  $script:ddoDs = @(); try { $script:ddoDs = @(DDO-DanhSach) } catch { Write-AppLog "loi dinh dang o: doc danh sach o: $($_.Exception.Message)"; Msg 'Chưa đọc được danh sách ổ cứng của máy.'; return }
  if (-not $script:ddoDs.Count) { Msg "Không thấy ổ cứng nào trong máy để định dạng.`r`n(USB boot, thẻ nhớ và ổ cắm ngoài không hiện ở đây.)`r`nMáy không nhận ổ: kiểm tra chế độ RAID/VMD trong BIOS."; return }
  $script:ddoF = New-Object Windows.Forms.Form; $script:ddoF.Text = 'Định dạng ổ cứng'; $script:ddoF.StartPosition = 'CenterParent'; $script:ddoF.FormBorderStyle = 'FixedDialog'; $script:ddoF.MaximizeBox = $false; $script:ddoF.MinimizeBox = $false
  $script:ddoF.Font = New-Object Drawing.Font('Segoe UI', 10); $script:ddoF.ClientSize = New-Object Drawing.Size(640, 500)
  $script:ddoC1 = New-Object Windows.Forms.Label; $script:ddoC1.Text = 'Chọn ổ cứng TRONG MÁY cần định dạng (USB boot, thẻ nhớ, ổ cắm ngoài không hiện ở đây):'; $script:ddoC1.SetBounds(16, 12, 610, 22)
  $script:ddoLb = New-Object Windows.Forms.ListBox; $script:ddoLb.SetBounds(16, 38, 608, 130); $script:ddoLb.IntegralHeight = $false
  foreach ($script:ddoO in $script:ddoDs) { [void]$script:ddoLb.Items.Add("Ổ $($script:ddoO.n)  ·  $($script:ddoO.model)  ·  $($script:ddoO.gb) GB  ·  $($script:ddoO.kieu)  ·  $($script:ddoO.tt)") }
  if ($script:ddoDs.Count -eq 1) { $script:ddoLb.SelectedIndex = 0 }
  $script:ddoG1 = New-Object Windows.Forms.GroupBox; $script:ddoG1.Text = 'Kiểu ổ'; $script:ddoG1.SetBounds(16, 178, 300, 84)
  $script:ddoRG = New-Object Windows.Forms.RadioButton; $script:ddoRG.Text = 'GPT (máy UEFI, đời mới)'; $script:ddoRG.SetBounds(12, 22, 280, 24)
  $script:ddoRM = New-Object Windows.Forms.RadioButton; $script:ddoRM.Text = 'MBR (máy Legacy BIOS, đời cũ)'; $script:ddoRM.SetBounds(12, 50, 280, 24)
  if (DDO-Uefi) { $script:ddoRG.Checked = $true } else { $script:ddoRM.Checked = $true }
  $script:ddoG1.Controls.AddRange(@($script:ddoRG, $script:ddoRM))
  $script:ddoG2 = New-Object Windows.Forms.GroupBox; $script:ddoG2.Text = 'Chia phân vùng (NTFS)'; $script:ddoG2.SetBounds(326, 178, 298, 84)
  $script:ddoR1 = New-Object Windows.Forms.RadioButton; $script:ddoR1.Text = '1 phân vùng, dùng cả ổ'; $script:ddoR1.SetBounds(12, 22, 270, 24); $script:ddoR1.Checked = $true
  $script:ddoR2 = New-Object Windows.Forms.RadioButton; $script:ddoR2.Text = '2 phân vùng, ổ đầu (GB):'; $script:ddoR2.SetBounds(12, 50, 190, 24)
  $script:ddoNu = New-Object Windows.Forms.NumericUpDown; $script:ddoNu.SetBounds(206, 49, 76, 26); $script:ddoNu.Minimum = 20; $script:ddoNu.Maximum = 4000; $script:ddoNu.Value = 120; $script:ddoNu.Enabled = $false
  $script:ddoR2.Add_CheckedChanged({ $script:ddoNu.Enabled = $script:ddoR2.Checked })
  $script:ddoG2.Controls.AddRange(@($script:ddoR1, $script:ddoR2, $script:ddoNu))
  $script:ddoC2 = New-Object Windows.Forms.Label; $script:ddoC2.Text = 'Tên ổ (không dấu):'; $script:ddoC2.SetBounds(16, 276, 140, 22)
  $script:ddoTb = New-Object Windows.Forms.TextBox; $script:ddoTb.Text = 'Windows'; $script:ddoTb.MaxLength = 30; $script:ddoTb.SetBounds(160, 273, 200, 26)
  $script:ddoCb = New-Object Windows.Forms.Label; $script:ddoCb.Text = 'Định dạng là XOÁ SẠCH toàn bộ dữ liệu trên ổ được chọn, không lấy lại được. Khách còn dữ liệu thì sao chép ra trước.'; $script:ddoCb.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:ddoCb.SetBounds(16, 310, 608, 44)
  $script:ddoKq = New-Object Windows.Forms.Label; $script:ddoKq.Text = ''; $script:ddoKq.SetBounds(16, 356, 608, 96)
  $script:ddoBt = New-Object Windows.Forms.Button; $script:ddoBt.Text = 'Định dạng'; $script:ddoBt.SetBounds(444, 456, 90, 34)
  $script:ddoBd = New-Object Windows.Forms.Button; $script:ddoBd.Text = 'Đóng'; $script:ddoBd.SetBounds(540, 456, 84, 34); $script:ddoBd.Add_Click({ $script:ddoF.Close() })
  $script:ddoBt.Add_Click({
      try {
        if ($script:ddoLb.SelectedIndex -lt 0) { Msg 'Chưa chọn ổ cần định dạng.'; return }
        $script:ddoO = $script:ddoDs[$script:ddoLb.SelectedIndex]
        $script:ddoGB1 = 0
        if ($script:ddoR2.Checked) { $script:ddoGB1 = [int]$script:ddoNu.Value; if ($script:ddoGB1 -gt ($script:ddoO.gb - 10)) { Msg "Ổ đầu $script:ddoGB1 GB quá lớn so với ổ $($script:ddoO.gb) GB. Nhập số nhỏ hơn hoặc chọn 1 phân vùng."; return } }
        if (-not $script:ddoRG.Checked -and $script:ddoO.gb -gt 2040) { Msg 'Ổ lớn hơn 2 TB phải dùng GPT.'; return }
        $script:ddoMoTa = "Ổ $($script:ddoO.n): $($script:ddoO.model), $($script:ddoO.gb) GB, $($script:ddoO.kieu)`r`nTình trạng: $($script:ddoO.tt)"
        if ([TmnBox]::Show("Sẽ XOÁ SẠCH ổ này:`r`n`r`n$script:ddoMoTa`r`n`r`nTiếp tục?", 'Định dạng ổ cứng', 'YesNo', 'Warning') -ne 'Yes') { return }
        $script:ddoCau2 = $(if ($script:ddoO.coDuLieu) { "Ổ này ĐANG CÓ DỮ LIỆU ($($script:ddoO.tt)).`r`nXoá xong KHÔNG lấy lại được.`r`n`r`nChắc chắn xoá ổ $($script:ddoO.model) $($script:ddoO.gb) GB?" } else { "Xác nhận lần cuối: xoá và định dạng ổ $($script:ddoO.model) $($script:ddoO.gb) GB?" })
        if ([TmnBox]::Show($script:ddoCau2, 'Định dạng ổ cứng', 'YesNo', 'Warning') -ne 'Yes') { return }
        $script:ddoBt.Enabled = $false; $script:ddoBd.Enabled = $false; $script:ddoLb.Enabled = $false; $script:ddoKq.Text = 'Đang định dạng, chờ chút...'; $script:ddoF.Refresh()
        $script:ddoTra = DDO-Chay $script:ddoO ([bool]$script:ddoRG.Checked) $script:ddoGB1 $script:ddoTb.Text
        $script:ddoKq.Text = $script:ddoTra
        try { $script:ddoDs = @(DDO-DanhSach); $script:ddoLb.Items.Clear(); foreach ($script:ddoO in $script:ddoDs) { [void]$script:ddoLb.Items.Add("Ổ $($script:ddoO.n)  ·  $($script:ddoO.model)  ·  $($script:ddoO.gb) GB  ·  $($script:ddoO.kieu)  ·  $($script:ddoO.tt)") } } catch {}
        if ("$script:ddoTra" -like 'XONG*') { $script:ddoKq.ForeColor = [Drawing.Color]::FromArgb(20, 130, 60) } else { $script:ddoKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30) }
      } catch { Write-AppLog "loi dinh dang o: $($_.Exception.Message)"; $script:ddoKq.Text = 'LỖI: ' + $_.Exception.Message }
      finally { $script:ddoBd.Enabled = $true; $script:ddoBt.Enabled = $true; $script:ddoLb.Enabled = $true }
    })
  $script:ddoF.Controls.AddRange(@($script:ddoC1, $script:ddoLb, $script:ddoG1, $script:ddoG2, $script:ddoC2, $script:ddoTb, $script:ddoCb, $script:ddoKq, $script:ddoBt, $script:ddoBd))
  try { [void]$script:ddoF.ShowDialog($form) } finally { $script:ddoF.Dispose() }
}
if ($script:InPE) {
  try {
    $bDinhDangO = Btn 'Định dạng ổ cứng' 150; $bar.Controls.Add($bDinhDangO)
    $bDinhDangO.Add_Click({ try { DDO-Mo } catch { Write-AppLog "loi dinh dang o: mo man: $($_.Exception.Message)"; Msg 'Chưa mở được màn Định dạng ổ cứng.' } })
  } catch { try { Write-AppLog "loi dinh dang o: them nut: $($_.Exception.Message)" } catch {} }
}
