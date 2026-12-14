# TMN: giao dien test Loa va Micro (Sang/Toi theo cong tac Giao dien cua app). Dot-source tu TestMayNhanh.ps1.
# Dung chung voi app: $TH (bang mau), $form, Set-Test, Ask-Note, Write-AppLog, $script:TRes, $script:Note, $TESTS.
# $script:UiShot = <thu muc> -> chi ve ra anh PNG de xem, khong phat tieng, khong thu am.

if (-not ('TmnMic' -as [type])) {
Add-Type -TypeDefinition @'
using System; using System.IO; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class TmnMic {
  [StructLayout(LayoutKind.Sequential)] struct WFX { public short tag, ch; public int sr, bps; public short align, bits, cb; }
  [StructLayout(LayoutKind.Sequential)] struct WHDR { public IntPtr data; public int len, rec; public IntPtr user; public int flags, loops; public IntPtr next, res; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct CAPS { public short mid, pid; public int ver; [MarshalAs(UnmanagedType.ByValTStr, SizeConst = 32)] public string name; public int formats; public short channels, res; }
  [DllImport("winmm.dll")] static extern int waveInOpen(out IntPtr h, int dev, ref WFX f, IntPtr cb, IntPtr inst, int fl);
  [DllImport("winmm.dll")] static extern int waveInPrepareHeader(IntPtr h, IntPtr hdr, int sz);
  [DllImport("winmm.dll")] static extern int waveInUnprepareHeader(IntPtr h, IntPtr hdr, int sz);
  [DllImport("winmm.dll")] static extern int waveInAddBuffer(IntPtr h, IntPtr hdr, int sz);
  [DllImport("winmm.dll")] static extern int waveInStart(IntPtr h);
  [DllImport("winmm.dll")] static extern int waveInReset(IntPtr h);
  [DllImport("winmm.dll")] static extern int waveInClose(IntPtr h);
  [DllImport("winmm.dll")] static extern int waveInGetNumDevs();
  [DllImport("winmm.dll", CharSet = CharSet.Unicode, EntryPoint = "waveInGetDevCapsW")] static extern int waveInGetDevCaps(IntPtr id, ref CAPS c, int sz);
  const int N = 50, CHUNK = 8820;   // 50 khuc x 100 ms (44100 Hz, 16 bit, 1 kenh)
  static IntPtr h = IntPtr.Zero; static IntPtr[] hdr = new IntPtr[N], buf = new IntPtr[N]; static int next;
  static MemoryStream data = new MemoryStream(); static byte[] last = new byte[CHUNK];
  public static int PeakAbs; public static double Level;
  public static string Name { get { if (waveInGetNumDevs() == 0) return ""; var c = new CAPS(); return waveInGetDevCaps(IntPtr.Zero, ref c, Marshal.SizeOf(typeof(CAPS))) == 0 ? c.name : ""; } }
  public static int Channels { get { if (waveInGetNumDevs() == 0) return 0; var c = new CAPS(); return waveInGetDevCaps(IntPtr.Zero, ref c, Marshal.SizeOf(typeof(CAPS))) == 0 ? c.channels : 0; } }
  public static int Start() {
    Stop(); data = new MemoryStream(); next = 0; PeakAbs = 0; Level = 0; Array.Clear(last, 0, last.Length);
    var f = new WFX(); f.tag = 1; f.ch = 1; f.sr = 44100; f.bits = 16; f.align = 2; f.bps = 88200;
    int rc = waveInOpen(out h, -1, ref f, IntPtr.Zero, IntPtr.Zero, 0); if (rc != 0) { h = IntPtr.Zero; return rc; }
    int hs = Marshal.SizeOf(typeof(WHDR));
    for (int i = 0; i < N; i++) {
      buf[i] = Marshal.AllocHGlobal(CHUNK); hdr[i] = Marshal.AllocHGlobal(hs);
      var w = new WHDR(); w.data = buf[i]; w.len = CHUNK; Marshal.StructureToPtr(w, hdr[i], false);
      rc = waveInPrepareHeader(h, hdr[i], hs); if (rc == 0) rc = waveInAddBuffer(h, hdr[i], hs); if (rc != 0) { Stop(); return rc; }
    }
    rc = waveInStart(h); if (rc != 0) Stop(); return rc;
  }
  // lay cac khuc da thu xong; tra ve so khuc da co
  public static int Poll() {
    if (h == IntPtr.Zero) return next;
    while (next < N) {
      var w = (WHDR)Marshal.PtrToStructure(hdr[next], typeof(WHDR)); if ((w.flags & 1) == 0) break;
      int n = Math.Min(w.rec, CHUNK) & ~1; var b = new byte[CHUNK]; if (n > 0) Marshal.Copy(buf[next], b, 0, n); data.Write(b, 0, n); last = b;
      int mx = 0; for (int i = 0; i + 1 < n; i += 2) { int s = Math.Abs((int)BitConverter.ToInt16(b, i)); if (s > mx) mx = s; }
      if (mx > PeakAbs) PeakAbs = mx; Level = mx / 32768.0; next++;
    }
    return next;
  }
  // 01/12: muc do bo 0,2 giay dau, lay muc 99,9% (bo xung don le); dai = chenh to nhat / nho nhat giua cac khuc 0,1 giay; tran = ty le mau cham tran
  public static double[] Stats() {
    var d = data == null ? new byte[0] : data.ToArray(); int skip = 17640; var hist = new int[32769]; int total = 0, clip = 0; double hi = 0, lo = double.MaxValue, sum = 0; int m = 0;
    for (int i = skip; i + 1 < d.Length; i += 2) {
      int s = Math.Abs((int)BitConverter.ToInt16(d, i)); hist[s]++; total++; if (s >= 32700) clip++;
      sum += (double)s * s; m++;
      if (m == 4410) { double r = Math.Sqrt(sum / m); if (r > hi) hi = r; if (r < lo) lo = r; sum = 0; m = 0; }
    }
    if (total == 0) return new double[] { -100, 0, 0 };
    int cut = total / 1000, acc = 0, p = 32768; while (p > 0) { acc += hist[p]; if (acc > cut) break; p--; }
    double db = 20 * Math.Log10(Math.Max(p / 32768.0, 0.00001));
    double dai = hi > 0 ? 20 * Math.Log10(hi / Math.Max(lo, 1.0)) : 0;
    return new double[] { db, dai, (double)clip / total };
  }
  public static void Stop() {
    if (h == IntPtr.Zero) return; waveInReset(h); int hs = Marshal.SizeOf(typeof(WHDR));
    for (int i = 0; i < N; i++) { if (hdr[i] != IntPtr.Zero) { waveInUnprepareHeader(h, hdr[i], hs); Marshal.FreeHGlobal(hdr[i]); hdr[i] = IntPtr.Zero; } if (buf[i] != IntPtr.Zero) { Marshal.FreeHGlobal(buf[i]); buf[i] = IntPtr.Zero; } }
    waveInClose(h); h = IntPtr.Zero;
  }
  public static void Save(string path) {
    var d = data.ToArray();
    using (var w = new BinaryWriter(File.Create(path))) {
      w.Write(Encoding.ASCII.GetBytes("RIFF")); w.Write(36 + d.Length); w.Write(Encoding.ASCII.GetBytes("WAVEfmt ")); w.Write(16); w.Write((short)1); w.Write((short)1); w.Write(44100); w.Write(88200); w.Write((short)2); w.Write((short)16);
      w.Write(Encoding.ASCII.GetBytes("data")); w.Write(d.Length); w.Write(d);
    }
  }
  // pho tan so (Goertzel) tren khuc moi nhat, moi cot 0..1
  public static double[] Spectrum(int bands) {
    var r = new double[bands]; int n = 2048;
    for (int k = 0; k < bands; k++) {
      double f = 80 * Math.Pow(8000.0 / 80, (double)k / Math.Max(1, bands - 1)); double c = 2 * Math.Cos(2 * Math.PI * f / 44100), s1 = 0, s2 = 0;
      for (int i = 0; i < n; i++) { double x = BitConverter.ToInt16(last, i * 2) / 32768.0 * (0.5 - 0.5 * Math.Cos(2 * Math.PI * i / (n - 1))); double s0 = x + c * s1 - s2; s2 = s1; s1 = s0; }
      double m = Math.Sqrt(Math.Max(0, s1 * s1 + s2 * s2 - c * s1 * s2)) / (n / 4.0);
      r[k] = Math.Max(0, Math.Min(1, (20 * Math.Log10(m + 1e-9) + 70) / 60));
    }
    return r;
  }
}
'@
}

function UiRgb($r, $g, $b) { [Drawing.Color]::FromArgb($r, $g, $b) }
function UiFont($s, $style = 'Regular') { New-Object Drawing.Font('Segoe UI', [float]$s, [Drawing.FontStyle]$style) }
function UiDark { $TH.bg.GetBrightness() -lt 0.5 }
function UiForm($title, $w, $h) {
  $f = New-Object Windows.Forms.Form; $f.Text = $title; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.StartPosition = 'CenterParent'
  $f.ClientSize = New-Object Drawing.Size($w, $h); $f.BackColor = $TH.bg; $f.ForeColor = $TH.fg; $f.Font = UiFont 10; $f.TopMost = $true; $f
}
function UiLabel($parent, $text, $x, $y, $w, $h, $size = 10, $style = 'Regular', $color = $null) {
  $l = New-Object Windows.Forms.Label; $l.Text = $text; $l.SetBounds($x, $y, $w, $h); $l.Font = UiFont $size $style; $l.ForeColor = $(if ($color) { $color } else { $TH.fg }); $l.BackColor = [Drawing.Color]::Transparent; $parent.Controls.Add($l); $l
}
function UiBtn($parent, $text, $x, $y, $w, $back, $fore) {
  $b = New-Object Windows.Forms.Button; $b.Text = $text; $b.SetBounds($x, $y, $w, 46); $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 1; $b.FlatAppearance.BorderColor = $TH.line
  $b.BackColor = $back; $b.ForeColor = $fore; $b.Font = UiFont 11.5 'Bold'; $b.Cursor = 'Hand'; $parent.Controls.Add($b); $b
}
function UiCard($parent, $x, $y, $w, $h) {
  $p = New-Object Windows.Forms.Panel; $p.SetBounds($x, $y, $w, $h); $p.BackColor = $TH.card
  $p.GetType().GetProperty('DoubleBuffered', [Reflection.BindingFlags]'NonPublic,Instance').SetValue($p, $true, $null)
  $parent.Controls.Add($p); $p
}
function UiCanvas($parent, $x, $y, $w, $h, $paint) { $p = UiCard $parent $x $y $w $h; $p.Add_Paint($paint); $p }
# bang "Ket qua luot nay"
function UiResults($parent, $x, $y, $w, $h) {
  $card = UiCard $parent $x $y $w $h
  [void](UiLabel $card 'Kết quả lượt này' 12 8 ($w - 24) 22 10.5 'Bold' $TH.cyan)
  $yy = 34
  foreach ($t in @($TESTS | Where-Object { $script:TRes -and $script:TRes.Contains($_.id) })) {
    if ($yy -gt $h - 24) { break }
    $s = $script:TRes[$t.id].s
    $v = switch ($s) { 'ok' { 'Đạt' } 'warn' { 'Lưu ý' } 'bad' { 'Lỗi' } default { 'Không có' } }
    $c = switch ($s) { 'ok' { UiRgb 23 160 96 } 'warn' { UiRgb 200 130 0 } 'bad' { UiRgb 214 55 65 } default { $TH.mut } }
    [void](UiLabel $card "$($t.name)" 12 $yy ($w - 100) 20 9.5); [void](UiLabel $card $v ($w - 80) $yy 70 20 9.5 'Bold' $c); $yy += 22
  }
  if ($yy -eq 34) { [void](UiLabel $card 'Chưa có bài nào.' 12 34 ($w - 24) 20 9.5 'Regular' $TH.mut) }
}
function UiMeter($g, $x, $y, $w, $h, $v) {
  $g.FillRectangle((New-Object Drawing.SolidBrush($TH.ringTrack)), $x, $y, $w, $h)
  $fw = [int]($w * [math]::Max(0, [math]::Min(1, $v)))
  if ($fw -gt 1) { $br = New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.Rectangle($x, $y, $w, $h)), (UiRgb 23 190 110), (UiRgb 240 90 60), 0.0); $g.FillRectangle($br, $x, $y, $fw, $h); $br.Dispose() }
}
function UiShotSave($f, $name) {
  $f.StartPosition = 'Manual'; $f.Location = New-Object Drawing.Point(-3000, 0); $f.Show(); [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 250; [Windows.Forms.Application]::DoEvents()
  $bm = New-Object Drawing.Bitmap($f.Width, $f.Height); $f.DrawToBitmap($bm, (New-Object Drawing.Rectangle(0, 0, $f.Width, $f.Height))); $bm.Save((Join-Path $script:UiShot "$name.png")); $bm.Dispose(); $f.Close(); $f.Dispose()
}
# dat/loi dung chung
function UiVerdict($id, $res) {
  if ($res -eq 'ok') { Set-Test $id 'ok' $script:Note[$id]; return $true }
  if ($res -eq 'bad') { $nt = Ask-Note (T $id).name "$($script:Note[$id])"; if ($null -ne $nt) { $script:Note[$id] = $nt }; Set-Test $id 'bad' $script:Note[$id]; return $true }
  return $false
}

# ---------------------------------------------------------------- LOA
function Show-SpkTest {
  $f = UiForm 'Test loa' 900 470
  $script:TuiSpk = @{ l = 0.0; r = 0.0; until = [DateTime]::MinValue; pan = 0; res = $null }
  [void](UiLabel $f 'Rút tai nghe, chỉnh âm lượng khoảng 70%. Máy tự phát trái, phải rồi quét tần số: nghe đúng bên, không rè. Bấm nút để nghe lại.' 20 16 620 40 10.5 'Regular' $TH.mut)
  $meters = UiCanvas $f 20 64 620 190 {
    param($s, $e) $g = $e.Graphics
    $i = 0
    foreach ($ch in @(@('Loa TRÁI', $script:TuiSpk.l), @('Loa PHẢI', $script:TuiSpk.r))) {
      $y = 22 + $i * 82
      $g.DrawString($ch[0], (UiFont 12 'Bold'), (New-Object Drawing.SolidBrush($TH.fg)), 18, $y)
      UiMeter $g 18 ($y + 30) 584 24 $ch[1]; $i++
    }
  }
  $now = UiLabel $f 'Chưa phát.' 20 262 620 26 11 'Bold' $TH.cyan
  $bL = UiBtn $f '◀  Trái' 20 298 160 $TH.btn $TH.btnText
  $bR = UiBtn $f 'Phải  ▶' 190 298 160 $TH.btn $TH.btnText
  $bS = UiBtn $f 'Quét 100 Hz → 12 kHz' 360 298 280 $TH.btn $TH.btnText
  $bOk = UiBtn $f 'Đạt (Enter)' 20 400 300 (UiRgb 23 150 90) ([Drawing.Color]::White)
  $bBad = UiBtn $f 'Lỗi' 340 400 300 (UiRgb 200 50 60) ([Drawing.Color]::White)
  UiResults $f 660 16 220 430
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 60
  $play = { param($pan, $f0, $f1, $secs, $txt)
    $script:TuiSpk.pan = $pan; $script:TuiSpk.until = [DateTime]::Now.AddSeconds($secs); $now.Text = $txt
    [LPAudio]::Tone($pan, $f0, $f1, $secs) }
  # tu phat khi mo: trai, phai, roi quet; bam nut nao thi dung tu phat
  $script:TuiSpk.buoc = 0; $script:TuiSpk.luc = [DateTime]::Now.AddMilliseconds(700)
  $script:TuiSpk.bai = @(@(-1, 440, 440, 2, 'Đang phát loa TRÁI…'), @(1, 660, 660, 2, 'Đang phát loa PHẢI…'), @(0, 100, 12000, 6, 'Đang quét từ trầm lên cao (loa rè sẽ lộ ở đoạn trầm)…'))
  $bL.Add_Click({ $script:TuiSpk.buoc = 99; & $play -1 440 440 2 'Đang phát loa TRÁI…' })
  $bR.Add_Click({ $script:TuiSpk.buoc = 99; & $play 1 660 660 2 'Đang phát loa PHẢI…' })
  $bS.Add_Click({ $script:TuiSpk.buoc = 99; & $play 0 100 12000 6 'Đang quét từ trầm lên cao (loa rè sẽ lộ ở đoạn trầm)…' })
  $tm.Add_Tick({
    if ($script:TuiSpk.buoc -lt 3 -and [DateTime]::Now -ge $script:TuiSpk.luc) { $b = $script:TuiSpk.bai[$script:TuiSpk.buoc]; $script:TuiSpk.buoc++; & $play $b[0] $b[1] $b[2] $b[3] $b[4]; $script:TuiSpk.luc = $script:TuiSpk.until.AddMilliseconds(500) }
    $on = [DateTime]::Now -lt $script:TuiSpk.until
    $v = $(if ($on) { 0.55 + 0.25 * [math]::Abs([math]::Sin([Environment]::TickCount / 140.0)) } else { 0 })
    $script:TuiSpk.l = $(if ($on -and $script:TuiSpk.pan -le 0) { $v } else { 0 }); $script:TuiSpk.r = $(if ($on -and $script:TuiSpk.pan -ge 0) { $v } else { 0 })
    if (-not $on -and $now.Text -like 'Đang*') { $now.Text = 'Phát xong. Nghe rõ, đúng bên thì bấm Đạt.' }
    $meters.Invalidate() })
  $bOk.Add_Click({ $script:TuiSpk.res = 'ok'; $f.Close() }); $bBad.Add_Click({ $script:TuiSpk.res = 'bad'; $f.Close() }); $f.AcceptButton = $bOk
  if ($script:UiShot) { $script:TuiSpk.l = 0.7; $script:TuiSpk.r = 0; $now.Text = 'Đang phát loa TRÁI…'; UiShotSave $f "loa-$(if (UiDark) { 'toi' } else { 'sang' })"; return }
  try { Write-AppLog ("loa: mo man test | so thiet bi phat (waveOut): {0}" -f [LPAudio]::waveOutGetNumDevs()) } catch {}
  $tm.Start(); [void]$f.ShowDialog($form); $tm.Stop(); $tm.Dispose(); $f.Dispose()
  if (UiVerdict 'spk' $script:TuiSpk.res) { $script:SkipAsk = 'spk' }
}

# mau theo goc mau 0..360 (do bao hoa cao)
function UiMau([double]$h) { $s = 0.9; $v = 0.95; $c = $v * $s; $x = $c * (1 - [math]::Abs((($h / 60) % 2) - 1)); $m = $v - $c
  $r = 0.0; $g = 0.0; $b = 0.0; if ($h -lt 60) { $r = $c; $g = $x } elseif ($h -lt 120) { $r = $x; $g = $c } elseif ($h -lt 180) { $g = $c; $b = $x } elseif ($h -lt 240) { $g = $x; $b = $c } else { $r = $x; $b = $c }
  [Drawing.Color]::FromArgb([int](255 * ($r + $m)), [int](255 * ($g + $m)), [int](255 * ($b + $m))) }
# ---------------------------------------------------------------- MICRO
function Show-MicTest {
  $wav = Join-Path $env:TEMP 'lp-mic.wav'
  $f = UiForm 'Test micro' 960 520
  $script:TuiMic = @{ res = $null; rec = $false; t0 = [DateTime]::Now; n = 0; spec = (New-Object double[] 80); lat = $null; db = $null }
  $prog = UiCanvas $f 20 16 650 46 {
    param($s, $e) $g = $e.Graphics; $v = $script:TuiMic.n / 50.0
    $g.FillRectangle((New-Object Drawing.SolidBrush($TH.ringTrack)), 12, 28, 626, 10)
    $g.FillRectangle((New-Object Drawing.SolidBrush($TH.cyan)), 12, 28, [int](626 * $v), 10)
    $g.DrawString("$([int](100 * $v))%  ·  còn $([math]::Ceiling((50 - $script:TuiMic.n) / 10.0)) giây", (UiFont 10.5 'Bold'), (New-Object Drawing.SolidBrush($TH.fg)), 10, 4)
  }
  $hint = UiLabel $f 'Hãy nói "Xin chào, một hai ba bốn năm" hoặc vỗ tay. Ghi xong máy tự phát lại.' 20 70 650 24 10.5 'Regular' $TH.mut
  $spec = UiCanvas $f 20 98 650 220 {
    param($s, $e) $g = $e.Graphics; $n = $script:TuiMic.spec.Length; $bw = 626.0 / $n
    for ($i = 0; $i -lt $n; $i++) {
      $hh = [int](2 + 198 * $script:TuiMic.spec[$i]); $c = UiMau (230.0 * $i / [math]::Max(1, $n - 1))
      if (UiDark) { $g.FillRectangle((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(55, $c))), [float](12 + $i * $bw - 1), [float](208 - $hh - 3), [float]($bw), [float]($hh + 5)) }
      $g.FillRectangle((New-Object Drawing.SolidBrush($c)), [float](12 + $i * $bw + 1), [float](208 - $hh), [float]($bw - 3), [float]$hh)
    }
  }
  $level = UiCanvas $f 20 326 650 30 { param($s, $e) $lv = $(if ($script:TuiMic.rec) { [TmnMic]::Level } else { 0 }); if ($script:UiShot) { $lv = 0.62 }; UiMeter $e.Graphics 12 9 626 12 $lv }
  $verdict = UiLabel $f '' 20 364 650 28 12 'Bold' $TH.cyan
  $bRec = UiBtn $f 'Ghi lại' 20 440 150 $TH.btn $TH.btnText
  $bPlay = UiBtn $f 'Phát lại' 180 440 150 $TH.btn $TH.btnText
  $bOk = UiBtn $f 'Đạt (Enter)' 340 440 170 (UiRgb 23 150 90) ([Drawing.Color]::White)
  $bBad = UiBtn $f 'Lỗi' 520 440 150 (UiRgb 200 50 60) ([Drawing.Color]::White)
  $info = UiCard $f 690 16 250 264
  [void](UiLabel $info 'Thông tin micro' 12 8 220 22 10.5 'Bold' $TH.cyan)
  $name = $(if ($script:UiShot) { 'Micro mẫu' } else { [TmnMic]::Name }); $ch = $(if ($script:UiShot) { 2 } else { [TmnMic]::Channels })
  $nameL = UiLabel $info $(if ($name) { $name } else { 'Không thấy micro' }) 12 34 226 36 9.5 'Bold'
  $rows = @(@('Đánh giá', '—'), @('Âm lượng', '—'), @('Số kênh của máy', $(if ($ch) { "$ch" } else { '—' })), @('Tần số mẫu khi thu', '44.100 Hz'), @('Độ sâu bit', '16 bit'), @('Tự chỉnh mức thu', 'không đọc được'), @('Khử vọng / khử ồn', 'không đọc được'), @('Trễ khúc thu đầu', '—'), @('Mức cao nhất', '—'))
  $vals = @{}; $yy = 76
  foreach ($r in $rows) { [void](UiLabel $info $r[0] 12 $yy 122 20 9 'Regular' $TH.mut); $vals[$r[0]] = UiLabel $info $r[1] 134 $yy 112 20 9; $yy += 20 }
  UiResults $f 690 288 250 216

  $finish = {
    $script:TuiMic.rec = $false; [TmnMic]::Save($wav); [TmnMic]::Stop()
    $st = [TmnMic]::Stats(); $db = [math]::Round($st[0], 1); $script:TuiMic.db = $db; $vo = ($st[2] -gt 0.01)
    $good = ($db -ge -30 -and $st[1] -ge 8)
    $vals['Mức cao nhất'].Text = "$db dB"
    $vals['Đánh giá'].Text = $(if ($good) { 'Tốt' } else { 'Kém' }); $vals['Đánh giá'].ForeColor = $(if ($good) { UiRgb 23 160 96 } else { UiRgb 214 55 65 }); $vals['Đánh giá'].Font = UiFont 9 'Bold'
    $verdict.Text = $(if ($good) { "Máy chấm: TỐT (mức cao nhất $db dB). Nghe lại rõ thì bấm Đạt." } else { "Máy chấm: KÉM (mức cao nhất $db dB). Kiểm tra micro có bị tắt, nói to hơn rồi Ghi lại." })
    if ($good -and $vo) { $verdict.Text = "Máy chấm: thu được tiếng nhưng bị chạm trần (có thể rè). Nghe lại, nếu rè thì nói nhỏ hơn rồi Ghi lại." }
    elseif (-not $good -and $db -ge -30) { $verdict.Text = "Máy chấm: KÉM (chỉ có tiếng ồn đều, không nghe ra giọng nói). Nói vài câu rồi Ghi lại." }
    $verdict.ForeColor = $(if ($good) { UiRgb 23 160 96 } else { UiRgb 214 55 65 })
    $script:Note['mic'] = "Mức cao nhất $db dB, chênh $([math]::Round($st[1])) dB$(if ($vo) { ', chạm trần' }), máy chấm $(if ($good) { 'tốt' } else { 'kém' })"
    $hint.Text = 'Đang phát lại đoạn vừa ghi…'; $bRec.Enabled = $true; $bPlay.Enabled = $true
    [LPAudio]::PlayFile($wav); $prog.Invalidate(); $level.Invalidate()
  }
  $record = {
    Remove-Item $wav -ErrorAction SilentlyContinue
    $rc = [TmnMic]::Start()
    if ($rc -ne 0) {
      $verdict.Text = $(if ($script:InPE -and -not [TmnMic]::Name) { 'Không thấy micro (USB boot chưa có driver âm thanh cho máy này)' } else { 'Không mở được micro' })
      $verdict.ForeColor = UiRgb 214 55 65; $script:Note['mic'] = $verdict.Text; Write-AppLog "mic: waveIn ma $rc"; $bPlay.Enabled = $false; return
    }
    $script:TuiMic.rec = $true; $script:TuiMic.n = 0; $script:TuiMic.lat = $null; $script:TuiMic.t0 = [DateTime]::Now
    $vals['Đánh giá'].Text = 'đang kiểm...'; $vals['Đánh giá'].ForeColor = $TH.fg; $verdict.Text = 'Đang ghi âm…'; $verdict.ForeColor = $TH.cyan; $bRec.Enabled = $false; $bPlay.Enabled = $false
  }
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 50
  $tm.Add_Tick({
    if (-not $script:TuiMic.rec) { return }
    $n = [TmnMic]::Poll()
    if ($n -gt 0 -and $null -eq $script:TuiMic.lat) { $script:TuiMic.lat = [int]([DateTime]::Now - $script:TuiMic.t0).TotalMilliseconds; $vals['Trễ khúc thu đầu'].Text = "$($script:TuiMic.lat) ms" }
    if ($n -ne $script:TuiMic.n) { $script:TuiMic.n = $n; $script:TuiMic.spec = [TmnMic]::Spectrum(80); $vals['Âm lượng'].Text = "$([int](100 * [math]::Min(1, [TmnMic]::Level)))%"; $prog.Invalidate(); $spec.Invalidate(); $level.Invalidate() }
    if ($n -ge 50 -or ([DateTime]::Now - $script:TuiMic.t0).TotalSeconds -gt 7) { & $finish } })
  $bRec.Add_Click({ & $record })
  $bPlay.Add_Click({ if (Test-Path $wav) { [LPAudio]::PlayFile($wav) } })
  $bOk.Add_Click({ $script:TuiMic.res = 'ok'; $f.Close() }); $bBad.Add_Click({ $script:TuiMic.res = 'bad'; $f.Close() }); $f.AcceptButton = $bOk
  if ($script:UiShot) {
    $script:TuiMic.n = 32; for ($i = 0; $i -lt 80; $i++) { $script:TuiMic.spec[$i] = [math]::Abs([math]::Sin($i / 7.3) * (0.7 + 0.3 * [math]::Sin($i * 1.7))) * (1 - $i / 130.0) }; $vals['Đánh giá'].Text = 'đang kiểm...'; $vals['Âm lượng'].Text = '62%'
    $verdict.Text = 'Đang ghi âm…'; $vals['Trễ khúc thu đầu'].Text = '120 ms'
    UiShotSave $f "micro-$(if (UiDark) { 'toi' } else { 'sang' })"; return
  }
  $f.Add_Shown({ & $record })
  $tm.Start(); [void]$f.ShowDialog($form); $tm.Stop(); $tm.Dispose(); $script:TuiMic.rec = $false; [TmnMic]::Stop(); $f.Dispose()
  [void](UiVerdict 'mic' $script:TuiMic.res)
}

