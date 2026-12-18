# tools\mo-rong\49-quan-ly-o.ps1 - man "Quản lý ổ" trong boot (sep 15/12 08:40-08:54, ban ve 3 nen sang).
# Mot man: cot thao tac ben trai, bang phan vung o tren, so do o o duoi, thao tac cho + Ap dung / Hoan tac.
# Dung diskpart co san cua WinPE. KHONG di chuyen, KHONG gop phan vung. Phan vung he thong / phuc hoi khong sua le.
# An toan: dung DDO-DanhSach cua tep 45 (khong hien o boot, USB, the nho, o RAM); chua ghi gi cho toi khi bam Ap dung;
# thao tac mat du lieu hoi 2 lan; kiem lai o ngay truoc khi ghi. Chi chay trong boot. Khong ghi serial vao nhat ky.
function QLO-Mau($qloR, $qloG, $qloB) { [Drawing.Color]::FromArgb($qloR, $qloG, $qloB) }
function QLO-Co([long]$qloB) { if ($qloB -ge 1GB) { '{0:N1} GB' -f ($qloB / 1GB) } else { '{0:N0} MB' -f ($qloB / 1MB) } }
function QLO-Doc {
  # doc o + phan vung + khoang trong that; tra ve ArrayList cac o
  $qloKq = New-Object System.Collections.ArrayList
  foreach ($qloD in @(DDO-DanhSach)) {
    $qloGd = Get-Disk -Number $qloD.n -ErrorAction Stop
    $qloPs = New-Object System.Collections.ArrayList
    foreach ($qloP in @(Get-Partition -DiskNumber $qloD.n -ErrorAction SilentlyContinue | Sort-Object Offset)) {
      $qloV = $null; try { $qloV = $qloP | Get-Volume -ErrorAction Stop } catch {}
      $qloKieu = "$($qloP.Type)"; $qloGuid = "$($qloP.GptType)".ToLower()
      $qloLoai = 'Dữ liệu'; $qloKhoa = $false
      if ($qloKieu -eq 'System' -or $qloGuid -like '*c12a7328*') { $qloLoai = 'Hệ thống'; $qloKhoa = $true }
      elseif ($qloKieu -eq 'Reserved' -or $qloGuid -like '*e3c9e316*') { $qloLoai = 'Dành riêng'; $qloKhoa = $true }
      elseif ($qloKieu -eq 'Recovery' -or $qloGuid -like '*de94bba4*') { $qloLoai = 'Phục hồi'; $qloKhoa = $true }
      elseif ("$($qloGd.PartitionStyle)" -eq 'MBR' -and $qloP.IsActive -and $qloP.Size -lt 2GB) { $qloLoai = 'Hệ thống'; $qloKhoa = $true }
      $qloChu = ''; if ($qloP.DriveLetter -and "$($qloP.DriveLetter)" -match '[A-Za-z]') { $qloChu = "$($qloP.DriveLetter)".ToUpper() }
      if ($qloChu -and (Test-Path -LiteralPath "$($qloChu):\Windows\System32\config\SYSTEM")) { $qloLoai = 'Có Windows' }
      $qloFs = ''; $qloNhan = ''; $qloDung = -1
      if ($qloV) { $qloFs = "$($qloV.FileSystem)"; $qloNhan = "$($qloV.FileSystemLabel)"; if ($qloV.Size) { $qloDung = [long]($qloV.Size - $qloV.SizeRemaining) } }
      if (-not $qloKhoa -and -not $qloFs -and $qloP.Size -gt 1GB) { $qloLoai = 'Mã hoá / không đọc được' }
      [void]$qloPs.Add(@{ gap = $false; off = [long]$qloP.Offset; size = [long]$qloP.Size; chu = $qloChu; nhan = $qloNhan; fs = $qloFs; dung = $qloDung; loai = $qloLoai; khoa = $qloKhoa; moi = $false; cho = '' })
    }
    $qloO = @{ n = [int]$qloD.n; model = "$($qloD.model)"; size = [long]$qloD.size; bus = "$($qloD.kieu)"; kieu = "$($qloGd.PartitionStyle)"; khoe = "$($qloGd.HealthStatus)"; chiDoc = [bool]$qloGd.IsReadOnly; sach = $false; pv = $qloPs }
    QLO-TinhTrong $qloO
    [void]$qloKq.Add($qloO)
  }
  , $qloKq
}
function QLO-TinhTrong($qloO) {
  # dung lai danh sach: phan vung + khoang chua chia (>= 8 MB), xep theo vi tri
  $qloMoi = New-Object System.Collections.ArrayList
  $qloCon = [long]1MB; $qloHet = [long]($qloO.size - 1MB)
  foreach ($qloP in @($qloO.pv | Where-Object { -not $_.gap } | Sort-Object { $_.off })) {
    if (($qloP.off - $qloCon) -ge 8MB) { [void]$qloMoi.Add(@{ gap = $true; off = $qloCon; size = [long]($qloP.off - $qloCon); chu = ''; nhan = ''; fs = ''; dung = -1; loai = 'Trống'; khoa = $false; moi = $false; cho = '' }) }
    [void]$qloMoi.Add($qloP); $qloCon = [long]($qloP.off + $qloP.size)
  }
  if (($qloHet - $qloCon) -ge 8MB) { [void]$qloMoi.Add(@{ gap = $true; off = $qloCon; size = [long]($qloHet - $qloCon); chu = ''; nhan = ''; fs = ''; dung = -1; loai = 'Trống'; khoa = $false; moi = $false; cho = '' }) }
  $qloO.pv = $qloMoi
}
function QLO-Tim($qloDs, [int]$qloN, [long]$qloOff) {
  foreach ($qloO in $qloDs) { if ($qloO.n -eq $qloN) { foreach ($qloP in $qloO.pv) { if ($qloP.off -eq $qloOff) { return $qloP } } } }
  return $null
}
function QLO-TimO($qloDs, [int]$qloN) { foreach ($qloO in $qloDs) { if ($qloO.n -eq $qloN) { return $qloO } }; return $null }
function QLO-XemTruoc {
  # ap cac thao tac cho len ban sao cua trang thai that -> $script:qloXem (cai nguoi dung nhin thay)
  $qloDs = New-Object System.Collections.ArrayList
  foreach ($qloO in $script:qloThat) {
    $qloPs = New-Object System.Collections.ArrayList
    foreach ($qloP in $qloO.pv) { [void]$qloPs.Add($qloP.Clone()) }
    $qloB = $qloO.Clone(); $qloB.pv = $qloPs; [void]$qloDs.Add($qloB)
  }
  foreach ($qloT in $script:qloCho) {
    $qloO = QLO-TimO $qloDs $qloT.o; if (-not $qloO) { continue }
    if ($qloT.loai -eq 'sach') { $qloO.pv = New-Object System.Collections.ArrayList; $qloO.kieu = $(if ($qloT.gpt) { 'GPT' } else { 'MBR' }); $qloO.sach = $true; QLO-TinhTrong $qloO; continue }
    $qloP = QLO-Tim $qloDs $qloT.o $qloT.off; if (-not $qloP) { continue }
    switch ($qloT.loai) {
      'tao' { $qloP.gap = $false; $qloP.size = [long]$qloT.mb * 1MB; $qloP.fs = $qloT.fs; $qloP.nhan = $qloT.nhan; $qloP.chu = $qloT.chu; $qloP.dung = 0; $qloP.loai = 'Dữ liệu'; $qloP.moi = $true; $qloP.cho = 'mới' }
      'dinhdang' { $qloP.fs = $qloT.fs; $qloP.nhan = $qloT.nhan; $qloP.dung = 0; $qloP.cho = 'sẽ định dạng' }
      'co' { $qloP.size = [long]$qloT.mb * 1MB; $qloP.cho = 'sẽ thu nhỏ' }
      'noi' { $qloP.size = [long]$qloT.mb * 1MB; $qloP.cho = 'sẽ nới rộng' }
      'ten' { $qloP.chu = $qloT.chu; $qloP.nhan = $qloT.nhan; $qloP.cho = 'đổi chữ/nhãn' }
      'xoa' { $qloO.pv.Remove($qloP) }
    }
    # bo cac khoang trong cu roi tinh lai
    $qloGiu = New-Object System.Collections.ArrayList; foreach ($qloX in $qloO.pv) { if (-not $qloX.gap) { [void]$qloGiu.Add($qloX) } }; $qloO.pv = $qloGiu
    QLO-TinhTrong $qloO
  }
  $script:qloXem = $qloDs
}
function QLO-Ten($qloP) { if ($qloP.gap) { 'Chưa chia' } elseif ($qloP.chu) { ("$($qloP.chu): $($qloP.nhan)").Trim() } elseif ($qloP.nhan) { $qloP.nhan } else { $qloP.loai } }
function QLO-VeLai {
  QLO-XemTruoc
  $script:qloLv.BeginUpdate(); $script:qloLv.Items.Clear()
  foreach ($qloO in $script:qloXem) {
    $qloI = New-Object Windows.Forms.ListViewItem("Ổ $($qloO.n)   $($qloO.model)$(if ($qloO.chiDoc) { ' · KHOÁ GHI' } elseif ($qloO.khoe -and $qloO.khoe -ne 'Healthy') { ' · SỨC KHOẺ KÉM' } else { '' })")
    [void]$qloI.SubItems.Add((QLO-Co $qloO.size)); [void]$qloI.SubItems.Add(''); [void]$qloI.SubItems.Add(''); [void]$qloI.SubItems.Add("$($qloO.kieu)"); [void]$qloI.SubItems.Add("$($qloO.bus)")   # 18/12: tach cot, man 1024x768 khong con cat dong ten o
    $qloI.Font = $script:qloFd; $qloI.BackColor = QLO-Mau 246 247 249; $qloI.Tag = @{ o = $qloO.n; off = [long]-1 }
    [void]$script:qloLv.Items.Add($qloI)
    foreach ($qloP in $qloO.pv) {
      $qloI = New-Object Windows.Forms.ListViewItem("    $(QLO-Ten $qloP)$(if ($qloP.cho) { "  ($($qloP.cho))" } else { '' })")
      [void]$qloI.SubItems.Add((QLO-Co $qloP.size))
      [void]$qloI.SubItems.Add($(if ($qloP.dung -ge 0) { QLO-Co $qloP.dung } else { '—' }))
      [void]$qloI.SubItems.Add($(if ($qloP.gap) { QLO-Co $qloP.size } elseif ($qloP.dung -ge 0) { QLO-Co ([math]::Max([long]0, [long]($qloP.size - $qloP.dung))) } else { '—' }))
      [void]$qloI.SubItems.Add($(if ($qloP.fs) { $qloP.fs } else { '—' }))
      [void]$qloI.SubItems.Add($qloP.loai)
      $qloI.Tag = @{ o = $qloO.n; off = [long]$qloP.off }
      if ($script:qloChon -and $script:qloChon.o -eq $qloO.n -and $script:qloChon.off -eq $qloP.off) { $qloI.BackColor = QLO-Mau 222 233 250 }
      [void]$script:qloLv.Items.Add($qloI)
    }
  }
  $script:qloLv.EndUpdate()
  $script:qloLb.Items.Clear(); $qloSo = 0
  foreach ($qloT in $script:qloCho) { $qloSo++; [void]$script:qloLb.Items.Add("$qloSo · $($qloT.ten)") }
  $script:qloLc.Text = $(if ($qloSo) { "$qloSo thao tác chờ thực hiện" } else { 'Chưa có thao tác chờ' })
  $script:qloBa.Enabled = ($qloSo -gt 0); $script:qloBh.Enabled = ($qloSo -gt 0)
  $script:qloVe.Height = [math]::Max(70, 12 + 66 * @($script:qloXem).Count); $script:qloVe.Invalidate()
  $qloS = ''
  if ($script:qloChon) { $qloO = QLO-TimO $script:qloXem $script:qloChon.o; if ($qloO) { $qloS = "Đang chọn: Ổ $($qloO.n)"; if ($script:qloChon.off -ge 0) { $qloP = QLO-Tim $script:qloXem $script:qloChon.o $script:qloChon.off; if ($qloP) { $qloS += " · $(QLO-Ten $qloP) · $(QLO-Co $qloP.size)" } } } }
  $script:qloTt.Text = $(if ($qloS) { $qloS } else { 'Bấm vào một phân vùng trong bảng hoặc trên sơ đồ để chọn.' })
}
function QLO-Ve($qloG) {
  $qloG.SmoothingMode = 'None'; $script:qloO2 = New-Object System.Collections.ArrayList
  $qloW = $script:qloVe.ClientSize.Width; $qloY = 8
  $qloFb = $script:qloFd; $qloFn = $script:qloFs
  $qloVien = New-Object Drawing.Pen((QLO-Mau 200 205 213)); $qloXanh = New-Object Drawing.Pen((QLO-Mau 31 95 191), 2)
  $qloChu = New-Object Drawing.SolidBrush((QLO-Mau 27 31 36)); $qloMo = New-Object Drawing.SolidBrush((QLO-Mau 106 114 125))
  $qloSf = New-Object Drawing.StringFormat; $qloSf.FormatFlags = 'NoWrap'; $qloSf.Trimming = 'EllipsisCharacter'
  try {
    foreach ($qloO in $script:qloXem) {
      $qloR0 = New-Object Drawing.Rectangle(8, $qloY, 132, 56)
      $qloG.FillRectangle([Drawing.Brushes]::White, $qloR0); $qloG.DrawRectangle($qloVien, $qloR0)
      if ($script:qloChon -and $script:qloChon.o -eq $qloO.n) { $qloG.FillRectangle($qloXanh.Brush, 8, $qloY, 3, 57) }
      $qloG.DrawString("Ổ $($qloO.n)", $qloFb, $qloChu, (New-Object Drawing.RectangleF(16, ($qloY + 8), 122, 18)), $qloSf); $qloG.DrawString("$($qloO.kieu) · $(QLO-Co $qloO.size)", $qloFn, $qloMo, (New-Object Drawing.RectangleF(16, ($qloY + 28), 122, 18)), $qloSf)
      [void]$script:qloO2.Add(@{ r = $qloR0; o = $qloO.n; off = [long]-1 })
      $qloX = 148; $qloRong = $qloW - $qloX - 10; $qloSoP = @($qloO.pv).Count
      if ($qloSoP -eq 0) { $qloG.DrawRectangle($qloVien, $qloX, $qloY, $qloRong, 56); $qloG.DrawString('Ổ trống', $qloFn, $qloMo, $qloX + 10, $qloY + 18) }
      $qloToi = [math]::Min(66, [int]($qloRong / [math]::Max(1, $qloSoP))); $qloDu = $qloRong - $qloToi * $qloSoP; $qloTong = 0.0; foreach ($qloP in $qloO.pv) { $qloTong += [double]$qloP.size }
      $qloDem = 0
      foreach ($qloP in $qloO.pv) {
        $qloDem++
        $qloPw = $qloToi + [int]($qloDu * ([double]$qloP.size / [math]::Max(1.0, $qloTong))); if ($qloDem -eq $qloSoP) { $qloPw = $qloW - 10 - $qloX }
        $qloR = New-Object Drawing.Rectangle($qloX, $qloY, $qloPw, 56)
        if ($qloP.gap) { $qloNen = New-Object Drawing.Drawing2D.HatchBrush('WideUpwardDiagonal', (QLO-Mau 226 230 236), (QLO-Mau 246 247 249)) }
        elseif ($qloP.khoa) { $qloNen = New-Object Drawing.SolidBrush((QLO-Mau 232 235 240)) }
        else { $qloNen = New-Object Drawing.SolidBrush((QLO-Mau 240 243 247)) }
        $qloG.FillRectangle($qloNen, $qloR); $qloNen.Dispose()
        if (-not $qloP.gap -and $qloP.dung -gt 0 -and $qloP.size -gt 0) { $qloBd = New-Object Drawing.SolidBrush((QLO-Mau 200 211 228)); $qloG.FillRectangle($qloBd, $qloX, $qloY, [int]($qloPw * [math]::Min(1.0, [double]$qloP.dung / [double]$qloP.size)), 56); $qloBd.Dispose() }
        $qloG.DrawRectangle($qloVien, $qloR)
        if ($script:qloChon -and $script:qloChon.o -eq $qloO.n -and $script:qloChon.off -eq $qloP.off) { $qloG.DrawRectangle($qloXanh, $qloX + 1, $qloY + 1, $qloPw - 2, 54) }
        # 18/12: o hep (< 100 diem) thi chu nho hon, dong 1 chi chu o hoac loai, dong 2 chi dung luong -> khong con "E..." o man 1024x768
        if ($qloPw -lt 100) { $qloRt = New-Object Drawing.RectangleF(($qloX + 3), ($qloY + 9), ($qloPw - 4), 16); $qloG.DrawString($(if ($qloP.gap) { 'Trống' } elseif ($qloP.chu) { "$($qloP.chu):" } else { "$($qloP.loai)" }), $script:qloFh, $qloChu, $qloRt, $qloSf)
          $qloRt = New-Object Drawing.RectangleF(($qloX + 3), ($qloY + 29), ($qloPw - 4), 16); $qloG.DrawString((QLO-Co $qloP.size), $script:qloFh, $qloMo, $qloRt, $qloSf) }
        else { $qloRt = New-Object Drawing.RectangleF(($qloX + 6), ($qloY + 8), ($qloPw - 8), 18); $qloG.DrawString((QLO-Ten $qloP), $qloFb, $qloChu, $qloRt, $qloSf)
          $qloRt = New-Object Drawing.RectangleF(($qloX + 6), ($qloY + 28), ($qloPw - 8), 18)
          $qloG.DrawString(("$(if ($qloP.fs) { "$($qloP.fs) · " } else { '' })$(QLO-Co $qloP.size)$(if ($qloP.cho) { " · $($qloP.cho)" } else { '' })"), $qloFn, $qloMo, $qloRt, $qloSf) }
        [void]$script:qloO2.Add(@{ r = $qloR; o = $qloO.n; off = [long]$qloP.off })
        $qloX += $qloPw
      }
      $qloY += 66
    }
  } finally { $qloVien.Dispose(); $qloXanh.Dispose(); $qloChu.Dispose(); $qloMo.Dispose(); $qloSf.Dispose() }
}
function QLO-Hoi([string]$qloTd, [string]$qloMt, $qloO2) {
  # hop hoi nho: $qloO2 = mang @{k;t;kind='so'|'chon'|'chu';val;min;max;items}; tra ve hashtable hoac $null
  $qloF = New-Object Windows.Forms.Form; $qloF.Text = $qloTd; $qloF.StartPosition = 'CenterParent'; $qloF.FormBorderStyle = 'FixedDialog'; $qloF.MaximizeBox = $false; $qloF.MinimizeBox = $false
  $qloF.BackColor = [Drawing.Color]::White; $qloF.Font = $script:qloFs; $qloCaoMt = 56; try { $qloCaoMt = [math]::Max(56, [Windows.Forms.TextRenderer]::MeasureText($qloMt, $script:qloFs, (New-Object Drawing.Size(488, 2000)), [Windows.Forms.TextFormatFlags]::WordBreak).Height + 8) } catch {}
  $qloF.ClientSize = New-Object Drawing.Size(520, (54 + $qloCaoMt + 34 * @($qloO2).Count + 40))
  $qloL = New-Object Windows.Forms.Label; $qloL.Text = $qloMt; $qloL.SetBounds(16, 12, 488, $qloCaoMt); $qloF.Controls.Add($qloL)
  $qloY = 18 + $qloCaoMt; $qloC = @{}
  foreach ($qloX in @($qloO2)) {
    $qloL = New-Object Windows.Forms.Label; $qloL.Text = $qloX.t; $qloL.SetBounds(16, ($qloY + 3), 190, 22); $qloF.Controls.Add($qloL)
    if ($qloX.kind -eq 'so') { $qloI = New-Object Windows.Forms.NumericUpDown; $qloI.DecimalPlaces = 1; $qloI.Increment = 1; $qloI.Minimum = [decimal]$qloX.min; $qloI.Maximum = [decimal]$qloX.max; $qloI.Value = [decimal][math]::Min([math]::Max([double]$qloX.val, [double]$qloX.min), [double]$qloX.max) }
    elseif ($qloX.kind -eq 'chon') { $qloI = New-Object Windows.Forms.ComboBox; $qloI.DropDownStyle = 'DropDownList'; foreach ($qloM in @($qloX.items)) { [void]$qloI.Items.Add("$qloM") }; $qloI.SelectedItem = "$($qloX.val)"; if ($qloI.SelectedIndex -lt 0 -and $qloI.Items.Count) { $qloI.SelectedIndex = 0 } }
    else { $qloI = New-Object Windows.Forms.TextBox; $qloI.MaxLength = 30; $qloI.Text = "$($qloX.val)" }
    $qloI.SetBounds(210, $qloY, 294, 24); $qloF.Controls.Add($qloI); $qloC[$qloX.k] = $qloI; $qloY += 34
  }
  $qloBo = New-Object Windows.Forms.Button; $qloBo.Text = 'Thêm vào hàng chờ'; $qloBo.SetBounds(246, ($qloY + 14), 164, 32); $qloBo.DialogResult = 'OK'; $qloF.Controls.Add($qloBo); $qloF.AcceptButton = $qloBo
  $qloBh = New-Object Windows.Forms.Button; $qloBh.Text = 'Thôi'; $qloBh.SetBounds(420, ($qloY + 14), 84, 32); $qloBh.DialogResult = 'Cancel'; $qloF.Controls.Add($qloBh); $qloF.CancelButton = $qloBh
  try {
    if ($qloF.ShowDialog($script:qloF) -ne 'OK') { return $null }
    $qloKq = @{}
    foreach ($qloX in @($qloO2)) { $qloI = $qloC[$qloX.k]; if ($qloX.kind -eq 'so') { $qloKq[$qloX.k] = [double]$qloI.Value } elseif ($qloX.kind -eq 'chon') { $qloKq[$qloX.k] = "$($qloI.SelectedItem)" } else { $qloKq[$qloX.k] = "$($qloI.Text)" } }
    return $qloKq
  } finally { $qloF.Dispose() }
}
function QLO-Nhan([string]$qloS, [string]$qloMd) { $qloS = ("$qloS" -replace '[^A-Za-z0-9 _-]', '').Trim(); if (-not $qloS) { $qloS = $qloMd }; if ($qloS.Length -gt 30) { $qloS = $qloS.Substring(0, 30) }; $qloS }
function QLO-ChuTrong {
  $qloDung = @(); foreach ($qloO in $script:qloXem) { foreach ($qloP in $qloO.pv) { if ($qloP.chu) { $qloDung += $qloP.chu } } }
  $qloKq = @('Tự chọn'); foreach ($qloC in [char[]](67..87)) { if ("$qloC" -in $qloDung) { continue }; if (Test-Path -LiteralPath "$($qloC):\") { continue }; $qloKq += "$qloC" }
  $qloKq
}
function QLO-DangChon([bool]$qloCanPv) {
  # tra ve @{o=...; p=...} theo cai dang chon tren BAN XEM TRUOC; bao loi neu chua chon / khong hop le
  if (-not $script:qloChon) { Msg 'Chưa chọn ổ hoặc phân vùng. Bấm vào bảng hoặc sơ đồ trước.'; return $null }
  $qloO = QLO-TimO $script:qloXem $script:qloChon.o; if (-not $qloO) { Msg 'Ổ đang chọn không còn. Bấm Làm mới.'; return $null }
  if ($qloO.chiDoc) { Msg "Ổ $($qloO.n) đang bị KHOÁ GHI (chỉ đọc). Không sửa được trên ổ này, nhiều khả năng ổ đã lỗi."; return $null }
  if ($qloO.sach) { Msg "Ổ $($qloO.n) đang chờ xoá sạch. Bấm Áp dụng trước rồi mới chia tiếp."; return $null }
  if (-not $qloCanPv) { return @{ o = $qloO; p = $null } }
  if ($script:qloChon.off -lt 0) { Msg 'Hãy chọn một phân vùng (không phải dòng tên ổ).'; return $null }
  $qloP = QLO-Tim $script:qloXem $script:qloChon.o $script:qloChon.off; if (-not $qloP) { Msg 'Phân vùng đang chọn không còn. Chọn lại.'; return $null }
  return @{ o = $qloO; p = $qloP }
}
function QLO-KhongSua($qloP, [string]$qloViec) {
  if ($qloP.gap) { Msg "Chỗ này chưa chia. Muốn dùng thì bấm Tạo phân vùng."; return $true }
  if ($qloP.khoa) { Msg "Đây là phân vùng $($qloP.loai.ToLower()) của Windows, app không $qloViec lẻ phân vùng này để máy còn khởi động được. Muốn làm lại cả ổ thì dùng Xoá sạch ổ."; return $true }
  if ($qloP.moi) { Msg 'Phân vùng này mới nằm trong hàng chờ. Bấm Áp dụng trước, rồi mới sửa tiếp.'; return $true }
  return $false
}
function QLO-Them($qloT) { [void]$script:qloCho.Add($qloT); QLO-VeLai }
function QLO-Tao {
  $qloC = QLO-DangChon $true; if (-not $qloC) { return }; $qloP = $qloC.p
  if ($qloC.o.kieu -notin 'GPT', 'MBR') { Msg "Ổ $($qloC.o.n) chưa có kiểu GPT/MBR (ổ mới hoặc bảng phân vùng hỏng). Bấm Xoá sạch ổ / đổi GPT ⇄ MBR trước, Áp dụng, rồi mới tạo phân vùng."; return }
  if (-not $qloP.gap) { Msg 'Tạo phân vùng cần chỗ chưa chia. Chọn ô "Chưa chia", hoặc Thu nhỏ một phân vùng trước để lấy chỗ.'; return }
  $qloOff = [long]([math]::Ceiling($qloP.off / 1MB) * 1MB); $qloMax = [math]::Floor(($qloP.off + $qloP.size - $qloOff) / 1MB) - 1
  if ($qloMax -lt 64) { Msg 'Chỗ trống này quá nhỏ (dưới 64 MB).'; return }
  $qloMaxG = [math]::Floor($qloMax / 1024 * 10) / 10; if ($qloMaxG -lt 0.1) { $qloMaxG = 0.1 }
  $qloH = QLO-Hoi 'Tạo phân vùng' "Tạo phân vùng mới trên Ổ $($qloC.o.n), trong chỗ chưa chia $(QLO-Co $qloP.size)." @(
    @{ k = 'gb'; t = "Dung lượng (GB, tối đa $qloMaxG)"; kind = 'so'; min = 0.1; max = $qloMaxG; val = $qloMaxG },
    @{ k = 'fs'; t = 'Định dạng'; kind = 'chon'; items = @('NTFS', 'exFAT', 'FAT32'); val = 'NTFS' },
    @{ k = 'nhan'; t = 'Nhãn (không dấu)'; kind = 'chu'; val = 'Du lieu' },
    @{ k = 'chu'; t = 'Chữ ổ'; kind = 'chon'; items = @(QLO-ChuTrong); val = 'Tự chọn' })
  if (-not $qloH) { return }
  $qloMb = [int][math]::Min([double]$qloMax, [double][math]::Round($qloH.gb * 1024)); if ($qloH.gb -ge $qloMaxG) { $qloMb = [int]$qloMax }
  if ($qloH.fs -eq 'FAT32' -and $qloMb -gt 32768) { Msg 'FAT32 chỉ tạo được tới 32 GB. Chọn NTFS hoặc exFAT.'; return }
  $qloNh = QLO-Nhan $qloH.nhan 'Du lieu'; if ($qloH.fs -eq 'FAT32' -and $qloNh.Length -gt 11) { $qloNh = $qloNh.Substring(0, 11) }
  $qloCh = $(if ($qloH.chu -eq 'Tự chọn') { '' } else { $qloH.chu })
  QLO-Them @{ loai = 'tao'; o = $qloC.o.n; off = [long]$qloP.off; offTao = $qloOff; mb = $qloMb; fs = $qloH.fs; nhan = $qloNh; chu = $qloCh; mat = $false; ten = "Tạo $(if ($qloCh) { "$($qloCh): " })$(QLO-Co ([long]$qloMb * 1MB)) $($qloH.fs) trên Ổ $($qloC.o.n)" }
}
function QLO-DinhDang {
  $qloC = QLO-DangChon $true; if (-not $qloC) { return }; $qloP = $qloC.p; if (QLO-KhongSua $qloP 'định dạng') { return }
  $qloH = QLO-Hoi 'Định dạng' "Định dạng $(QLO-Ten $qloP) ($(QLO-Co $qloP.size)) trên Ổ $($qloC.o.n).`r`nTOÀN BỘ dữ liệu trong phân vùng này sẽ mất." @(
    @{ k = 'fs'; t = 'Định dạng'; kind = 'chon'; items = @('NTFS', 'exFAT', 'FAT32'); val = 'NTFS' },
    @{ k = 'nhan'; t = 'Nhãn (không dấu)'; kind = 'chu'; val = $(if ($qloP.nhan) { $qloP.nhan } else { 'Du lieu' }) })
  if (-not $qloH) { return }
  if ($qloH.fs -eq 'FAT32' -and $qloP.size -gt 32GB) { Msg 'FAT32 chỉ định dạng được phân vùng tới 32 GB. Chọn NTFS hoặc exFAT.'; return }
  $qloNh = QLO-Nhan $qloH.nhan 'Du lieu'; if ($qloH.fs -eq 'FAT32' -and $qloNh.Length -gt 11) { $qloNh = $qloNh.Substring(0, 11) }
  QLO-Them @{ loai = 'dinhdang'; o = $qloC.o.n; off = [long]$qloP.off; fs = $qloH.fs; nhan = $qloNh; chu = $qloP.chu; mat = $true; ten = "Định dạng $(QLO-Ten $qloP) thành $($qloH.fs) (Ổ $($qloC.o.n))" }
}
function QLO-CoNoi {
  $qloC = QLO-DangChon $true; if (-not $qloC) { return }; $qloP = $qloC.p; if (QLO-KhongSua $qloP 'đổi cỡ') { return }
  if ($qloP.fs -ne 'NTFS') { Msg 'Chỉ thu nhỏ / nới rộng được phân vùng NTFS đọc được. Phân vùng này không phải NTFS (hoặc đang mã hoá).'; return }
  if ($qloP.cho) { Msg 'Phân vùng này đã có thao tác trong hàng chờ. Bấm Áp dụng trước rồi đổi cỡ.'; return }
  # cho trong ngay sau phan vung
  $qloSau = 0L; $qloThay = $false; foreach ($qloX in $qloC.o.pv) { if ($qloThay) { if ($qloX.gap) { $qloSau = [long]$qloX.size }; break }; if ($qloX.off -eq $qloP.off) { $qloThay = $true } }
  $qloNay = [math]::Floor($qloP.size / 1MB); $qloMin = [math]::Ceiling(([math]::Max([long]0, [long]$qloP.dung) + 1GB) / 1MB); if ($qloMin -gt $qloNay) { $qloMin = $qloNay }
  $qloMax = $qloNay + [math]::Max([double]0, [double]([math]::Floor($qloSau / 1MB) - 1))
  if ($qloMin -ge $qloMax) { Msg 'Phân vùng này gần đầy và phía sau không có chỗ chưa chia, nên không thu nhỏ hay nới rộng được.'; return }
  $qloMinG = [math]::Ceiling($qloMin / 1024 * 10) / 10; $qloMaxG = [math]::Floor($qloMax / 1024 * 10) / 10; $qloNayG = [math]::Round($qloNay / 1024, 1)
  if ($qloMinG -gt $qloMaxG) { Msg 'Khoảng đổi cỡ quá hẹp (dưới 0,1 GB).'; return }
  $qloH = QLO-Hoi 'Thu nhỏ / Nới rộng' "$(QLO-Ten $qloP) đang $(QLO-Co $qloP.size), đã dùng $(QLO-Co ([math]::Max([long]0, [long]$qloP.dung))).`r`nGõ cỡ mới: nhỏ nhất $qloMinG GB, lớn nhất $qloMaxG GB. Dữ liệu giữ nguyên.`r`nNới rộng chỉ lấy được chỗ chưa chia nằm ngay phía sau." @(
    @{ k = 'gb'; t = 'Cỡ mới (GB)'; kind = 'so'; min = $qloMinG; max = $qloMaxG; val = $qloNayG })
  if (-not $qloH) { return }
  $qloMb = [int][math]::Round($qloH.gb * 1024); if ($qloH.gb -ge $qloMaxG) { $qloMb = [int]$qloMax }
  if ([math]::Abs($qloMb - $qloNay) -lt 50) { Msg 'Cỡ mới gần như bằng cỡ cũ, không có gì để làm.'; return }
  if ($qloMb -lt $qloNay) { QLO-Them @{ loai = 'co'; o = $qloC.o.n; off = [long]$qloP.off; mb = $qloMb; doi = [int]($qloNay - $qloMb); mat = $false; ten = "Thu nhỏ $(QLO-Ten $qloP) còn $(QLO-Co ([long]$qloMb * 1MB)) (Ổ $($qloC.o.n))" } }
  else { QLO-Them @{ loai = 'noi'; o = $qloC.o.n; off = [long]$qloP.off; mb = $qloMb; doi = [int]($qloMb - $qloNay); mat = $false; ten = "Nới rộng $(QLO-Ten $qloP) lên $(QLO-Co ([long]$qloMb * 1MB)) (Ổ $($qloC.o.n))" } }
}
function QLO-DoiTen {
  $qloC = QLO-DangChon $true; if (-not $qloC) { return }; $qloP = $qloC.p; if (QLO-KhongSua $qloP 'đổi tên') { return }
  if (-not $qloP.fs) { Msg 'Phân vùng này chưa định dạng (hoặc đang mã hoá) nên chưa đặt nhãn được.'; return }
  $qloDs = @(QLO-ChuTrong | Where-Object { $_ -ne 'Tự chọn' }); if ($qloP.chu) { $qloDs = @($qloP.chu) + $qloDs }
  if (-not $qloDs.Count) { Msg 'Không còn chữ ổ trống.'; return }
  $qloH = QLO-Hoi 'Đổi chữ ổ, nhãn' "Đổi chữ ổ và nhãn cho $(QLO-Ten $qloP) trên Ổ $($qloC.o.n). Dữ liệu giữ nguyên.`r`nChữ ổ chỉ có tác dụng trong phiên boot này; vào Windows thì Windows tự đặt lại." @(
    @{ k = 'chu'; t = 'Chữ ổ'; kind = 'chon'; items = $qloDs; val = $qloDs[0] },
    @{ k = 'nhan'; t = 'Nhãn (không dấu)'; kind = 'chu'; val = $qloP.nhan })
  if (-not $qloH) { return }
  $qloNh = QLO-Nhan $qloH.nhan $(if ($qloP.nhan) { $qloP.nhan } else { 'Du lieu' }); if ($qloP.fs -like 'FAT*' -and $qloNh.Length -gt 11) { $qloNh = $qloNh.Substring(0, 11) }
  if ($qloH.chu -eq $qloP.chu -and $qloNh -eq $qloP.nhan) { return }
  QLO-Them @{ loai = 'ten'; o = $qloC.o.n; off = [long]$qloP.off; chu = $qloH.chu; chuCu = $qloP.chu; nhan = $qloNh; mat = $false; ten = "Đổi $(QLO-Ten $qloP) thành $($qloH.chu): $qloNh (Ổ $($qloC.o.n))" }
}
function QLO-Xoa {
  $qloC = QLO-DangChon $true; if (-not $qloC) { return }; $qloP = $qloC.p; if (QLO-KhongSua $qloP 'xoá') { return }
  if ($qloP.cho) { Msg 'Phân vùng này đã có thao tác trong hàng chờ. Bấm Hoàn tác trước, rồi mới xoá.'; return }
  if ([TmnBox]::Show("Thêm vào hàng chờ: XOÁ phân vùng $(QLO-Ten $qloP) ($(QLO-Co $qloP.size)) trên Ổ $($qloC.o.n)?`r`n`r`nToàn bộ dữ liệu trong phân vùng này sẽ mất khi bấm Áp dụng.", 'Xoá phân vùng', 'YesNo', 'Warning') -ne 'Yes') { return }
  $script:qloChon = @{ o = $qloC.o.n; off = [long]-1 }
  QLO-Them @{ loai = 'xoa'; o = $qloC.o.n; off = [long]$qloP.off; mat = $true; ten = "XOÁ phân vùng $(QLO-Ten $qloP) $(QLO-Co $qloP.size) (Ổ $($qloC.o.n))" }
}
function QLO-Sach {
  $qloC = QLO-DangChon $false; if (-not $qloC) { return }; $qloO = $qloC.o
  $qloMd = $(if (DDO-Uefi) { 'GPT (máy UEFI)' } else { 'MBR (máy Legacy)' })
  $qloH = QLO-Hoi 'Xoá sạch ổ / đổi GPT - MBR' "XOÁ SẠCH Ổ $($qloO.n) · $($qloO.model) · $(QLO-Co $qloO.size) rồi đặt kiểu ổ.`r`nMọi phân vùng và dữ liệu trên ổ này sẽ mất. Đổi GPT ⇄ MBR bắt buộc phải xoá sạch ổ.`r`nMáy này đang boot kiểu $(if (DDO-Uefi) { 'UEFI, nên chọn GPT' } else { 'Legacy, nên chọn MBR' })." @(
    @{ k = 'kieu'; t = 'Kiểu ổ sau khi xoá'; kind = 'chon'; items = @('GPT (máy UEFI)', 'MBR (máy Legacy)'); val = $qloMd })
  if (-not $qloH) { return }
  # bo cac thao tac cho cu cua o nay, vi xoa sach thay het
  $qloGiu = New-Object System.Collections.ArrayList; foreach ($qloT in $script:qloCho) { if ($qloT.o -ne $qloO.n) { [void]$qloGiu.Add($qloT) } }; $script:qloCho = $qloGiu
  $script:qloChon = @{ o = $qloO.n; off = [long]-1 }
  QLO-Them @{ loai = 'sach'; o = $qloO.n; off = [long]-1; gpt = ($qloH.kieu -like 'GPT*'); mat = $true; ten = "XOÁ SẠCH Ổ $($qloO.n) ($($qloO.model)), đặt $(if ($qloH.kieu -like 'GPT*') { 'GPT' } else { 'MBR' })" }
}
function QLO-DocThu {
  $qloC = QLO-DangChon $false; if (-not $qloC) { return }; $qloO = $qloC.o
  if (-not ('TmnDocO' -as [type])) { Msg 'Phần đọc thử chưa nạp xong (chờ app nạp driver xong rồi bấm lại).'; return }
  $qloSo = 64; $qloLoi = 0; $qloCham = 0; $qloT0 = Get-Date
  for ($qloI = 0; $qloI -lt $qloSo; $qloI++) {
    $script:qloTt.Text = "Đang đọc thử Ổ $($qloO.n): điểm $($qloI + 1)/$qloSo ..."; [Windows.Forms.Application]::DoEvents()
    $qloPos = [long]([math]::Floor(([double]($qloO.size - 4MB) * $qloI / ($qloSo - 1)) / 1MB) * 1MB)
    try { $qloMs = [TmnDocO]::Doc([int]$qloO.n, $qloPos); if ($qloMs -lt 0) { $qloLoi++ } elseif ($qloMs -gt 3000) { $qloCham++ } } catch { $qloLoi++ }
    if (((Get-Date) - $qloT0).TotalSeconds -gt 180) { $qloSo = $qloI + 1; break }
  }
  Write-AppLog ("quan ly o: doc thu o $($qloO.n) $($qloO.model) | $qloSo diem | khong doc duoc $qloLoi | cham $qloCham")
  if ($qloLoi -or $qloCham) { Write-AppLog "loi o cung: doc thu be mat o $($qloO.n) $($qloO.model): $qloLoi diem khong doc duoc, $qloCham diem rat cham / $qloSo"; Msg "Ổ $($qloO.n) CÓ VẤN ĐỀ: $qloLoi điểm không đọc được, $qloCham điểm đọc rất chậm trong $qloSo điểm thử. Nên thay ổ, không nên cài Windows lên ổ này." }
  else { Msg "Ổ $($qloO.n): đọc thử $qloSo điểm rải đều từ đầu tới cuối ổ, không thấy lỗi. Đây là đọc thử nhanh, không phải quét hết bề mặt." }
  QLO-VeLai
}
function QLO-Diskpart($qloL, [int]$qloGiay) {
  # chay 1 kich ban diskpart; tra ve @{ma; ra}
  $qloS = Join-Path $env:TEMP 'tmn-quan-ly-o.txt'; $qloR = Join-Path $env:TEMP 'tmn-quan-ly-o-kq.txt'
  Set-Content -LiteralPath $qloS -Value (@($qloL) + 'exit') -Encoding ASCII; Remove-Item -LiteralPath $qloR -Force -ErrorAction SilentlyContinue
  $qloPr = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\diskpart.exe') -ArgumentList '/s', "`"$qloS`"" -WindowStyle Hidden -PassThru -RedirectStandardOutput $qloR
  $null = $qloPr.Handle   # giu Handle, khong thi ExitCode rong tren PS 5.1
  $qloT0 = Get-Date
  while (-not $qloPr.HasExited) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 150; if (((Get-Date) - $qloT0).TotalSeconds -gt $qloGiay) { try { $qloPr.Kill() } catch {}; return @{ ma = -999; ra = "diskpart chạy quá $qloGiay giây, đã dừng." } } }
  try { $qloPr.WaitForExit() } catch {}
  $qloRa = ''; try { $qloRa = ((Get-Content -LiteralPath $qloR -ErrorAction Stop | Where-Object { "$_".Trim() } | Select-Object -Last 4) -join ' | ') } catch {}
  Remove-Item -LiteralPath $qloS, $qloR -Force -ErrorAction SilentlyContinue
  return @{ ma = [int]$qloPr.ExitCode; ra = $qloRa }
}
function QLO-SoPv([int]$qloN, [long]$qloOff) { $qloP = Get-Partition -DiskNumber $qloN -ErrorAction Stop | Where-Object { [long]$_.Offset -eq $qloOff } | Select-Object -First 1; if ($qloP) { return [int]$qloP.PartitionNumber }; return 0 }
function QLO-Lam($qloT) {
  # lam 1 thao tac that; tra ve '' neu dat, hoac chu bao loi
  $qloD = @("select disk $($qloT.o)"); $qloGiay = 300
  if ($qloT.loai -eq 'sach') { $qloD += 'clean'; $qloD += $(if ($qloT.gpt) { 'convert gpt' } else { 'convert mbr' }) }
  elseif ($qloT.loai -eq 'tao') {
    # tim lai cho trong THAT gan vi tri da xem truoc (thu nho truoc do co the lech vai MB)
    $qloOt = QLO-TimO (QLO-Doc) $qloT.o; if (-not $qloOt) { return 'không còn thấy ổ' }
    $qloGp = @($qloOt.pv | Where-Object { $_.gap } | Sort-Object { [math]::Abs($_.off - $qloT.off) }) | Select-Object -First 1
    if (-not $qloGp -or [math]::Abs($qloGp.off - $qloT.off) -gt 256MB) { return 'không tìm thấy chỗ chưa chia ở vị trí đã chọn (ổ đã đổi?)' }
    $qloOf = [long]([math]::Ceiling($qloGp.off / 1MB) * 1MB); $qloMx = [int]([math]::Floor(($qloGp.off + $qloGp.size - $qloOf) / 1MB) - 1)
    $qloMbT = [int][math]::Min([double]$qloT.mb, [double]$qloMx); if ($qloMbT -lt 32) { return 'chỗ chưa chia thật quá nhỏ' }
    $qloD += "create partition primary size=$qloMbT offset=$([long]($qloOf / 1KB))"
    $qloD += "format quick fs=$($qloT.fs.ToLower()) label=`"$($qloT.nhan)`""; $qloD += $(if ($qloT.chu) { "assign letter=$($qloT.chu)" } else { 'assign' })
  } else {
    $qloSo = QLO-SoPv $qloT.o $qloT.off; if (-not $qloSo) { return 'không tìm thấy phân vùng ở đúng vị trí cũ (ổ đã đổi?)' }
    $qloD += "select partition $qloSo"
    switch ($qloT.loai) {
      'dinhdang' { $qloD += "format quick fs=$($qloT.fs.ToLower()) label=`"$($qloT.nhan)`""; if (-not $qloT.chu) { $qloD += 'assign noerr' } }
      'co' { $qloD += "shrink desired=$($qloT.doi) minimum=$($qloT.doi)"; $qloGiay = 1800 }
      'noi' { $qloD += "extend size=$($qloT.doi)" }
      'xoa' { $qloD += 'delete partition' }
      'ten' { if ($qloT.chu -ne $qloT.chuCu) { if ($qloT.chuCu) { $qloD += "remove letter=$($qloT.chuCu) noerr" }; $qloD += "assign letter=$($qloT.chu)" } }
    }
  }
  $qloK = QLO-Diskpart $qloD $qloGiay
  if ($qloK.ma -ne 0) { return "diskpart báo lỗi (mã $($qloK.ma)): $($qloK.ra)" }
  if ($qloT.loai -eq 'ten') { try { Set-Volume -DriveLetter $qloT.chu -NewFileSystemLabel $qloT.nhan -ErrorAction Stop } catch { return "đã đổi chữ ổ nhưng chưa đặt được nhãn: $($_.Exception.Message)" } }
  return ''
}
function QLO-ApDung {
  if (-not $script:qloCho.Count) { return }
  $qloDs = ''; $qloMat = 0; $qloSo = 0; foreach ($qloT in $script:qloCho) { $qloSo++; $qloDs += "$qloSo. $($qloT.ten)`r`n"; if ($qloT.mat) { $qloMat++ } }
  if ([TmnBox]::Show("Sẽ ghi vào ổ $qloSo thao tác theo thứ tự:`r`n`r`n$qloDs`r`nTiếp tục?", 'Quản lý ổ', 'YesNo', 'Warning') -ne 'Yes') { return }
  if ($qloMat -and [TmnBox]::Show("HỎI LẦN CUỐI: trong đó có $qloMat thao tác LÀM MẤT DỮ LIỆU (xoá, định dạng, xoá sạch ổ) và KHÔNG lấy lại được.`r`n`r`nChắc chắn làm?", 'Quản lý ổ', 'YesNo', 'Warning') -ne 'Yes') { return }
  # kiem lai o ngay truoc khi ghi
  $qloNay = @(DDO-DanhSach)
  foreach ($qloT in $script:qloCho) { $qloA = QLO-TimO $script:qloThat $qloT.o; $qloB = $qloNay | Where-Object { $_.n -eq $qloT.o } | Select-Object -First 1; if (-not $qloA -or -not $qloB -or "$($qloB.model)" -ne $qloA.model -or [long]$qloB.size -ne $qloA.size) { Msg 'Danh sách ổ đã đổi (vừa cắm/rút ổ?). Chưa ghi gì. Bấm Làm mới rồi làm lại.'; return } }
  $script:qloKhung.Enabled = $false; $script:qloBa.Enabled = $false; $script:qloBh.Enabled = $false
  $qloXong = 0; $qloLoi = ''
  try {
    foreach ($qloT in @($script:qloCho)) {
      $script:qloTt.Text = "Đang làm $($qloXong + 1)/${qloSo}: $($qloT.ten) ..."; [Windows.Forms.Application]::DoEvents()
      Write-AppLog "quan ly o: bat dau | $($qloT.loai) | o $($qloT.o)"
      $qloKq = ''; try { $qloKq = QLO-Lam $qloT } catch { $qloKq = $_.Exception.Message }
      if ($qloKq) { $qloLoi = "Thao tác $($qloXong + 1) ($($qloT.ten)) KHÔNG làm được: $qloKq"; Write-AppLog "loi quan ly o: $($qloT.loai) o $($qloT.o): $qloKq"; break }
      Write-AppLog "quan ly o: xong | $($qloT.loai) | o $($qloT.o)"; $qloXong++
      try { Update-HostStorageCache -ErrorAction SilentlyContinue } catch {}
    }
  } finally { $script:qloKhung.Enabled = $true }
  $script:qloCho = New-Object System.Collections.ArrayList
  try { $script:qloThat = QLO-Doc } catch { Write-AppLog "loi quan ly o: doc lai: $($_.Exception.Message)" }
  $script:qloChon = $null; QLO-VeLai
  if ($qloLoi) { Msg "$qloLoi`r`n`r`nĐã làm xong $qloXong/$qloSo thao tác, các thao tác sau đó KHÔNG chạy. Màn hình đang hiện trạng thái thật của ổ." }
  else { $script:qloTt.Text = "Đã làm xong $qloXong thao tác. Màn hình đang hiện trạng thái thật của ổ." }
}
function QLO-NutTrai([string]$qloChu, [int]$qloY, [bool]$qloDo, [scriptblock]$qloViec) {
  $qloB = New-Object Windows.Forms.Button; $qloB.Text = "  $qloChu"; $qloB.TextAlign = 'MiddleLeft'; $qloB.FlatStyle = 'Flat'; $qloB.FlatAppearance.BorderSize = 0
  $qloB.FlatAppearance.MouseOverBackColor = [Drawing.Color]::White; $qloB.BackColor = QLO-Mau 246 247 249; $qloB.Font = $script:qloFs
  $qloB.ForeColor = $(if ($qloDo) { QLO-Mau 192 57 43 } else { QLO-Mau 27 31 36 }); $qloB.SetBounds(8, $qloY, 204, 28); $qloB.Add_Click($qloViec); $script:qloTrai.Controls.Add($qloB)
}
function QLO-TieuDe([string]$qloChu, [int]$qloY) { $qloL = New-Object Windows.Forms.Label; $qloL.Text = $qloChu.ToUpper(); $qloL.Font = New-Object Drawing.Font('Segoe UI', 7.5); $qloL.ForeColor = QLO-Mau 106 114 125; $qloL.SetBounds(12, $qloY, 200, 16); $script:qloTrai.Controls.Add($qloL) }
function QLO-Mo {
  $script:qloFs = New-Object Drawing.Font('Segoe UI', 9.5); $script:qloFd = New-Object Drawing.Font('Segoe UI', 9.5, [Drawing.FontStyle]::Bold); $script:qloFh = New-Object Drawing.Font('Segoe UI', 8)
  $script:qloCho = New-Object System.Collections.ArrayList; $script:qloChon = $null; $script:qloO2 = New-Object System.Collections.ArrayList
  $script:qloThat = QLO-Doc
  $qloMan = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea
  $qloW = [math]::Min(1240, $qloMan.Width - 16); $qloH = [math]::Min(700, $qloMan.Height - 40)
  $script:qloF = New-Object Windows.Forms.Form; $script:qloF.Text = 'TMN · Quản lý ổ'; $script:qloF.StartPosition = 'CenterScreen'; $script:qloF.FormBorderStyle = 'FixedSingle'; $script:qloF.MaximizeBox = $false
  $script:qloF.BackColor = [Drawing.Color]::White; $script:qloF.ForeColor = QLO-Mau 27 31 36; $script:qloF.Font = $script:qloFs; $script:qloF.ClientSize = New-Object Drawing.Size($qloW, $qloH)
  $script:qloKhung = New-Object Windows.Forms.Panel; $script:qloKhung.SetBounds(0, 0, $qloW, ($qloH - 34)); $script:qloF.Controls.Add($script:qloKhung)
  # hang tab
  $qloTab = New-Object Windows.Forms.Panel; $qloTab.SetBounds(0, 0, $qloW, 42); $qloTab.BackColor = QLO-Mau 246 247 249; $script:qloKhung.Controls.Add($qloTab)
  $qloX = 10
  $qloB = New-Object Windows.Forms.Label; $qloB.Text = 'Quản lý phân vùng'; $qloB.Font = $script:qloFd; $qloB.TextAlign = 'MiddleCenter'; $qloB.BackColor = [Drawing.Color]::White; $qloB.BorderStyle = 'FixedSingle'; $qloB.SetBounds($qloX, 7, 150, 28); $qloTab.Controls.Add($qloB); $qloX += 156
  if (Get-Command SCO-Mo -ErrorAction SilentlyContinue) { $qloB = New-Object Windows.Forms.Button; $qloB.Text = 'Sao chép ổ'; $qloB.FlatStyle = 'Flat'; $qloB.FlatAppearance.BorderSize = 0; $qloB.SetBounds($qloX, 7, 110, 28); $qloB.Add_Click({ try { SCO-Mo; $script:qloThat = QLO-Doc; QLO-VeLai } catch { Write-AppLog "loi quan ly o: mo sao chep o: $($_.Exception.Message)" } }); $qloTab.Controls.Add($qloB); $qloX += 114 }
  if (Get-Command SLW-Mo -ErrorAction SilentlyContinue) { $qloB = New-Object Windows.Forms.Button; $qloB.Text = 'Sao lưu Windows'; $qloB.FlatStyle = 'Flat'; $qloB.FlatAppearance.BorderSize = 0; $qloB.SetBounds($qloX, 7, 140, 28); $qloB.Add_Click({ try { SLW-Mo; $script:qloThat = QLO-Doc; QLO-VeLai } catch { Write-AppLog "loi quan ly o: mo sao luu win: $($_.Exception.Message)" } }); $qloTab.Controls.Add($qloB); $qloX += 144 }
  $qloB = New-Object Windows.Forms.Button; $qloB.Text = 'Làm mới'; $qloB.FlatStyle = 'Flat'; $qloB.FlatAppearance.BorderSize = 0; $qloB.SetBounds(($qloW - 100), 7, 90, 28); $qloTab.Controls.Add($qloB)
  $qloB.Add_Click({ try { if ($script:qloCho.Count -and [TmnBox]::Show('Làm mới sẽ bỏ các thao tác đang chờ. Tiếp tục?', 'Quản lý ổ', 'YesNo', 'Warning') -ne 'Yes') { return }; $script:qloCho = New-Object System.Collections.ArrayList; $script:qloThat = QLO-Doc; $script:qloChon = $null; QLO-VeLai } catch { Msg "Chưa đọc lại được danh sách ổ: $($_.Exception.Message)" } })
  # cot trai
  $qloTh = $qloH - 34 - 42
  $script:qloTrai = New-Object Windows.Forms.Panel; $script:qloTrai.SetBounds(0, 42, 220, $qloTh); $script:qloTrai.BackColor = QLO-Mau 246 247 249; $script:qloKhung.Controls.Add($script:qloTrai)
  QLO-TieuDe 'Làm cả ổ' 10
  QLO-NutTrai 'Đọc thử bề mặt ổ' 28 $false { try { QLO-DocThu } catch { Write-AppLog "loi quan ly o: doc thu: $($_.Exception.Message)"; Msg "Chưa đọc thử được: $($_.Exception.Message)" } }
  QLO-NutTrai 'Xoá sạch ổ / đổi GPT ⇄ MBR' 56 $true { try { QLO-Sach } catch { Write-AppLog "loi quan ly o: sach: $($_.Exception.Message)" } }
  QLO-TieuDe 'Phân vùng đang chọn' 96
  QLO-NutTrai 'Tạo phân vùng' 114 $false { try { QLO-Tao } catch { Write-AppLog "loi quan ly o: tao: $($_.Exception.Message)" } }
  QLO-NutTrai 'Định dạng' 142 $false { try { QLO-DinhDang } catch { Write-AppLog "loi quan ly o: dinh dang: $($_.Exception.Message)" } }
  QLO-NutTrai 'Thu nhỏ / Nới rộng' 170 $false { try { QLO-CoNoi } catch { Write-AppLog "loi quan ly o: co noi: $($_.Exception.Message)" } }
  QLO-NutTrai 'Đổi chữ ổ, nhãn' 198 $false { try { QLO-DoiTen } catch { Write-AppLog "loi quan ly o: doi ten: $($_.Exception.Message)" } }
  QLO-NutTrai 'Xoá phân vùng' 226 $true { try { QLO-Xoa } catch { Write-AppLog "loi quan ly o: xoa: $($_.Exception.Message)" } }
  $script:qloLc = New-Object Windows.Forms.Label; $script:qloLc.Font = $script:qloFd; $script:qloLc.SetBounds(12, 266, 200, 20); $script:qloTrai.Controls.Add($script:qloLc)
  $script:qloLb = New-Object Windows.Forms.ListBox; $script:qloLb.BorderStyle = 'None'; $script:qloLb.BackColor = QLO-Mau 246 247 249; $script:qloLb.ForeColor = QLO-Mau 46 125 87; $script:qloLb.HorizontalScrollbar = $false; $script:qloLb.SelectionMode = 'None'
  # 18/12: moi thao tac cho tu xuong dong trong khung 200 diem (truoc phai keo thanh cuon ngang moi doc het)
  $script:qloLb.DrawMode = 'OwnerDrawVariable'
  $script:qloLb.Add_MeasureItem({ param($qloS, $qloE) try { if ($qloE.Index -ge 0) { $qloCao = [int][math]::Ceiling([double]$qloE.Graphics.MeasureString("$($qloS.Items[$qloE.Index])", $qloS.Font, [int]([math]::Max(60, $qloS.ClientSize.Width - 4))).Height) + 4; $qloE.ItemHeight = [int][math]::Min([double]250, [math]::Max([double]18, [double]$qloCao)) } } catch {} })
  $script:qloLb.Add_DrawItem({ param($qloS, $qloE) try { if ($qloE.Index -ge 0) { $qloBn = New-Object Drawing.SolidBrush($qloS.BackColor); $qloBc = New-Object Drawing.SolidBrush($qloS.ForeColor); try { $qloE.Graphics.FillRectangle($qloBn, $qloE.Bounds); $qloE.Graphics.DrawString("$($qloS.Items[$qloE.Index])", $qloS.Font, $qloBc, (New-Object Drawing.RectangleF(($qloE.Bounds.X + 1), ($qloE.Bounds.Y + 2), ($qloE.Bounds.Width - 3), ($qloE.Bounds.Height - 2)))) } finally { $qloBn.Dispose(); $qloBc.Dispose() } } } catch {} })
  $script:qloLb.SetBounds(12, 288, 200, [math]::Max(40, $qloTh - 288 - 52)); $script:qloTrai.Controls.Add($script:qloLb)
  $script:qloBa = New-Object Windows.Forms.Button; $script:qloBa.Text = '✓ Áp dụng'; $script:qloBa.FlatStyle = 'Flat'; $script:qloBa.FlatAppearance.BorderSize = 0; $script:qloBa.BackColor = QLO-Mau 31 95 191; $script:qloBa.ForeColor = [Drawing.Color]::White; $script:qloBa.Font = $script:qloFd
  $script:qloBa.SetBounds(12, ($qloTh - 44), 100, 34); $script:qloTrai.Controls.Add($script:qloBa); $script:qloBa.Add_Click({ try { QLO-ApDung } catch { Write-AppLog "loi quan ly o: ap dung: $($_.Exception.Message)"; Msg "LỖI khi áp dụng: $($_.Exception.Message)" } })
  $script:qloBh = New-Object Windows.Forms.Button; $script:qloBh.Text = '↶ Hoàn tác'; $script:qloBh.FlatStyle = 'Flat'; $script:qloBh.BackColor = [Drawing.Color]::White; $script:qloBh.SetBounds(118, ($qloTh - 44), 94, 34); $script:qloTrai.Controls.Add($script:qloBh)
  $script:qloBh.Add_Click({ try { if ($script:qloCho.Count) { $script:qloCho.RemoveAt($script:qloCho.Count - 1); QLO-VeLai } } catch {} })
  # bang + so do
  $qloSoO = [math]::Max(1, @($script:qloThat).Count); $qloMh = [math]::Min(12 + 66 * $qloSoO, [math]::Max(80, [int]($qloTh * 0.42)))
  $qloRw = $qloW - 220
  $script:qloLv = New-Object Windows.Forms.ListView; $script:qloLv.View = 'Details'; $script:qloLv.FullRowSelect = $true; $script:qloLv.MultiSelect = $false; $script:qloLv.HideSelection = $true; $script:qloLv.BorderStyle = 'None'; $script:qloLv.HeaderStyle = 'Nonclickable'
  $script:qloLv.SetBounds(228, 46, ($qloRw - 16), ($qloTh - $qloMh - 12)); $script:qloKhung.Controls.Add($script:qloLv)
  $qloCw = $qloRw - 16 - 22
  foreach ($qloC in @(@('Phân vùng', 0.34), @('Dung lượng', 0.13), @('Đã dùng', 0.13), @('Còn trống', 0.13), @('Định dạng', 0.11), @('Loại', 0.16))) { [void]$script:qloLv.Columns.Add($qloC[0], [int]($qloCw * $qloC[1])) }
  $script:qloLv.Add_MouseUp({ param($qloS, $qloE) try { $qloIt = $script:qloLv.GetItemAt(6, $qloE.Y); if ($qloIt -and $qloIt.Tag) { $script:qloChon = @{ o = [int]$qloIt.Tag.o; off = [long]$qloIt.Tag.off }; QLO-VeLai } } catch {} })
  $qloCuon = New-Object Windows.Forms.Panel; $qloCuon.AutoScroll = $true; $qloCuon.BackColor = QLO-Mau 246 247 249; $qloCuon.SetBounds(220, (42 + $qloTh - $qloMh), $qloRw, $qloMh); $script:qloKhung.Controls.Add($qloCuon)
  $script:qloVe = New-Object Windows.Forms.Panel; $script:qloVe.BackColor = QLO-Mau 246 247 249; $script:qloVe.SetBounds(0, 0, ($qloRw - 20), 78); $qloCuon.Controls.Add($script:qloVe)
  try { $script:qloVe.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'Instance,NonPublic').SetValue($script:qloVe, $true, $null) } catch {}
  $script:qloVe.Add_Paint({ param($qloS, $qloE) try { QLO-Ve $qloE.Graphics } catch { try { Write-AppLog "loi quan ly o: ve: $($_.Exception.Message)" } catch {} } })
  $script:qloVe.Add_MouseDown({ param($qloS, $qloE) try { foreach ($qloX in $script:qloO2) { if ($qloX.r.Contains($qloE.X, $qloE.Y)) { $script:qloChon = @{ o = $qloX.o; off = [long]$qloX.off }; QLO-VeLai; break } } } catch {} })
  # chan trang
  $script:qloTt = New-Object Windows.Forms.Label; $script:qloTt.SetBounds(12, ($qloH - 28), ($qloW - 430), 22); $script:qloTt.ForeColor = QLO-Mau 27 31 36; $script:qloF.Controls.Add($script:qloTt)
  $qloGc = New-Object Windows.Forms.Label; $qloGc.Text = 'Chưa ghi gì vào ổ cho tới khi bấm Áp dụng'; $qloGc.AutoEllipsis = $true; $qloGc.TextAlign = 'MiddleRight'; $qloGc.ForeColor = QLO-Mau 106 114 125; $qloGc.SetBounds(($qloW - 420), ($qloH - 28), 410, 22); $script:qloF.Controls.Add($qloGc)
  $script:qloF.Add_FormClosing({ param($qloS, $qloE) try { if (-not $script:qloKhung.Enabled) { $qloE.Cancel = $true; return }; if ($script:qloCho.Count -and [TmnBox]::Show('Còn thao tác chờ chưa Áp dụng. Đóng thì bỏ hết, ổ không đổi gì. Đóng?', 'Quản lý ổ', 'YesNo', 'Warning') -ne 'Yes') { $qloE.Cancel = $true } } catch {} })
  QLO-VeLai
  if (-not @($script:qloThat).Count) { $script:qloTt.Text = 'KHÔNG THẤY Ổ CỨNG NÀO trong máy (USB boot và ổ cắm ngoài không tính).' }
  Write-AppLog "quan ly o: mo man | $(@($script:qloThat).Count) o | $($qloW)x$($qloH)"
  try { [void]$script:qloF.ShowDialog($form) } finally { $script:qloF.Dispose(); $script:qloFs.Dispose(); $script:qloFd.Dispose(); $script:qloFh.Dispose() }
}
if ($script:InPE) {
  try {
    if (-not (Get-Command DDO-DanhSach -ErrorAction SilentlyContinue)) { throw 'thieu tep 45-dinh-dang-o' }
    # sep 15/12 11:38: khong them nut len hang tren -> dua vao menu Tien ich; app khong co menu do thi moi dung nut
    $bQuanLyO = $null; try { $tmnMenuTi = $null; if ($miB -is [Windows.Forms.ToolStripItem] -and $miB.Owner -is [Windows.Forms.ContextMenuStrip]) { $tmnMenuTi = $miB.Owner }; if ($tmnMenuTi) { $bQuanLyO = $tmnMenuTi.Items.Add('Quản lý ổ (chia, định dạng, đổi cỡ)') } } catch { $bQuanLyO = $null }
    if (-not $bQuanLyO) { $bQuanLyO = Btn 'Quản lý ổ' 110; $bar.Controls.Add($bQuanLyO) }
    $bQuanLyO.Add_Click({ try { QLO-Mo } catch { Write-AppLog "loi quan ly o: mo man: $($_.Exception.Message)"; Msg "Chưa mở được màn Quản lý ổ: $($_.Exception.Message)" } })
  } catch { try { Write-AppLog "loi quan ly o: them nut: $($_.Exception.Message)" } catch {} }
}
