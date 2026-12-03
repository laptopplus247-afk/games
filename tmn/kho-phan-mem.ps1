# Kho phần mềm kiểu cửa hàng ứng dụng (Laptop Plus TMN) - 03/12
# Nguồn: kho.json (Microsoft winget + trang hãng). Chỉ bản chính hãng: tải đúng link hãng trong kho winget và so SHA256, không crack/key lậu.
# Dùng: . kho-phan-mem.ps1 ; Show-KhoPhanMem -Root (gốc app)  hoặc  $tab.Controls.Add((New-KhoPhanMemPanel -Root (gốc app)))
Add-Type -AssemblyName System.Windows.Forms, System.Drawing, System.Web.Extensions -ErrorAction SilentlyContinue

$global:KPM = @{ Items = @(); View = @(); Page = 0; PerPage = 48; Loai = 'all'; Khoi = 'Nổi bật'; Q = ''; Root = $null; Cache = $null }
$global:KPMKhoi = @('Nổi bật','Văn phòng','Đồ họa, thiết kế','Kỹ thuật, CAD, 3D','Video, âm thanh','Game online','Diệt virus, bảo mật','Liên lạc, họp trực tuyến','Điều khiển từ xa','Trình duyệt, tải về','Ổ đĩa, sao lưu','Tiện ích hệ thống','Học tập','Lập trình, kỹ thuật viên','Trợ lý AI','Khác','Tất cả danh mục')

