# tools\TmnSafeInstallUI.ps1 - GIAO DIEN MOI cho man "Cài Windows - chọn ổ" (sep 15/12 08:43 + ban ve nen sang 08:54).
# Chi la giao dien + buoc sao luu du lieu cu TRUOC khi xoa. Phan cai (file tra loi, si-run, Setup) giu nguyen trong TmnSafeInstall.ps1.
# SI-ChonMoi tra ve dung kieu man cu tra: $null (dong) | 'manual' | @{ disk; index; cGB; nParts; keepDrv }.
# Loi bat ky trong tep nay -> TmnSafeInstall quay ve man cu. Khong ghi serial vao nhat ky.
function global:SIM-Z($simV) { [int]($simV * $script:simK) }
function global:SIM-Mau($simR, $simG, $simB) { [Drawing.Color]::FromArgb($simR, $simG, $simB) }
function global:SIM-Co([long]$simB) { if ($simB -ge 1GB) { '{0:N1} GB' -f ($simB / 1GB) } else { '{0:N0} MB' -f ($simB / 1MB) } }
function global:SIM-Log($simM) { try { $simD = Join-Path (SI-TmnDir) 'logs'; New-Item -ItemType Directory -Force $simD | Out-Null; Add-Content (Join-Path $simD ('cai-win-chon-' + (Get-Date).ToString('MMdd') + '.txt')) ("{0:HH:mm:ss} {1}" -f (Get-Date), $simM) -Encoding UTF8 } catch {} }
function global:SIM-PhanVung([int]$simN) {
  $simKq = New-Object System.Collections.ArrayList
  foreach ($simP in @(Get-Partition -DiskNumber $simN -ErrorAction SilentlyContinue | Sort-Object Offset)) {
    $simV = $null; try { $simV = $simP | Get-Volume -ErrorAction Stop } catch {}
    $simT = "$($simP.Type)"; $simTen = ''; $simHt = $false
    if ($simT -eq 'System') { $simTen = 'EFI'; $simHt = $true } elseif ($simT -eq 'Reserved') { $simTen = 'MSR'; $simHt = $true } elseif ($simT -eq 'Recovery') { $simTen = 'Phục hồi'; $simHt = $true }
    $simL = ''; if ($simP.DriveLetter -and "$($simP.DriveLetter)" -match '[A-Za-z]') { $simL = "$($simP.DriveLetter)".ToUpper() }
    $simFs = ''; $simDung = -1; $simNh = ''
    if ($simV) { $simFs = "$($simV.FileSystem)"; $simNh = "$($simV.FileSystemLabel)"; if ($simV.Size) { $simDung = [long]($simV.Size - $simV.SizeRemaining) } }
    if (-not $simTen) { $simTen = $(if ($simL) { ("$($simL): $simNh").Trim() } elseif ($simNh) { $simNh } elseif (-not $simFs -and $simP.Size -gt 1GB) { 'Mã hoá / không đọc được' } else { 'Phân vùng' }) }
    [void]$simKq.Add(@{ ten = $simTen; size = [long]$simP.Size; dung = $simDung; fs = $simFs; ht = $simHt; chu = $simL; moi = $false })
  }
  , $simKq
}
function global:SIM-SauCai([long]$simGb, [bool]$simUefi, [int]$simSo, [int]$simC) {
  $simKq = New-Object System.Collections.ArrayList
  if ($simUefi) { [void]$simKq.Add(@{ ten = 'EFI'; size = [long]260MB; dung = -1; fs = 'FAT32'; ht = $true; moi = $false }); [void]$simKq.Add(@{ ten = 'MSR'; size = [long]16MB; dung = -1; fs = ''; ht = $true; moi = $false }) }
  else { [void]$simKq.Add(@{ ten = 'Hệ thống'; size = [long]500MB; dung = -1; fs = 'NTFS'; ht = $true; moi = $false }) }
  $simTong = [long]$simGb * 1GB
  if ($simSo -le 1 -or $simC -le 0) { [void]$simKq.Add(@{ ten = 'C: Windows'; size = $simTong; dung = -1; fs = 'NTFS'; ht = $false; moi = $true }) }
  else {
    $simCb = [long]$simC * 1GB; $simCon = [math]::Max([long]1GB, $simTong - $simCb)
    [void]$simKq.Add(@{ ten = 'C: Windows'; size = $simCb; dung = -1; fs = 'NTFS'; ht = $false; moi = $true })
    if ($simSo -ge 3) { [void]$simKq.Add(@{ ten = 'D: Du lieu'; size = [long]($simCon / 2); dung = -1; fs = 'NTFS'; ht = $false; moi = $true }); [void]$simKq.Add(@{ ten = 'E: Du lieu 2'; size = [long]($simCon / 2); dung = -1; fs = 'NTFS'; ht = $false; moi = $true }) }
    else { [void]$simKq.Add(@{ ten = 'D: Du lieu'; size = $simCon; dung = -1; fs = 'NTFS'; ht = $false; moi = $true }) }
  }
  , $simKq
}
function global:SIM-VeO($simG, $simPn, $simPv, [bool]$simXoa) {
  $simW = $simPn.ClientSize.Width - 1; $simH = $simPn.ClientSize.Height - 1
  $simVien = New-Object Drawing.Pen((SIM-Mau 200 205 213)); $simDam = New-Object Drawing.Pen($(if ($simXoa) { SIM-Mau 192 57 43 } else { SIM-Mau 31 95 191 }), 2)
  $simCh = New-Object Drawing.SolidBrush((SIM-Mau 27 31 36)); $simMo = New-Object Drawing.SolidBrush((SIM-Mau 106 114 125))
  $simSf = New-Object Drawing.StringFormat; $simSf.FormatFlags = 'NoWrap'; $simSf.Trimming = 'EllipsisCharacter'
  try {
    $simSo = @($simPv).Count
    if (-not $simSo) { $simG.DrawRectangle($simVien, 0, 0, $simW, $simH); $simG.DrawString('Ổ trống, chưa có phân vùng', $script:simFn, $simMo, 10, [int]($simH / 2 - 9)); return }
    $simToi = [math]::Min((SIM-Z 52), [int]($simW / $simSo)); $simDu = $simW - $simToi * $simSo; $simTong = 0.0; foreach ($simP in $simPv) { $simTong += [double]$simP.size }
    $simX = 0; $simDem = 0
    foreach ($simP in $simPv) {
      $simDem++; $simPw = $simToi + [int]($simDu * ([double]$simP.size / [math]::Max(1.0, $simTong))); if ($simDem -eq $simSo) { $simPw = $simW - $simX }
      $simNen = New-Object Drawing.SolidBrush($(if ($simP.ht) { SIM-Mau 232 235 240 } else { SIM-Mau 240 243 247 })); $simG.FillRectangle($simNen, $simX, 0, $simPw, $simH); $simNen.Dispose()
      if ($simP.dung -gt 0 -and $simP.size -gt 0) { $simBd = New-Object Drawing.SolidBrush((SIM-Mau 200 211 228)); $simG.FillRectangle($simBd, $simX, 0, [int]($simPw * [math]::Min(1.0, [double]$simP.dung / [double]$simP.size)), $simH); $simBd.Dispose() }
      $simG.DrawRectangle($simVien, $simX, 0, $simPw, $simH)
      if (($simXoa -and -not $simP.ht) -or $simP.moi) { $simG.DrawRectangle($simDam, $simX + 1, 1, $simPw - 2, $simH - 2) }
      $simR = New-Object Drawing.RectangleF(($simX + 6), 5, ($simPw - 8), ($simH / 2 - 4)); $simG.DrawString($simP.ten, $script:simFb, $simCh, $simR, $simSf)
      $simR = New-Object Drawing.RectangleF(($simX + 6), ($simH / 2 + 1), ($simPw - 8), ($simH / 2 - 4))
      $simG.DrawString(("$(if ($simP.fs) { "$($simP.fs) · " } else { '' })$(SIM-Co $simP.size)$(if ($simP.dung -ge 0 -and -not $simP.ht) { " · dùng $(SIM-Co $simP.dung)" } else { '' })"), $script:simFn, $simMo, $simR, $simSf)
      $simX += $simPw
    }
  } finally { $simVien.Dispose(); $simDam.Dispose(); $simCh.Dispose(); $simMo.Dispose(); $simSf.Dispose() }
}
function global:SIM-DuLieu([int]$simN) {
  # thu muc nguoi dung tren Windows cua o $simN: Desktop, Documents, Downloads, Pictures cua tung tai khoan
  $simKq = @{ goc = ''; muc = (New-Object System.Collections.ArrayList); khoa = $false }
  foreach ($simP in @(Get-Partition -DiskNumber $simN -ErrorAction SilentlyContinue)) {
    $simL = "$($simP.DriveLetter)"
    if ($simL -match '[A-Za-z]' -and (Test-Path -LiteralPath "$($simL):\Windows\System32\config\SYSTEM")) { $simKq.goc = "$($simL):\"; break }
    if ($simP.Size -gt 20GB) { $simV = $null; try { $simV = $simP | Get-Volume -ErrorAction Stop } catch {}; if ($simV -and -not "$($simV.FileSystem)") { $simKq.khoa = $true } }
  }
  if (-not $simKq.goc) { return $simKq }
  foreach ($simU in @(Get-ChildItem -LiteralPath (Join-Path $simKq.goc 'Users') -Directory -Force -ErrorAction SilentlyContinue)) {
    if ($simU.Name -in 'Public', 'Default', 'Default User', 'All Users', 'defaultuser0', 'WDAGUtilityAccount') { continue }
    foreach ($simT in 'Desktop', 'Documents', 'Downloads', 'Pictures') { $simD = Join-Path $simU.FullName $simT; if (Test-Path -LiteralPath $simD) { [void]$simKq.muc.Add(@{ nguon = $simD; ten = (Join-Path $simU.Name $simT) }) } }
  }
  $simKq
}
function global:SIM-Robo($simTs, [int]$simGiay, $simNhan, [string]$simChu) {
  # chay robocopy an, tra ve @{ma; ra}; $simNhan: Label de bao tien do (co the $null)
  $simR = Join-Path $env:TEMP 'tmn-sim-robo.txt'; Remove-Item -LiteralPath $simR -Force -ErrorAction SilentlyContinue
  $simPr = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\robocopy.exe') -ArgumentList $simTs -WindowStyle Hidden -PassThru -RedirectStandardOutput $simR
  $null = $simPr.Handle; $simT0 = Get-Date
  while (-not $simPr.HasExited) {
    [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200
    $simEl = [int]((Get-Date) - $simT0).TotalSeconds; if ($simNhan) { $simNhan.Text = "$simChu ($simEl giây)" }
    if ($script:simDung -or $simEl -gt $simGiay) { try { $simPr.Kill() } catch {}; return @{ ma = 999; ra = '' } }
  }
  try { $simPr.WaitForExit() } catch {}
  $simRa = ''; try { $simRa = (Get-Content -LiteralPath $simR -ErrorAction Stop) -join "`n" } catch {}
  Remove-Item -LiteralPath $simR -Force -ErrorAction SilentlyContinue
  @{ ma = [int]$simPr.ExitCode; ra = $simRa }
}
function global:SIM-TinhCo($simMuc, $simNhan) {
  [long]$simTong = 0; $simDem = 0
  foreach ($simM in $simMuc) {
    $simDem++; $simK2 = SIM-Robo @("`"$($simM.nguon)`"", "`"$env:TEMP\tmn-sim-khong-co`"", '/L', '/E', '/R:0', '/W:0', '/XJ', '/NJH', '/BYTES', '/NFL', '/NDL', '/NC') 90 $simNhan "Đang tính dung lượng $simDem/$(@($simMuc).Count)"
    if ($simK2.ra -match '(?m)^\s*Bytes\s*:\s*(\d+)') { $simM.size = [long]$Matches[1]; $simTong += $simM.size } else { $simM.size = [long]0 }
  }
  $simTong
}
function global:SIM-NoiLuu([int]$simN, [long]$simCan) {
  $simKq = New-Object System.Collections.ArrayList
  foreach ($simV in @(Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.DriveLetter -and "$($_.DriveLetter)" -match '[A-Za-z]' -and "$($_.DriveLetter)" -ne 'X' -and "$($_.FileSystem)" -in 'NTFS', 'exFAT' })) {
    $simPp = $null; try { $simPp = $simV | Get-Partition -ErrorAction Stop } catch {}; if (-not $simPp -or $simPp.DiskNumber -eq $simN) { continue }
    if ([long]$simV.SizeRemaining -lt ($simCan + 1GB)) { continue }
    # v2: bo o RAM (tat may la mat); o USB/o ngoai xep truoc, nhieu cho trong xep truoc
    $simDk = $null; try { $simDk = Get-Disk -Number $simPp.DiskNumber -ErrorAction Stop } catch {}
    if (-not $simDk -or "$($simDk.FriendlyName) $($simDk.Model) $($simV.FileSystemLabel)" -match 'Ram ?disk|ImDisk|Arsenal|Virtual Disk' -or "$($simDk.BusType)" -in 'File Backed Virtual', 'Virtual', 'RAM Disk') { continue }
    [void]$simKq.Add(@{ chu = "$($simV.DriveLetter)".ToUpper(); trong = [long]$simV.SizeRemaining; chuoi = "$("$($simV.DriveLetter)".ToUpper()): $($simV.FileSystemLabel) · còn trống $(SIM-Co ([long]$simV.SizeRemaining))" })
  }
  $simXep = New-Object System.Collections.ArrayList; foreach ($simM in @($simKq | Sort-Object { -[double]$_.trong })) { [void]$simXep.Add($simM) }
  , $simXep
}
function global:SIM-SaoLuu($simMuc, [string]$simChu, $simNhan) {
  # chep du lieu cu sang <chu>:\TMN-saoluu-du-lieu\<may>-<gio>\...; tra ve @{ok; dich; loi}
  $simMay = ("$((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Model)" -replace '[^A-Za-z0-9 _-]', '').Trim(); if (-not $simMay) { $simMay = 'may' }
  $simDich = "$($simChu):\TMN-saoluu-du-lieu\$simMay-$((Get-Date).ToString('yyyyMMdd-HHmm'))"; $simLoi = 0; $simDem = 0
  SIM-Log "sao luu du lieu: bat dau | $(@($simMuc).Count) thu muc | sang o $simChu"
  foreach ($simM in $simMuc) {
    $simDem++; if ($script:simDung) { break }
    $simK2 = SIM-Robo @("`"$($simM.nguon)`"", "`"$(Join-Path $simDich $simM.ten)`"", '/E', '/R:0', '/W:0', '/XJ', '/NP', '/NFL', '/NDL', '/NJH', '/COPY:DAT', '/DCOPY:T') 14400 $simNhan "Đang sao lưu $simDem/$(@($simMuc).Count): $($simM.ten)"
    if ($simK2.ma -ge 8) { $simLoi++; SIM-Log "loi sao luu du lieu: $($simM.ten) robocopy ma $($simK2.ma)" }
  }
  SIM-Log "sao luu du lieu: xong | loi $simLoi | dung $([bool]$script:simDung)"
  @{ ok = (-not $simLoi -and -not $script:simDung); dich = $simDich; loi = $simLoi }
}
function global:SIM-CapNhat {
  # ve lai 2 so do + dong tom tat theo lua chon hien tai
  $simCoO = ($script:simLv.SelectedIndices.Count -eq 1); foreach ($simRx1 in $script:simR1, $script:simR2, $script:simR3) { if ($simRx1) { $simRx1.Enabled = $simCoO } }   # 18/12: chua chon o thi khoa o Chia o (truoc hien san '2 o / 120 GB' du chua chon gi)
  $script:simNc.Enabled = ($simCoO -and -not $script:simR1.Checked); $script:simTb.Enabled = $script:simNc.Enabled
  $script:simGo.Enabled = ($script:simLv.SelectedIndices.Count -eq 1)
  if ($script:simLv.SelectedIndices.Count -eq 1) {
    $simD = $script:simDs[$script:simLv.SelectedIndices[0]]; $simSo = $(if ($script:simR3.Checked) { 3 } elseif ($script:simR2.Checked) { 2 } else { 1 })
    $script:simSau = SIM-SauCai ([long]$simD.gb) $script:simUefi $simSo ([int]$script:simNc.Value)
    $script:simTom.Text = "Sẽ xoá toàn bộ Ổ $($simD.n) ($($simD.model), $($simD.gb) GB) · $(if ($simSo -eq 3) { "C $([int]$script:simNc.Value) GB + D + E" } elseif ($simSo -eq 2) { "C $([int]$script:simNc.Value) GB + D" } else { '1 ổ C' })$(if ($script:simCbS.Checked) { ' · sao lưu dữ liệu trước' } else { '' })"
  } else { $script:simSau = New-Object System.Collections.ArrayList; $script:simTom.Text = 'Chọn một ổ ở bảng trên.' }
  $script:simPa.Invalidate(); $script:simPb.Invalidate()
}
function global:SIM-ChonO {
  if ($script:simLv.SelectedIndices.Count -ne 1) { $script:simNay = New-Object System.Collections.ArrayList; SIM-CapNhat; return }
  $simD = $script:simDs[$script:simLv.SelectedIndices[0]]
  try { $script:simNay = SIM-PhanVung ([int]$simD.n) } catch { $script:simNay = New-Object System.Collections.ArrayList }
  $simGy = SI-SuggestC $simD.gb
  $script:simNap = $true
  try {
    $simMax = [math]::Max(40, [int]$simD.gb - 20); $script:simNc.Maximum = $simMax; $script:simTb.Maximum = $simMax
    if ($simGy) { if ($simD.gb -ge 880) { $script:simR3.Checked = $true } else { $script:simR2.Checked = $true }; $script:simNc.Value = [math]::Min($simMax, $simGy); $script:simTb.Value = [int]$script:simNc.Value }
    else { $script:simR1.Checked = $true; $script:simNc.Value = [math]::Min($simMax, 40); $script:simTb.Value = [int]$script:simNc.Value }
  } finally { $script:simNap = $false }
  # du lieu cu
  $script:simCbS.Checked = $false; $script:simCs.Items.Clear(); $script:simCs.Enabled = $false; $script:simDl = $null
  try { $script:simDl = SIM-DuLieu ([int]$simD.n) } catch {}
  if ($script:simDl -and $script:simDl.goc -and @($script:simDl.muc).Count) { $script:simCbS.Enabled = $true; $script:simLs.Text = "Ổ này có Windows ($($script:simDl.goc)). Tick để chép Desktop, Documents, Downloads, Ảnh của $(@($script:simDl.muc | ForEach-Object { Split-Path $_.ten -Parent } | Select-Object -Unique).Count) tài khoản sang ổ khác trước khi xoá." }
  elseif ($script:simDl -and $script:simDl.khoa) { $script:simCbS.Enabled = $false; $script:simLs.Text = 'Ổ có phân vùng mã hoá (BitLocker) hoặc không đọc được: app không sao lưu được. Cần chủ máy mở khoá trong Windows trước.' }
  else { $script:simCbS.Enabled = $false; $script:simLs.Text = 'Không thấy Windows cũ trên ổ này nên không có gì để sao lưu tự động.' }
  SIM-CapNhat
}
function global:SIM-TickSaoLuu {
  if (-not $script:simCbS.Checked) { $script:simCs.Items.Clear(); $script:simCs.Enabled = $false; SIM-CapNhat; return }
  if ($script:simLv.SelectedIndices.Count -ne 1 -or -not $script:simDl) { $script:simCbS.Checked = $false; return }
  $simD = $script:simDs[$script:simLv.SelectedIndices[0]]; $script:simF.Enabled = $false
  try { $script:simCan = SIM-TinhCo $script:simDl.muc $script:simLs } finally { $script:simF.Enabled = $true }
  $script:simNl = SIM-NoiLuu ([int]$simD.n) $script:simCan
  $script:simCs.Items.Clear(); foreach ($simX in $script:simNl) { [void]$script:simCs.Items.Add($simX.chuoi) }
  if (@($script:simNl).Count) { $script:simCs.Enabled = $true; $script:simCs.SelectedIndex = 0; $script:simLs.Text = "Dữ liệu cần sao lưu: $(SIM-Co $script:simCan). Chọn nơi lưu bên dưới. Chép xong mới xoá ổ." }
  else { $script:simCbS.Checked = $false; $script:simLs.Text = "Dữ liệu cần sao lưu: $(SIM-Co $script:simCan), nhưng không có ổ nào khác đủ chỗ (NTFS/exFAT). Cắm thêm ổ ngoài rồi tick lại." }
  SIM-CapNhat
}
function global:SIM-Nhan([string]$simT, $simX, $simY, $simW, $simH, [bool]$simNho) {
  $simL = New-Object Windows.Forms.Label; $simL.Text = $simT; $simL.AutoSize = $false; $simL.Bounds = New-Object Drawing.Rectangle((SIM-Z $simX), (SIM-Z $simY), (SIM-Z $simW), (SIM-Z $simH))
  if ($simNho) { $simL.ForeColor = SIM-Mau 106 114 125 }; $script:simF.Controls.Add($simL); $simL
}
function global:SI-ChonMoi($simIso, [string]$simDrv, [bool]$simUefiVao, [double]$simKVao) {
  $simMan = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
  $script:simK = [math]::Min([math]::Min([double]$simKVao, ($simMan.Width - 24) / 820.0), ($simMan.Height - 60) / 590.0); if ($script:simK -lt 0.8) { $script:simK = 0.8 }
  $script:simUefi = $simUefiVao; $script:simKq = $null; $script:simDung = $false; $script:simNap = $false; $script:simDl = $null; $script:simCan = [long]0
  $script:simNay = New-Object System.Collections.ArrayList; $script:simSau = New-Object System.Collections.ArrayList; $script:simDs = @()
  $script:simFn = New-Object Drawing.Font('Segoe UI', [float](9 * $script:simK)); $script:simFb = New-Object Drawing.Font('Segoe UI', [float](9 * $script:simK), [Drawing.FontStyle]::Bold)
  $script:simF = New-Object Windows.Forms.Form; $script:simF.Text = 'TMN · Cài Windows'; $script:simF.FormBorderStyle = 'FixedDialog'; $script:simF.StartPosition = 'CenterScreen'; $script:simF.MaximizeBox = $false; $script:simF.MinimizeBox = $false
  $script:simF.BackColor = [Drawing.Color]::White; $script:simF.ForeColor = SIM-Mau 27 31 36; $script:simF.Font = $script:simFn; $script:simF.ClientSize = New-Object Drawing.Size((SIM-Z 820), (SIM-Z 590))
  $simH1 = SIM-Nhan "Cài $($simIso.BaseName -replace '_', ' ') · máy khởi động kiểu $(if ($simUefiVao) { 'UEFI' } else { 'Legacy' }) · ổ USB boot đã được ẩn" 16 10 788 22 $false; $simH1.Font = $script:simFb
  $script:simLv = New-Object Windows.Forms.ListView; $script:simLv.View = 'Details'; $script:simLv.FullRowSelect = $true; $script:simLv.MultiSelect = $false; $script:simLv.HideSelection = $false; $script:simLv.BorderStyle = 'FixedSingle'; $script:simLv.HeaderStyle = 'Nonclickable'
  $script:simLv.Bounds = New-Object Drawing.Rectangle((SIM-Z 16), (SIM-Z 38), (SIM-Z 788), (SIM-Z 96)); $script:simF.Controls.Add($script:simLv)
  foreach ($simC in @(@('Ổ', 44), @('Tên ổ', 300), @('Dung lượng', 100), @('Loại', 100), @('Đang có', 236))) { [void]$script:simLv.Columns.Add($simC[0], (SIM-Z $simC[1])) }
  $script:simCbU = New-Object Windows.Forms.CheckBox; $script:simCbU.Text = 'Hiện cả ổ USB gắn ngoài'; $script:simCbU.AutoSize = $true; $script:simCbU.Location = New-Object Drawing.Point((SIM-Z 16), (SIM-Z 138)); $script:simCbU.ForeColor = SIM-Mau 106 114 125; $script:simF.Controls.Add($script:simCbU)
  [void](SIM-Nhan 'HIỆN TẠI (viền đỏ = sẽ bị xoá)' 16 164 500 16 $true)
  $script:simPa = New-Object Windows.Forms.Panel; $script:simPa.Bounds = New-Object Drawing.Rectangle((SIM-Z 16), (SIM-Z 182), (SIM-Z 788), (SIM-Z 50)); $script:simF.Controls.Add($script:simPa)
  [void](SIM-Nhan 'SAU KHI CÀI' 16 238 500 16 $true)
  $script:simPb = New-Object Windows.Forms.Panel; $script:simPb.Bounds = New-Object Drawing.Rectangle((SIM-Z 16), (SIM-Z 256), (SIM-Z 788), (SIM-Z 50)); $script:simF.Controls.Add($script:simPb)
  $script:simPa.Add_Paint({ param($simS, $simE) try { SIM-VeO $simE.Graphics $script:simPa $script:simNay $true } catch {} })
  $script:simPb.Add_Paint({ param($simS, $simE) try { SIM-VeO $simE.Graphics $script:simPb $script:simSau $false } catch {} })
  # cot 1: phien ban
  [void](SIM-Nhan '1 · PHIÊN BẢN' 16 318 240 16 $true)
  $simOem = SI-OemKeyTail; $script:simCe = $null; $simEds = @(); if ($simOem) { $simEds = @(SI-Editions $simDrv) }
  if ($simOem -and $simEds.Count) {
    $script:simCe = New-Object Windows.Forms.ComboBox; $script:simCe.DropDownStyle = 'DropDownList'; $script:simCe.Bounds = New-Object Drawing.Rectangle((SIM-Z 16), (SIM-Z 338), (SIM-Z 244), (SIM-Z 24)); $script:simF.Controls.Add($script:simCe)
    [void]$script:simCe.Items.Add("Theo key trong BIOS (…$simOem)"); foreach ($simE2 in $simEds) { [void]$script:simCe.Items.Add("$($simE2.i). $($simE2.name)") }; $script:simCe.SelectedIndex = 0
  } else { [void](SIM-Nhan 'Phiên bản (Home, Pro…): chọn ở màn Setup của Windows.' 16 338 244 36 $false) }
  [void](SIM-Nhan "Kiểu ổ sau khi cài: $(if ($simUefiVao) { 'GPT (UEFI)' } else { 'MBR (Legacy)' })" 16 380 244 20 $true)
  # cot 2: chia o
  [void](SIM-Nhan '2 · CHIA Ổ' 280 318 240 16 $true)
  $simRx = 280; $simSoR = 0
  foreach ($simT in '1 ổ', '2 ổ', '3 ổ') {
    $simRb = New-Object Windows.Forms.RadioButton; $simRb.Text = $simT; $simRb.Appearance = 'Button'; $simRb.TextAlign = 'MiddleCenter'; $simRb.FlatStyle = 'Flat'; $simRb.FlatAppearance.CheckedBackColor = SIM-Mau 31 95 191; $simRb.FlatAppearance.BorderColor = SIM-Mau 200 205 213
    $simRb.Bounds = New-Object Drawing.Rectangle((SIM-Z $simRx), (SIM-Z 338), (SIM-Z 80), (SIM-Z 28)); $script:simF.Controls.Add($simRb); $simRx += 82; $simSoR++
    if ($simSoR -eq 1) { $script:simR1 = $simRb } elseif ($simSoR -eq 2) { $script:simR2 = $simRb } else { $script:simR3 = $simRb }
    $simRb.Add_CheckedChanged({ param($simS, $simE) try { $simS.ForeColor = $(if ($simS.Checked) { [Drawing.Color]::White } else { SIM-Mau 27 31 36 }); if (-not $script:simNap) { SIM-CapNhat } } catch {} })
  }
  $script:simTb = New-Object Windows.Forms.TrackBar; $script:simTb.Minimum = 40; $script:simTb.Maximum = 4000; $script:simTb.TickStyle = 'None'; $script:simTb.AutoSize = $false; $script:simTb.Bounds = New-Object Drawing.Rectangle((SIM-Z 276), (SIM-Z 374), (SIM-Z 252), (SIM-Z 28)); $script:simF.Controls.Add($script:simTb)
  $script:simNc = New-Object Windows.Forms.NumericUpDown; $script:simNc.Minimum = 40; $script:simNc.Maximum = 4000; $script:simNc.Value = 120; $script:simNc.Bounds = New-Object Drawing.Rectangle((SIM-Z 280), (SIM-Z 408), (SIM-Z 80), (SIM-Z 24)); $script:simF.Controls.Add($script:simNc)
  [void](SIM-Nhan 'GB cho ổ C, phần còn lại cho D (và E)' 366 411 164 20 $true)
  $script:simTb.Add_Scroll({ try { if (-not $script:simNap) { $script:simNap = $true; try { $script:simNc.Value = [math]::Min($script:simNc.Maximum, [math]::Max($script:simNc.Minimum, [decimal]$script:simTb.Value)) } finally { $script:simNap = $false }; SIM-CapNhat } } catch {} })
  $script:simNc.Add_ValueChanged({ try { if (-not $script:simNap) { $script:simNap = $true; try { $script:simTb.Value = [math]::Min($script:simTb.Maximum, [math]::Max($script:simTb.Minimum, [int]$script:simNc.Value)) } finally { $script:simNap = $false }; SIM-CapNhat } } catch {} })
  # cot 3: du lieu cu
  [void](SIM-Nhan '3 · DỮ LIỆU CŨ' 544 318 240 16 $true)
  $script:simCbS = New-Object Windows.Forms.CheckBox; $script:simCbS.Text = 'Sao lưu dữ liệu trước khi xoá'; $script:simCbS.AutoSize = $true; $script:simCbS.Enabled = $false; $script:simCbS.Location = New-Object Drawing.Point((SIM-Z 544), (SIM-Z 338)); $script:simF.Controls.Add($script:simCbS)
  $script:simLs = SIM-Nhan 'Chọn ổ ở bảng trên trước.' 544 362 260 62 $true
  $script:simCs = New-Object Windows.Forms.ComboBox; $script:simCs.DropDownStyle = 'DropDownList'; $script:simCs.Enabled = $false; $script:simCs.Bounds = New-Object Drawing.Rectangle((SIM-Z 544), (SIM-Z 428), (SIM-Z 260), (SIM-Z 24)); $script:simF.Controls.Add($script:simCs)
  $script:simCbS.Add_CheckedChanged({ try { if (-not $script:simNap) { $script:simNap = $true; try { SIM-TickSaoLuu } finally { $script:simNap = $false } } } catch { SIM-Log "loi giao dien moi: tick sao luu: $($_.Exception.Message)" } })
  # canh bao + tom tat + nut
  $script:simWarn = SIM-Nhan '' 16 466 788 22 $false; $script:simWarn.ForeColor = SIM-Mau 192 57 43
  $script:simTom = SIM-Nhan '' 16 492 788 22 $false
  $script:simGo = New-Object Windows.Forms.Button; $script:simGo.Text = 'Xoá ổ đã chọn và cài'; $script:simGo.FlatStyle = 'Flat'; $script:simGo.FlatAppearance.BorderSize = 0; $script:simGo.BackColor = SIM-Mau 192 57 43; $script:simGo.ForeColor = [Drawing.Color]::White; $script:simGo.Font = $script:simFb; $script:simGo.Enabled = $false
  $script:simGo.Bounds = New-Object Drawing.Rectangle((SIM-Z 16), (SIM-Z 534), (SIM-Z 200), (SIM-Z 38)); $script:simF.Controls.Add($script:simGo)
  $simMn = New-Object Windows.Forms.Button; $simMn.Text = 'Tự chọn ổ trong Setup'; $simMn.FlatStyle = 'Flat'; $simMn.FlatAppearance.BorderColor = SIM-Mau 200 205 213; $simMn.Bounds = New-Object Drawing.Rectangle((SIM-Z 226), (SIM-Z 534), (SIM-Z 190), (SIM-Z 38)); $script:simF.Controls.Add($simMn)
  $simCl = New-Object Windows.Forms.Button; $simCl.Text = 'Đóng'; $simCl.FlatStyle = 'Flat'; $simCl.FlatAppearance.BorderColor = SIM-Mau 200 205 213; $simCl.Bounds = New-Object Drawing.Rectangle((SIM-Z 704), (SIM-Z 534), (SIM-Z 100), (SIM-Z 38)); $simCl.DialogResult = 'Cancel'; $script:simF.Controls.Add($simCl); $script:simF.CancelButton = $simCl
  $script:simNapDs = {
    $script:simLv.Items.Clear(); $script:simDs = @(SI-DiskInfo $script:simCbU.Checked); $simPre = -1; $simI = 0
    foreach ($simD in $script:simDs) { $simIt = New-Object Windows.Forms.ListViewItem("$($simD.n)"); foreach ($simS2 in @($simD.model, "$($simD.gb) GB", $simD.kind, $simD.state)) { [void]$simIt.SubItems.Add("$simS2") }; if ($simD.win -and $simPre -lt 0) { $simPre = $simI }; [void]$script:simLv.Items.Add($simIt); $simI++ }
    if (-not $script:simDs.Count) { $script:simWarn.Text = 'Chưa thấy ổ cứng trong máy. Chỉ khi cài Windows mới và không cần giữ dữ liệu: vào BIOS đổi RAID On sang AHCI/NVMe.' } elseif (@($script:simDs | Where-Object win).Count -gt 1) { $script:simWarn.Text = 'Có nhiều ổ đang có Windows: hãy chọn đúng ổ cần cài.' } else { $script:simWarn.Text = '' }
    if ($simPre -ge 0 -and @($script:simDs | Where-Object win).Count -eq 1) { $script:simLv.Items[$simPre].Selected = $true } elseif ($script:simDs.Count -eq 1) { $script:simLv.Items[0].Selected = $true }
  }
  $script:simCbU.Add_CheckedChanged({ try { & $script:simNapDs; SIM-ChonO } catch {} })
  $script:simLv.Add_SelectedIndexChanged({ try { SIM-ChonO } catch { SIM-Log "loi giao dien moi: chon o: $($_.Exception.Message)" } })
  $simMn.Add_Click({ try { if (@($script:simDs | Where-Object win).Count -and (TT-Dlg "Đi đường tự chọn ổ trong Setup thì app KHÔNG sao lưu dữ liệu cũ.`nMuốn sao lưu: bấm Quay lại, tick ô Sao lưu dữ liệu trước khi xoá rồi bấm nút xoá và cài." @('Vẫn tiếp tục', 'Quay lại') 'Cài Windows') -ne 'Vẫn tiếp tục') { return } } catch { SIM-Log "loi giao dien moi: hoi truoc khi tu chon o: $($_.Exception.Message)" }; $script:simKq = 'manual'; $script:simF.Close() })
  $script:simGo.Add_Click({
      try {
        if ($script:simLv.SelectedIndices.Count -ne 1) { return }
        $simD = $script:simDs[$script:simLv.SelectedIndices[0]]; $simSo = $(if ($script:simR3.Checked) { 3 } elseif ($script:simR2.Checked) { 2 } else { 1 }); $simCg = [int]$script:simNc.Value
        $simSl = ($script:simCbS.Checked -and $script:simCs.SelectedIndex -ge 0)
        if ($script:simCbS.Checked -and -not $simSl) { [void](TT-Dlg 'Đã tick sao lưu nhưng chưa chọn nơi lưu.' @('OK') 'Cài Windows'); return }
        $simCau = "Sẽ xoá hết cả ổ này, kể cả $(if ("$((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Manufacturer)" -match 'Apple' -or $env:TMN_TEST_APPLE) { 'macOS' } else { 'ổ D' }) và mọi dữ liệu trên đó: ổ $($simD.n) $($simD.model), $($simD.gb) GB ($($simD.state)).`n$(if ($simSo -eq 3) { "Chia 3 ổ: C $simCg GB, phần còn lại chia đôi thành D và E." } elseif ($simSo -eq 2) { "Chia 2 ổ: C $simCg GB + D phần còn lại." } else { 'Để 1 ổ C.' })`n$(if ($simSl) { "Trước khi xoá: sao lưu $(SIM-Co $script:simCan) dữ liệu sang ổ $($script:simNl[$script:simCs.SelectedIndex].chu):." } else { 'KHÔNG sao lưu dữ liệu.' })`nỔ khác không bị đụng tới."
        if ((TT-Dlg $simCau @('Xoá và cài', 'Huỷ') 'Xác nhận xoá ổ') -ne 'Xoá và cài') { return }
        if ($simSl) {
          $script:simGo.Enabled = $false; $script:simLv.Enabled = $false; $script:simCbS.Enabled = $false; $script:simDung = $false
          $simK3 = $null; try { $simK3 = SIM-SaoLuu $script:simDl.muc $script:simNl[$script:simCs.SelectedIndex].chu $script:simTom } finally { $script:simLv.Enabled = $true; $script:simGo.Enabled = $true; $script:simCbS.Enabled = $true }
          if (-not $simK3 -or -not $simK3.ok) {
            if ((TT-Dlg "Sao lưu CHƯA trọn vẹn ($(if ($simK3) { "$($simK3.loi) thư mục có tệp không chép được" } else { 'lỗi' })).`nPhần đã chép nằm ở: $(if ($simK3) { $simK3.dich } else { '' })`nChưa xoá gì trên ổ." @('Huỷ cài', 'Vẫn xoá và cài') 'Sao lưu dữ liệu') -ne 'Vẫn xoá và cài') { SIM-CapNhat; return }
            SIM-Log 'tho chon van xoa va cai du sao luu chua tron'
          } else { [void](TT-Dlg "Đã sao lưu xong vào:`n$($simK3.dich)`nBây giờ sẽ xoá ổ và cài." @('OK') 'Sao lưu dữ liệu') }
        }
        $script:simKq = @{ cGB = $(if ($simSo -ge 2) { $simCg } else { 0 }); nParts = $simSo; keepDrv = $false; disk = $simD.n; index = $(if ($script:simCe -and $script:simCe.SelectedIndex -gt 0) { [int]("$($script:simCe.SelectedItem)" -replace '\..*$', '') } else { 0 }) }
        $script:simF.Close()
      } catch { SIM-Log "loi giao dien moi: nut cai: $($_.Exception.Message)"; [void](TT-Dlg "Lỗi: $($_.Exception.Message)`nChưa xoá gì." @('OK') 'Cài Windows') }
    })
  $script:simF.Add_FormClosing({ param($simS, $simE) if (-not $script:simLv.Enabled) { $script:simDung = $true; $simE.Cancel = $true } })
  $script:simR2.Checked = $true
  & $script:simNapDs; SIM-ChonO
  SIM-Log "giao dien moi: mo | $(@($script:simDs).Count) o | he so $([math]::Round($script:simK, 2))"
  try { [void]$script:simF.ShowDialog() } finally { $script:simF.Dispose(); $script:simFn.Dispose(); $script:simFb.Dispose() }
  return $script:simKq
}
