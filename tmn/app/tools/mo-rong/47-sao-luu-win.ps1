# tools\mo-rong\47-sao-luu-win.ps1 - nut "Sao lưu / Bung Win" trong boot (sep 15/12 08:22: thay Ghost/Acronis cua USB khac).
# Sao luu: chup nguyen o Windows thanh 1 tep .wim (DISM co san cua WinPE). Bung lai: xoa sach o dich -> chia phan vung -> bung tep .wim -> ghi khoi dong.
# Dung lai ham DDO-OBoot / DDO-DanhSach cua tep 45 (danh sach o trong may, khong bao gio co o boot/USB). Chi chay trong boot. Khong ghi serial.
function SLW-Chay($slwExe, $slwTs, [int]$slwPhutToiDa, $slwTen) {
  $slwR = Join-Path $env:TEMP 'tmn-slw-kq.txt'; Remove-Item -LiteralPath $slwR -Force -ErrorAction SilentlyContinue
  $slwPr = Start-Process -FilePath $slwExe -ArgumentList $slwTs -WindowStyle Hidden -PassThru -RedirectStandardOutput $slwR
  $null = $slwPr.Handle; $slwT0 = Get-Date; $script:slwDung = $false
  while (-not $slwPr.HasExited) {
    [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 300
    try {
      $slwFs = [IO.File]::Open($slwR, 'Open', 'Read', 'ReadWrite'); $slwLen = $slwFs.Length; $slwLay = [math]::Min(4096, $slwLen); $slwB = New-Object byte[] $slwLay
      [void]$slwFs.Seek(-$slwLay, 'End'); [void]$slwFs.Read($slwB, 0, $slwLay); $slwFs.Close()
      $slwM = [regex]::Matches([Text.Encoding]::ASCII.GetString($slwB), '(\d{1,3})\.\d%')
      if ($slwM.Count) { $slwPt = [math]::Min(100, [int]$slwM[$slwM.Count - 1].Groups[1].Value); $script:slwPb.Value = $slwPt; $script:slwKq.Text = "$slwTen $slwPt% (đã chạy $([math]::Round(((Get-Date) - $slwT0).TotalMinutes, 1)) phút). Đừng tắt máy, đừng rút ổ." }
    } catch {}
    if ($script:slwDung -or ((Get-Date) - $slwT0).TotalMinutes -gt $slwPhutToiDa) { try { $slwPr.Kill() } catch {}; break }
  }
  try { $slwPr.WaitForExit() } catch {}
  $slwOut = ''; try { $slwOut = (Get-Content -LiteralPath $slwR -ErrorAction Stop | Where-Object { "$_".Trim() -and "$_" -notmatch '^\s*\[' } | Select-Object -Last 6) -join ' | ' } catch {}
  [pscustomobject]@{ ma = $slwPr.ExitCode; ra = $slwOut; dung = $script:slwDung; phut = [math]::Round(((Get-Date) - $slwT0).TotalMinutes, 1) }
}
function SLW-OWin {
  # cac phan vung co Windows tren o trong may
  $slwBoot = @(DDO-OBoot); $slwOut = @()
  foreach ($slwL in [char[]](67..87)) {
    try {
      if (-not (Test-Path -LiteralPath "$($slwL):\Windows\System32\config\SYSTEM")) { continue }
      $slwP = Get-Partition -DriveLetter $slwL -ErrorAction Stop; if ($slwBoot -contains $slwP.DiskNumber) { continue }
      $slwV = Get-Volume -DriveLetter $slwL -ErrorAction Stop; $slwD = Get-Disk -Number $slwP.DiskNumber -ErrorAction Stop
      $slwOut += [pscustomobject]@{ l = "$slwL"; disk = [int]$slwP.DiskNumber; dung = [long]($slwV.Size - $slwV.SizeRemaining); ten = "$($slwL): Windows trên $("$($slwD.FriendlyName)".Trim()) · đã dùng $([math]::Round(($slwV.Size - $slwV.SizeRemaining) / 1GB)) GB" }
    } catch {}
  }
  $slwOut
}
function SLW-NoiLuu($slwBoL) {
  # noi luu tep sao luu: moi phan vung NTFS/exFAT co chu o, tru X: va o Windows dang chup
  # v2: bo phan vung nam tren chinh o dang chup; phan vung cua USB boot xep cuoi, co ghi chu, khong chon san
  $slwOut = @(); $slwUsb = @(); $slwBootN = @(DDO-OBoot); $slwNguon = -1
  try { if ("$slwBoL") { $slwNguon = [int](Get-Partition -DriveLetter "$slwBoL" -ErrorAction Stop).DiskNumber } } catch {}
  foreach ($slwV in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and "$($_.DriveLetter)" -match '[A-W]' -and "$($_.FileSystem)" -in 'NTFS', 'exFAT' })) {
    if ("$($slwV.DriveLetter)" -eq "$slwBoL" -or "$($slwV.DriveLetter):" -eq "$env:SystemDrive") { continue }
    if ($slwV.SizeRemaining -lt 4GB) { continue }
    $slwDn = -2; try { $slwDn = [int](Get-Partition -DriveLetter "$($slwV.DriveLetter)" -ErrorAction Stop).DiskNumber } catch {}
    if ($slwDn -eq $slwNguon) { continue }
    $slwLaUsb = ($slwBootN -contains $slwDn)
    $slwMuc = [pscustomobject]@{ l = "$($slwV.DriveLetter)"; trong = [long]$slwV.SizeRemaining; usb = $slwLaUsb; ten = "$($slwV.DriveLetter): $(if ($slwV.FileSystemLabel) { $slwV.FileSystemLabel } else { 'không tên' }) · còn trống $([math]::Round($slwV.SizeRemaining / 1GB)) GB$(if ($slwLaUsb) { ' · USB boot đang dùng' })" }
    if ($slwLaUsb) { $slwUsb += $slwMuc } else { $slwOut += $slwMuc }
  }
  @($slwOut) + @($slwUsb)
}
function SLW-TepWim {
  $slwOut = @()
  foreach ($slwL in [char[]](67..87)) { try { if (Test-Path -LiteralPath "$($slwL):\TMN-saoluu") { $slwOut += @(Get-ChildItem -LiteralPath "$($slwL):\TMN-saoluu" -Filter '*.wim' -File -ErrorAction Stop | Sort-Object LastWriteTime -Descending | ForEach-Object { $_.FullName }) } } catch {} }
  $slwOut
}
function SLW-ChuTrong($slwBo) { foreach ($slwC in [char[]](90..68)) { if ("$slwC" -in $slwBo) { continue }; if (-not (Test-Path -LiteralPath "$($slwC):\") -and -not (Get-Volume -DriveLetter $slwC -ErrorAction SilentlyContinue)) { return "$slwC" } }; return '' }
function SLW-Khoa([bool]$slwBat) { foreach ($slwC in @($script:slwB1, $script:slwB2, $script:slwB3, $script:slwC1, $script:slwC2, $script:slwC3, $script:slwC4, $script:slwG1, $script:slwG2)) { try { $slwC.Enabled = $slwBat } catch {} }; try { $script:slwBh.Enabled = -not $slwBat } catch {} }
function SLW-NapNoi {
  # nap o "Luu vao": giu noi tho da chon; chua chon thi lay o ngoai dau tien; chi con USB boot thi de trong cho tho tu chon
  $script:slwDangNap = $true
  try {
    $slwBoL = ''; if ($script:slwWin.Count -and $script:slwC1.SelectedIndex -ge 0) { $slwBoL = $script:slwWin[$script:slwC1.SelectedIndex].l }
    $script:slwNoi = @(SLW-NoiLuu $slwBoL); $script:slwC2.Items.Clear(); foreach ($slwX in $script:slwNoi) { [void]$script:slwC2.Items.Add($slwX.ten) }
    $slwChon = -1
    for ($slwI = 0; $slwI -lt $script:slwNoi.Count; $slwI++) { if ("$($script:slwNhoL)" -and $script:slwNoi[$slwI].l -eq "$($script:slwNhoL)") { $slwChon = $slwI; break } }
    if ($slwChon -lt 0) { for ($slwI = 0; $slwI -lt $script:slwNoi.Count; $slwI++) { if (-not $script:slwNoi[$slwI].usb) { $slwChon = $slwI; break } } }
    $script:slwC2.SelectedIndex = $slwChon
  } finally { $script:slwDangNap = $false }
}
function SLW-NapDs {
  $script:slwWin = @(SLW-OWin); $script:slwC1.Items.Clear(); foreach ($slwX in $script:slwWin) { [void]$script:slwC1.Items.Add($slwX.ten) }; if ($script:slwWin.Count) { $script:slwC1.SelectedIndex = 0 }
  SLW-NapNoi
  $script:slwTep = @(SLW-TepWim); $script:slwC3.Items.Clear(); foreach ($slwX in $script:slwTep) { [void]$script:slwC3.Items.Add($slwX) }; if ($script:slwTep.Count) { $script:slwC3.SelectedIndex = 0 }
  $script:slwO = @(DDO-DanhSach); $script:slwC4.Items.Clear(); foreach ($slwX in $script:slwO) { [void]$script:slwC4.Items.Add("Ổ $($slwX.n) · $($slwX.model) · $($slwX.gb) GB · $($slwX.kieu) · $($slwX.tt)") }
  # v2: khong chon san o dang co Windows; chi chon san o dau tien khong co Windows
  $slwChonO = -1; for ($slwI = 0; $slwI -lt $script:slwO.Count; $slwI++) { if ("$($script:slwO[$slwI].tt)" -notmatch 'WINDOWS') { $slwChonO = $slwI; break } }
  $script:slwC4.SelectedIndex = $slwChonO
}
function SLW-SaoLuu {
  if ($script:slwC1.SelectedIndex -lt 0) { $script:slwKq.Text = 'Không thấy Windows nào trên ổ trong máy để sao lưu (ổ khoá BitLocker thì không đọc được).'; return }
  if ($script:slwC2.SelectedIndex -lt 0) { $script:slwKq.Text = $(if ($script:slwNoi.Count) { 'Chưa chọn nơi lưu. Chọn ở ô "Lưu vào" (app không tự chọn USB boot).' } else { 'Chưa có nơi lưu. Cắm ổ ngoài (NTFS hoặc exFAT) còn trống rồi bấm Làm mới.' }); return }
  $slwW = $script:slwWin[$script:slwC1.SelectedIndex]; $slwN = $script:slwNoi[$script:slwC2.SelectedIndex]
  if ($slwN.trong -lt [long]($slwW.dung * 0.7)) { if ([TmnBox]::Show("Nơi lưu chỉ còn $([math]::Round($slwN.trong / 1GB)) GB, Windows đang dùng $([math]::Round($slwW.dung / 1GB)) GB. Có thể không đủ chỗ.`r`nVẫn sao lưu?", 'Sao lưu Windows', 'YesNo', 'Warning') -ne 'Yes') { return } }
  $slwMay = 'May'; try { $slwMay = ("$((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).Model)" -replace '[^A-Za-z0-9]+', '-').Trim('-') } catch {}; if (-not $slwMay) { $slwMay = 'May' }; if ($slwMay.Length -gt 40) { $slwMay = $slwMay.Substring(0, 40) }
  $slwTm = "$($slwN.l):\TMN-saoluu"; $slwTep = "$slwTm\$slwMay-$(Get-Date -Format 'yyyyMMdd-HHmm').wim"; $slwTam = "$slwTm\tam"
  try { [void](New-Item -ItemType Directory -Path $slwTam -Force -ErrorAction Stop) } catch { $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:slwKq.Text = "Không ghi được vào $($slwN.l): ($($_.Exception.Message))"; return }
  SLW-Khoa $false; $script:slwPb.Value = 0; $script:slwKq.ForeColor = [Drawing.Color]::Black; $script:slwKq.Text = 'Đang sao lưu... (bước đầu quét tệp có thể đứng ở 0% vài phút)'
  Write-AppLog "sao luu win: bat dau | $($slwW.l): $([math]::Round($slwW.dung / 1GB)) GB -> $($slwN.l): con $([math]::Round($slwN.trong / 1GB)) GB"
  try {
    $slwK = SLW-Chay (Join-Path $env:SystemRoot 'System32\dism.exe') @('/Capture-Image', "/ImageFile:`"$slwTep`"", "/CaptureDir:$($slwW.l):\", "/Name:`"$slwMay`"", '/Compress:fast', "/ScratchDir:`"$slwTam`"") 360 'Đang sao lưu'
    $slwCo = 0; try { $slwCo = (Get-Item -LiteralPath $slwTep -ErrorAction Stop).Length } catch {}
    if ($slwK.dung) { Remove-Item -LiteralPath $slwTep -Force -ErrorAction SilentlyContinue; Write-AppLog 'sao luu win: tho bam dung'; $script:slwKq.Text = 'Đã dừng. Tệp sao lưu dở đã xoá.' }
    elseif ($slwK.ma -eq 0 -and $slwCo -gt 100MB) { $script:slwPb.Value = 100; $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(0, 130, 60); $script:slwKq.Text = "XONG sau $($slwK.phut) phút. Tệp sao lưu: $slwTep ($([math]::Round($slwCo / 1GB, 1)) GB)."; Write-AppLog "sao luu win: xong | $([math]::Round($slwCo / 1GB, 1)) GB | $($slwK.phut) phut" }
    else { Remove-Item -LiteralPath $slwTep -Force -ErrorAction SilentlyContinue; $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:slwKq.Text = "SAO LƯU LỖI (mã $($slwK.ma)). Tệp dở đã xoá.`r`nChi tiết: $($slwK.ra)"; Write-AppLog "loi sao luu win: ma $($slwK.ma) | $($slwK.ra)" }
  } catch { $script:slwKq.Text = 'LỖI: ' + $_.Exception.Message; Write-AppLog "loi sao luu win: $($_.Exception.Message)" }
  finally { Remove-Item -LiteralPath $slwTam -Recurse -Force -ErrorAction SilentlyContinue; SLW-Khoa $true; SLW-NapDs }
}
function SLW-Bung {
  $slwTep = "$($script:slwC3.Text)".Trim()
  if (-not $slwTep -or -not (Test-Path -LiteralPath $slwTep)) { $script:slwKq.Text = 'Chưa chọn tệp sao lưu (.wim).'; return }
  if ($script:slwC4.SelectedIndex -lt 0) { $script:slwKq.Text = $(if ($script:slwO.Count) { 'Chưa chọn ổ đích. Ổ đang có Windows thì app không chọn sẵn, chọn ở ô "Bung vào ổ".' } else { 'Không thấy ổ trong máy để bung.' }); return }
  $slwO = $script:slwO[$script:slwC4.SelectedIndex]; $slwGpt = $script:slwG1.Checked
  $slwDT = -1; try { if ($slwTep -match '^([A-Za-z]):') { $slwDT = [int](Get-Partition -DriveLetter $Matches[1] -ErrorAction Stop).DiskNumber } } catch {}
  if ($slwDT -eq $slwO.n) { $script:slwKq.Text = 'Tệp sao lưu đang nằm trên chính ổ sẽ bị xoá. Chép tệp sang ổ khác trước.'; return }
  $slwNay = @(DDO-DanhSach) | Where-Object { $_.n -eq $slwO.n } | Select-Object -First 1
  if (-not $slwNay -or $slwNay.model -ne $slwO.model -or $slwNay.size -ne $slwO.size) { $script:slwKq.Text = 'Danh sách ổ đã đổi (vừa cắm/rút ổ?). Chưa xoá gì. Bấm Làm mới.'; SLW-NapDs; return }
  if ([TmnBox]::Show("Bung Windows vào Ổ $($slwO.n) · $($slwO.model) · $($slwO.gb) GB ($($slwO.tt)).`r`nTOÀN BỘ dữ liệu trên ổ này sẽ MẤT. Tiếp tục?", 'Bung lại Windows', 'YesNo', 'Warning') -ne 'Yes') { return }
  if ([TmnBox]::Show("Hỏi lại lần cuối: XOÁ SẠCH Ổ $($slwO.n) ($($slwO.model), $($slwO.gb) GB) rồi bung Windows từ`r`n$slwTep ?", 'Bung lại Windows', 'YesNo', 'Warning') -ne 'Yes') { return }
  $slwLW = SLW-ChuTrong @(); $slwLS = $(if ($slwGpt) { SLW-ChuTrong @($slwLW) } else { $slwLW })
  if (-not $slwLW -or -not $slwLS) { $script:slwKq.Text = 'Hết chữ ổ trống để gán. Rút bớt ổ ngoài rồi thử lại.'; return }
  SLW-Khoa $false; $script:slwPb.Value = 0; $script:slwKq.ForeColor = [Drawing.Color]::Black; $script:slwKq.Text = 'Đang chia lại ổ...'
  Write-AppLog "bung win: bat dau | o $($slwO.n) $($slwO.model) $($slwO.gb) GB | $(if ($slwGpt) { 'GPT/UEFI' } else { 'MBR/Legacy' }) | tep $([IO.Path]::GetFileName($slwTep))"
  try {
    $slwL = @("select disk $($slwO.n)", 'clean')
    if ($slwGpt) { $slwL += @('convert gpt', 'create partition efi size=300', 'format quick fs=fat32 label="System"', "assign letter=$slwLS", 'create partition msr size=16', 'create partition primary', 'format quick fs=ntfs label="Windows"', "assign letter=$slwLW") }
    else { $slwL += @('convert mbr', 'create partition primary', 'format quick fs=ntfs label="Windows"', 'active', "assign letter=$slwLW") }
    $slwL += 'exit'; $slwS = Join-Path $env:TEMP 'tmn-slw-dp.txt'; Set-Content -LiteralPath $slwS -Value $slwL -Encoding ASCII
    $slwK = SLW-Chay (Join-Path $env:SystemRoot 'System32\diskpart.exe') @('/s', "`"$slwS`"") 10 'Đang chia ổ'; Remove-Item -LiteralPath $slwS -Force -ErrorAction SilentlyContinue
    if ($slwK.ma -ne 0 -or -not (Test-Path -LiteralPath "$($slwLW):\")) { $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:slwKq.Text = "Ổ CỨNG LỖI hoặc không chia được ổ (mã $($slwK.ma)). Chưa bung gì.`r`nChi tiết: $($slwK.ra)"; Write-AppLog "loi bung win: chia o ma $($slwK.ma) | $($slwK.ra)"; return }
    $slwK = SLW-Chay (Join-Path $env:SystemRoot 'System32\dism.exe') @('/Apply-Image', "/ImageFile:`"$slwTep`"", '/Index:1', "/ApplyDir:$($slwLW):\") 360 'Đang bung Windows'
    if ($slwK.dung) { $script:slwKq.Text = 'Đã dừng giữa chừng. Ổ đích đang dở, phải bung lại hoặc cài lại.'; Write-AppLog 'bung win: tho bam dung giua chung'; return }
    if ($slwK.ma -ne 0 -or -not (Test-Path -LiteralPath "$($slwLW):\Windows\System32\config\SYSTEM")) { $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:slwKq.Text = "BUNG LỖI (mã $($slwK.ma)). Ổ đích đang dở.`r`nChi tiết: $($slwK.ra)"; Write-AppLog "loi bung win: bung ma $($slwK.ma) | $($slwK.ra)"; return }
    $script:slwKq.Text = 'Đang ghi phần khởi động...'
    if (-not $slwGpt) { $slwBs = Join-Path $env:SystemRoot 'System32\bootsect.exe'; if (Test-Path -LiteralPath $slwBs) { [void](SLW-Chay $slwBs @('/nt60', "$($slwLW):", '/mbr') 3 'Đang ghi khởi động') } }
    $slwKb = SLW-Chay (Join-Path $env:SystemRoot 'System32\bcdboot.exe') @("$($slwLW):\Windows", '/s', "$($slwLS):", '/f', $(if ($slwGpt) { 'UEFI' } else { 'BIOS' })) 5 'Đang ghi khởi động'
    if ($slwKb.ma -ne 0) { $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:slwKq.Text = "Đã bung Windows nhưng GHI KHỞI ĐỘNG LỖI (mã $($slwKb.ma)). Máy có thể chưa tự vào Windows.`r`nChi tiết: $($slwKb.ra)"; Write-AppLog "loi bung win: bcdboot ma $($slwKb.ma) | $($slwKb.ra)"; return }
    $script:slwPb.Value = 100; $script:slwKq.ForeColor = [Drawing.Color]::FromArgb(0, 130, 60); $script:slwKq.Text = "XONG sau $($slwK.phut) phút. Windows đã bung vào Ổ $($slwO.n) ($(if ($slwGpt) { 'UEFI' } else { 'Legacy' })). Tắt máy, rút USB rồi bật lại để vào Windows."
    Write-AppLog "bung win: xong | $($slwK.phut) phut | $(if ($slwGpt) { 'UEFI' } else { 'Legacy' })"
  } catch { $script:slwKq.Text = 'LỖI: ' + $_.Exception.Message; Write-AppLog "loi bung win: $($_.Exception.Message)" }
  finally { SLW-Khoa $true; SLW-NapDs }
}
function SLW-Mo {
  $script:slwNhoL = ''; $script:slwDangNap = $false
  if (-not (Get-Command DDO-DanhSach -ErrorAction SilentlyContinue)) { Msg 'Thiếu tệp Định dạng ổ cứng (45). Cập nhật app rồi mở lại.'; return }
  $script:slwF = New-Object Windows.Forms.Form; $script:slwF.Text = 'Sao lưu / Bung lại Windows'; $script:slwF.StartPosition = 'CenterParent'; $script:slwF.FormBorderStyle = 'FixedDialog'; $script:slwF.MaximizeBox = $false; $script:slwF.MinimizeBox = $false
  $script:slwF.Font = New-Object Drawing.Font('Segoe UI', 10); $script:slwF.AutoScaleMode = 'Dpi'; $script:slwF.ClientSize = New-Object Drawing.Size(760, 560); $script:slwF.BackColor = [Drawing.Color]::White
  $slwLb = { param($t, $x, $y, $w, $dam) $l = New-Object Windows.Forms.Label; $l.Text = $t; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, 24); if ($dam) { $l.Font = New-Object Drawing.Font('Segoe UI', 11, [Drawing.FontStyle]::Bold) }; $script:slwF.Controls.Add($l) }
  $slwCb = { param($x, $y, $w) $c = New-Object Windows.Forms.ComboBox; $c.DropDownStyle = 'DropDownList'; $c.Location = New-Object Drawing.Point($x, $y); $c.Size = New-Object Drawing.Size($w, 28); $script:slwF.Controls.Add($c); $c }
  $slwBt = { param($t, $x, $y, $w) $b = New-Object Windows.Forms.Button; $b.Text = $t; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, 34); $script:slwF.Controls.Add($b); $b }
  & $slwLb '1. SAO LƯU Windows đang có trong máy thành 1 tệp' 16 12 728 $true
  & $slwLb 'Windows cần sao lưu:' 16 44 170 $false; $script:slwC1 = & $slwCb 190 42 554
  & $slwLb 'Lưu vào:' 16 78 170 $false; $script:slwC2 = & $slwCb 190 76 554
  $script:slwB1 = & $slwBt 'Sao lưu' 190 112 150
  & $slwLb '2. BUNG LẠI Windows từ tệp sao lưu (XOÁ SẠCH ổ đích)' 16 168 728 $true
  & $slwLb 'Tệp sao lưu (.wim):' 16 200 170 $false; $script:slwC3 = & $slwCb 190 198 434; $script:slwC3.DropDownStyle = 'DropDown'; $script:slwB3 = & $slwBt 'Chọn tệp...' 634 196 110
  & $slwLb 'Bung vào ổ:' 16 234 170 $false; $script:slwC4 = & $slwCb 190 232 554
  $script:slwG1 = New-Object Windows.Forms.RadioButton; $script:slwG1.Text = 'UEFI (GPT) - máy đời mới'; $script:slwG1.Location = New-Object Drawing.Point(190, 266); $script:slwG1.Size = New-Object Drawing.Size(250, 26)
  $script:slwG2 = New-Object Windows.Forms.RadioButton; $script:slwG2.Text = 'Legacy (MBR) - máy đời cũ'; $script:slwG2.Location = New-Object Drawing.Point(450, 266); $script:slwG2.Size = New-Object Drawing.Size(280, 26)
  if (DDO-Uefi) { $script:slwG1.Checked = $true } else { $script:slwG2.Checked = $true }; $script:slwF.Controls.AddRange(@($script:slwG1, $script:slwG2))
  $script:slwB2 = & $slwBt 'Bung lại (xoá sạch ổ đích)' 190 300 250
  $script:slwPb = New-Object Windows.Forms.ProgressBar; $script:slwPb.Location = New-Object Drawing.Point(16, 356); $script:slwPb.Size = New-Object Drawing.Size(728, 22); $script:slwF.Controls.Add($script:slwPb)
  $script:slwKq = New-Object Windows.Forms.Label; $script:slwKq.Location = New-Object Drawing.Point(16, 388); $script:slwKq.Size = New-Object Drawing.Size(728, 118); $script:slwKq.Text = 'Sao lưu 1 lần cho mỗi dòng máy hay bán, lần sau bung lại là xong. Ổ khoá BitLocker không sao lưu được ở đây.'; $script:slwF.Controls.Add($script:slwKq)
  $script:slwBh = & $slwBt 'Dừng' 16 514 110; $script:slwBh.Enabled = $false; $slwBm = & $slwBt 'Làm mới' 136 514 110; $slwBd = & $slwBt 'Đóng' 634 514 110
  $script:slwBh.Add_Click({ if ([TmnBox]::Show('Dừng việc đang chạy? Bung lại mà dừng giữa chừng thì ổ đích sẽ dở.', 'Dừng', 'YesNo', 'Warning') -eq 'Yes') { $script:slwDung = $true } })
  $slwBm.Add_Click({ try { SLW-NapDs } catch {} }); $slwBd.Add_Click({ if ($script:slwBh.Enabled) { return }; $script:slwF.Close() })
  $script:slwF.Add_FormClosing({ param($s, $e) if ($script:slwBh.Enabled) { $e.Cancel = $true } })
  $script:slwC1.Add_SelectedIndexChanged({ try { if (-not $script:slwDangNap) { SLW-NapNoi } } catch {} })
  $script:slwC2.Add_SelectedIndexChanged({ try { if (-not $script:slwDangNap -and $script:slwC2.SelectedIndex -ge 0) { $script:slwNhoL = $script:slwNoi[$script:slwC2.SelectedIndex].l } } catch {} })
  $script:slwB1.Add_Click({ try { SLW-SaoLuu } catch { Write-AppLog "loi sao luu win: $($_.Exception.Message)" } })
  $script:slwB2.Add_Click({ try { SLW-Bung } catch { Write-AppLog "loi bung win: $($_.Exception.Message)" } })
  $script:slwB3.Add_Click({ try { $slwOd = New-Object Windows.Forms.OpenFileDialog; $slwOd.Filter = 'Tệp sao lưu Windows (*.wim)|*.wim'; if ($slwOd.ShowDialog($script:slwF) -eq 'OK') { $script:slwC3.Text = $slwOd.FileName } } catch { $script:slwKq.Text = 'Không mở được hộp chọn tệp. Gõ thẳng đường dẫn tệp vào ô.' } })
  try { SLW-NapDs } catch { $script:slwKq.Text = 'Lỗi đọc danh sách ổ: ' + $_.Exception.Message }
  try { [void]$script:slwF.ShowDialog($form) } finally { $script:slwF.Dispose() }
}
if ($script:InPE) {
  try {
    # sep 15/12 11:38: khong them nut len hang tren -> dua vao menu Tien ich; app khong co menu do thi moi dung nut
    $bSaoLuuWin = $null; try { $tmnMenuTi = $null; if ($miB -is [Windows.Forms.ToolStripItem] -and $miB.Owner -is [Windows.Forms.ContextMenuStrip]) { $tmnMenuTi = $miB.Owner }; if ($tmnMenuTi) { $bSaoLuuWin = $tmnMenuTi.Items.Add('Sao lưu / Bung lại Windows') } } catch { $bSaoLuuWin = $null }
    if (-not $bSaoLuuWin) { $bSaoLuuWin = Btn 'Sao lưu / Bung Win' 160; $bar.Controls.Add($bSaoLuuWin) }
    $bSaoLuuWin.Add_Click({ try { SLW-Mo } catch { Write-AppLog "loi sao luu win: mo man: $($_.Exception.Message)"; Msg 'Chưa mở được màn Sao lưu / Bung lại Windows.' } })
  } catch { try { Write-AppLog "loi sao luu win: them nut: $($_.Exception.Message)" } catch {} }
}
