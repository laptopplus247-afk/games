# tools\mo-rong\52-test-quat.ps1 - bai "Test quạt" (sep hoi 16/12 10:46 "May co lam duoc Test Fan khong").
# Bam 1 lan: 10 giay do luc nghi -> 90 giay CPU 100% -> 60 giay nghi. Doc nhiet CPU + so vong quat bang Get-Sensors cua app (LibreHardwareMonitor).
# May doc duoc quat: cham theo so vong co tang khi nong khong. May khong doc duoc quat: cham gian tiep theo toc do ha nhiet + tho xac nhan nghe quat.
# KHONG ep quat bang lenh rieng cua hang (khong driver can thiep sau). Khong sua bai "Test nong CPU" da co.
function TQU-Nap {
  if (-not ('TmnTaiQ' -as [type])) {
    Add-Type -TypeDefinition @'
using System; using System.Threading; using System.Runtime.InteropServices;
public static class TmnTaiQ {
  [DllImport("kernel32.dll")] static extern uint SetThreadExecutionState(uint f);
  public static volatile bool Dung = true;
  public static void BatDau(int luong) {
    Dung = true; Thread.Sleep(150); Dung = false;
    for (int i = 0; i < luong; i++) {
      Thread t = new Thread(delegate() { double x = 1.0001; while (!Dung) { for (int k = 0; k < 20000; k++) x = Math.Sqrt(x * 1.0000001 + k); } });
      t.IsBackground = true; t.Priority = ThreadPriority.BelowNormal; t.Start();
    }
  }
  public static void GiuSang(bool bat) { SetThreadExecutionState(bat ? 0x80000003u : 0x80000000u); }
}
'@ -ErrorAction Stop
  }
}
function TQU-Doc {
  # tra ve @{ t = nhiet CPU cao nhat hoac $null; q = so vong quat cao nhat (0 neu dung im) hoac $null khi may khong co cam bien quat }
  $tquR = @{ t = $null; q = $null }
  try {
    $tquSn = @(Get-Sensors)
    $tquT = $tquSn | Where-Object { $_.hwType -eq 'Cpu' -and $_.type -eq 'Temperature' -and $_.value -gt 0 -and $_.value -lt 130 } | Sort-Object value -Descending | Select-Object -First 1
    if ($tquT) { $tquR.t = [double]$tquT.value }
    $tquF = @($tquSn | Where-Object { $_.type -eq 'Fan' -and $_.value -ge 0 -and $_.value -lt 20000 } | ForEach-Object { [double]$_.value })
    if ($tquF.Count) { $tquR.q = [double](($tquF | Measure-Object -Maximum).Maximum) }
  } catch {}
  $tquR
}
function TQU-Ghi([string]$tquMuc, [string]$tquChu) {
  # tquMuc: ok / warn / bad
  $script:tquChay = $false; $script:tquPha = 9
  try { $script:tquTm.Stop() } catch {}; try { [TmnTaiQ]::Dung = $true; [TmnTaiQ]::GiuSang($false) } catch {}
  $tquMau = $(if ($tquMuc -eq 'ok') { [Drawing.Color]::FromArgb(26, 127, 55) } elseif ($tquMuc -eq 'warn') { [Drawing.Color]::FromArgb(154, 103, 0) } else { [Drawing.Color]::FromArgb(207, 34, 46) })
  $tquNhan = $(if ($tquMuc -eq 'ok') { 'Đạt' } elseif ($tquMuc -eq 'warn') { 'Cần xem lại' } else { 'Lỗi' })
  try { $script:tquTt.ForeColor = $tquMau; $script:tquTt.Text = "$($tquNhan): $tquChu" } catch {}
  try { $script:tquDg.ForeColor = $tquMau; $script:tquDg.Text = "$tquNhan · $(($tquChu -split '\. ')[0].TrimEnd('.'))"; $script:TT.SetToolTip($script:tquDg, "$tquNhan · $tquChu") } catch {}
  try { $script:tquBd.Text = 'Test lại'; $script:tquBd.Visible = $true; foreach ($tquC in @($script:tquH1, $script:tquH2, $script:tquH3)) { $tquC.Visible = $false } } catch {}
  try { Write-AppLog "test quat: ket qua $tquMuc | $tquChu | nghi $($script:tquT0) C / $($script:tquQ0) v/p | tai $($script:tquT1) C / $($script:tquQ1) v/p | sau nghi $($script:tquT2) C / $($script:tquQ2) v/p" } catch {}
}
function TQU-NhietChu { if ($script:tquT1) { "CPU $([math]::Round($script:tquT0))°C → $([math]::Round($script:tquT1))°C, nghỉ 60 giây còn $([math]::Round($script:tquT2))°C" } else { 'không đọc được nhiệt CPU' } }
function TQU-Cham {
  # het 3 pha -> cham
  $tquCoQ = ($script:tquQ0 -ne $null -or $script:tquQ1 -ne $null)
  $tquNong = ($script:tquT1 -and $script:tquT1 -ge 95)
  if ($tquCoQ) {
    $tquA = [double]$(if ($script:tquQ0 -ne $null) { $script:tquQ0 } else { 0 }); $tquB = [double]$(if ($script:tquQ1 -ne $null) { $script:tquQ1 } else { 0 })
    $tquSo = "quạt $([math]::Round($tquA)) → $([math]::Round($tquB)) vòng/phút, $(TQU-NhietChu)"
    if ($tquB -le 0) {
      if ($script:tquT1 -and $script:tquT1 -ge 80) { TQU-Ghi 'bad' "quạt KHÔNG quay dù CPU lên $([math]::Round($script:tquT1))°C. Kiểm tra quạt, dây quạt."; return }
      # cam bien bao 0 nhung may chua nong: khong ket luan bang so, hoi tho
      $script:tquGhiChu = "cảm biến báo quạt 0 vòng/phút, $(TQU-NhietChu)"; TQU-Hoi; return
    }
    if ($tquNong) { TQU-Ghi 'warn' "quạt có quay nhưng máy quá nóng. $tquSo. Nên vệ sinh, tra keo."; return }
    if ($tquB -ge $tquA * 1.15 -or $tquA -le 0) { TQU-Ghi 'ok' "quạt tăng tốc khi nóng. $tquSo"; return }
    if (-not $script:tquT1 -or $script:tquT1 -lt 75) { TQU-Ghi 'ok' "quạt quay đều, máy mát nên chưa cần tăng tốc. $tquSo"; return }
    TQU-Ghi 'warn' "quạt quay nhưng KHÔNG tăng tốc dù CPU nóng. $tquSo"; return
  }
  # khong co cam bien quat
  $script:tquGhiChu = "máy không cho đọc số vòng quạt, $(TQU-NhietChu)"
  TQU-Hoi
}
function TQU-Hoi {
  $script:tquPha = 4; try { $script:tquTm.Stop() } catch {}; try { [TmnTaiQ]::Dung = $true; [TmnTaiQ]::GiuSang($false) } catch {}
  $script:tquTt.ForeColor = [Drawing.Color]::FromArgb(31, 95, 191)
  $script:tquTt.Text = "Máy này không đọc được số vòng quạt. Lúc CPU chạy nặng vừa rồi, anh/chị có nghe tiếng quạt hoặc thấy gió ở khe tản nhiệt không?"
  $script:tquBd.Visible = $false; foreach ($tquC in @($script:tquH1, $script:tquH2, $script:tquH3)) { $tquC.Visible = $true }
}
function TQU-TraLoi([int]$tquChon) {
  $tquHa = $null; if ($script:tquT1 -and $script:tquT0 -and $script:tquT2 -and ($script:tquT1 - $script:tquT0) -ge 8) { $tquHa = ($script:tquT1 - $script:tquT2) / ($script:tquT1 - $script:tquT0) }
  $tquNong = ($script:tquT1 -and $script:tquT1 -ge 95)
  if ($tquChon -eq 2) { TQU-Ghi 'bad' "thợ không nghe/thấy quạt quay. $($script:tquGhiChu). Kiểm tra quạt."; return }
  if ($tquChon -eq 3) { if ($tquNong) { TQU-Ghi 'warn' "máy không quạt, CPU lên $([math]::Round($script:tquT1))°C. $($script:tquGhiChu)" } else { TQU-Ghi 'ok' "máy không có quạt (tản nhiệt thụ động). $($script:tquGhiChu)" }; return }
  if ($tquNong) { TQU-Ghi 'warn' "thợ nghe quạt quay nhưng máy quá nóng. $($script:tquGhiChu). Nên vệ sinh, tra keo."; return }
  if ($tquHa -ne $null -and $tquHa -lt 0.3) { TQU-Ghi 'warn' "thợ nghe quạt quay nhưng hạ nhiệt chậm. $($script:tquGhiChu)"; return }
  TQU-Ghi 'ok' "thợ xác nhận quạt quay. $($script:tquGhiChu)"
}
function TQU-Nhip {
  $tquD = TQU-Doc; $tquGiay = [int]((Get-Date) - $script:tquLuc).TotalSeconds
  $tquHien = "CPU $(if ($tquD.t) { "$([math]::Round($tquD.t))°C" } else { 'chưa đọc được nhiệt' }) · quạt $(if ($tquD.q -ne $null) { "$([math]::Round($tquD.q)) vòng/phút" } else { 'không đọc được' })"
  if ($script:tquPha -eq 1) {
    if ($tquD.t -and (-not $script:tquT0 -or $tquD.t -lt $script:tquT0)) { $script:tquT0 = $tquD.t }; if ($tquD.q -ne $null -and ($script:tquQ0 -eq $null -or $tquD.q -lt $script:tquQ0)) { $script:tquQ0 = $tquD.q }
    $script:tquTt.Text = "Bước 1/3: đo lúc máy nghỉ $tquGiay/10 giây · $tquHien"
    if ($tquGiay -ge 10) { $script:tquPha = 2; $script:tquLuc = Get-Date; [TmnTaiQ]::BatDau([math]::Max(1, [Environment]::ProcessorCount)); try { Write-AppLog "test quat: bat dau tai | nghi $($script:tquT0) C / $($script:tquQ0) v/p" } catch {} }
    return
  }
  if ($script:tquPha -eq 2) {
    if ($tquD.t -and (-not $script:tquT1 -or $tquD.t -gt $script:tquT1)) { $script:tquT1 = $tquD.t }; if ($tquD.q -ne $null -and ($script:tquQ1 -eq $null -or $tquD.q -gt $script:tquQ1)) { $script:tquQ1 = $tquD.q }
    $script:tquTt.Text = "Bước 2/3: CPU chạy hết công suất $tquGiay/90 giây · $tquHien. Ghé tai nghe quạt, đưa tay ra khe gió."
    if ($tquGiay -ge 90 -or ($tquD.t -and $tquD.t -ge 100)) { $script:tquPha = 3; $script:tquLuc = Get-Date; [TmnTaiQ]::Dung = $true }
    return
  }
  if ($script:tquPha -eq 3) {
    if ($tquD.t) { $script:tquT2 = $tquD.t }; if ($tquD.q -ne $null) { $script:tquQ2 = $tquD.q }
    $script:tquTt.Text = "Bước 3/3: nghỉ cho máy hạ nhiệt $tquGiay/60 giây · $tquHien"
    if ($tquGiay -ge 60) { TQU-Cham }
    return
  }
}
function TQU-BatDau {
  if ($script:tquChay) { TQU-Ghi 'warn' 'thợ bấm dừng giữa chừng, chưa có kết quả.'; return }
  $script:tquT0 = $null; $script:tquT1 = $null; $script:tquT2 = $null; $script:tquQ0 = $null; $script:tquQ1 = $null; $script:tquQ2 = $null; $script:tquGhiChu = ''
  $script:tquChay = $true; $script:tquPha = 1; $script:tquLuc = Get-Date; [TmnTaiQ]::GiuSang($true)
  $script:tquBd.Text = 'Dừng'; $script:tquTt.ForeColor = [Drawing.Color]::FromArgb(31, 95, 191); $script:tquTt.Text = 'Bước 1/3: đo lúc máy nghỉ...'
  $script:tquTm.Start()
}
function TQU-Mo {
  TQU-Nap; $script:tquChay = $false; $script:tquPha = 0
  $script:tquF = New-Object Windows.Forms.Form; $script:tquF.Text = 'Test quạt'; $script:tquF.StartPosition = 'CenterParent'; $script:tquF.FormBorderStyle = 'FixedDialog'; $script:tquF.MaximizeBox = $false; $script:tquF.MinimizeBox = $false
  $script:tquF.BackColor = [Drawing.Color]::White; $script:tquF.ForeColor = [Drawing.Color]::FromArgb(27, 31, 36); $script:tquF.Font = New-Object Drawing.Font('Segoe UI', 9.5); $script:tquF.ClientSize = New-Object Drawing.Size(640, 228)
  $tquL = New-Object Windows.Forms.Label; $tquL.SetBounds(16, 12, 608, 60); $tquL.Text = 'App đo lúc máy nghỉ 10 giây, cho CPU chạy hết công suất 90 giây rồi nghỉ 60 giây, xem quạt có tăng tốc và máy có hạ nhiệt không. Tổng gần 3 phút, nên cắm sạc. Máy không cho đọc số vòng quạt thì cuối bài app hỏi anh/chị 1 câu.'
  $script:tquTt = New-Object Windows.Forms.Label; $script:tquTt.SetBounds(16, 82, 608, 84); $script:tquTt.BackColor = [Drawing.Color]::FromArgb(246, 247, 249); $script:tquTt.Padding = '8,6,8,6'; $script:tquTt.ForeColor = [Drawing.Color]::FromArgb(31, 95, 191); $script:tquTt.Text = 'Đang chuẩn bị...'
  $tquXanh = [Drawing.Color]::FromArgb(31, 95, 191)
  $script:tquBd = New-Object Windows.Forms.Button; $script:tquBd.Text = 'Dừng'; $script:tquBd.FlatStyle = 'Flat'; $script:tquBd.FlatAppearance.BorderSize = 0; $script:tquBd.BackColor = $tquXanh; $script:tquBd.ForeColor = [Drawing.Color]::White; $script:tquBd.SetBounds(16, 180, 130, 32)
  $script:tquH1 = New-Object Windows.Forms.Button; $script:tquH1.Text = 'Có, quạt quay'; $script:tquH1.FlatStyle = 'Flat'; $script:tquH1.FlatAppearance.BorderSize = 0; $script:tquH1.BackColor = [Drawing.Color]::FromArgb(26, 127, 55); $script:tquH1.ForeColor = [Drawing.Color]::White; $script:tquH1.SetBounds(16, 180, 150, 32); $script:tquH1.Visible = $false
  $script:tquH2 = New-Object Windows.Forms.Button; $script:tquH2.Text = 'Không nghe, không thấy gió'; $script:tquH2.FlatStyle = 'Flat'; $script:tquH2.FlatAppearance.BorderSize = 0; $script:tquH2.BackColor = [Drawing.Color]::FromArgb(207, 34, 46); $script:tquH2.ForeColor = [Drawing.Color]::White; $script:tquH2.SetBounds(176, 180, 210, 32); $script:tquH2.Visible = $false
  $script:tquH3 = New-Object Windows.Forms.Button; $script:tquH3.Text = 'Máy không có quạt'; $script:tquH3.FlatStyle = 'Flat'; $script:tquH3.SetBounds(396, 180, 130, 32); $script:tquH3.Visible = $false
  $tquDong = New-Object Windows.Forms.Button; $tquDong.Text = 'Đóng'; $tquDong.FlatStyle = 'Flat'; $tquDong.SetBounds(534, 180, 90, 32)
  $script:tquF.Controls.AddRange(@($tquL, $script:tquTt, $script:tquBd, $script:tquH1, $script:tquH2, $script:tquH3, $tquDong))
  $script:tquTm = New-Object Windows.Forms.Timer; $script:tquTm.Interval = 2000
  $script:tquTm.Add_Tick({ try { TQU-Nhip } catch { try { Write-AppLog "loi test quat: nhip: $($_.Exception.Message)" } catch {} } })
  $script:tquBd.Add_Click({ try { TQU-BatDau } catch { Write-AppLog "loi test quat: $($_.Exception.Message)"; try { [TmnTaiQ]::Dung = $true; [TmnTaiQ]::GiuSang($false) } catch {}; Msg "Chưa test được quạt: $($_.Exception.Message)" } })
  $script:tquH1.Add_Click({ try { TQU-TraLoi 1 } catch { Write-AppLog "loi test quat: tra loi: $($_.Exception.Message)" } })
  $script:tquH2.Add_Click({ try { TQU-TraLoi 2 } catch { Write-AppLog "loi test quat: tra loi: $($_.Exception.Message)" } })
  $script:tquH3.Add_Click({ try { TQU-TraLoi 3 } catch { Write-AppLog "loi test quat: tra loi: $($_.Exception.Message)" } })
  $tquDong.Add_Click({ $script:tquF.Close() })
  $script:tquF.Add_FormClosing({ param($tquS, $tquE) try { if ($script:tquChay) { if ([TmnBox]::Show('Đang test quạt. Dừng và đóng?', 'Test quạt', 'YesNo', 'Warning') -ne 'Yes') { $tquE.Cancel = $true; return }; TQU-Ghi 'warn' 'thợ đóng màn giữa chừng, chưa có kết quả.' } } catch {} })
  # bam "Chay test" o dong la chay luon, khong phai bam them lan nua
  $script:tquF.Add_Shown({ try { TQU-BatDau } catch { Write-AppLog "loi test quat: $($_.Exception.Message)"; try { [TmnTaiQ]::Dung = $true; [TmnTaiQ]::GiuSang($false) } catch {}; $script:tquTt.Text = "Chưa test được quạt: $($_.Exception.Message)" } })
  try { [void]$script:tquF.ShowDialog($form) } finally { try { $script:tquTm.Stop(); $script:tquTm.Dispose() } catch {}; try { [TmnTaiQ]::Dung = $true; [TmnTaiQ]::GiuSang($false) } catch {}; $script:tquF.Dispose() }
}
try {
  # dong moi nam ngay duoi dong "Test nong CPU" (khong co thi duoi dong Do pin)
  $tquNeo = 'stress'; if (-not (@($deepPanel.Controls | Where-Object { "$($_.Tag)" -eq 'stress' }).Count -and $script:TestBtn['stress'])) { $tquNeo = 'batlog' }
  $tquMoc = @($deepPanel.Controls | Where-Object { "$($_.Tag)" -eq $tquNeo }) | Select-Object -First 1
  $tquMt = $script:TestLbl[$tquNeo]; $tquMb = $script:TestBtn[$tquNeo]; $tquMc = $script:TestCB[$tquNeo]
  $tquNhom = @{}; foreach ($tquId in @('stress', 'cpubench', 'disk', 'diskw', 'smartst', 'ram', 'gpu', 'events', 'batlog')) { $tquB2 = $script:TestBtn[$tquId]; $tquT2 = $script:TestLbl[$tquId]; if ($tquB2 -and $tquT2 -and $tquB2.Parent -and $tquB2.Parent.Parent -eq $deepPanel) { $tquKhoa = "$($tquB2.BackColor.ToArgb())|$($tquB2.Width)|$($tquB2.Text)"; if (-not $tquNhom[$tquKhoa]) { $tquNhom[$tquKhoa] = @{ so = 0; b = $tquB2; t = $tquT2 } }; $tquNhom[$tquKhoa].so++ } }
  $tquNhat = $null; foreach ($tquN in $tquNhom.Values) { if (-not $tquNhat -or $tquN.so -gt $tquNhat.so) { $tquNhat = $tquN } }; if ($tquNhat) { $tquMb = $tquNhat.b; $tquMt = $tquNhat.t }
  try { Write-AppLog "test quat: dong mau | $($tquNhom.Count) kieu nut | lay kieu '$($tquMb.Text)' rong $($tquMb.Width)" } catch {}
  $tquMn = $null; if ($tquMoc) { $tquMn = @($tquMoc.Controls | Where-Object { $_ -is [Windows.Forms.Label] -and $_ -ne $tquMt }) | Select-Object -First 1 }
  if (-not ($tquMoc -and $tquMt -and $tquMb -and $tquMn)) { throw 'khong thay dong mau trong trang Test sau' }
  $script:tquMoc = $tquMoc; $script:tquMt = $tquMt
  $script:tquHang = New-Object Windows.Forms.Panel; $script:tquHang.Size = $tquMoc.Size; $script:tquHang.Margin = $tquMoc.Margin; $script:tquHang.BorderStyle = $tquMoc.BorderStyle; $script:tquHang.BackColor = $tquMoc.BackColor; $script:tquHang.ForeColor = $tquMoc.ForeColor; $script:tquHang.Tag = 'tqu-hang'; $script:tquHang.AccessibleName = "$($tquMoc.AccessibleName)"
  if ($tquMc) { $tquO = New-Object Windows.Forms.CheckBox; $tquO.AutoSize = $true; $tquO.Location = $tquMc.Location; $tquO.Checked = $false; $tquO.Enabled = $false; $script:tquHang.Controls.Add($tquO); try { $script:TT.SetToolTip($tquO, 'Bài này có thể hỏi thợ 1 câu ở cuối nên không chạy trong hàng chờ') } catch {} }
  $script:tquIx = [int]($tquMn.Left * 34 / 60); $script:tquIc = [int]($tquMn.Left * 18 / 60)
  $script:tquTen = $null; $script:tquMn = $tquMn
  $script:tquKhop = { try { $tquA = $script:tquNut; $tquM = $script:tquMb; if ($tquA -and $tquM) {
      if ($tquA.Bounds -ne $tquM.Bounds) { $tquA.Bounds = $tquM.Bounds }; if ($tquA.Font -ne $tquM.Font) { $tquA.Font = $tquM.Font }
      if (-not $script:tquCoSkin) {
        if ($tquA.BackColor.ToArgb() -ne $tquM.BackColor.ToArgb()) { $tquA.BackColor = $tquM.BackColor }; if ($tquA.ForeColor.ToArgb() -ne $tquM.ForeColor.ToArgb()) { $tquA.ForeColor = $tquM.ForeColor }
        if ($tquA.FlatStyle -ne $tquM.FlatStyle) { $tquA.FlatStyle = $tquM.FlatStyle }; if ($tquA.FlatAppearance.BorderSize -ne $tquM.FlatAppearance.BorderSize) { $tquA.FlatAppearance.BorderSize = $tquM.FlatAppearance.BorderSize }; if ($tquA.FlatAppearance.BorderColor.ToArgb() -ne $tquM.FlatAppearance.BorderColor.ToArgb()) { $tquA.FlatAppearance.BorderColor = $tquM.FlatAppearance.BorderColor }
      }
      if ($script:tquDg.Left -ne $script:tquMt.Left) { $script:tquDg.Left = $script:tquMt.Left }; if ($script:tquDg.Font -ne $script:tquMt.Font) { $script:tquDg.Font = $script:tquMt.Font }
      if ($script:tquTen.Bounds -ne $script:tquMn.Bounds) { $script:tquTen.Bounds = $script:tquMn.Bounds }; if ($script:tquTen.Font -ne $script:tquMn.Font) { $script:tquTen.Font = $script:tquMn.Font }
      if ($script:tquHang.Height -ne $script:tquMoc.Height) { $script:tquHang.Height = $script:tquMoc.Height } } } catch {} }
  $script:tquHang.Add_Paint({ param($tquS, $tquE) & $script:tquKhop; try { if ($script:tquTen -and $script:tquTen.ForeColor.ToArgb() -ne $script:tquMn.ForeColor.ToArgb()) { $script:tquTen.ForeColor = $script:tquMn.ForeColor }; if ($tquS.BackColor.ToArgb() -ne $script:tquMoc.BackColor.ToArgb()) { $tquS.BackColor = $script:tquMoc.BackColor } } catch {}; try { $tquIn = Get-TmnIconName $tquS.AccessibleName; if ($tquIn) { Draw-TmnIcon $tquE.Graphics $tquIn $script:tquIx ([int](($tquS.ClientSize.Height - $script:tquIc) / 2)) $script:tquIc $TH.cyan } } catch {} })
  $tquTen = New-Object Windows.Forms.Label; $tquTen.Text = 'Test quạt'; $tquTen.Font = $tquMn.Font; $tquTen.ForeColor = $tquMn.ForeColor; $tquTen.AutoEllipsis = $true; $tquTen.TextAlign = 'MiddleLeft'; $tquTen.Location = $tquMn.Location; $tquTen.Size = $tquMn.Size; $script:tquHang.Controls.Add($tquTen); $script:tquTen = $tquTen
  $tquNut = New-Object Windows.Forms.Button; $tquNut.Text = "$($tquMb.Text)"; $tquNut.Font = $tquMb.Font; $tquNut.FlatStyle = $tquMb.FlatStyle; $tquNut.BackColor = $tquMb.BackColor; $tquNut.ForeColor = $tquMb.ForeColor; $tquNut.Location = $tquMb.Location; $tquNut.Size = $tquMb.Size; $script:tquHang.Controls.Add($tquNut); $script:tquNut = $tquNut; $script:tquMb = $tquMb
  $script:tquCoSkin = $false
  try { if ($script:STP -and (Get-Command ST-SkinButton -ErrorAction SilentlyContinue)) { $tquNut.BackColor = $RED; $tquNut.ForeColor = [Drawing.Color]::White; $tquNut.Tag = 'red'; ST-SkinButton $tquNut; $script:tquCoSkin = $true } } catch { try { Write-AppLog "test quat: nut mau: ST-SkinButton: $($_.Exception.Message)" } catch {} }
  try { Write-AppLog "test quat: nut mau | bo ve rieng $($script:tquCoSkin) | nen mau $($tquMb.BackColor.Name) | nen moi $($tquNut.BackColor.Name)" } catch {}
  $script:tquDg = New-Object Windows.Forms.Label; $script:tquDg.Text = 'Chưa test'; $script:tquDg.Font = $tquMt.Font; $script:tquDg.ForeColor = [Drawing.Color]::DimGray; $script:tquDg.AutoEllipsis = $true; $script:tquDg.TextAlign = 'MiddleLeft'; $script:tquDg.Location = $tquMt.Location; $script:tquDg.Size = $tquMt.Size; $script:tquHang.Controls.Add($script:tquDg)
  try { $script:TT.SetToolTip($tquTen, 'CPU chạy hết công suất 90 giây rồi nghỉ 60 giây: xem quạt có tăng tốc, máy có hạ nhiệt không. Gần 3 phút, nên cắm sạc.') } catch {}
  $deepPanel.Controls.Add($script:tquHang); $deepPanel.Controls.SetChildIndex($script:tquHang, $deepPanel.Controls.GetChildIndex($tquMoc) + 1)
  $script:tquVua = { try { if ($script:tquHang.Width -ne $script:tquMoc.Width) { $script:tquHang.Width = $script:tquMoc.Width }; if ($script:tquDg.Width -ne $script:tquMt.Width) { $script:tquDg.Width = $script:tquMt.Width } } catch {} }
  try { $tquMn.Add_ForeColorChanged({ try { $script:tquTen.ForeColor = $script:tquMn.ForeColor; $script:tquHang.BackColor = $script:tquMoc.BackColor; $script:tquHang.Invalidate() } catch {} }) } catch {}
  $tquMoc.Add_SizeChanged($script:tquVua); $tquMt.Add_SizeChanged($script:tquVua); & $script:tquVua
  $tquNut.Add_Click({ try { TQU-Mo } catch { Write-AppLog "loi test quat: mo man: $($_.Exception.Message)"; Msg "Chưa mở được bài Test quạt: $($_.Exception.Message)" } })
} catch { try { Write-AppLog "loi test quat: them nut: $($_.Exception.Message)" } catch {} }