function global:KPM-InPE { return ($env:SystemDrive -eq 'X:') -or (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') }

function global:KPM-FindKho([string]$Root) {
  $c = @()
  if ($Root) { $c += (Join-Path $Root 'phan-mem\kho.json') }
  $c += (Join-Path $env:LOCALAPPDATA 'LaptopPlus-PM\kho.json')
  foreach ($f in $c) { if ($f -and (Test-Path $f)) { return $f } }
  return $null
}

function global:KPM-Load([string]$Root) {
  $f = KPM-FindKho $Root
  if (-not $f) { return $false }
  $txt = [IO.File]::ReadAllText($f, [Text.Encoding]::UTF8)
  $js = New-Object System.Web.Script.Serialization.JavaScriptSerializer
  $js.MaxJsonLength = [int]::MaxValue
  $o = $js.DeserializeObject($txt)
  $global:KPM.Items = @($o['muc'])
  return $true
}

function global:KPM-Filter {
  $q = $global:KPM.Q.Trim().ToLower(); $k = $global:KPM.Khoi; $l = $global:KPM.Loai
  $r = New-Object System.Collections.ArrayList
  foreach ($it in $global:KPM.Items) {
    if ($l -ne 'all' -and $it['loai'] -ne $l) { continue }
    if ($q) {
      $h = ("" + $it['ten'] + ' ' + $it['nph'] + ' ' + $it['mt'] + ' ' + $it['id']).ToLower()
      if (-not $h.Contains($q)) { continue }
    } elseif ($k -eq 'Nổi bật') { if (-not $it.ContainsKey('nb')) { continue } }
    elseif ($k -ne 'Tất cả danh mục') { if ($it['khoi'] -ne $k) { continue } }
    [void]$r.Add($it)
  }
  $global:KPM.View = $r; $global:KPM.Page = 0
}

function global:KPM-Sha256([string]$file) {
  $s = [Security.Cryptography.SHA256]::Create(); $fs = [IO.File]::OpenRead($file)
  try { return ([BitConverter]::ToString($s.ComputeHash($fs))).Replace('-', '') } finally { $fs.Close(); $s.Dispose() }
}

function global:KPM-HasWinget { try { $null = Get-Command winget.exe -ErrorAction Stop; return $true } catch { return $false } }

function global:KPM-Install($it, $status) {
  if (KPM-InPE) { [void][Windows.Forms.MessageBox]::Show('Cài phần mềm chỉ làm trong Windows đã cài xong (không cài trong USB boot).', 'Kho phần mềm'); return }
  $ten = $it['ten']
  if ($it['kieu'] -eq 'trang' -or (-not $it['url'] -and $it['kieu'] -notin 'do', 'odt')) { Start-Process $it['web']; return }
  if ([Windows.Forms.MessageBox]::Show("Cài $ten (bản chính hãng)?`nKhách đồng ý cài phần mềm này lên máy.", 'Kho phần mềm', 'YesNo', 'Question') -ne 'Yes') { return }
  if ($it['sha'] -and (KPM-HasWinget)) {
    $status.Text = "Đang cài $ten bằng winget (Microsoft)..."
    Start-Process winget.exe -ArgumentList @('install', '--id', $it['id'], '-e', '--source', 'winget', '--accept-package-agreements', '--accept-source-agreements') -Wait
    $status.Text = "Đã chạy xong bộ cài $ten. Kiểm tra trong Start menu."
    return
  }
  try {
    $dir = Join-Path $env:TEMP 'LaptopPlus-PM'; [void](New-Item -ItemType Directory -Force -Path $dir)
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    if ($it['kieu'] -eq 'odt') {
      $status.Text = "Đang tải bộ cài Office của Microsoft cho $ten..."; [Windows.Forms.Application]::DoEvents()
      $odt = Join-Path $dir 'odt-setup.exe'
      (New-Object Net.WebClient).DownloadFile('https://officecdn.microsoft.com/pr/wsus/setup.exe', $odt)
      $sig = Get-AuthenticodeSignature -FilePath $odt
      if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Microsoft') { Remove-Item $odt -Force -ErrorAction SilentlyContinue; $status.Text = "Bộ cài Office tải về không có chữ ký Microsoft, đã xoá."; return }
      $xml = Join-Path $dir ("odt-" + $it['id'] + '.xml')
      $cfg = '<Configuration><Add OfficeClientEdition="64" Channel="Current"><Product ID="' + [string]$it['odt'] + '"><Language ID="MatchOS" /></Product></Add><Display Level="Full" AcceptEULA="TRUE" /></Configuration>'
      [IO.File]::WriteAllText($xml, $cfg, (New-Object Text.UTF8Encoding($false)))
      $status.Text = "Đang cài $ten (bộ cài Office chính hãng, khách nhập key sau)..."
      Start-Process $odt -ArgumentList @('/configure', "`"$xml`"") -Wait
      $status.Text = "Xong: $ten. Bấm Nhập key để kích hoạt bằng key khách đã mua."
      return
    }
    $u = [string]$it['url']
    if ($it['kieu'] -eq 'do') {
      $status.Text = "Đang tìm bản cài mới nhất của $ten trên trang hãng..."; [Windows.Forms.Application]::DoEvents()
      $wp = New-Object Net.WebClient; $wp.Headers.Add('User-Agent', 'Mozilla/5.0 (Windows NT 10.0; Win64; x64)'); $wp.Encoding = [Text.Encoding]::UTF8
      $html = $wp.DownloadString([string]$it['web']).Replace('\u002F', '/')
      $m = [regex]::Match($html, [string]$it['mau'])
      if (-not $m.Success) { $status.Text = "Không tìm thấy link cài $ten, mở trang hãng."; Start-Process $it['web']; return }
      $u = $m.Value
    }
    $name = [IO.Path]::GetFileName(([Uri]$u).AbsolutePath); if (-not $name -or $name -notmatch '\.') { $name = ($it['id'] + '.exe') }
    $file = Join-Path $dir $name
    $status.Text = "Đang tải $ten từ trang hãng..."; [Windows.Forms.Application]::DoEvents()
    $wc = New-Object Net.WebClient; $wc.Headers.Add('User-Agent', 'Mozilla/5.0'); $wc.DownloadFile($u, $file)
    $h = KPM-Sha256 $file
    if ($it['sha'] -and $h -ne ([string]$it['sha']).ToUpper()) { Remove-Item $file -Force -ErrorAction SilentlyContinue; [void][Windows.Forms.MessageBox]::Show("Tệp tải về không khớp mã kiểm của Microsoft, đã xoá. Có thể hãng vừa ra bản mới: bấm 'Cập nhật kho' rồi thử lại.", 'Kho phần mềm'); $status.Text = ''; return }
    $ext = [IO.Path]::GetExtension($file).ToLower()
    if (-not $it['sha'] -and $ext -in '.exe', '.msi') {
      $sig = Get-AuthenticodeSignature -FilePath $file
      $ok = ($sig.Status -eq 'Valid') -and ((-not $it['ky']) -or ($sig.SignerCertificate.Subject -match [string]$it['ky']))
      if (-not $ok) { Remove-Item $file -Force -ErrorAction SilentlyContinue; [void][Windows.Forms.MessageBox]::Show("Bộ cài $ten không có chữ ký hợp lệ của hãng, đã xoá để an toàn. Mở trang hãng để tải tay.", 'Kho phần mềm'); if ($it['web']) { Start-Process $it['web'] }; $status.Text = ''; return }
    }
    $status.Text = "Đang mở bộ cài $ten..."
    switch ($ext) {
      '.msi' { Start-Process msiexec.exe -ArgumentList @('/i', "`"$file`"") -Wait }
      { $_ -in '.msix', '.msixbundle', '.appx', '.appxbundle' } { Add-AppxPackage -Path $file }
      '.exe' { Start-Process $file -Wait }
      default { Start-Process explorer.exe -ArgumentList "/select,`"$file`"" }
    }
    $status.Text = "Xong: $ten."
  } catch { $status.Text = "Lỗi cài $ten. Mở trang hãng để tải tay."; if ($it['web']) { Start-Process $it['web'] } }
}

function global:KPM-UpdateKho($status) {
  try {
    $dir = Join-Path $env:LOCALAPPDATA 'LaptopPlus-PM'; [void](New-Item -ItemType Directory -Force -Path $dir)
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $tmp = Join-Path $dir 'kho.new'
    (New-Object Net.WebClient).DownloadFile('https://laptopplus247-afk.github.io/games/tmn/kho.json', $tmp)
    if ((Get-Item $tmp).Length -gt 100000) { Move-Item $tmp (Join-Path $dir 'kho.json') -Force; $status.Text = 'Đã cập nhật kho phần mềm.'; return $true }
  } catch {}
  $status.Text = 'Chưa cập nhật được kho (không có mạng hoặc chưa có bản mới).'; return $false
}

function global:KPM-Card($it, $status) {
  $p = New-Object Windows.Forms.Panel; $p.Size = New-Object Drawing.Size(262, 118); $p.Margin = '6,6,6,6'; $p.BackColor = [Drawing.Color]::White; $p.BorderStyle = 'FixedSingle'
  $pb = New-Object Windows.Forms.PictureBox; $pb.Size = New-Object Drawing.Size(48, 48); $pb.Location = New-Object Drawing.Point(8, 8); $pb.SizeMode = 'Zoom'; $pb.BackColor = [Drawing.Color]::FromArgb(235, 240, 250)
  if ($it.ContainsKey('ic')) { try { $pb.WaitOnLoad = $false; $pb.LoadAsync([string]$it['ic']) } catch {} }
  $p.Controls.Add($pb)
  $n = New-Object Windows.Forms.Label; $n.Text = $it['ten']; $n.Font = New-Object Drawing.Font('Segoe UI', 9.5, [Drawing.FontStyle]::Bold); $n.Location = New-Object Drawing.Point(62, 6); $n.Size = New-Object Drawing.Size(194, 20); $n.AutoEllipsis = $true; $p.Controls.Add($n)
  $pub = New-Object Windows.Forms.Label; $pub.Text = $it['nph']; $pub.ForeColor = [Drawing.Color]::Gray; $pub.Location = New-Object Drawing.Point(62, 26); $pub.Size = New-Object Drawing.Size(194, 16); $pub.AutoEllipsis = $true; $p.Controls.Add($pub)
  $d = New-Object Windows.Forms.Label; $d.Text = $it['mt']; $d.Location = New-Object Drawing.Point(8, 60); $d.Size = New-Object Drawing.Size(246, 30); $d.AutoEllipsis = $true; $d.ForeColor = [Drawing.Color]::FromArgb(60, 60, 60); $p.Controls.Add($d)
  $b = New-Object Windows.Forms.Label; $b.AutoSize = $false; $b.Size = New-Object Drawing.Size(70, 18); $b.Location = New-Object Drawing.Point(62, 42); $b.TextAlign = 'MiddleCenter'; $b.Font = New-Object Drawing.Font('Segoe UI', 8)
  if ($it['loai'] -eq 'tra-phi') { $b.Text = 'Trả phí'; $b.BackColor = [Drawing.Color]::FromArgb(255, 236, 214); $b.ForeColor = [Drawing.Color]::FromArgb(180, 90, 0) } else { $b.Text = 'Miễn phí'; $b.BackColor = [Drawing.Color]::FromArgb(222, 245, 228); $b.ForeColor = [Drawing.Color]::FromArgb(20, 120, 50) }
  $p.Controls.Add($b)
  $btn = New-Object Windows.Forms.Button; $btn.Size = New-Object Drawing.Size(84, 24); $btn.Location = New-Object Drawing.Point(170, 90); $btn.FlatStyle = 'Flat'; $btn.BackColor = [Drawing.Color]::FromArgb(26, 115, 232); $btn.ForeColor = [Drawing.Color]::White
  $btn.Text = $(if ($it['kieu'] -eq 'trang') { 'Trang hãng' } else { 'Cài' })
  $btn.Tag = $it
  $btn.Add_Click({ KPM-Install $this.Tag $status }.GetNewClosure())
  $p.Controls.Add($btn)
  if ($it['loai'] -eq 'tra-phi') {
    $bk = New-Object Windows.Forms.LinkLabel; $bk.Text = 'Nhập key'; $bk.Location = New-Object Drawing.Point(8, 95); $bk.AutoSize = $true
    $bk.Add_LinkClicked({ KPM-NhapKey }.GetNewClosure()); $p.Controls.Add($bk)
  }
  return $p
}

function global:KPM-NhapKey {
  $r = $global:KPM.Root
  $f = $(if ($r) { Join-Path $r 'tools\nhap-key.ps1' } else { $null })
  if ($f -and (Test-Path $f) -and -not (KPM-InPE)) { try { . $f; Show-NhapKey; return } catch {} }
  [void][Windows.Forms.MessageBox]::Show('Nhập key: Windows và Office dùng mục Tiện ích > Nhập key. Phần mềm khác nhập key ngay trong phần mềm đó (Help > Register/Activate) hoặc đăng nhập tài khoản khách đã mua.', 'Kho phần mềm')
}

function global:New-KhoPhanMemPanel {
  param([string]$Root)
  $global:KPM.Root = $Root
  $f = New-Object Windows.Forms.Panel; $f.Dock = 'Fill'; $f.BackColor = [Drawing.Color]::FromArgb(245, 247, 251); $f.Font = New-Object Drawing.Font('Segoe UI', 9)
  $top = New-Object Windows.Forms.Panel; $top.Dock = 'Top'; $top.Height = 54; $top.BackColor = [Drawing.Color]::White
  $tt = New-Object Windows.Forms.Label; $tt.Text = 'Kho phần mềm'; $tt.Font = New-Object Drawing.Font('Segoe UI', 14, [Drawing.FontStyle]::Bold); $tt.Location = New-Object Drawing.Point(12, 12); $tt.AutoSize = $true; $top.Controls.Add($tt)
  $q = New-Object Windows.Forms.TextBox; $q.Location = New-Object Drawing.Point(190, 15); $q.Width = 360; $q.Font = New-Object Drawing.Font('Segoe UI', 10)
  try { $q.GetType().GetProperty('PlaceholderText') | Out-Null } catch {}
  $top.Controls.Add($q)
  $chips = @(); $x = 566
  foreach ($c in @(@('all', 'Tất cả'), @('mien-phi', 'Miễn phí'), @('tra-phi', 'Trả phí'))) {
    $rb = New-Object Windows.Forms.RadioButton; $rb.Appearance = 'Button'; $rb.Text = $c[1]; $rb.Tag = $c[0]; $rb.Location = New-Object Drawing.Point($x, 13); $rb.Size = New-Object Drawing.Size(86, 28); $rb.TextAlign = 'MiddleCenter'; $rb.FlatStyle = 'Flat'
    if ($c[0] -eq 'all') { $rb.Checked = $true }
    $top.Controls.Add($rb); $chips += $rb; $x += 92
  }
  $bUp = New-Object Windows.Forms.Button; $bUp.Text = 'Cập nhật kho'; $bUp.Location = New-Object Drawing.Point(850, 13); $bUp.Size = New-Object Drawing.Size(110, 28); $top.Controls.Add($bUp)
  $bKey = New-Object Windows.Forms.Button; $bKey.Text = 'Nhập key đã mua'; $bKey.Location = New-Object Drawing.Point(966, 13); $bKey.Size = New-Object Drawing.Size(130, 28); $top.Controls.Add($bKey)

  $left = New-Object Windows.Forms.ListBox; $left.Dock = 'Left'; $left.Width = 210; $left.Font = New-Object Drawing.Font('Segoe UI', 10.5); $left.ItemHeight = 26; $left.BorderStyle = 'None'; $left.IntegralHeight = $false
  $bot = New-Object Windows.Forms.Panel; $bot.Dock = 'Bottom'; $bot.Height = 36; $bot.BackColor = [Drawing.Color]::White
  $status = New-Object Windows.Forms.Label; $status.Location = New-Object Drawing.Point(12, 9); $status.Size = New-Object Drawing.Size(700, 20); $bot.Controls.Add($status)
  $bPrev = New-Object Windows.Forms.Button; $bPrev.Text = '< Trước'; $bPrev.Location = New-Object Drawing.Point(820, 5); $bPrev.Size = New-Object Drawing.Size(80, 26); $bot.Controls.Add($bPrev)
  $lp = New-Object Windows.Forms.Label; $lp.Location = New-Object Drawing.Point(904, 10); $lp.Size = New-Object Drawing.Size(130, 20); $lp.TextAlign = 'MiddleCenter'; $bot.Controls.Add($lp)
  $bNext = New-Object Windows.Forms.Button; $bNext.Text = 'Sau >'; $bNext.Location = New-Object Drawing.Point(1038, 5); $bNext.Size = New-Object Drawing.Size(80, 26); $bot.Controls.Add($bNext)
  $flow = New-Object Windows.Forms.FlowLayoutPanel; $flow.Dock = 'Fill'; $flow.AutoScroll = $true; $flow.Padding = '8,8,8,8'

  $f.Controls.Add($flow); $f.Controls.Add($left); $f.Controls.Add($bot); $f.Controls.Add($top)

  $render = {
    $flow.SuspendLayout(); foreach ($c in @($flow.Controls)) { $c.Dispose() }; $flow.Controls.Clear()
    $v = $global:KPM.View; $pp = $global:KPM.PerPage; $n = $v.Count; $pages = [Math]::Max(1, [Math]::Ceiling($n / $pp))
    if ($global:KPM.Page -ge $pages) { $global:KPM.Page = $pages - 1 }
    $s = $global:KPM.Page * $pp; $e = [Math]::Min($n, $s + $pp) - 1
    if ($n -gt 0) { for ($i = $s; $i -le $e; $i++) { $flow.Controls.Add((KPM-Card $v[$i] $status)) } }
    $flow.ResumeLayout(); $flow.AutoScrollPosition = New-Object Drawing.Point(0, 0)
    $lp.Text = "Trang $($global:KPM.Page + 1)/$pages"; $status.Text = "$n phần mềm"
  }.GetNewClosure()
  $refresh = { KPM-Filter; & $render }.GetNewClosure()

  $loadKho = {
    $status.Text = 'Đang nạp kho phần mềm...'; [Windows.Forms.Application]::DoEvents()
    if (-not (KPM-Load $Root)) { $status.Text = 'Chưa có kho phần mềm trên USB. Bấm Cập nhật kho khi có mạng.'; return }
    $cnt = @{}; foreach ($it in $global:KPM.Items) { $k = $it['khoi']; if ($cnt.ContainsKey($k)) { $cnt[$k]++ } else { $cnt[$k] = 1 } }
    foreach ($k in $global:KPMKhoi) { if ($k -eq 'Nổi bật' -or $k -eq 'Tất cả danh mục') { [void]$left.Items.Add($k) } elseif ($cnt.ContainsKey($k)) { [void]$left.Items.Add("$k ($($cnt[$k]))") } }
    $left.SelectedIndex = 0
  }.GetNewClosure()
  $left.Add_SelectedIndexChanged({ $t = [string]$left.SelectedItem; $global:KPM.Khoi = ($t -replace '\s\(\d+\)$', ''); $q.Text = ''; $global:KPM.Q = ''; & $refresh }.GetNewClosure())
  foreach ($rb in $chips) { $rb.Add_CheckedChanged({ if ($this.Checked) { $global:KPM.Loai = $this.Tag; & $refresh } }.GetNewClosure()) }
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 450
  $tm.Add_Tick({ $tm.Stop(); $global:KPM.Q = $q.Text; & $refresh }.GetNewClosure())
  $q.Add_TextChanged({ $tm.Stop(); $tm.Start() }.GetNewClosure())
  $bPrev.Add_Click({ if ($global:KPM.Page -gt 0) { $global:KPM.Page--; & $render } }.GetNewClosure())
  $bNext.Add_Click({ $global:KPM.Page++; & $render }.GetNewClosure())
  $bUp.Add_Click({ if (KPM-UpdateKho $status) { if (KPM-Load $Root) { & $refresh } } }.GetNewClosure())
  $bKey.Add_Click({ KPM-NhapKey })
  $global:KPMLoaded = $false
  $f.Add_VisibleChanged({ if ($this.Visible -and -not $global:KPMLoaded) { $global:KPMLoaded = $true; & $loadKho } }.GetNewClosure())
  return $f
}

function global:Show-KhoPhanMem {
  param([string]$Root)
  $fm = New-Object Windows.Forms.Form; $fm.Text = 'Kho phần mềm - Laptop Plus'; $fm.Size = New-Object Drawing.Size(1160, 760); $fm.StartPosition = 'CenterScreen'
  $pn = New-KhoPhanMemPanel -Root $Root; $fm.Controls.Add($pn)
  [void]$fm.ShowDialog()
}
