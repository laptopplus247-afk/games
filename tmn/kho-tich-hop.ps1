# kho-tich-hop.ps1 - gop kho phan mem (phan-mem\kho.json) vao tab Phan mem cu (sep 03/12 11:52)
# Dot-source trong TestMayNhanh.ps1 ngay sau dong: $swQ.Add_TextChanged({ Fill-SwList }) ...
# Giu nguyen giao dien da duyet 12/11: o logo hay dung, danh sach tick kieu Control Panel, 1 nut Cai (n).
# Them: 1 hang loc Tat ca / Mien phi / Tra phi + o chon khoi; danh sach do them du lieu kho; cot Loai ghi khoi + Mien phi/Tra phi.
# Muc co sha (kho Microsoft winget) cai bang nut Cai (n) nhu cu. Muc khong co tren winget: tick thi cai rieng qua KPM-Install (hoi dong y, tai bo cai chinh hang, kiem chu ky).

$script:KhoAll = @(); $script:KhoLoai = 'all'; $script:KhoKhoi = 'Nổi bật'; $script:KhoMax = 300
$khoPs = Join-Path (Split-Path $LibDir -Parent) 'tools\kho-phan-mem.ps1'
$khoJs = Join-Path (Split-Path $LibDir -Parent) 'phan-mem\kho.json'
if (-not (Test-Path $khoJs)) { $khoJs = Join-Path $env:LOCALAPPDATA 'LaptopPlus-PM\kho.json' }
if ((Test-Path $khoPs) -and (Test-Path $khoJs)) {
  try {
    . $khoPs
    $d0 = KPM-Load $khoJs
    foreach ($r in $d0['muc']) {
      $script:KhoAll += [pscustomobject]@{ id = [string]$r['id']; ten = [string]$r['ten']; loai = [string]$r['khoi']; nhom = 'kho'; tick = $false
        tra = ([string]$r['loai'] -eq 'tra-phi'); nb = [bool]$r['nb']; sha = [string]$r['sha']; mt = [string]$r['mt']; nph = [string]$r['nph']; raw = $r }
    }
  } catch { $swS.Text = "Không đọc được kho phần mềm (mã lỗi $('0x{0:X8}' -f $_.Exception.HResult))" }
}

