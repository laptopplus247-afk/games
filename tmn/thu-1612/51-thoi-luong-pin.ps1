# tools\mo-rong\51-thoi-luong-pin.ps1 - bai "Test thời lượng pin" 3 muc tai (sep giao 13/11 #27, nhac lai 15/12 09:41).
# Rut sac, chon muc tai (Nhe / Vua / Nang) + thoi gian do; app tu tao tai CPU dung muc, giu man hinh sang, doc pin moi 5 giay
# bang lib\TmnPin.cs (cung nguon voi o Pin da dat, chay ca trong boot lan Windows) roi tinh so W trung binh va so gio dung khi sac day.
# Tu dung khi het gio, khi pin con 8%, hoac khi tho bam Dung. Khong dung bai "Đo pin" / "Sạc, hao pin" co san.
function TLP-Nap {
  if (-not ('TmnTai' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.Threading; using System.Runtime.InteropServices; using System.Diagnostics;
public static class TmnTai {
  [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint f);
  public static volatile bool Dung = true;
  // so luong luong + phan tram ban (0-100) moi 100 ms
  public static void BatDau(int luong, int phanTram) {
    Dung = true; Thread.Sleep(150); Dung = false;
    for (int i = 0; i < luong; i++) {
      Thread t = new Thread(delegate() {
        Stopwatch sw = new Stopwatch(); double x = 1.0001;
        while (!Dung) { sw.Restart(); while (sw.ElapsedMilliseconds < phanTram && !Dung) { for (int k = 0; k < 20000; k++) x = Math.Sqrt(x * 1.0000001 + k); } if (phanTram < 100) Thread.Sleep(100 - phanTram); }
      });
      t.IsBackground = true; t.Priority = ThreadPriority.BelowNormal; t.Start();
    }
  }
  public static void GiuSang(bool bat) { SetThreadExecutionState(bat ? 0x80000003u : 0x80000000u); }
}
'@ -ErrorAction Stop
  }
  $tlpCs = Join-Path $LibDir 'TmnPin.cs'
  if (-not ('TmnPin' -as [type])) { if (-not (Test-Path -LiteralPath $tlpCs)) { throw 'thiếu lib\TmnPin.cs' }; Add-Type -Path $tlpCs -ErrorAction Stop }
}
function TLP-Doc {
  # tra ve @{con; day; thietKe; sac} (mWh) hoac $null
  $tlpP = @([TmnPin]::Read(2000) | Where-Object { $_.HasStatus -and $_.Remaining -gt 0 -and $_.Remaining -lt 1000000 -and $_.Full -gt 0 -and $_.Full -lt 1000000 })
  if (-not $tlpP.Count) { return $null }
  [long]$tlpCon = 0; [long]$tlpDay = 0; [long]$tlpTk = 0; $tlpSac = $false
  foreach ($tlpB in $tlpP) { $tlpCon += $tlpB.Remaining; $tlpDay += $tlpB.Full; if ($tlpB.Design -gt 0 -and $tlpB.Design -lt 1000000) { $tlpTk += $tlpB.Design }; if ($tlpB.PowerState -band 1) { $tlpSac = $true } }
  @{ con = $tlpCon; day = $tlpDay; thietKe = $tlpTk; sac = $tlpSac }
}
function TLP-Gio([double]$tlpH) { if ($tlpH -le 0) { return '?' }; "{0} giờ {1:00} phút" -f [math]::Floor($tlpH), [math]::Floor(($tlpH % 1) * 60) }
function TLP-Xong([string]$tlpLyDo) {
  try { $script:tlpTm.Stop() } catch {}; [TmnTai]::Dung = $true; try { [TmnTai]::GiuSang($false) } catch {}
  $script:tlpChay = $false; try { $script:tlpDhL.ForeColor = [Drawing.Color]::White; $script:tlpDhN.Text = 'đã dừng' } catch {}; $script:tlpBd.Text = 'Bắt đầu đo'; foreach ($tlpC in @($script:tlpR1, $script:tlpR2, $script:tlpR3, $script:tlpCt)) { $tlpC.Enabled = $true }
  $tlpPhut = 0.0; if ($script:tlpT0) { $tlpPhut = ((Get-Date) - $script:tlpT0).TotalMinutes }
  $tlpB = $null; try { $tlpB = TLP-Doc } catch {}
  $tlpDung = 0; if ($tlpB -and $script:tlpCon0) { $tlpDung = [long]$script:tlpCon0 - [long]$tlpB.con }
  if ($tlpPhut -lt 3 -or $tlpDung -lt 300) { $script:tlpTt.Text = "$tlpLyDo Đo quá ngắn (dưới 3 phút hoặc pin chưa tụt đủ) nên chưa tính được. Đo lại ít nhất 5 phút."; Write-AppLog "thoi luong pin: bo | muc $($script:tlpMuc) | $([math]::Round($tlpPhut, 1)) phut | tut $tlpDung mWh"; return }
  $tlpW = ($tlpDung / 1000.0) / ($tlpPhut / 60.0); $tlpH = ($tlpB.day / 1000.0) / $tlpW; $tlpHm = $(if ($tlpB.thietKe) { ($tlpB.thietKe / 1000.0) / $tlpW } else { 0 })
  $tlpDong = "$($script:tlpMuc): $([math]::Round($tlpW, 1)) W · khoảng $(TLP-Gio $tlpH) khi sạc đầy$(if ($tlpHm) { " (pin mới: $(TLP-Gio $tlpHm))" }) · đo $([math]::Round($tlpPhut)) phút, pin $([math]::Round(100.0 * $script:tlpCon0 / $tlpB.day))% → $([math]::Round(100.0 * $tlpB.con / $tlpB.day))%"
  $script:tlpKq[$script:tlpMuc] = $tlpDong
  try { $script:tlpDg.ForeColor = [Drawing.Color]::FromArgb(23, 131, 74); $script:tlpDg.Text = '✓ Đã đo  ·  ' + ((@('Nhẹ', 'Vừa', 'Nặng') | Where-Object { $script:tlpKq[$_] } | ForEach-Object { ("$($script:tlpKq[$_])" -split ' · ')[0..1] -join ' ' }) -join '  ·  '); $script:TT.SetToolTip($script:tlpDg, $script:tlpDg.Text) } catch {}
  $script:tlpLk.Text = (@('Nhẹ', 'Vừa', 'Nặng') | ForEach-Object { if ($script:tlpKq[$_]) { $script:tlpKq[$_] } else { "$($_): chưa đo" } }) -join "`r`n"
  $script:tlpTt.Text = "$tlpLyDo Đã ghi kết quả mức $($script:tlpMuc)."
  Write-AppLog ("thoi luong pin: muc $($script:tlpMuc) | $([math]::Round($tlpW, 1)) W | $([math]::Round($tlpPhut, 1)) phut | tut $tlpDung mWh | day $($tlpB.day) thiet ke $($tlpB.thietKe) | uoc $([math]::Round($tlpH, 2)) gio")
  # dua so do vao dong "Ước thời gian dùng" cua bang thong so (lay muc Vua, khong co thi muc vua do)
  try { if ($script:tlpMuc -eq 'Vừa' -or -not $script:tlpKq['Vừa']) { $script:BatMeas = @{ w = $tlpW; min = $tlpPhut; rem = $tlpB.con; src = 'batlog' }; Refresh-Battery } } catch {}
}
function TLP-Nhip {
  $tlpB = $null; try { $tlpB = TLP-Doc } catch {}
  if (-not $tlpB) { $script:tlpHong++; if ($script:tlpHong -ge 6) { TLP-Xong 'Không đọc được pin nữa, đã dừng.' }; return }
  $script:tlpHong = 0
  if ($tlpB.sac) { $script:tlpTt.Text = 'ĐANG CẮM SẠC: rút sạc ra thì app mới bắt đầu tính.'; $script:tlpT0 = $null; $script:tlpCon0 = $null; return }
  if (-not $script:tlpT0) { $script:tlpT0 = Get-Date; $script:tlpCon0 = $tlpB.con; return }
  $tlpPhut = ((Get-Date) - $script:tlpT0).TotalMinutes; $tlpDung = [long]$script:tlpCon0 - [long]$tlpB.con; $tlpPt = [math]::Round(100.0 * $tlpB.con / $tlpB.day)
  $tlpS = "Đang đo mức $($script:tlpMuc): $([math]::Floor($tlpPhut)) phút $(if ($script:tlpHan) { "/ $($script:tlpHan) phút" } else { '(tới khi pin còn 8%)' }) · pin $tlpPt%"
  if ($tlpPhut -ge 2 -and $tlpDung -gt 0) { $tlpW = ($tlpDung / 1000.0) / ($tlpPhut / 60.0); $tlpS += " · $([math]::Round($tlpW, 1)) W · ước $(TLP-Gio (($tlpB.day / 1000.0) / $tlpW)) khi sạc đầy" }
  $script:tlpTt.Text = $tlpS
  if ($tlpPt -le 8) { TLP-Xong 'Pin còn 8%, tự dừng để máy không sập nguồn.'; return }
  if ($script:tlpHan -and $tlpPhut -ge $script:tlpHan) { TLP-Xong 'Hết thời gian đo.'; return }
}
function TLP-BatDau {
  if ($script:tlpChay) { TLP-Xong 'Thợ bấm dừng.'; return }
  $tlpB = TLP-Doc; if (-not $tlpB) { Msg 'Không đọc được pin trên máy này (máy không có pin hoặc pin hỏng).'; return }
  if ([math]::Round(100.0 * $tlpB.con / $tlpB.day) -le 15) { Msg 'Pin đang dưới 15%. Sạc lên rồi mới đo.'; return }
  $script:tlpMuc = $(if ($script:tlpR3.Checked) { 'Nặng' } elseif ($script:tlpR2.Checked) { 'Vừa' } else { 'Nhẹ' })
  $script:tlpHan = @(5, 10, 20, 30, 60, 0)[[math]::Max(0, $script:tlpCt.SelectedIndex)]
  $tlpNhan = [math]::Max(1, [Environment]::ProcessorCount)
  if ($script:tlpMuc -eq 'Nặng') { [TmnTai]::BatDau($tlpNhan, 100) } elseif ($script:tlpMuc -eq 'Vừa') { [TmnTai]::BatDau([math]::Max(1, [int]($tlpNhan / 2)), 50) } else { [TmnTai]::BatDau(1, 10) }
  [TmnTai]::GiuSang($true)
  try { $script:tlpDhL.Text = '00:00:00'; $script:tlpDhN.Text = 'thời gian đã đo' } catch {}; $script:tlpChay = $true; $script:tlpT0 = $null; $script:tlpCon0 = $null; $script:tlpHong = 0
  $script:tlpBd.Text = 'Dừng'; foreach ($tlpC in @($script:tlpR1, $script:tlpR2, $script:tlpR3, $script:tlpCt)) { $tlpC.Enabled = $false }
  $script:tlpTt.Text = $(if ($tlpB.sac) { 'ĐANG CẮM SẠC: rút sạc ra thì app mới bắt đầu tính.' } else { 'Bắt đầu đo...' })
  Write-AppLog "thoi luong pin: bat dau | muc $($script:tlpMuc) | han $($script:tlpHan) phut | $tlpNhan nhan"
  $script:tlpTm.Start()
}
function TLP-Mo {
  TLP-Nap
  if (-not $script:tlpKq) { $script:tlpKq = @{} }; $script:tlpChay = $false
  $script:tlpF = New-Object Windows.Forms.Form; $script:tlpF.Text = 'Test thời lượng pin'; $script:tlpF.StartPosition = 'CenterParent'; $script:tlpF.FormBorderStyle = 'FixedDialog'; $script:tlpF.MaximizeBox = $false; $script:tlpF.MinimizeBox = $false
  $script:tlpF.BackColor = [Drawing.Color]::White; $script:tlpF.ForeColor = [Drawing.Color]::FromArgb(27, 31, 36); $script:tlpF.Font = New-Object Drawing.Font('Segoe UI', 9.5); $script:tlpF.ClientSize = New-Object Drawing.Size(640, 476)
  $tlpL = New-Object Windows.Forms.Label; $tlpL.SetBounds(16, 12, 608, 40); $tlpL.Text = 'Rút sạc, chọn mức tải và thời gian đo. App tự tạo tải, giữ màn hình sáng, đo pin tụt thật rồi tính số giờ dùng khi sạc đầy. Để nguyên độ sáng màn hình như khách dùng.'; $script:tlpF.Controls.Add($tlpL)
  $script:tlpR1 = New-Object Windows.Forms.RadioButton; $script:tlpR1.Text = 'Nhẹ: văn phòng, đọc web (CPU gần như nghỉ)'; $script:tlpR1.SetBounds(16, 60, 600, 24)
  $script:tlpR2 = New-Object Windows.Forms.RadioButton; $script:tlpR2.Text = 'Vừa: xem phim, học online (CPU khoảng 25%)'; $script:tlpR2.SetBounds(16, 86, 600, 24); $script:tlpR2.Checked = $true
  $script:tlpR3 = New-Object Windows.Forms.RadioButton; $script:tlpR3.Text = 'Nặng: chơi game, dựng hình (CPU 100%)'; $script:tlpR3.SetBounds(16, 112, 600, 24)
  $tlpL2 = New-Object Windows.Forms.Label; $tlpL2.Text = 'Thời gian đo:'; $tlpL2.SetBounds(16, 148, 100, 22)
  $script:tlpCt = New-Object Windows.Forms.ComboBox; $script:tlpCt.DropDownStyle = 'DropDownList'; $script:tlpCt.SetBounds(120, 144, 260, 24)
  [void]$script:tlpCt.Items.AddRange(@('5 phút (nhanh, sai số lớn)', '10 phút', '20 phút', '30 phút (nên dùng)', '60 phút', 'Xả tới khi pin còn 8% (đo thật nhất)')); $script:tlpCt.SelectedIndex = 1
  $script:tlpBd = New-Object Windows.Forms.Button; $script:tlpBd.Text = 'Bắt đầu đo'; $script:tlpBd.FlatStyle = 'Flat'; $script:tlpBd.FlatAppearance.BorderSize = 0; $script:tlpBd.BackColor = [Drawing.Color]::FromArgb(31, 95, 191); $script:tlpBd.ForeColor = [Drawing.Color]::White; $script:tlpBd.SetBounds(400, 140, 130, 32)
  # 17/12 (sep 09:26: "hien dang dong ho dem gio"): dong ho so to dem thoi gian da do, moi giay nhay 1 lan
  $script:tlpDhL = New-Object Windows.Forms.Label; $script:tlpDhL.SetBounds(16, 182, 608, 64); $script:tlpDhL.TextAlign = 'MiddleCenter'; $script:tlpDhL.Font = New-Object Drawing.Font('Consolas', 34, [Drawing.FontStyle]::Bold); $script:tlpDhL.BackColor = [Drawing.Color]::FromArgb(17, 24, 39); $script:tlpDhL.ForeColor = [Drawing.Color]::FromArgb(160, 170, 185); $script:tlpDhL.Text = '00:00:00'
  $script:tlpDhN = New-Object Windows.Forms.Label; $script:tlpDhN.SetBounds(16, 246, 608, 20); $script:tlpDhN.TextAlign = 'MiddleCenter'; $script:tlpDhN.BackColor = [Drawing.Color]::FromArgb(17, 24, 39); $script:tlpDhN.ForeColor = [Drawing.Color]::FromArgb(160, 170, 185); $script:tlpDhN.Font = New-Object Drawing.Font('Segoe UI', 8.5); $script:tlpDhN.Text = 'thời gian đã đo'
  $script:tlpTt = New-Object Windows.Forms.Label; $script:tlpTt.SetBounds(16, 272, 608, 44); $script:tlpTt.ForeColor = [Drawing.Color]::FromArgb(31, 95, 191); $script:tlpTt.Text = 'Chưa đo.'
  $tlpL3 = New-Object Windows.Forms.Label; $tlpL3.Text = 'KẾT QUẢ 3 MỨC'; $tlpL3.Font = New-Object Drawing.Font('Segoe UI', 7.5); $tlpL3.ForeColor = [Drawing.Color]::FromArgb(106, 114, 125); $tlpL3.SetBounds(16, 320, 300, 16)
  $script:tlpLk = New-Object Windows.Forms.Label; $script:tlpLk.SetBounds(16, 340, 608, 84); $script:tlpLk.BackColor = [Drawing.Color]::FromArgb(246, 247, 249); $script:tlpLk.Padding = '8,6,8,6'
  $script:tlpLk.Text = (@('Nhẹ', 'Vừa', 'Nặng') | ForEach-Object { if ($script:tlpKq[$_]) { $script:tlpKq[$_] } else { "$($_): chưa đo" } }) -join "`r`n"
  $tlpDg = New-Object Windows.Forms.Button; $tlpDg.Text = 'Đóng'; $tlpDg.FlatStyle = 'Flat'; $tlpDg.SetBounds(534, 434, 90, 32)
  $script:tlpF.Controls.AddRange(@($script:tlpR1, $script:tlpR2, $script:tlpR3, $tlpL2, $script:tlpCt, $script:tlpBd, $script:tlpDhL, $script:tlpDhN, $script:tlpTt, $tlpL3, $script:tlpLk, $tlpDg))
  $script:tlpTm = New-Object Windows.Forms.Timer; $script:tlpTm.Interval = 5000
  $script:tlpTm.Add_Tick({ try { TLP-Nhip } catch { try { Write-AppLog "loi thoi luong pin: nhip: $($_.Exception.Message)" } catch {} } })
  $script:tlpDh = New-Object Windows.Forms.Timer; $script:tlpDh.Interval = 1000
  $script:tlpDh.Add_Tick({ try { if ($script:tlpChay) { if ($script:tlpT0) { $tlpTs = (Get-Date) - $script:tlpT0; $script:tlpDhL.ForeColor = [Drawing.Color]::FromArgb(74, 222, 128); $script:tlpDhL.Text = '{0:00}:{1:00}:{2:00}' -f [math]::Floor($tlpTs.TotalHours), $tlpTs.Minutes, $tlpTs.Seconds; $script:tlpDhN.Text = $(if ($script:tlpHan) { $tlpCl = [math]::Max(0, [int]($script:tlpHan * 60 - $tlpTs.TotalSeconds)); 'thời gian đã đo · còn {0:00}:{1:00}' -f [math]::Floor($tlpCl / 60), ($tlpCl % 60) } else { 'thời gian đã đo · chạy tới khi pin còn 8%' }) } else { $script:tlpDhL.ForeColor = [Drawing.Color]::FromArgb(250, 204, 21); $script:tlpDhL.Text = '00:00:00'; $script:tlpDhN.Text = 'chờ rút sạc' } } } catch {} })
  $script:tlpDh.Start()
  $script:tlpBd.Add_Click({ try { TLP-BatDau } catch { Write-AppLog "loi thoi luong pin: $($_.Exception.Message)"; try { [TmnTai]::Dung = $true; [TmnTai]::GiuSang($false) } catch {}; Msg "Chưa đo được: $($_.Exception.Message)" } })
  $tlpDg.Add_Click({ $script:tlpF.Close() })
  $script:tlpF.Add_FormClosing({ param($tlpS, $tlpE) try { if ($script:tlpChay) { if ([TmnBox]::Show('Đang đo pin. Dừng và đóng?', 'Test thời lượng pin', 'YesNo', 'Warning') -ne 'Yes') { $tlpE.Cancel = $true; return }; TLP-Xong 'Thợ đóng màn.' } } catch {} })
  try { [void]$script:tlpF.ShowDialog($form) } finally { try { $script:tlpDh.Stop(); $script:tlpDh.Dispose() } catch {}; try { $script:tlpTm.Stop(); $script:tlpTm.Dispose() } catch {}; try { [TmnTai]::Dung = $true; [TmnTai]::GiuSang($false) } catch {}; $script:tlpF.Dispose() }
}
try {
  # v3 (sep 15/12 11:38): KHONG dat nut o hang tren; them 1 dong vao trang Test sau, ngay duoi dong Do pin.
  # Lay nguyen kich thuoc, vi tri, co chu tu dong "Do pin" (app da phong theo man hinh) de dong moi thang hang voi cac dong khac.
  $tlpMoc = @($deepPanel.Controls | Where-Object { "$($_.Tag)" -eq 'batlog' }) | Select-Object -First 1
  $tlpMt = $script:TestLbl['batlog']; $tlpMb = $script:TestBtn['batlog']; $tlpMc = $script:TestCB['batlog']
  # v5: trong boot nut cua dong Do pin co kieu khac (vien xanh, rong hon) -> lay kieu nut + vi tri chu trang thai cua KIEU NUT CO NHIEU DONG NHAT trong trang Test sau
  $tlpNhom = @{}; foreach ($tlpId in @('stress', 'cpubench', 'disk', 'diskw', 'smartst', 'ram', 'gpu', 'events', 'batlog')) { $tlpB2 = $script:TestBtn[$tlpId]; $tlpT2 = $script:TestLbl[$tlpId]; if ($tlpB2 -and $tlpT2 -and $tlpB2.Parent -and $tlpB2.Parent.Parent -eq $deepPanel) { $tlpKhoa = "$($tlpB2.BackColor.ToArgb())|$($tlpB2.Width)|$($tlpB2.Text)"; if (-not $tlpNhom[$tlpKhoa]) { $tlpNhom[$tlpKhoa] = @{ so = 0; b = $tlpB2; t = $tlpT2 } }; $tlpNhom[$tlpKhoa].so++ } }
  $tlpNhat = $null; foreach ($tlpN in $tlpNhom.Values) { if (-not $tlpNhat -or $tlpN.so -gt $tlpNhat.so) { $tlpNhat = $tlpN } }; if ($tlpNhat) { $tlpMb = $tlpNhat.b; $tlpMt = $tlpNhat.t }
  try { Write-AppLog "thoi luong pin: dong mau | $($tlpNhom.Count) kieu nut | lay kieu '$($tlpMb.Text)' rong $($tlpMb.Width)" } catch {}
  $tlpMn = $null; if ($tlpMoc) { $tlpMn = @($tlpMoc.Controls | Where-Object { $_ -is [Windows.Forms.Label] -and $_ -ne $tlpMt }) | Select-Object -First 1 }
  if (-not ($tlpMoc -and $tlpMt -and $tlpMb -and $tlpMn)) { throw 'khong thay dong Do pin trong trang Test sau' }
  $script:tlpMoc = $tlpMoc; $script:tlpMt = $tlpMt
  $script:tlpHang = New-Object Windows.Forms.Panel; $script:tlpHang.Size = $tlpMoc.Size; $script:tlpHang.Margin = $tlpMoc.Margin; $script:tlpHang.BorderStyle = $tlpMoc.BorderStyle; $script:tlpHang.BackColor = $tlpMoc.BackColor; $script:tlpHang.ForeColor = $tlpMoc.ForeColor; $script:tlpHang.Tag = 'tlp-hang'; $script:tlpHang.AccessibleName = "$($tlpMoc.AccessibleName)"
  if ($tlpMc) { $tlpO = New-Object Windows.Forms.CheckBox; $tlpO.AutoSize = $true; $tlpO.Location = $tlpMc.Location; $tlpO.Checked = $false; $tlpO.Enabled = $false; $script:tlpHang.Controls.Add($tlpO); try { $script:TT.SetToolTip($tlpO, 'Bài này phải rút sạc và chọn mức nên không chạy trong hàng chờ') } catch {} }
  $script:tlpIx = [int]($tlpMn.Left * 34 / 60); $script:tlpIc = [int]($tlpMn.Left * 18 / 60)
  $script:tlpTen = $null; $script:tlpMn = $tlpMn
  # v5: app co the phong/doi mau lai sau khi nap tep nay (trong boot) -> moi lan ve lai thi so voi nut mau, lech thi chep lai
  $script:tlpKhop = { try { $tlpA = $script:tlpNut; $tlpM = $script:tlpMb; if ($tlpA -and $tlpM) {
      if ($tlpA.Bounds -ne $tlpM.Bounds) { $tlpA.Bounds = $tlpM.Bounds }; if ($tlpA.Font -ne $tlpM.Font) { $tlpA.Font = $tlpM.Font }
      if (-not $script:tlpCoSkin) {
        if ($tlpA.BackColor.ToArgb() -ne $tlpM.BackColor.ToArgb()) { $tlpA.BackColor = $tlpM.BackColor }; if ($tlpA.ForeColor.ToArgb() -ne $tlpM.ForeColor.ToArgb()) { $tlpA.ForeColor = $tlpM.ForeColor }
        if ($tlpA.FlatStyle -ne $tlpM.FlatStyle) { $tlpA.FlatStyle = $tlpM.FlatStyle }; if ($tlpA.FlatAppearance.BorderSize -ne $tlpM.FlatAppearance.BorderSize) { $tlpA.FlatAppearance.BorderSize = $tlpM.FlatAppearance.BorderSize }; if ($tlpA.FlatAppearance.BorderColor.ToArgb() -ne $tlpM.FlatAppearance.BorderColor.ToArgb()) { $tlpA.FlatAppearance.BorderColor = $tlpM.FlatAppearance.BorderColor }
      }
      if ($script:tlpDg.Left -ne $script:tlpMt.Left) { $script:tlpDg.Left = $script:tlpMt.Left }; if ($script:tlpDg.Font -ne $script:tlpMt.Font) { $script:tlpDg.Font = $script:tlpMt.Font }
      if ($script:tlpTen.Bounds -ne $script:tlpMn.Bounds) { $script:tlpTen.Bounds = $script:tlpMn.Bounds }; if ($script:tlpTen.Font -ne $script:tlpMn.Font) { $script:tlpTen.Font = $script:tlpMn.Font }
      if ($script:tlpHang.Height -ne $script:tlpMoc.Height) { $script:tlpHang.Height = $script:tlpMoc.Height } } } catch {} }
  $script:tlpHang.Add_Paint({ param($tlpS, $tlpE) & $script:tlpKhop; try { if ($script:tlpTen -and $script:tlpTen.ForeColor.ToArgb() -ne $script:tlpMn.ForeColor.ToArgb()) { $script:tlpTen.ForeColor = $script:tlpMn.ForeColor }; if ($tlpS.BackColor.ToArgb() -ne $script:tlpMoc.BackColor.ToArgb()) { $tlpS.BackColor = $script:tlpMoc.BackColor } } catch {}; try { $tlpIn = Get-TmnIconName $tlpS.AccessibleName; if ($tlpIn) { Draw-TmnIcon $tlpE.Graphics $tlpIn $script:tlpIx ([int](($tlpS.ClientSize.Height - $script:tlpIc) / 2)) $script:tlpIc $TH.cyan } } catch {} })
  $tlpTen = New-Object Windows.Forms.Label; $tlpTen.Text = 'Thời lượng pin (3 mức)'; $tlpTen.Font = $tlpMn.Font; $tlpTen.ForeColor = $tlpMn.ForeColor; $tlpTen.AutoEllipsis = $true; $tlpTen.TextAlign = 'MiddleLeft'; $tlpTen.Location = $tlpMn.Location; $tlpTen.Size = $tlpMn.Size; $script:tlpHang.Controls.Add($tlpTen); $script:tlpTen = $tlpTen
  $tlpNut = New-Object Windows.Forms.Button; $tlpNut.Text = "$($tlpMb.Text)"; $tlpNut.Font = $tlpMb.Font; $tlpNut.FlatStyle = $tlpMb.FlatStyle; $tlpNut.BackColor = $tlpMb.BackColor; $tlpNut.ForeColor = $tlpMb.ForeColor; $tlpNut.Location = $tlpMb.Location; $tlpNut.Size = $tlpMb.Size; $script:tlpHang.Controls.Add($tlpNut); $script:tlpNut = $tlpNut; $script:tlpMb = $tlpMb
  # v7: app co bo ve nut rieng (tools\TmnStyle.ps1: ST-SkinButton, app goi 1 lan o dong 4020 TRUOC khi nap mo-rong) -> nut them sau phai tu dang ky.
  # Dat nen do goc + Tag 'red' de bo ve nhan la nut chinh nhu cac nut "Chay test" khac.
  $script:tlpCoSkin = $false
  try { if ($script:STP -and (Get-Command ST-SkinButton -ErrorAction SilentlyContinue)) { $tlpNut.BackColor = $RED; $tlpNut.ForeColor = [Drawing.Color]::White; $tlpNut.Tag = 'red'; ST-SkinButton $tlpNut; $script:tlpCoSkin = $true } } catch { try { Write-AppLog "thoi luong pin: nut mau: ST-SkinButton: $($_.Exception.Message)" } catch {} }
  try { Write-AppLog "thoi luong pin: nut mau | bo ve rieng $($script:tlpCoSkin) | nen mau $($tlpMb.BackColor.Name) | nen moi $($tlpNut.BackColor.Name)" } catch {}
  $script:tlpDg = New-Object Windows.Forms.Label; $script:tlpDg.Text = 'Chưa test'; $script:tlpDg.Font = $tlpMt.Font; $script:tlpDg.ForeColor = [Drawing.Color]::DimGray; $script:tlpDg.AutoEllipsis = $true; $script:tlpDg.TextAlign = 'MiddleLeft'; $script:tlpDg.Location = $tlpMt.Location; $script:tlpDg.Size = $tlpMt.Size; $script:tlpHang.Controls.Add($script:tlpDg)
  try { $script:TT.SetToolTip($tlpTen, 'Rút sạc, chọn mức Nhẹ / Vừa / Nặng: app tự tạo tải, đo pin tụt thật rồi tính số giờ dùng khi sạc đầy.') } catch {}
  $deepPanel.Controls.Add($script:tlpHang); $deepPanel.Controls.SetChildIndex($script:tlpHang, $deepPanel.Controls.GetChildIndex($tlpMoc) + 1)
  # dong moi luon theo dung be rong cua dong Do pin (khong tu tinh rieng)
  $script:tlpVua = { try { if ($script:tlpHang.Width -ne $script:tlpMoc.Width) { $script:tlpHang.Width = $script:tlpMoc.Width }; if ($script:tlpDg.Width -ne $script:tlpMt.Width) { $script:tlpDg.Width = $script:tlpMt.Width } } catch {} }
  try { $tlpMn.Add_ForeColorChanged({ try { $script:tlpTen.ForeColor = $script:tlpMn.ForeColor; $script:tlpHang.BackColor = $script:tlpMoc.BackColor; $script:tlpHang.Invalidate() } catch {} }) } catch {}
  $tlpMoc.Add_SizeChanged($script:tlpVua); $tlpMt.Add_SizeChanged($script:tlpVua); & $script:tlpVua
  $tlpNut.Add_Click({ try { TLP-Mo } catch { Write-AppLog "loi thoi luong pin: mo man: $($_.Exception.Message)"; Msg "Chưa mở được bài Test thời lượng pin: $($_.Exception.Message)" } })
} catch { try { Write-AppLog "loi thoi luong pin: them nut: $($_.Exception.Message)" } catch {} }