# ---------------------------------------------------------------- BAN PHIM (man moi; so do phim va tu nhan US/JIS dung lai Get-KbRows, Get-KbAuto cua app)
if (-not ('TmnKeyFilter' -as [type])) {
Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @'
using System; using System.Windows.Forms;
public class TmnKeyFilter : IMessageFilter {
  public event EventHandler<int> Down; public event EventHandler<int> Up;
  public bool PreFilterMessage(ref Message m) {
    if (m.Msg == 0x100 || m.Msg == 0x104) { if (Down != null) Down(this, (int)((m.LParam.ToInt64() >> 16) & 0x1FF)); return true; }
    if (m.Msg == 0x101 || m.Msg == 0x105) { if (Up != null) Up(this, (int)((m.LParam.ToInt64() >> 16) & 0x1FF)); return true; }
    return false;
  }
}
'@
}
# tinh vi tri tung phim tu so do cua app
# 06/12 (sep 23:34-23:53 "cho sua giao dien test phim"): so do nhu ban phim that - hang thang mep, Space gian, Enter chu L (UK/Nhat), cum Ins/Home/PgUp/Del/End/PgDn ben phai, mui ten chu T nguoc, Fn; phim kieu SANG mau Laptopplus
function UiKb-Layout {
  $st = $script:KS; $keys = New-Object Collections.ArrayList
  if ($st.so) { $u = 39; $gp = 4; $kh = 38; $rh = 42; $ng = 12; $pg = 10 } else { $u = 48; $gp = 5; $kh = 42; $rh = 47; $ng = 16; $pg = 14 }
  $kw = { param($k) if ($k.Count -gt 2 -and $k[2]) { [int]($u * $k[2] + $gp * ($k[2] - 1)) } else { $u } }
  $rw = { param($row) $s = 0; foreach ($k in $row) { $s += (& $kw $k) + $gp }; $s - $gp }
  $addk = { param($k, $x, $y, $w, $h) [void]$keys.Add(@{ sc = [int]$k[0]; t = "$($k[1])"; opt = (($k.Count -gt 3 -and $k[3] -eq 'o' -and $st.gon) -or [int]$k[0] -eq 0x2FF); r = (New-Object Drawing.Rectangle([int]$x, [int]$y, [int]$w, [int]$h)) }) }
  $rows = @(Get-KbRows $st.kieu); $tg = & $rw $rows[1]; $y = 0; $ew = 0; $lien = ($st.kieu -ne 'ANSI')
  for ($i = 0; $i -lt $rows.Count; $i++) { $row = @($rows[$i]); $x = 0; $dd = $tg - (& $rw $row); if ($i -eq 3 -and $lien -and $ew) { $dd -= $ew + $gp }
    $sj = $row.Count - 1; for ($q = 0; $q -lt $row.Count; $q++) { if ($row[$q][1] -eq 'Space') { $sj = $q } }
    for ($j = 0; $j -lt $row.Count; $j++) { $k = $row[$j]; $w = & $kw $k
      if ($i -eq 0) { if ($dd -gt 0 -and $j -in 1, 5, 9) { $x += [int]($dd / 3) } } elseif ($j -eq $sj) { $w = [Math]::Max($u, $w + $dd) }
      $hh = $kh; if ($lien -and $i -eq 2 -and [int]$k[0] -eq 0x1C) { $hh = $kh + $rh; $ew = $w }
      & $addk $k $x $y $w $hh; $x += $w + $gp }
    $y += $rh }
  $nx = $tg + $ng
  for ($i = 0; $i -lt $KBNAV.Count; $i++) { $x = $nx; foreach ($k in $KBNAV[$i]) { & $addk $k $x (($i + 1) * $rh) $u $kh; $x += $u + $gp } }
  & $addk $KBMUI[0] ($nx + $u + $gp) (4 * $rh) $u $kh
  for ($i = 1; $i -le 3; $i++) { & $addk $KBMUI[$i] ($nx + ($i - 1) * ($u + $gp)) (5 * $rh) $u $kh }
  $maxX = $nx + 3 * ($u + $gp) - $gp
  if ($st.so) { $px = $maxX + $pg; $ny = $rh; foreach ($row in $KBNUM) { $x = $px; foreach ($k in $row) { if ($k) { $w = $u; if ($k.Count -gt 2) { $w = $u * 2 + $gp }; $hh = $(if ([int]$k[0] -in 0x4E, 0x11C) { $kh + $rh } else { $kh }); & $addk $k $x $ny $w $hh; $x += $w + $gp } else { $x += $u + $gp } }; $ny += $rh }; $maxX = $px + 4 * ($u + $gp) - $gp }
  $cw = $(if ($script:KbCanvas) { $script:KbCanvas.Width } else { 1008 }); $lim = [Math]::Max(600, $cw - 40); if ($maxX -gt $lim) { $sk = $lim / $maxX; foreach ($k in $keys) { $k.r = New-Object Drawing.Rectangle([int]($k.r.X * $sk), [int]($k.r.Y * $sk), [int]($k.r.Width * $sk), [int]($k.r.Height * $sk)) }; $maxX = $lim; $y = [int]($y * $sk); $rh = [int]($rh * $sk); $kh = [int]($kh * $sk) }
  $st.keys = $keys; $st.w = $maxX; $st.h = $y - $rh + $kh
}
function UiKb-Ket {
  $st = $script:KS; $miss = @(); $vang = @(); $chua = @(); $n = 0; $can = 0
  foreach ($k in $st.keys) { $tn = $(if ($KBTEN.ContainsKey($k.sc)) { $KBTEN[$k.sc] } else { $k.t })
    if ($st.got.ContainsKey($k.sc)) { $n++; $can++ } elseif ($st.none.ContainsKey($k.sc)) { $vang += $tn } elseif ($k.opt) { $chua += $tn } else { $miss += $tn; $can++ } }
  [pscustomobject]@{ n = $n; can = $can; miss = @($miss); vang = @($vang | Select-Object -Unique); chua = @($chua | Select-Object -Unique) }
}
function UiKb-Rr($x, $y, $w, $h, $r) { $p = New-Object Drawing.Drawing2D.GraphicsPath; $d = 2 * $r; $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90); $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90); $p.CloseFigure(); $p }
function UiKb-Paint($g) {
  $st = $script:KS; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $g.Clear([Drawing.Color]::White)
  $NAVY = UiRgb 11 31 58; $BLUE = UiRgb 31 95 208; $RED = UiRgb 227 6 19; $DECK = UiRgb 226 234 247; $MUT = UiRgb 93 103 121
  $fo = UiFont 10 'Bold'; $fs = UiFont 7.5; $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
  $ox = [int][math]::Max(14, ($script:KbCanvas.Width - $st.w) / 2); $oy = 14
  $pd = UiKb-Rr ($ox - 12) ($oy - 10) ($st.w + 24) ($st.h + 20) 16; $bd = New-Object Drawing.SolidBrush($DECK); $g.FillPath($bd, $pd); $bd.Dispose(); $pd.Dispose()
  foreach ($k in $st.keys) {
    $r = New-Object Drawing.Rectangle(($k.r.X + $ox), ($k.r.Y + $oy), $k.r.Width, $k.r.Height)
    if ($st.stuck.ContainsKey($k.sc)) { $c = $NAVY; $fg = [Drawing.Color]::White }
    elseif ($st.hold.ContainsKey($k.sc)) { $c = $RED; $fg = [Drawing.Color]::White }
    elseif ($st.got.ContainsKey($k.sc)) { $c = $BLUE; $fg = [Drawing.Color]::White }
    elseif ($st.none.ContainsKey($k.sc)) { $c = UiRgb 214 221 232; $fg = UiRgb 140 152 172 }
    elseif ($k.opt) { $c = UiRgb 240 244 250; $fg = UiRgb 110 128 160 }
    else { $c = [Drawing.Color]::White; $fg = $NAVY }
    $dk = [Drawing.Color]::FromArgb([int]($c.R * 0.72), [int]($c.G * 0.74), [int]($c.B * 0.78))
    $p1 = UiKb-Rr $r.X ($r.Y + 2) $r.Width ($r.Height - 2) 7; $b1 = New-Object Drawing.SolidBrush($dk); $g.FillPath($b1, $p1)
    $p2 = UiKb-Rr ($r.X + 1) $r.Y ($r.Width - 2) ($r.Height - 4) 7; $b2 = New-Object Drawing.SolidBrush($c); $g.FillPath($b2, $p2)
    $pn = New-Object Drawing.Pen([Drawing.Color]::FromArgb(40, 0, 0, 0)); $g.DrawPath($pn, $p1)
    if ($st.none.ContainsKey($k.sc)) { $hb = New-Object Drawing.Drawing2D.HatchBrush([Drawing.Drawing2D.HatchStyle]::WideUpwardDiagonal, (UiRgb 190 200 216), $c); $g.FillPath($hb, $p2); $hb.Dispose() }
    $tb = New-Object Drawing.SolidBrush($fg); $t = $k.t; $top = New-Object Drawing.RectangleF(($r.X + 1), $r.Y, ($r.Width - 2), ($r.Height - 4))
    if ($st.got.ContainsKey($k.sc) -and -not $st.hold.ContainsKey($k.sc) -and $r.Width -ge 36) { $pt = New-Object Drawing.Pen([Drawing.Color]::White, 2); $g.DrawLines($pt, [Drawing.Point[]]@((New-Object Drawing.Point(($r.Right - 14), ($r.Y + 8))), (New-Object Drawing.Point(($r.Right - 11), ($r.Y + 11))), (New-Object Drawing.Point(($r.Right - 6), ($r.Y + 5))))); $pt.Dispose() }
    if ('▲', '◀', '▼', '▶' -contains $t) { $cx = $top.X + $top.Width / 2; $cy = $top.Y + $top.Height / 2; $a = 6
      $pp = switch ($t) { '▲' { @(@($cx, ($cy - $a)), @(($cx - $a), ($cy + $a - 2)), @(($cx + $a), ($cy + $a - 2))) } '▼' { @(@($cx, ($cy + $a)), @(($cx - $a), ($cy - $a + 2)), @(($cx + $a), ($cy - $a + 2))) } '◀' { @(@(($cx - $a), $cy), @(($cx + $a - 2), ($cy - $a)), @(($cx + $a - 2), ($cy + $a))) } default { @(@(($cx + $a), $cy), @(($cx - $a + 2), ($cy - $a)), @(($cx - $a + 2), ($cy + $a))) } }
      $g.FillPolygon($tb, [Drawing.PointF[]]@($pp | ForEach-Object { New-Object Drawing.PointF([single]$_[0], [single]$_[1]) })) }
    elseif ($KBSH.ContainsKey($t) -and $st.kieu -eq 'ANSI') { $sb = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(150, $fg)); $g.DrawString($KBSH[$t], $fs, $sb, ($r.X + 5), ($r.Y + 2)); $sb.Dispose(); $g.DrawString($t, $fo, $tb, ($r.X + 5), ($r.Bottom - 26)) }
    elseif ($t.Length -eq 1 -and $t -match '[A-Z0-9]') { $g.DrawString($t, $fo, $tb, ($r.X + 6), ($r.Y + 4)) }
    else { $ff = $fo; if ($g.MeasureString($t, $fo).Width -gt ($top.Width - 4)) { $ff = $fs }; $g.DrawString($t, $ff, $tb, $top, $sf) }
    foreach ($o in @($p1, $b1, $p2, $b2, $pn, $tb)) { $o.Dispose() }
  }
  # chu thich mau
  $lx = $ox; $ly = $oy + $st.h + 18
  foreach ($c in @(@('Đã đạt', $BLUE), @('Đang giữ', $RED), @('Kẹt / tự nhảy', $NAVY), @('Không có phím (bấm chuột để đánh dấu)', (UiRgb 214 221 232)), @('Phím nhạt: máy có thể không có', (UiRgb 240 244 250)), @('Fn: Fn + âm lượng', $null))) {
    if ($c[1]) { $pc = UiKb-Rr $lx ($ly + 3) 14 14 3; $bc = New-Object Drawing.SolidBrush($c[1]); $g.FillPath($bc, $pc); $g.DrawPath((New-Object Drawing.Pen((UiRgb 170 180 196))), $pc); $bc.Dispose(); $pc.Dispose(); $tx = $lx + 18 } else { $tx = $lx }
    $g.DrawString($c[0], (UiFont 9), (New-Object Drawing.SolidBrush($MUT)), $tx, ($ly + 1)); $lx = $tx + 14 + [int]$g.MeasureString($c[0], (UiFont 9)).Width
  }
}
function UiKb-Sang($c) {
  foreach ($x in $c.Controls) {
    if ($script:KbBtns -contains $x -or $x -eq $script:KbCanvas) { continue }
    if ($x -is [Windows.Forms.Button]) { $x.BackColor = [Drawing.Color]::White; $x.ForeColor = UiRgb 11 31 58; try { $x.FlatAppearance.BorderColor = UiRgb 200 210 226 } catch {} }
    elseif ($x -is [Windows.Forms.Label]) { $x.BackColor = [Drawing.Color]::Transparent; $x.ForeColor = $(if ($x.Font.Bold) { UiRgb 11 31 58 } else { UiRgb 93 103 121 }) }
    elseif ($x -is [Windows.Forms.Panel] -or $x -is [Windows.Forms.GroupBox]) { $x.BackColor = [Drawing.Color]::White; $x.ForeColor = UiRgb 11 31 58 }
    if ($x.Controls.Count) { UiKb-Sang $x }
  }
}
function UiKb-Update {
  $st = $script:KS; $k = UiKb-Ket
  $script:KbV[0].Text = "$($k.n) / $($k.can)"
  $script:KbV[1].Text = $(if ($null -ne $st.last) { "$($st.lastName)   0x{0:X}" -f $st.last } else { '—' })
  $script:KbV[3].Text = $(@{ ANSI = 'US'; ISO = 'UK'; JIS = 'Nhật (JIS)' }[$st.kieu]) + $(if ($st.so) { ' + phím số' })
  foreach ($b in $script:KbBtns) { $on = ($b.AccessibleName -eq $st.kieu); $b.BackColor = $(if ($on) { UiRgb 31 95 208 } else { UiRgb 226 234 247 }); $b.ForeColor = $(if ($on) { [Drawing.Color]::White } else { UiRgb 11 31 58 }) }
  $script:KbCanvas.Invalidate()
  # du phim thi tu cham Dat
  if (-not $st.auto -and $k.can -gt 0 -and -not $k.miss.Count -and -not $st.hold.Count -and -not $st.stuck.Count -and $k.n -ge 40) { $st.auto = $true; $script:KbMsg.Text = 'Đủ phím: máy tự chấm ĐẠT.'; $script:KbMsg.ForeColor = UiRgb 23 160 96; $st.res = 'ok'; $script:KbClose.Start() }
}
function UiKb-Down($sc) {
  if ($script:KS.led -gt 0 -and @(0x3A, 0x45, 0x145, 0x46) -contains [int]$sc) { return }
  $st = $script:KS; $sc = [int]$sc
  if ($st.kieu -ne 'JIS' -and $KBJIS -contains $sc) { $st.kieu = 'JIS'; UiKb-Layout } elseif ($st.kieu -eq 'ANSI' -and $KBISO -contains $sc) { $st.kieu = 'ISO'; UiKb-Layout }
  if (-not $st.so -and $KBNP -contains $sc -and -not @($st.keys | Where-Object { $_.sc -eq $sc }).Count) { $st.so = $true; UiKb-Layout }
  if ($KBFN -contains $sc -and @($st.keys | Where-Object { $_.sc -eq 0x2FF }).Count) { $st.got[0x2FF] = 1; $st.none.Remove(0x2FF) }
  $hit = $st.keys | Where-Object { $_.sc -eq $sc } | Select-Object -First 1
  if (-not $st.hold.ContainsKey($sc)) { $st.hold[$sc] = [Diagnostics.Stopwatch]::StartNew(); $st.nhip = @(@($st.nhip) + (Get-Date) | Where-Object { $_ -and ((Get-Date) - $_).TotalSeconds -le 3 }); $script:KbV[5].Text = "{0:0.0} phím/giây" -f (@($st.nhip).Count / 3) }
  $st.last = $sc; $st.lastName = $(if ($KBFN -contains $sc) { 'Fn + media' } elseif ($KBTEN.ContainsKey($sc)) { $KBTEN[$sc] } elseif ($hit) { $hit.t } else { 'ngoài sơ đồ' })
  if ($hit) { $st.got[$sc] = 1; $st.none.Remove($sc) } elseif (-not $st.la.ContainsKey($sc)) { $st.la[$sc] = 1; Write-AppLog ("ban phim: ma phim ngoai so do: 0x{0:X}" -f $sc) }
  UiKb-Update
}
function UiKb-Up($sc) {
  if ($script:KS.led -gt 0 -and @(0x3A, 0x45, 0x145, 0x46) -contains [int]$sc) { return }
  $st = $script:KS; $sc = [int]$sc
  if ($st.hold.ContainsKey($sc)) { $script:KbV[2].Text = "$([int]$st.hold[$sc].ElapsedMilliseconds) ms"; $st.hold.Remove($sc) }
  $st.stuck.Remove($sc); $hit = $st.keys | Where-Object { $_.sc -eq $sc } | Select-Object -First 1; $script:KbV[4].Text = $(if ($KBTEN.ContainsKey($sc)) { $KBTEN[$sc] } elseif ($hit) { $hit.t } else { "0x{0:X}" -f $sc }); UiKb-Update
}
# nhan + nha Caps Lock, Num Lock, Scroll Lock mot lan (so lan bam chan nen trang thai ve nhu cu)
function UiKb-DenBam { foreach ($d in @(@(0x14, 0x3A, 0), @(0x90, 0x45, 1), @(0x91, 0x46, 0))) { [TmnDen]::keybd_event([byte]$d[0], [byte]$d[1], [uint32]$d[2], [UIntPtr]::Zero); [TmnDen]::keybd_event([byte]$d[0], [byte]$d[1], [uint32]($d[2] -bor 2), [UIntPtr]::Zero) } }
if (-not ('TmnDen' -as [type])) { Add-Type -Name TmnDen -Namespace "" -MemberDefinition '[System.Runtime.InteropServices.DllImport("user32.dll")] public static extern void keybd_event(byte vk, byte scan, uint flags, System.UIntPtr extra);' }
function UiKb-Reset { $st = $script:KS; $st.got = @{}; $st.none = @{}; $st.hold = @{}; $st.stuck = @{}; $st.la = @{}; $st.last = $null; $st.auto = $false; $st.res = $null; $st.nhip = @(); $script:KbV[2].Text = '—'; $script:KbV[4].Text = '—'; $script:KbV[5].Text = '—'; $script:KbMsg.Text = ''; UiKb-Update }
function Show-KbTest {
  $au = Get-KbAuto; Write-AppLog "ban phim: tu chon $($au.kieu)$(if ($au.so) { ' + phim so' })$(if ($au.gon) { ' (gon)' }) | $($au.nguon)"
  $script:KS = @{ kieu = $au.kieu; so = $au.so; gon = $au.gon; got = @{}; none = @{}; hold = @{}; stuck = @{}; la = @{}; last = $null; lastName = ''; keys = $null; w = 0; h = 0; auto = $false; res = $null; nhip = @(); led = 0 }
  $f = UiForm 'Test bàn phím' 1040 566
  $script:KbBtns = @(); $x = 16
  foreach ($kk in @(@('ANSI', 'US'), @('ISO', 'UK'), @('JIS', 'Nhật'))) { $b = UiBtn $f $kk[1] $x 10 96 $TH.btn $TH.btnText; $b.Height = 34; $b.Font = UiFont 10 'Bold'; $b.AccessibleName = $kk[0]; $b.TabStop = $false; $b.Add_Click({ $script:KS.kieu = $this.AccessibleName; UiKb-Layout; UiKb-Update }); $script:KbBtns += $b; $x += 102 }
  $script:KbMsg = UiLabel $f '' 340 14 680 26 11.5 'Bold'
  $script:KbV = @(); $x = 16
  $o = @{}; foreach ($d in @(@(0, 'Đã thử'), @(1, 'Vừa bấm · mã'), @(4, 'Vừa nhả'), @(2, 'Thời gian giữ'), @(5, 'Tốc độ bấm'), @(3, 'Sơ đồ'))) { $c = UiCard $f $x 52 165 66; [void](UiLabel $c $d[1] 10 6 150 18 9 'Regular' $TH.mut); $o[$d[0]] = UiLabel $c '—' 10 28 153 30 12.5 'Bold'; $x += 169 }
  $script:KbV = @(0..5 | ForEach-Object { $o[$_] })
  $script:KbV[1].Font = UiFont 10 'Bold'; $script:KbV[1].Top = 24; $script:KbV[1].Height = 38
  $script:KbV[3].Font = UiFont 10 'Bold'; $script:KbV[3].Top = 24; $script:KbV[3].Height = 38
  $script:KbCanvas = UiCanvas $f 16 126 1008 364 { param($s, $e) UiKb-Paint $e.Graphics }
  $script:KbCanvas.Add_MouseClick({ param($s, $e) $st = $script:KS; $ox = [int][math]::Max(14, ($script:KbCanvas.Width - $st.w) / 2)
      foreach ($k in $st.keys) { if ($k.r.Contains(($e.X - $ox), ($e.Y - 14))) { if (-not $st.got.ContainsKey($k.sc)) { if ($st.none.ContainsKey($k.sc)) { $st.none.Remove($k.sc) } else { $st.none[$k.sc] = 1 }; UiKb-Update }; break } } })
  $bRe = UiBtn $f 'Làm lại' 16 504 180 $TH.btn $TH.btnText
  $bOk = UiBtn $f 'Đạt' 640 504 190 (UiRgb 23 150 90) ([Drawing.Color]::White)
  $bBad = UiBtn $f 'Lỗi' 834 504 190 (UiRgb 200 50 60) ([Drawing.Color]::White)
  foreach ($b in $bRe, $bOk, $bBad) { $b.TabStop = $false }
  $bLed = UiBtn $f 'Test đèn Caps / Num / Scroll' 204 504 300 $TH.btn $TH.btnText; $bLed.TabStop = $false
  $f.Add_Shown({ $this.BackColor = UiRgb 244 246 250; UiKb-Sang $this })
  $f.Add_Shown({ $sw = [Windows.Forms.Screen]::FromControl($this).WorkingArea; if ($this.Width -gt $sw.Width - 8) { $rz = [single](($sw.Width - 8) / $this.Width); $this.Scale((New-Object Drawing.SizeF($rz, $rz))); $this.Left = $sw.Left + [int](($sw.Width - $this.Width) / 2); $this.Top = $sw.Top + [int](($sw.Height - $this.Height) / 2); $this.Invalidate($true) } })
  $script:KbLed = New-Object Windows.Forms.Timer; $script:KbLed.Interval = 350
  $script:KbLed.Add_Tick({ $st = $script:KS; if ($st.led -le 1) { $script:KbLed.Stop(); $st.led = 0; $script:KbMsg.Text = 'Xong test đèn: đèn nào không nháy là lỗi (nhiều máy không có đèn Num/Scroll).'; return }
      $st.led--; UiKb-DenBam })
  $bLed.Add_Click({ if ($script:KS.led -gt 0) { return }; $script:KS.led = 7; $script:KbMsg.ForeColor = $TH.fg; $script:KbMsg.Text = 'Nhìn đèn trên bàn phím: đang nháy 3 lần...'; $script:KbLed.Start() })
  $bRe.Add_Click({ UiKb-Reset }); $bOk.Add_Click({ $kk = UiKb-Ket; if ($kk.miss.Count -and [TmnBox]::Show("Còn phím chưa nhận: $($kk.miss -join ' ').`nVẫn chấm ĐẠT?", 'Test bàn phím', 'YesNo') -ne 'Yes') { return }; $script:KS.res = 'ok'; $this.FindForm().Close() }); $bBad.Add_Click({ $script:KS.res = 'bad'; $this.FindForm().Close() })
  $script:KbForm = $f
  $script:KbClose = New-Object Windows.Forms.Timer; $script:KbClose.Interval = 1500; $script:KbClose.Add_Tick({ $script:KbClose.Stop(); $script:KbForm.Close() })
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 200
  $tm.Add_Tick({ $st = $script:KS; $chg = $false
      foreach ($sc in @($st.hold.Keys)) { $ms = [int]$st.hold[$sc].ElapsedMilliseconds; if ($sc -eq $st.last) { $script:KbV[2].Text = "$ms ms" }; if ($ms -ge 5000 -and -not $st.stuck.ContainsKey($sc)) { $st.stuck[$sc] = 1; $chg = $true; Write-AppLog ("ban phim: phim giu qua 5 giay: 0x{0:X}" -f $sc) } }
      if ($chg) { $script:KbMsg.Text = 'Có phím giữ quá 5 giây (kẹt hoặc tự nhảy).'; $script:KbMsg.ForeColor = UiRgb 220 50 60; UiKb-Update } })
  UiKb-Layout
  if ($script:UiShot) {
    foreach ($k in @($script:KS.keys)[0..44]) { $script:KS.got[$k.sc] = 1 }; $script:KS.got.Remove(0x10); $script:KS.hold[0x10] = [Diagnostics.Stopwatch]::StartNew(); $script:KS.stuck[0x21] = 1; $script:KS.last = 0x10; $script:KS.lastName = 'Q'
    UiKb-Update; $script:KbV[2].Text = '240 ms'; $script:KbV[4].Text = 'A'; $script:KbV[5].Text = '2,3 phím/giây'; UiShotSave $f "banphim-$(if (UiDark) { 'toi' } else { 'sang' })"; return
  }
  UiKb-Update
  $flt = New-Object TmnKeyFilter; $flt.add_Down({ param($s, $sc) UiKb-Down $sc }); $flt.add_Up({ param($s, $sc) UiKb-Up $sc })
  [Windows.Forms.Application]::AddMessageFilter($flt)
  try { if ($script:KbThu) { & $script:KbThu $f }; $tm.Start(); [void]$f.ShowDialog($form) } finally { [Windows.Forms.Application]::RemoveMessageFilter($flt); $tm.Stop(); $tm.Dispose(); $script:KbClose.Stop(); $script:KbClose.Dispose(); $script:KbLed.Stop(); $script:KbLed.Dispose(); if ($script:KS.led -gt 0 -and $script:KS.led % 2 -eq 0) { UiKb-DenBam } }
  $k = UiKb-Ket; $st = $script:KS; $ten = "$($st.kieu)$(if ($st.so) { ', có phím số' })"; $f.Dispose()
  $script:Note['kb'] = $(if ($k.miss.Count) { "Chưa nhận: $($k.miss -join ' ')." } else { "Nhận đủ $($k.n) phím ($ten)." }) + $(if ($k.chua.Count) { " Phím phụ chưa bấm (có máy phải bấm kèm Fn): $($k.chua -join ' ')." } else { '' }) + $(if ($k.vang.Count) { " Máy không có phím này: $($k.vang -join ' ')." } else { '' })
  Write-AppLog "ban phim: $ten | nhan $($k.n)/$($k.can) | chua nhan: $($k.miss -join ' ') | may khong co: $($k.vang -join ' ') | phim phu chua bam: $($k.chua -join ' ')"
  if ($st.res) { [void](UiVerdict 'kb' $st.res) } elseif ($k.n -gt 0) { Set-Test 'kb' 'warn' $script:Note['kb']; Ask-Result 'kb' }
}