if ($script:KhoAll.Count) {
  # hang loc: dat giua o logo ($swG) va danh sach ($swV)
  $swF = New-Object Windows.Forms.FlowLayoutPanel; $swF.Dock = 'Top'; $swF.Height = 40; $swF.WrapContents = $false; $swF.Padding = '0,4,0,0'
  $script:KhoChip = @{}
  foreach ($k in @(@('all', 'Tất cả'), @('free', 'Miễn phí'), @('paid', 'Trả phí'))) {
    $b = Btn $k[1] 90; $b.Tag = $k[0]; $b.Margin = '0,0,6,0'
    $b.Add_Click({ $script:KhoLoai = $this.Tag; Kho-ToChip; Fill-SwListNow })
    $script:KhoChip[$k[0]] = $b; $swF.Controls.Add($b)
  }
  $lbK = New-Object Windows.Forms.Label; $lbK.Text = 'Danh mục:'; $lbK.AutoSize = $true; $lbK.Margin = '18,7,4,0'; $swF.Controls.Add($lbK)
  $cbK = New-Object Windows.Forms.ComboBox; $cbK.DropDownStyle = 'DropDownList'; $cbK.Width = 230; $cbK.Margin = '0,3,0,0'
  $khoiDem = @{}; foreach ($m in $script:KhoAll) { $khoiDem[$m.loai] = 1 + [int]$khoiDem[$m.loai] }
  $script:KhoKhoiDs = @('Nổi bật') + @($KPMKhoi | Where-Object { $_ -ne 'Nổi bật' -and $_ -ne 'Tất cả danh mục' -and $khoiDem[$_] }) + @($khoiDem.Keys | Where-Object { $KPMKhoi -notcontains $_ } | Sort-Object) + @('Tất cả danh mục')
  foreach ($k in $script:KhoKhoiDs) { $n0 = $(if ($k -eq 'Nổi bật') { @($script:KhoAll | Where-Object { $_.nb }).Count } elseif ($k -eq 'Tất cả danh mục') { $script:KhoAll.Count } else { $khoiDem[$k] }); [void]$cbK.Items.Add("$k ($n0)") }
  $cbK.SelectedIndex = 0
  $cbK.Add_SelectedIndexChanged({ $script:KhoKhoi = $script:KhoKhoiDs[$cbK.SelectedIndex]; Fill-SwListNow })
  $swF.Controls.Add($cbK)
  $swI.Controls.Add($swF); $swF.BringToFront(); $swV.BringToFront()   # thu tu dock: swTop, swG, swF, roi swV fill
  $swTop.SendToBack(); $swG.BringToFront(); $swG.SendToBack(); $swTop.SendToBack(); $swS.SendToBack()
  $swV.Columns[0].Text = 'Phần mềm'; $swV.Columns[0].Width = 380; $swV.Columns[1].Width = 260
  [void]$swV.Columns.Add('Nhà phát hành', 200)

  function Kho-ToChip { foreach ($k in $script:KhoChip.Keys) { $b = $script:KhoChip[$k]; if ($k -eq $script:KhoLoai) { $b.BackColor = $RED; $b.ForeColor = 'White' } else { $b.BackColor = [Drawing.Color]::Empty; $b.ForeColor = [Drawing.Color]::Empty; $b.UseVisualStyleBackColor = $true } } }
  Kho-ToChip

  # go phim lien tuc: cho 400 ms roi moi loc (16.000 muc)
  $script:KhoTm = New-Object Windows.Forms.Timer; $script:KhoTm.Interval = 400
  $script:KhoTm.Add_Tick({ $script:KhoTm.Stop(); Fill-SwListNow })
  function Fill-SwList { $script:KhoTm.Stop(); $script:KhoTm.Start() }

  function Fill-SwListNow { $q = $swQ.Text.Trim(); $swV.BeginUpdate(); $keep = @{}; foreach ($it in $swV.Items) { if ($it.Checked) { $keep["$($it.Tag.id)"] = $true } }; $swV.Items.Clear()
    $ds = New-Object System.Collections.ArrayList
    if ($script:KhoLoai -ne 'paid' -and $script:KhoKhoi -eq 'Nổi bật' -and -not $q) { foreach ($m in ($script:SwItems | Where-Object { $_.nhom -ne 'hay' } | Sort-Object ten)) { [void]$ds.Add($m) } }
    $daCo = @{}; foreach ($m in $script:SwItems) { $daCo["$($m.id)"] = 1 }
    foreach ($m in $script:KhoAll) {
      if ($daCo[$m.id]) { continue }
      if ($script:KhoLoai -eq 'free' -and $m.tra) { continue }; if ($script:KhoLoai -eq 'paid' -and -not $m.tra) { continue }
      if ($q) { if ("$($m.ten) $($m.nph) $($m.mt) $($m.loai)" -notlike "*$q*") { continue } }
      elseif ($script:KhoKhoi -eq 'Nổi bật') { if (-not $m.nb) { continue } }
      elseif ($script:KhoKhoi -ne 'Tất cả danh mục' -and $m.loai -ne $script:KhoKhoi) { continue }
      [void]$ds.Add($m)
    }
    $tong = $ds.Count; $i = 0
    foreach ($m in $ds) { if ($i -ge $script:KhoMax) { break }; $i++
      if (-not $swImg.Images.ContainsKey("$($m.id)")) { $swImg.Images.Add("$($m.id)", (Sw-Logo $m)) }
      $daCai1 = Tmn-DaCaiCo "$($m.id)"
      $lo = $(if ($m.nhom -eq 'kho') { "$($m.loai) · $(if ($m.tra) { 'Trả phí' } else { 'Miễn phí' })" } else { "$($m.loai)" })
      $it = New-Object Windows.Forms.ListViewItem("$($m.ten)"); $it.ImageKey = "$($m.id)"; [void]$it.SubItems.Add("$(if ($daCai1) { "$lo · đã cài" } else { $lo })"); [void]$it.SubItems.Add("$($m.nph)")
      $it.Tag = $m; $it.Checked = (-not $daCai1) -and [bool]$keep["$($m.id)"]; if ($daCai1) { $it.ForeColor = [Drawing.Color]::FromArgb(23, 131, 74) } elseif ($m.tra) { $it.ForeColor = [Drawing.Color]::FromArgb(176, 0, 32) }
      try { $it.ToolTipText = "$($m.mt)" } catch {}
      [void]$swV.Items.Add($it) }
    $swV.EndUpdate(); [void](Sw-Count)
    $swS.Text = $(if ($tong -gt $script:KhoMax) { "Hiện $($script:KhoMax)/$tong phần mềm. Gõ tên vào ô tìm để thấy đúng phần mềm cần." } else { "$tong phần mềm. Tích rồi bấm Cài. Phần mềm trả phí: cài bản dùng thử chính hãng, khách tự mua key rồi bấm Nhập key." })
  }
  $swV.ShowItemToolTips = $true

  # muc khong co tren kho Microsoft (khong co sha): khong qua winget, cai rieng bang KPM-Install
  $swV.Add_ItemChecked({ param($s, $e) $m = $e.Item.Tag
    if ($e.Item.Checked -and $m -and $m.nhom -eq 'kho' -and -not $m.sha) {
      $e.Item.Checked = $false
      try { KPM-Install $m.raw $swS } catch { $swS.Text = "Lỗi cài $($m.ten)." }
    } })
  # nhap dup: mo trang hang de xem thong tin
  $swV.Add_DoubleClick({ $it = $swV.SelectedItems | Select-Object -First 1; if ($it -and $it.Tag.raw -and $it.Tag.raw['web']) { try { Start-Process ([string]$it.Tag.raw['web']) } catch {} } })

  $bSwFind.Visible = $false   # da co ca kho, khong can tim winget rieng
  Fill-SwListNow
}
