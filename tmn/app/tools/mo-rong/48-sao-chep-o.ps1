# tools\mo-rong\48-sao-chep-o.ps1 - nut "Sao chép ổ sang ổ" trong boot (sep 15/12 08:22: nhan vien hay copy disk to disk).
# Chep nguyen tung sector tu o NGUON sang o DICH (o dich phai bang hoac lon hon). O nguon chi DOC. O dich bi XOA SACH.
# Doc loi cho nao thi ghi so 0 vao cho do va dem lai (chep duoc ca o dang hong dan). Dung lai DDO-DanhSach cua tep 45. Chi chay trong boot.
function SCO-Nap {
  if ('TmnSaoO' -as [type]) { return }
  Add-Type -TypeDefinition @'
using System; using System.IO; using System.Threading; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class TmnSaoO {
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  static extern SafeFileHandle CreateFile(string n, uint acc, uint share, IntPtr sa, uint disp, uint flags, IntPtr t);
  public static long Xong, Tong, KhoiLoi; public static string Loi = ""; public static volatile bool Dung, Het, DangChay;
  static FileStream Mo(int n, bool ghi) {
    SafeFileHandle h = CreateFile("\\\\.\\PhysicalDrive" + n, ghi ? 0xC0000000 : 0x80000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
    if (h.IsInvalid) throw new IOException("khong mo duoc o " + n + " (ma " + Marshal.GetLastWin32Error() + ")");
    return new FileStream(h, ghi ? FileAccess.ReadWrite : FileAccess.Read, 4096, false);
  }
  static int DocDu(FileStream f, byte[] b, int off, int len) { int got = 0; while (got < len) { int r = f.Read(b, off + got, len - got); if (r <= 0) break; got += r; } return got; }
  public static void BatDau(int nguon, int dich, long tong) {
    Xong = 0; Tong = tong; KhoiLoi = 0; Loi = ""; Dung = false; Het = false; DangChay = true;
    Thread t = new Thread(delegate() {
      try {
        using (FileStream a = Mo(nguon, false)) using (FileStream b = Mo(dich, true)) {
          const int KHOI = 4 * 1024 * 1024, NHO = 64 * 1024; byte[] buf = new byte[KHOI]; long pos = 0;
          while (pos < tong && !Dung) {
            int can = (int)Math.Min((long)KHOI, tong - pos); bool ok = false;
            try { a.Seek(pos, SeekOrigin.Begin); ok = DocDu(a, buf, 0, can) == can; } catch (IOException) { ok = false; }
            if (!ok) {
              for (int o = 0; o < can && !Dung; o += NHO) {
                int n2 = Math.Min(NHO, can - o); bool ok2 = false;
                try { a.Seek(pos + o, SeekOrigin.Begin); ok2 = DocDu(a, buf, o, n2) == n2; } catch (IOException) { ok2 = false; }
                if (!ok2) { Array.Clear(buf, o, n2); Interlocked.Increment(ref KhoiLoi); }
              }
            }
            b.Seek(pos, SeekOrigin.Begin); b.Write(buf, 0, can); pos += can; Interlocked.Exchange(ref Xong, pos);
          }
          b.Flush();
        }
      } catch (Exception e) { Loi = e.Message; }
      Het = true; DangChay = false;
    });
    t.IsBackground = true; t.Start();
  }
}
'@
}
function SCO-NapDs {
  $script:scoO = @(DDO-DanhSach)
  foreach ($scoC in @($script:scoC1, $script:scoC2)) { $scoC.Items.Clear(); foreach ($scoX in $script:scoO) { [void]$scoC.Items.Add("Ổ $($scoX.n) · $($scoX.model) · $($scoX.gb) GB · $($scoX.kieu) · $($scoX.tt)") } }
  if ($script:scoO.Count) { $script:scoC1.SelectedIndex = 0 }; if ($script:scoO.Count -gt 1) { $script:scoC2.SelectedIndex = 1 }
  if ($script:scoO.Count -lt 2) { $script:scoKq.Text = 'Cần 2 ổ trong máy (ổ nguồn và ổ đích). Ổ cắm qua cổng USB không hiện ở đây để tránh xoá nhầm USB boot.' }
}
function SCO-Chay {
  if ($script:scoC1.SelectedIndex -lt 0 -or $script:scoC2.SelectedIndex -lt 0) { $script:scoKq.Text = 'Chưa chọn đủ ổ nguồn và ổ đích.'; return }
  $scoA = $script:scoO[$script:scoC1.SelectedIndex]; $scoB = $script:scoO[$script:scoC2.SelectedIndex]
  if ($scoA.n -eq $scoB.n) { $script:scoKq.Text = 'Ổ nguồn và ổ đích đang là một. Chọn lại.'; return }
  if ($scoB.size -lt $scoA.size) { $script:scoKq.Text = "Ổ đích ($($scoB.gb) GB) NHỎ HƠN ổ nguồn ($($scoA.gb) GB) nên không chép nguyên ổ được.`r`nDùng nút Sao lưu / Bung Win để chuyển Windows sang ổ nhỏ hơn."; return }
  $scoNay = @(DDO-DanhSach); $scoA2 = $scoNay | Where-Object { $_.n -eq $scoA.n } | Select-Object -First 1; $scoB2 = $scoNay | Where-Object { $_.n -eq $scoB.n } | Select-Object -First 1
  if (-not $scoA2 -or -not $scoB2 -or $scoA2.size -ne $scoA.size -or $scoB2.size -ne $scoB.size -or $scoA2.model -ne $scoA.model -or $scoB2.model -ne $scoB.model) { $script:scoKq.Text = 'Danh sách ổ đã đổi (vừa cắm/rút ổ?). Chưa xoá gì. Bấm Làm mới.'; return }
  if ([TmnBox]::Show("Chép NGUYÊN Ổ:`r`n`r`nTỪ (giữ nguyên): Ổ $($scoA.n) · $($scoA.model) · $($scoA.gb) GB`r`nSANG (XOÁ SẠCH): Ổ $($scoB.n) · $($scoB.model) · $($scoB.gb) GB ($($scoB.tt))`r`n`r`nTiếp tục?", 'Sao chép ổ sang ổ', 'YesNo', 'Warning') -ne 'Yes') { return }
  if ([TmnBox]::Show("Hỏi lại lần cuối: TOÀN BỘ dữ liệu trên Ổ $($scoB.n) ($($scoB.model), $($scoB.gb) GB) sẽ MẤT. Chép?", 'Sao chép ổ sang ổ', 'YesNo', 'Warning') -ne 'Yes') { return }
  $script:scoB1.Enabled = $false; $script:scoBm.Enabled = $false; $script:scoC1.Enabled = $false; $script:scoC2.Enabled = $false; $script:scoBh.Enabled = $true
  $script:scoKq.ForeColor = [Drawing.Color]::Black; $script:scoPb.Value = 0
  try {
    SCO-Nap
    # go het phan vung tren o dich truoc (Windows khong cho ghi de len phan vung dang gan)
    # v4: clean hong chap chon ngay sau lan Dung truoc -> thu toi 3 lan, cho 4 giay + rescan giua cac lan, ghi loi diskpart vao nhat ky
    $scoS = Join-Path $env:TEMP 'tmn-sco-dp.txt'; $scoRa = Join-Path $env:TEMP 'tmn-sco-dp-ra.txt'; $scoPr = $null
    for ($scoLan = 1; $scoLan -le 3; $scoLan++) {
      Set-Content -LiteralPath $scoS -Value @('rescan', "select disk $($scoB.n)", 'online disk noerr', 'attributes disk clear readonly noerr', 'clean', 'exit') -Encoding ASCII
      $scoPr = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\diskpart.exe') -ArgumentList '/s', "`"$scoS`"" -WindowStyle Hidden -PassThru -RedirectStandardOutput $scoRa; $null = $scoPr.Handle; $scoPr.WaitForExit(120000) | Out-Null
      if ($scoPr.ExitCode -eq 0) { break }
      $scoDp = ''; try { $scoDp = ((@(Get-Content -LiteralPath $scoRa -ErrorAction Stop) | Where-Object { "$_".Trim() } | Select-Object -Last 3) -join ' / ') } catch {}
      Write-AppLog "loi sao chep o: clean o dich lan $scoLan ma $($scoPr.ExitCode) | $scoDp"
      if ($scoLan -lt 3) { $script:scoKq.Text = "Ổ đích chưa xoá được, thử lại lần $($scoLan + 1)..."; for ($scoI = 0; $scoI -lt 20; $scoI++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 } }
    }
    Remove-Item -LiteralPath $scoS, $scoRa -Force -ErrorAction SilentlyContinue
    if ($scoPr.ExitCode -ne 0) { $script:scoKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:scoKq.Text = "Ổ ĐÍCH LỖI: không xoá được ổ đích (mã $($scoPr.ExitCode)). Ổ có thể đang khoá ghi hoặc hỏng. Chưa chép gì."; Write-AppLog "loi sao chep o: clean o dich ma $($scoPr.ExitCode)"; return }
    Write-AppLog "sao chep o: bat dau | o $($scoA.n) $($scoA.model) $($scoA.gb) GB -> o $($scoB.n) $($scoB.model) $($scoB.gb) GB"
    $scoT0 = Get-Date; [TmnSaoO]::BatDau([int]$scoA.n, [int]$scoB.n, [long]$scoA.size)
    while (-not [TmnSaoO]::Het) {
      [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 400
      $scoX = [TmnSaoO]::Xong; $scoGi = ((Get-Date) - $scoT0).TotalSeconds; $scoTd = $(if ($scoGi -gt 1) { $scoX / 1MB / $scoGi } else { 0 })
      try { $script:scoPb.Value = [int][math]::Min([double]100, [math]::Floor([double]$scoX * 100 / [math]::Max([double]1, [double]$scoA.size))) } catch {}
      $script:scoKq.Text = "Đang chép $([math]::Round($scoX / 1GB, 1)) / $($scoA.gb) GB · $([math]::Round($scoTd)) MB/giây · còn khoảng $(if ($scoTd -gt 0) { [math]::Ceiling(($scoA.size - $scoX) / 1MB / $scoTd / 60) } else { '?' }) phút$(if ([TmnSaoO]::KhoiLoi) { " · ĐỌC LỖI $([TmnSaoO]::KhoiLoi) chỗ" }). Đừng tắt máy."
    }
    $scoPhut = [math]::Round(((Get-Date) - $scoT0).TotalMinutes, 1); $scoHong = [TmnSaoO]::KhoiLoi
    try { $scoS = Join-Path $env:TEMP 'tmn-sco-dp.txt'; Set-Content -LiteralPath $scoS -Value @('rescan', 'exit') -Encoding ASCII; $scoPr = Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\diskpart.exe') -ArgumentList '/s', "`"$scoS`"" -WindowStyle Hidden -PassThru; $scoPr.WaitForExit(60000) | Out-Null; Remove-Item -LiteralPath $scoS -Force -ErrorAction SilentlyContinue } catch {}
    if ([TmnSaoO]::Loi) { $script:scoKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:scoKq.Text = "CHÉP LỖI ở $([math]::Round([TmnSaoO]::Xong / 1GB, 1)) GB: $([TmnSaoO]::Loi)`r`nỔ đích đang dở, không dùng được. Thường là ổ đích hỏng hoặc lỏng."; Write-AppLog "loi sao chep o: $([TmnSaoO]::Loi) | tai $([math]::Round([TmnSaoO]::Xong / 1GB, 1)) GB" }
    elseif ([TmnSaoO]::Dung) { $script:scoKq.Text = 'Đã dừng giữa chừng. Ổ đích đang dở, không dùng được cho tới khi chép lại.'; Write-AppLog "sao chep o: tho bam dung tai $([math]::Round([TmnSaoO]::Xong / 1GB, 1)) GB" }
    elseif ($scoHong) { $script:scoPb.Value = 100; $script:scoKq.ForeColor = [Drawing.Color]::FromArgb(200, 110, 0); $script:scoKq.Text = "XONG sau $scoPhut phút NHƯNG Ổ NGUỒN ĐỌC LỖI $scoHong chỗ (mỗi chỗ 64 KB, đã thay bằng số 0). Ổ nguồn đang hỏng; vài tệp trên ổ đích có thể lỗi.`r`nTắt máy, tháo ổ nguồn ra rồi mới bật máy bằng ổ đích."; Write-AppLog "loi sao chep o: xong nhung o nguon doc loi $scoHong cho | $scoPhut phut" }
    else { $script:scoPb.Value = 100; $script:scoKq.ForeColor = [Drawing.Color]::FromArgb(0, 130, 60); $script:scoKq.Text = "XONG sau $scoPhut phút, không chỗ nào đọc lỗi.`r`nTắt máy, tháo ổ nguồn ra rồi mới bật máy bằng ổ đích (hai ổ giống hệt nhau cắm cùng lúc Windows sẽ nhầm).$(if ($scoB.size -gt $scoA.size) { "`r`nỔ đích lớn hơn: phần dư $([math]::Round(($scoB.size - $scoA.size) / 1GB)) GB chưa chia, vào Windows mở Disk Management để nới ổ." })"; Write-AppLog "sao chep o: xong | $scoPhut phut | 0 cho loi" }
  } catch {
    # v2: co loi o man hinh thi phai dung luon luong chep nen, khong de no ghi tiep khi tho tuong da dung
    $scoLoiM = "$($_.Exception.Message)"; $scoDo = $false
    try { if ([TmnSaoO]::DangChay -and -not [TmnSaoO]::Het) { $scoDo = $true; [TmnSaoO]::Dung = $true; $scoCho = 0; while (-not [TmnSaoO]::Het -and $scoCho -lt 150) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200; $scoCho++ } } } catch {}
    $script:scoKq.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:scoKq.Text = 'LỖI: ' + $scoLoiM + $(if ($scoDo) { "`r`nĐã dừng chép. Ổ đích đang dở, không dùng được cho tới khi chép lại." }); Write-AppLog "loi sao chep o: $scoLoiM$(if ($scoDo) { ' | da dung luong chep' })"
  }
  finally { $script:scoB1.Enabled = $true; $script:scoBm.Enabled = $true; $script:scoC1.Enabled = $true; $script:scoC2.Enabled = $true; $script:scoBh.Enabled = $false }
}
function SCO-Mo {
  if (-not (Get-Command DDO-DanhSach -ErrorAction SilentlyContinue)) { Msg 'Thiếu tệp Định dạng ổ cứng (45). Cập nhật app rồi mở lại.'; return }
  $script:scoF = New-Object Windows.Forms.Form; $script:scoF.Text = 'Sao chép ổ sang ổ'; $script:scoF.StartPosition = 'CenterParent'; $script:scoF.FormBorderStyle = 'FixedDialog'; $script:scoF.MaximizeBox = $false; $script:scoF.MinimizeBox = $false
  $script:scoF.Font = New-Object Drawing.Font('Segoe UI', 10); $script:scoF.AutoScaleMode = 'Dpi'; $script:scoF.ClientSize = New-Object Drawing.Size(760, 400); $script:scoF.BackColor = [Drawing.Color]::White
  $scoLb = { param($t, $x, $y, $w) $l = New-Object Windows.Forms.Label; $l.Text = $t; $l.Location = New-Object Drawing.Point($x, $y); $l.Size = New-Object Drawing.Size($w, 24); $script:scoF.Controls.Add($l) }
  $scoCb = { param($x, $y, $w) $c = New-Object Windows.Forms.ComboBox; $c.DropDownStyle = 'DropDownList'; $c.Location = New-Object Drawing.Point($x, $y); $c.Size = New-Object Drawing.Size($w, 28); $script:scoF.Controls.Add($c); $c }
  $scoBt = { param($t, $x, $y, $w) $b = New-Object Windows.Forms.Button; $b.Text = $t; $b.Location = New-Object Drawing.Point($x, $y); $b.Size = New-Object Drawing.Size($w, 34); $script:scoF.Controls.Add($b); $b }
  & $scoLb 'Chép nguyên ổ NGUỒN sang ổ ĐÍCH (ổ đích phải bằng hoặc lớn hơn, và sẽ bị XOÁ SẠCH).' 16 12 728
  & $scoLb 'Ổ NGUỒN (giữ nguyên):' 16 48 200; $script:scoC1 = & $scoCb 220 46 524
  & $scoLb 'Ổ ĐÍCH (xoá sạch):' 16 84 200; $script:scoC2 = & $scoCb 220 82 524
  $script:scoB1 = & $scoBt 'Chép (xoá sạch ổ đích)' 220 120 240
  $script:scoPb = New-Object Windows.Forms.ProgressBar; $script:scoPb.Location = New-Object Drawing.Point(16, 176); $script:scoPb.Size = New-Object Drawing.Size(728, 22); $script:scoF.Controls.Add($script:scoPb)
  $script:scoKq = New-Object Windows.Forms.Label; $script:scoKq.Location = New-Object Drawing.Point(16, 208); $script:scoKq.Size = New-Object Drawing.Size(728, 136); $script:scoKq.Text = 'Ổ nguồn chỉ bị đọc. Ổ khoá BitLocker vẫn chép được (ổ đích vẫn khoá như ổ nguồn).'; $script:scoF.Controls.Add($script:scoKq)
  $script:scoBh = & $scoBt 'Dừng' 16 354 110; $script:scoBh.Enabled = $false; $script:scoBm = & $scoBt 'Làm mới' 136 354 110; $scoBd = & $scoBt 'Đóng' 634 354 110
  $script:scoBh.Add_Click({ if ([TmnBox]::Show('Dừng chép? Ổ đích sẽ dở, không dùng được.', 'Dừng', 'YesNo', 'Warning') -eq 'Yes') { [TmnSaoO]::Dung = $true } })
  $script:scoBm.Add_Click({ try { SCO-NapDs } catch {} }); $scoBd.Add_Click({ if ($script:scoBh.Enabled) { return }; $script:scoF.Close() })
  $script:scoF.Add_FormClosing({ param($s, $e) if ($script:scoBh.Enabled) { $e.Cancel = $true } })
  $script:scoB1.Add_Click({ try { SCO-Chay } catch { Write-AppLog "loi sao chep o: $($_.Exception.Message)" } })
  try { SCO-NapDs } catch { $script:scoKq.Text = 'Lỗi đọc danh sách ổ: ' + $_.Exception.Message }
  try { [void]$script:scoF.ShowDialog($form) } finally { $script:scoF.Dispose() }
}
if ($script:InPE) {
  try {
    # sep 15/12 11:38: khong them nut len hang tren -> dua vao menu Tien ich; app khong co menu do thi moi dung nut
    $bSaoChepO = $null; try { $tmnMenuTi = $null; if ($miB -is [Windows.Forms.ToolStripItem] -and $miB.Owner -is [Windows.Forms.ContextMenuStrip]) { $tmnMenuTi = $miB.Owner }; if ($tmnMenuTi) { $bSaoChepO = $tmnMenuTi.Items.Add('Sao chép ổ sang ổ') } } catch { $bSaoChepO = $null }
    if (-not $bSaoChepO) { $bSaoChepO = Btn 'Sao chép ổ sang ổ' 150; $bar.Controls.Add($bSaoChepO) }
    $bSaoChepO.Add_Click({ try { SCO-Mo } catch { Write-AppLog "loi sao chep o: mo man: $($_.Exception.Message)"; Msg 'Chưa mở được màn Sao chép ổ sang ổ.' } })
  } catch { try { Write-AppLog "loi sao chep o: them nut: $($_.Exception.Message)" } catch {} }
}
