# Test May Nhanh - kiem tra laptop cu (chi doc thong tin, khong thay doi may). Phat hanh mien phi boi laptopplus.vn
# Thu vien kem theo: LibreHardwareMonitorLib (MPL-2.0), smartmontools (GPL-2.0). Xem thu muc licenses.
$ErrorActionPreference = 'SilentlyContinue'
# 14/11 (Dell DC14250: CHAY-APP.bat khong len gi, khong bao): ghi nhat ky khoi dong, kiem che do PowerShell, loi dung app thi ghi lai va thoat ma khac 0 de CHAY-APP.bat bao bang tieng Viet
$script:BootLog = Join-Path $PSScriptRoot 'logs\khoi-dong.txt'; try { New-Item -ItemType Directory -Force (Split-Path $script:BootLog) -ErrorAction Stop | Out-Null; [IO.File]::AppendAllText($script:BootLog, '') } catch { $script:BootLog = Join-Path $env:LOCALAPPDATA 'TestMayNhanh\khoi-dong.txt'; try { New-Item -ItemType Directory -Force (Split-Path $script:BootLog) | Out-Null } catch {} }
function Boot-Log($m) { try { Add-Content $script:BootLog ("{0:dd/MM HH:mm:ss} {1}" -f (Get-Date), $m) -Encoding UTF8 } catch {} }
Boot-Log "bat dau | PowerShell $($PSVersionTable.PSVersion) | $($ExecutionContext.SessionState.LanguageMode) | $([Environment]::OSVersion.Version) | $PSScriptRoot"
if ("$($ExecutionContext.SessionState.LanguageMode)" -ne 'FullLanguage') { Boot-Log 'DUNG: PowerShell dang bi gioi han (Constrained Language Mode) do chinh sach may / phan mem bao mat'; exit 3 }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @"
using System; using System.Drawing; using System.Windows.Forms;
// Hop thoai toi thay MessageBox kieu cu (sep 11/11): cung cach goi [TmnBox]::Show(text, caption, buttons, icon)
public static class TmnBox {
  public static float Scale = 1.0f; public static Color Bg = Color.FromArgb(22, 33, 58), Fg = Color.FromArgb(232, 237, 246), Ac = Color.FromArgb(78, 138, 229), TitleBg = Color.FromArgb(11, 31, 58), TitleFg = Color.FromArgb(201, 212, 230), Prim = Color.FromArgb(227, 6, 19);
  public static DialogResult Show(string t) { return Show(t, "TMN", MessageBoxButtons.OK, MessageBoxIcon.None); }
  public static DialogResult Show(string t, string c) { return Show(t, c, MessageBoxButtons.OK, MessageBoxIcon.None); }
  public static DialogResult Show(string t, string c, MessageBoxButtons b) { return Show(t, c, b, MessageBoxIcon.None); }
  public static string[] Labels = null;   // nhan nut rieng cho 1 lan Show (vd Tiep tuc / Huy)
  public static DialogResult Show(string t, string c, MessageBoxButtons b, MessageBoxIcon i) {
    float k = Scale; Color bg = Bg, fg = Fg, ac = Ac;
    Form f = new Form(); f.FormBorderStyle = FormBorderStyle.None; f.StartPosition = FormStartPosition.CenterScreen; f.TopMost = true; f.BackColor = bg; f.ForeColor = fg; f.ShowInTaskbar = false; f.KeyPreview = true; f.Text = c;
    f.Font = new Font("Segoe UI", 9.5f * k);
    f.Paint += (s, e) => { using (Pen p = new Pen(ac)) e.Graphics.DrawRectangle(p, 0, 0, f.Width - 1, f.Height - 1); };
    Label tb = new Label(); tb.Text = "  " + c; tb.Dock = DockStyle.Top; tb.Height = (int)(30 * k); tb.TextAlign = ContentAlignment.MiddleLeft; tb.BackColor = TitleBg; tb.ForeColor = TitleFg;
    Label m = new Label(); m.Text = t; m.AutoSize = true; m.MaximumSize = new Size((int)(480 * k), 0); m.Location = new Point((int)(20 * k), (int)(46 * k));
    f.Controls.Add(m); f.Controls.Add(tb); Size ms = m.PreferredSize;
    string[] names; DialogResult[] res;
    switch (b) {
      case MessageBoxButtons.YesNo: names = new[] { "Có", "Không" }; res = new[] { DialogResult.Yes, DialogResult.No }; break;
      case MessageBoxButtons.YesNoCancel: names = new[] { "Có", "Không", "Huỷ" }; res = new[] { DialogResult.Yes, DialogResult.No, DialogResult.Cancel }; break;
      case MessageBoxButtons.OKCancel: names = new[] { "OK", "Huỷ" }; res = new[] { DialogResult.OK, DialogResult.Cancel }; break;
      case MessageBoxButtons.RetryCancel: names = new[] { "Thử lại", "Huỷ" }; res = new[] { DialogResult.Retry, DialogResult.Cancel }; break;
      default: names = new[] { "OK" }; res = new[] { DialogResult.OK }; break;
    }
    if (Labels != null && Labels.Length == names.Length) names = Labels; Labels = null;
    Button[] bx = new Button[names.Length]; int bw = 0;
    for (int n = 0; n < names.Length; n++) { Button x = new Button(); x.Text = names[n]; x.FlatStyle = FlatStyle.Flat; x.AutoSize = true; x.Padding = new Padding((int)(12 * k), (int)(3 * k), (int)(12 * k), (int)(3 * k)); x.ForeColor = fg; x.FlatAppearance.BorderColor = ac; x.DialogResult = res[n]; f.Controls.Add(x); bx[n] = x; bw += x.PreferredSize.Width + (int)(8 * k); }
    bx[0].BackColor = Prim; bx[0].FlatAppearance.BorderSize = 0;
    int w = Math.Max((int)(320 * k), Math.Max(ms.Width + (int)(40 * k), bw + (int)(40 * k))); int by = m.Top + ms.Height + (int)(20 * k); int xx = w - (int)(20 * k);
    for (int n = bx.Length - 1; n >= 0; n--) { xx -= bx[n].PreferredSize.Width; bx[n].Location = new Point(xx, by); xx -= (int)(8 * k); }
    f.ClientSize = new Size(w, by + bx[0].PreferredSize.Height + (int)(16 * k));
    f.AcceptButton = bx[0]; f.CancelButton = bx[bx.Length - 1];
    DialogResult r = f.ShowDialog(); f.Dispose(); return r == DialogResult.None ? res[res.Length - 1] : r;
  }
}
"@ -ErrorAction SilentlyContinue
# nhat ky loi tren may khach (khong gui di dau, tru khi khach bam Gui trong muc Bao loi)
$script:LogDir = Join-Path $(if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { $env:TEMP }) 'TestMayNhanh'; try { New-Item $script:LogDir -ItemType Directory -Force | Out-Null } catch {}
$script:LogF = Join-Path $script:LogDir 'nhat-ky-loi.txt'
function Write-AppLog($msg) { try { Add-Content $script:LogF ("{0} v{1} {2}" -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $Version, $msg) -Encoding UTF8; $l = @(Get-Content $script:LogF -Encoding UTF8); if ($l.Count -gt 400) { $l[-300..-1] | Set-Content $script:LogF -Encoding UTF8 } } catch {} }
try {
  [Windows.Forms.Application]::SetUnhandledExceptionMode([Windows.Forms.UnhandledExceptionMode]::CatchException)
  [Windows.Forms.Application]::add_ThreadException({ param($s, $e)
    $x = $e.Exception; Write-AppLog ("LOI GIAO DIEN: {0} | {1}" -f $x.Message, (("$($x.StackTrace)" -split "`n" | Select-Object -First 2) -join ' / '))
    if ($env:LPCHECK_TEST -or $script:CrashAsked) { return }; $script:CrashAsked = $true
    try { Send-AutoReport } catch {}
    [void][TmnBox]::Show("App vừa gặp lỗi: $($x.Message)`n`nApp đã tự gửi báo lỗi kỹ thuật cho shop để sửa trong bản cập nhật tới. Bạn vẫn dùng tiếp được.", 'Test Máy Nhanh', 'OK', 'Information')
  })
} catch {}
[System.Windows.Forms.Application]::EnableVisualStyles()

$Root    = Split-Path -Parent $MyInvocation.MyCommand.Path
$LibDir  = Join-Path $Root 'lib'
try { . (Join-Path $LibDir 'tmn-icons.ps1') } catch {}
# logo TMN tren taskbar / goc cua so / Alt+Tab cho moi cua so cua tien trinh (may that 13/11: taskbar hien bieu tuong PowerShell)
try { if (-not ('TmnNs.TmnAumid' -as [type])) { Add-Type -Namespace TmnNs -Name TmnAumid -MemberDefinition '[System.Runtime.InteropServices.DllImport("shell32.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern int SetCurrentProcessExplicitAppUserModelID(string id);' -ErrorAction Stop }; [void][TmnNs.TmnAumid]::SetCurrentProcessExplicitAppUserModelID('Laptopplus.TestMayNhanh') } catch {}
try { $icoF = @((Join-Path $Root 'desktop\tmn.ico'), (Join-Path $Root 'tmn.ico'), (Join-Path (Split-Path $Root) 'desktop\tmn.ico')) | Where-Object { Test-Path $_ } | Select-Object -First 1; if ($icoF) { $script:TmnIco = New-Object Drawing.Icon($icoF); [Windows.Forms.Form].GetField('defaultIcon', [Reflection.BindingFlags]'NonPublic,Static').SetValue($null, $script:TmnIco) } } catch {}   # bo bieu tuong linh kien tu ve (kieu A)
$Smart   = Join-Path $LibDir 'smartctl.exe'
$Version = '2.3.3'
$Build = 'b1205-1300'; try { $tmnBanF = Join-Path $Root 'build.txt'; if (Test-Path -LiteralPath $tmnBanF) { $tmnBanD = "$(@(Get-Content -LiteralPath $tmnBanF -ErrorAction Stop | Where-Object { "$_".Trim() })[0])".Trim() -replace '^build=', ''; if ($tmnBanD -match '^[A-Za-z0-9][A-Za-z0-9\.-]{3,29}$') { $Build = $tmnBanD } } } catch {}   # so ban: doc build.txt cua bo cap nhat, khong co thi giu so ghi cung
# chay trong WinPE (TMN Boot): tu quet ngay khi mo, bo qua kiem tra ban moi (PE thuong khong co mang)
$script:InPE = (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\MiniNT') -or [bool]$env:LPCHECK_PE
# 01/12 (sep): trong USB boot chi cho 1 ban app chay; mo lan 2 (bam bieu tuong khi app da mo) thi dua cua so dang co len truoc
if ($script:InPE -and -not $env:LPCHECK_TEST -and -not $env:TMN_SCANONLY) { try { $script:Mtx = New-Object Threading.Mutex($false, 'Local\TMN-TestMayNhanh'); if (-not $script:Mtx.WaitOne(1500)) {
      Add-Type -Namespace TmnMot -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr h, int c); [DllImport("user32.dll")] public static extern bool IsIconic(IntPtr h); [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);'
      foreach ($p in @(Get-Process powershell -ErrorAction SilentlyContinue | Where-Object { $_.Id -ne $PID -and $_.MainWindowTitle -like 'Test Máy Nhanh*' })) { if ([TmnMot.W]::IsIconic($p.MainWindowHandle)) { [void][TmnMot.W]::ShowWindowAsync($p.MainWindowHandle, 9) }; [void][TmnMot.W]::SetForegroundWindow($p.MainWindowHandle) }
      exit } } catch [Threading.AbandonedMutexException] {} catch {} }
# USB boot chay trong RAM: nhat ky loi ghi ra USB (TMN\logs) de doc lai sau, giu toi da 40 file nhat ky gan nhat cua TMN
if ($script:InPE) { try { $script:LogDir = Join-Path $Root 'logs'; New-Item $script:LogDir -ItemType Directory -Force | Out-Null; $script:LogF = Join-Path $script:LogDir ('app-loi-' + (Get-Date).ToString('MMdd') + '.txt')
  if (-not (Test-Path (Join-Path $Root 'wifi\cho-phep-nho.txt'))) { @(Get-ChildItem $script:LogDir -File -Include 'tmnboot-*', 'app-loi-*', 'winlite-*' -Recurse -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -Skip 40) | Remove-Item -Force -ErrorAction SilentlyContinue } } catch {} }
# --- chia se nhat ky loi: CHI khi tho dong y (tmn.ini share_logs=1); chua bat gui cho toi khi shop chot noi nhan
$LogShareEnabled = $true   # sep duyet noi nhan 12/11 11:18, ban n8n bao san sang 11:31
function Get-IniVal([string]$k) { $f = Join-Path $Root 'tmn.ini'; if (Test-Path $f) { foreach ($ln in Get-Content $f) { if ($ln -match "^\s*$k\s*=\s*(.*)$") { return $Matches[1].Trim() } } }; $null }
function Set-IniVal([string]$k, [string]$v) { $f = Join-Path $Root 'tmn.ini'; $L = @(); if (Test-Path $f) { $L = @(Get-Content $f | Where-Object { $_ -notmatch "^\s*$k\s*=" }) }; $L += "$k=$v"; try { $L | Set-Content $f -Encoding ASCII } catch {} }
# B15 phan 2: chuoi rieng cua may doc truc tiep (serial BIOS, serial mainboard, ten wifi da luu), khong phu thuoc da QUET MAY chua
function Get-RiengTu { if ($null -eq $script:RiengTu) { $r = @(); try { $r += "$((Get-CimInstance Win32_BIOS -ErrorAction Stop).SerialNumber)".Trim() } catch {}; try { $r += "$((Get-CimInstance Win32_BaseBoard -ErrorAction Stop).SerialNumber)".Trim() } catch {}; try { $r += "$($script:Data.serial)".Trim() } catch {}
    try { foreach ($ln in @(& netsh wlan show profiles 2>$null)) { if ("$ln" -match 'Profile|Hồ sơ' -and "$ln" -match ':\s*(\S.*)$') { $r += $Matches[1].Trim() } } } catch {}
    $script:RiengTu = @($r | Where-Object { "$_".Length -ge 4 -and "$_" -notmatch '^(To be filled.*|Default string|System Serial.*|None|0+)$' } | Select-Object -Unique) }; $script:RiengTu }
function Clean-Log([string]$t) {   # bo serial, service tag, ten nguoi dung, MAC, IP, ten wifi truoc khi gui
  foreach ($sn in @(Get-RiengTu)) { $t = $t -replace [regex]::Escape($sn), '[rieng]' }
  foreach ($w in @($env:USERNAME, $env:COMPUTERNAME) | Where-Object { "$_".Length -ge 3 -and $_ -notin 'SYSTEM', 'MINWINPC', 'Admin' }) { $t = $t -replace [regex]::Escape($w), '[ten]' }
  $t = $t -replace '(?i)([A-Z]:\\Users\\)[^\\\r\n]+', '$1[user]' -replace '(?i)\b([0-9A-F]{2}[:-]){5}[0-9A-F]{2}\b', '[mac]' -replace '\b(\d{1,3}\.){3}\d{1,3}\b', '[ip]' -replace '(?i)\b([0-9a-f]{1,4}:){4,7}[0-9a-f]{1,4}\b', '[ip]' -replace '(?i)((SSID|wifi|Profile)\s*[:=]\s*)[^\r\n]+', '$1[wifi]'
  $t = $t -replace '(?i)\b[A-Z0-9]{5}(-[A-Z0-9]{5}){4}\b', '[key]' -replace '(?i)[\w.+-]+@[\w-]+\.[\w.]+', '[email]' -replace '(?i)((serial|service ?tag|S/N|SN)\s*[:=]?\s*)[A-Z0-9-]{5,}', '$1[serial]'
  if ($t.Length -gt 6000) { $t = $t.Substring($t.Length - 6000) }; $t
}
function Ask-LogConsent {
  if ($env:LPCHECK_TEST -or (Get-IniVal 'share_logs') -ne $null) { return }
  $k = $(if ($script:UiK) { $script:UiK } else { 1.0 }); $bg = [Drawing.Color]::FromArgb(22, 33, 58); $fg = [Drawing.Color]::FromArgb(232, 237, 246)   # kieu A
  $f = New-Object Windows.Forms.Form; $f.Text = 'Nhật ký lỗi'; $f.FormBorderStyle = 'FixedDialog'; $f.StartPosition = 'CenterScreen'; $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.BackColor = $bg; $f.ForeColor = $fg; $f.Font = New-Object Drawing.Font('Segoe UI', [float](9.5 * $k)); $f.TopMost = $true
  $l = New-Object Windows.Forms.Label; $l.AutoSize = $true; $l.MaximumSize = New-Object Drawing.Size([int](460 * $k), 0); $l.Location = New-Object Drawing.Point([int](18 * $k), [int](16 * $k))
  $f.Text = 'Cài đặt lần đầu'; $l.Text = "Cho phép gửi nhật ký lỗi để nhóm phát triển sửa nhanh hơn?`n`nChỉ gửi: phiên bản app, hãng + dòng máy + mã máy (không phải serial), chỗ bị lỗi, phần mềm cài qua app.`nKhông gửi: file của khách, serial máy, key Windows, tên người dùng, tên wifi, địa chỉ IP.`nĐổi lại được bất cứ lúc nào trong mục Báo lỗi."
  $f.Controls.Add($l); $y = $l.Top + $l.PreferredSize.Height + [int](12 * $k)
  $cb = New-Object Windows.Forms.CheckBox; $cb.Text = 'Đồng ý gửi nhật ký lỗi'; $cb.AutoSize = $true; $cb.Checked = $true;   # sep 12/11 11:17: mac dinh tick, khach khong muon thi bo tick
  $cb.Location = New-Object Drawing.Point([int](18 * $k), $y); $f.Controls.Add($cb)
  $cu = New-Object Windows.Forms.CheckBox; $cu.Text = 'Tự động cập nhật app khi có bản mới (luôn giữ bản cũ để quay lại)'; $cu.AutoSize = $true; $cu.Checked = $true; $cu.Location = New-Object Drawing.Point([int](18 * $k), ($y + [int](26 * $k))); $f.Controls.Add($cu); $y += [int](26 * $k)
  $ln = New-Object Windows.Forms.Label; $ln.Text = 'Tên thợ hoặc cửa hàng (không bắt buộc):'; $ln.AutoSize = $true; $ln.Location = New-Object Drawing.Point([int](18 * $k), ($y + [int](32 * $k))); $f.Controls.Add($ln)
  $tn = New-Object Windows.Forms.TextBox; $tn.Bounds = New-Object Drawing.Rectangle([int](18 * $k), ($y + [int](54 * $k)), [int](300 * $k), [int](24 * $k)); $tn.BackColor = [Drawing.Color]::FromArgb(14, 22, 38); $tn.ForeColor = $fg; $tn.BorderStyle = 'FixedSingle'; $f.Controls.Add($tn); $y += [int](56 * $k)
  $ok = New-Object Windows.Forms.Button; $ok.Text = 'OK'; $ok.FlatStyle = 'Flat'; $ok.AutoSize = $true; $ok.BackColor = [Drawing.Color]::FromArgb(227, 6, 19); $ok.ForeColor = [Drawing.Color]::White; $ok.FlatAppearance.BorderSize = 0; $ok.Padding = New-Object Windows.Forms.Padding([int](16 * $k), [int](3 * $k), [int](16 * $k), [int](3 * $k)); $ok.DialogResult = 'OK'
  $ok.Location = New-Object Drawing.Point([int](18 * $k), ($y + [int](36 * $k))); $f.Controls.Add($ok); $f.AcceptButton = $ok
  $wMax = @([int](500 * $k), ($l.PreferredSize.Width + [int](36 * $k)), ($cb.PreferredSize.Width + [int](36 * $k)), ($cu.PreferredSize.Width + [int](36 * $k))) | Measure-Object -Maximum | ForEach-Object Maximum; $wa = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea; $wMax = [math]::Min([int]$wMax, $wa.Width - 40)   # 14/11 (Dell): hop khong tran mep phai
  $f.ClientSize = New-Object Drawing.Size([int]$wMax, ($ok.Top + $ok.PreferredSize.Height + [int](16 * $k)))
  if ($form -and $form.Visible) { $f.StartPosition = 'CenterParent'; [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)) } else { [void]$f.ShowDialog() }; Set-IniVal 'share_logs' $(if ($cb.Checked) { '1' } else { '0' }); Set-IniVal 'auto_update' $(if ($cu.Checked) { '1' } else { '0' }); if ($tn.Text.Trim()) { Set-IniVal 'share_name' ($tn.Text.Trim() -replace '[^\p{L}\p{N} .,_-]', '') }; $f.Dispose()
}
# bang cong cu dung chung voi TMN Desktop: TMN\tools\TmnTools.ps1 + tools.json (khong co thi an tab Cong cu)
# 05/12: tat/khoi dong lai trong boot chay chac chan: thu lan luot wpeutil, shutdown.exe, ham he thong NtShutdownSystem; ghi X:\tmn-nguon.log. Khong phu thuoc TmnTools (TT-Power).
function Tmn-Power([string]$kieu) {
  $lg = { param($m) try { Add-Content 'X:\tmn-nguon.log' ("{0:HH:mm:ss} {1}" -f (Get-Date), $m) -ErrorAction SilentlyContinue } catch {} }
  & $lg "yeu cau: $kieu"
  try { Get-Process -Name 'chrome','msedge','firefox' -ErrorAction SilentlyContinue | Out-Null } catch {}
  try { $p = Start-Process wpeutil.exe -ArgumentList $kieu -WindowStyle Hidden -PassThru; & $lg "wpeutil pid $($p.Id)"; [void]$p.WaitForExit(6000); & $lg "wpeutil xong ma $($p.ExitCode)" } catch { & $lg "wpeutil loi: $($_.Exception.Message)" }
  Start-Sleep -Seconds 4
  $sw = $(if ($kieu -eq 'reboot') { '/r' } else { '/s' })
  try { Start-Process shutdown.exe -ArgumentList $sw, '/t', '0', '/f' -WindowStyle Hidden; & $lg "shutdown.exe $sw" } catch { & $lg "shutdown.exe loi: $($_.Exception.Message)" }
  Start-Sleep -Seconds 4
  try { Add-Type -Namespace TMN -Name Pw -MemberDefinition '[System.Runtime.InteropServices.DllImport("ntdll.dll")] public static extern int RtlAdjustPrivilege(int p, bool e, bool t, out bool o); [System.Runtime.InteropServices.DllImport("ntdll.dll")] public static extern int NtShutdownSystem(int a);' -ErrorAction Stop
    $o = $false; [void][TMN.Pw]::RtlAdjustPrivilege(19, $true, $false, [ref]$o); $r = [TMN.Pw]::NtShutdownSystem($(if ($kieu -eq 'reboot') { 1 } else { 2 })); & $lg "NtShutdownSystem ma $r" } catch { & $lg "NtShutdownSystem loi: $($_.Exception.Message)" }
}
$script:HasTT = $false; $TToolsF = Join-Path $Root 'tools\TmnTools.ps1'
if (Test-Path $TToolsF) { try { . $TToolsF; $script:HasTT = $true } catch { Write-AppLog "TOOLS: $($_.Exception.Message)" } }
$script:TSrc = @{}   # nguon ket qua tung bai test: ten phan mem + phien ban, mac dinh TMN
$script:SW0 = [Diagnostics.Stopwatch]::StartNew()
# 01/12 (sep, C15): trong USB boot dung giao dien toi "cong nghe" (nen than, nhan xanh phat sang). Muon bo: xoa dong duoi.
if ($script:InPE -and -not $env:TMN_STYLE) { $env:TMN_STYLE = 'AC'; if (-not $env:TMN_THEME) { $env:TMN_THEME = 'CU' } }
$StyleF = Join-Path $Root 'tools\TmnStyle.ps1'; if ((Test-Path $StyleF) -and $env:TMN_STYLE -and $env:TMN_STYLE -ne 'NONE') { . $StyleF }
if ($env:TMN_DESKTOP) { try { Add-Type 'using System; using System.Runtime.InteropServices; public static class TmnCon2 { [DllImport("kernel32.dll")] public static extern IntPtr GetConsoleWindow(); [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c); }'; $cw = [TmnCon2]::GetConsoleWindow(); if ($cw -ne [IntPtr]::Zero) { [void][TmnCon2]::ShowWindow($cw, 0) } } catch {} }

$AppName = 'Test Máy Nhanh'
$Site = 'laptopplus.vn'
$BatWarnWear = 70   # pin chai tu muc nay tro len moi canh bao (Luu y, 'chai nang')
$BatLevels = @(20, 40); $BatShowLevel = $true   # chu muc canh % chai: duoi 20 Tot, duoi 40 Chai nhe, duoi BatWarnWear Chai nhieu, tu BatWarnWear Chai nang (tam, cho sep chon)
function Bat-Level([int]$wear) { if (-not $BatShowLevel) { return '' }; if ($wear -lt $BatLevels[0]) { 'Tốt' } elseif ($wear -lt $BatLevels[1]) { 'Chai nhẹ' } elseif ($wear -lt $BatWarnWear) { 'Chai nhiều' } else { 'Chai nặng' } }
$Disclaimer = 'Kết quả được ghi nhận tự động từ cảm biến và phần cứng của thiết bị, chỉ có giá trị tham khảo.'   # cau mien tru: doi mot cho
# 2 ban: 'free' = ban dai tra (tich hop vao boot; chi dem luot mo an danh 1 lan/ngay neu co ping.txt); 'shop' = ban cho khach ban may (co nut gui shop dinh gia)
$Edition = 'free'; $edf = Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'edition.txt'; if (Test-Path $edf) { if ((Get-Content $edf -Raw) -match 'shop') { $Edition = 'shop' } }
$ShopZalo = 'https://zalo.me/0899302222'

# ---------------------------------------------------------------- C# helpers (ban phim, am thanh, ghi am)
Add-Type -ReferencedAssemblies System.Windows.Forms, System.Drawing -TypeDefinition @'
using System; using System.IO; using System.Media; using System.Text;
using System.Runtime.InteropServices; using System.Windows.Forms; using System.Drawing;
public class LPKeyForm : Form {
  public event EventHandler<int> ScanDown;
  public LPKeyForm(){ KeyPreview = true; }
  protected override bool ProcessCmdKey(ref Message msg, Keys keyData){
    if (msg.Msg == 0x100 || msg.Msg == 0x104){
      int sc = (int)((msg.LParam.ToInt64() >> 16) & 0x1FF);
      if (ScanDown != null) ScanDown(this, sc);
      return true;
    }
    return base.ProcessCmdKey(ref msg, keyData);
  }
}
public class LPCanvas : Panel { public LPCanvas(){ DoubleBuffered = true; } }
public static class LPAudio {
  static SoundPlayer last;
  public static void Tone(double pan, double f0, double f1, double secs){
    int sr = 44100; int n = (int)(sr * secs); int data = n * 4;
    var ms = new MemoryStream(); var w = new BinaryWriter(ms);
    w.Write(Encoding.ASCII.GetBytes("RIFF")); w.Write(36 + data); w.Write(Encoding.ASCII.GetBytes("WAVEfmt "));
    w.Write(16); w.Write((short)1); w.Write((short)2); w.Write(sr); w.Write(sr * 4); w.Write((short)4); w.Write((short)16);
    w.Write(Encoding.ASCII.GetBytes("data")); w.Write(data);
    double ph = 0;
    for (int i = 0; i < n; i++){
      double t = (double)i / n; double f = f0 * Math.Pow(f1 / f0, t); ph += 2 * Math.PI * f / sr;
      double env = Math.Min(1.0, Math.Min(i / 2000.0, (n - i) / 2000.0));
      double v = Math.Sin(ph) * 9000 * env;
      short L = (short)(pan > 0 ? v * (1 - pan) : v); short R = (short)(pan < 0 ? v * (1 + pan) : v);
      w.Write(L); w.Write(R);
    }
    ms.Position = 0; last = new SoundPlayer(ms); last.Play();
  }
  public static void PlayFile(string path){ last = new SoundPlayer(path); last.Play(); }
  [DllImport("winmm.dll", CharSet = CharSet.Unicode)] static extern int mciSendStringW(string cmd, StringBuilder ret, int len, IntPtr cb);
  public static int Mci(string c){ return mciSendStringW(c, null, 0, IntPtr.Zero); }
  // 22/11: thu am bang waveIn (winmm) - loi USB boot moi khong co mciwave.dll nen MCI khong thu duoc
  [StructLayout(LayoutKind.Sequential)] struct WFX { public short tag, ch; public int sr, bps; public short align, bits, cb; }
  [StructLayout(LayoutKind.Sequential)] struct WHDR { public IntPtr data; public int len, rec; public IntPtr user; public int flags, loops; public IntPtr next, res; }
  [DllImport("winmm.dll")] static extern int waveInOpen(out IntPtr h, int dev, ref WFX f, IntPtr cb, IntPtr inst, int fl);
  [DllImport("winmm.dll")] static extern int waveInPrepareHeader(IntPtr h, IntPtr hdr, int sz);
  [DllImport("winmm.dll")] static extern int waveInUnprepareHeader(IntPtr h, IntPtr hdr, int sz);
  [DllImport("winmm.dll")] static extern int waveInAddBuffer(IntPtr h, IntPtr hdr, int sz);
  [DllImport("winmm.dll")] static extern int waveInStart(IntPtr h);
  [DllImport("winmm.dll")] static extern int waveInReset(IntPtr h);
  [DllImport("winmm.dll")] static extern int waveInClose(IntPtr h);
  [DllImport("winmm.dll")] public static extern int waveInGetNumDevs();
  [DllImport("winmm.dll")] public static extern int waveOutGetNumDevs();
  static IntPtr wh = IntPtr.Zero, wbuf = IntPtr.Zero, whdr = IntPtr.Zero; static int wlen;
  public static int RecStart(double secs){
    RecAbort(); var f = new WFX(); f.tag = 1; f.ch = 1; f.sr = 44100; f.bits = 16; f.align = 2; f.bps = 88200; f.cb = 0;
    int rc = waveInOpen(out wh, -1, ref f, IntPtr.Zero, IntPtr.Zero, 0); if (rc != 0) { wh = IntPtr.Zero; return rc; }
    wlen = (int)(88200 * secs) & ~1; wbuf = Marshal.AllocHGlobal(wlen); int hs = Marshal.SizeOf(typeof(WHDR)); whdr = Marshal.AllocHGlobal(hs);
    var h = new WHDR(); h.data = wbuf; h.len = wlen; Marshal.StructureToPtr(h, whdr, false);
    rc = waveInPrepareHeader(wh, whdr, hs); if (rc == 0) rc = waveInAddBuffer(wh, whdr, hs); if (rc == 0) rc = waveInStart(wh);
    if (rc != 0) RecAbort(); return rc;
  }
  public static void RecAbort(){
    if (wh != IntPtr.Zero) { waveInReset(wh); if (whdr != IntPtr.Zero) waveInUnprepareHeader(wh, whdr, Marshal.SizeOf(typeof(WHDR))); waveInClose(wh); wh = IntPtr.Zero; }
    if (wbuf != IntPtr.Zero) { Marshal.FreeHGlobal(wbuf); wbuf = IntPtr.Zero; } if (whdr != IntPtr.Zero) { Marshal.FreeHGlobal(whdr); whdr = IntPtr.Zero; }
  }
  public static int RecSave(string path){
    if (wh == IntPtr.Zero) return -1; waveInReset(wh);
    var h = (WHDR)Marshal.PtrToStructure(whdr, typeof(WHDR)); int n = Math.Min(h.rec, wlen) & ~1; byte[] b = new byte[n]; if (n > 0) Marshal.Copy(wbuf, b, 0, n);
    RecAbort();
    using (var w = new BinaryWriter(File.Create(path))){
      w.Write(Encoding.ASCII.GetBytes("RIFF")); w.Write(36 + n); w.Write(Encoding.ASCII.GetBytes("WAVEfmt ")); w.Write(16); w.Write((short)1); w.Write((short)1); w.Write(44100); w.Write(88200); w.Write((short)2); w.Write((short)16);
      w.Write(Encoding.ASCII.GetBytes("data")); w.Write(n); w.Write(b);
    }
    return n;
  }
  public static double PeakPercent(string path){
    byte[] b = File.ReadAllBytes(path); int max = 0;
    for (int i = 44; i + 1 < b.Length; i += 2){ int s = Math.Abs((int)BitConverter.ToInt16(b, i)); if (s > max) max = s; }
    return max * 100.0 / 32768.0;
  }
}
'@

function S([scriptblock]$b){ try { & $b } catch {} }
function A($v){ if ($null -eq $v) { ,@() } elseif ($v -is [array]) { ,$v } else { ,@($v) } }
function Disk-Health($k) { if ($null -ne $k.cdiHealth) { [int]$k.cdiHealth } elseif ($null -ne $k.health) { [int]$k.health } else { $null } }
function Disk-Src($k) { if ($k.cdiVer) { "$($k.cdiVer)" } else { 'TMN (SMART qua smartctl 7.5)' } }

# ---------------------------------------------------------------- LibreHardwareMonitor
$script:LHM = $null; $script:LhmJob = $null
function Open-LHM {
  if ($script:LHM) { return $script:LHM }
  $dll = Join-Path $LibDir 'LibreHardwareMonitorLib.dll'
  if (-not (Test-Path $dll)) { return $null }
  try {
    Get-ChildItem $LibDir -Filter *.dll | ForEach-Object { try { [void][Reflection.Assembly]::LoadFrom($_.FullName) } catch {} }
    # 04/12: LHM mo o luong nen, cho toi da 15 giay (TMN_LHM_CHO). Qua han: tra $null, app van hien pin/cau hinh bang WMI; lan goi sau lay ket qua neu da xong, khong cho them.
    $cho = 0
    if (-not $script:LhmJob) {
      $ps = [PowerShell]::Create()
      [void]$ps.AddScript({ param($treo) if ($treo) { Start-Sleep -Seconds $treo }
        $c = New-Object LibreHardwareMonitor.Hardware.Computer
        $c.IsCpuEnabled = $true; $c.IsGpuEnabled = $true; $c.IsMotherboardEnabled = $true; $c.IsBatteryEnabled = $true; $c.IsStorageEnabled = $true; $c.IsMemoryEnabled = $true
        $c.Open(); $c }).AddArgument([int]$env:TMN_TEST_LHMHANG)
      $script:LhmJob = @{ ps = $ps; ar = $ps.BeginInvoke() }
      $cho = $(if ($env:TMN_LHM_CHO) { [int]$env:TMN_LHM_CHO } else { 15 })
    }
    if (-not $script:LhmJob.ar.AsyncWaitHandle.WaitOne($cho * 1000)) { if ($cho) { Write-AppLog "LHM chua xong sau $cho giay: bo qua, doc bang WMI" }; return $null }
    $c = @($script:LhmJob.ps.EndInvoke($script:LhmJob.ar))[0]; $script:LhmJob.ps.Dispose()
    if ($c) { $script:LHM = $c }; return $c
  } catch { return $null }
}
# ---- cau hinh that
# SMBIOS doc tho tu firmware (GetSystemFirmwareTable): type 4 (CPU BIOS khai), type 17 (tung thanh RAM BIOS khai)
try { Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices; using System.Text; using System.Collections.Generic;
public static class TmnSmb {
  [DllImport("kernel32.dll")] static extern uint GetSystemFirmwareTable(uint sig, uint id, byte[] buf, uint size);
  static string Str(byte[] t, int start, int len, int idx) { if (idx == 0) return ""; int p = start + len; int i = 1; while (p < t.Length) { int e = p; while (e < t.Length && t[e] != 0) e++; if (i == idx) return Encoding.ASCII.GetString(t, p, e - p).Trim(); i++; p = e + 1; if (p < t.Length && t[p] == 0) break; } return ""; }
  public static List<string> Read() { var r = new List<string>(); uint n = GetSystemFirmwareTable(0x52534D42, 0, null, 0); if (n == 0) return r; var b = new byte[n]; GetSystemFirmwareTable(0x52534D42, 0, b, n);
    int p = 8; int end = Math.Min(b.Length, 8 + BitConverter.ToInt32(b, 4));
    while (p + 4 < end) { int type = b[p], len = b[p + 1]; if (len < 4) break;
      if (type == 4 && len > 0x10) { string ver = Str(b, p, len, b[p + 0x10]); int cores = len > 0x23 ? b[p + 0x23] : 0, thr = len > 0x25 ? b[p + 0x25] : 0; r.Add("CPU|" + ver + "|" + cores + "|" + thr); }
      if (type == 17 && len > 0x0E) { int sz = BitConverter.ToUInt16(b, p + 0x0C); long mb = 0; if (sz == 0x7FFF && len > 0x1F) mb = BitConverter.ToInt32(b, p + 0x1C); else if (sz != 0 && sz != 0xFFFF) mb = (sz & 0x8000) != 0 ? (sz & 0x7FFF) / 1024 : sz; r.Add("RAM|" + mb); }
      int q = p + len; while (q + 1 < end && !(b[q] == 0 && b[q + 1] == 0)) q++; p = q + 2; if (type == 127) break; }
    return r; }
}
"@ } catch {}
function CpuTok($s) { $s = "$s" -replace '\((R|TM|tm)\)', '' -replace '\s+', ' '; if ($s -match '(i[3579]-\s?\d{3,5}[A-Z0-9]{0,3})') { return ($Matches[1] -replace '\s', '').ToUpper() }; if ($s -match '(Ultra \d+ \d{3}[A-Z]{0,2})') { return $Matches[1].ToUpper() }; if ($s -match '(Ryzen \d \w+)') { return $Matches[1].ToUpper() }; if ($s -match '((Celeron|Pentium|Athlon)\s+\w+)') { return $Matches[1].ToUpper() }; return $null }
# So nhan / luong theo nhan Windows (GetLogicalProcessorInformation): khong can driver, dung ca trong USB boot. 14/11: LHM nhom sai luong theo nhan tren AMD Ryzen 5 3500U (ASUS X512DA) -> bao nham "Nghi fake cau hinh"
try { if (-not ('TmnTopo' -as [type])) { Add-Type -TypeDefinition @"
using System; using System.Runtime.InteropServices;
public static class TmnTopo {
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool GetLogicalProcessorInformation(IntPtr buf, ref uint len);
  public static int[] Read() { uint len = 0; GetLogicalProcessorInformation(IntPtr.Zero, ref len); if (len == 0) return new int[] { 0, 0 };
    IntPtr b = Marshal.AllocHGlobal((int)len); try { if (!GetLogicalProcessorInformation(b, ref len)) return new int[] { 0, 0 };
      int sz = IntPtr.Size == 8 ? 32 : 24; int cores = 0, thr = 0;
      for (int off = 0; off + sz <= len; off += sz) { long mask = IntPtr.Size == 8 ? Marshal.ReadInt64(b, off) : Marshal.ReadInt32(b, off); int rel = Marshal.ReadInt32(b, off + IntPtr.Size);
        if (rel == 0) { cores++; for (int i = 0; i < 64; i++) if (((mask >> i) & 1) != 0) thr++; } }
      return new int[] { cores, thr }; } finally { Marshal.FreeHGlobal(b); } }
}
"@ } } catch {}
function Get-RealConfig {
  $o = [ordered]@{ cpuid = $null; vendor = $null; fms = $null; cores = $null; threads = $null; osCores = $null; osThreads = $null; lhmCores = $null; smbCpu = $null; smbCores = $null; smbThreads = $null; winCpu = $null; smbRamMB = $null; osRamMB = $null; issues = @() }
  try { $c = Open-LHM; $h = @($c.Hardware | Where-Object { "$($_.HardwareType)" -eq 'Cpu' }) | Select-Object -First 1
    if ($h) { $f = $null; $t = $h.GetType(); while ($t -and -not $f) { $f = $t.GetField('_cpuId', [Reflection.BindingFlags]'NonPublic,Instance'); $t = $t.BaseType }
      if ($f) { $ids = $f.GetValue($h); $c0 = $ids[0][0]; $o.cpuid = "$($c0.BrandString)".Trim(); $o.vendor = "$($c0.Vendor)"; $o.fms = "$($c0.Family)/$($c0.Model)/$($c0.Stepping)"; $o.cores = @($ids).Count; $o.threads = (@($ids) | ForEach-Object { @($_).Count } | Measure-Object -Sum).Sum } } } catch {}
  try { $tp = [TmnTopo]::Read(); if ($tp[1] -gt 0) { $o.osCores = $tp[0]; $o.osThreads = $tp[1]; if ($o.threads -and ($tp[0] -ne $o.cores -or $tp[1] -ne $o.threads)) { $o.lhmCores = "$($o.cores)/$($o.threads)" }; $o.cores = $tp[0]; $o.threads = $tp[1] } } catch {}   # so nhan / luong lay theo nhan Windows (that, BIOS khong sua duoc); LHM chi de doc ten CPUID
  try { foreach ($l in [TmnSmb]::Read()) { $x = $l -split '\|'; if ($x[0] -eq 'CPU' -and -not $o.smbCpu) { $o.smbCpu = $x[1]; $o.smbCores = [int]$x[2]; $o.smbThreads = [int]$x[3] } elseif ($x[0] -eq 'RAM') { $o.smbRamMB += [long]$x[1] } } } catch {}
  try { $o.winCpu = "$((Get-ItemProperty 'HKLM:\HARDWARE\DESCRIPTION\System\CentralProcessor\0' -ErrorAction Stop).ProcessorNameString)".Trim() } catch {}
  try { $o.osRamMB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1MB) } catch {}
  $tc = CpuTok $o.cpuid; $ts = CpuTok $o.smbCpu; $tw = CpuTok $o.winCpu
  # Intel: chuoi ten CPUID nam trong CPU, BIOS khong sua duoc -> tin CPUID. AMD: BIOS co the ghi chuoi ten qua MSR -> chi so so nhan / luong
  if ($tc -and $ts -and $tc -ne $ts -and $o.vendor -match 'Intel') { $o.issues += "BIOS khai $ts, CPU thật $tc" }
  if ($tc -and $tw -and $tc -ne $tw -and -not $script:InPE) { $o.issues += "Windows ghi $tw, CPU thật $tc" }
  if ($o.threads -and $o.smbThreads -gt 0 -and $o.smbThreads -ne 255 -and $o.smbThreads -ne $o.threads) { $o.issues += "BIOS khai $($o.smbThreads) luồng, thật $($o.threads)" }
  # bang thong so chuan (lib\cpu-spec.csv, lay tu trang Intel ARK / AMD): ten khai bao ma so nhan / luong khac CPU that -> lech
  try { $spec = @{}; foreach ($r in (Import-Csv (Join-Path $LibDir 'cpu-spec.csv'))) { $spec[$r.model.ToUpper()] = $r }
    $chk = { param($tok, $who) if ($tok -and $spec[$tok] -and $o.threads) { $sp = $spec[$tok]; if ([int]$sp.threads -ne [int]$o.threads -or [int]$sp.cores -ne [int]$o.cores) { $o.issues += "$who $tok (chuẩn $($sp.cores) nhân / $($sp.threads) luồng), CPU thật $($o.cores) nhân / $($o.threads) luồng" } } }
    & $chk $ts 'BIOS khai'; if (-not $script:InPE) { & $chk $tw 'Windows ghi' }; if ($o.vendor -match 'AMD') { & $chk $tc 'Tên CPU' }
    $o.issues = @($o.issues | Select-Object -Unique) } catch {}
  if ($o.smbRamMB -and $o.osRamMB -and ($o.smbRamMB - $o.osRamMB) -gt 2560) { $o.issues += "BIOS khai RAM $([math]::Round($o.smbRamMB / 1024)) GB, máy thấy $([math]::Round($o.osRamMB / 1024, 1)) GB" }
  return $o
}
function Get-Sensors {
  $c = Open-LHM; if (-not $c) { return @() }
  $out = New-Object System.Collections.ArrayList
  $walk = { param($h) $h.Update(); foreach ($s in $h.Sensors) { if ($s.Value -ne $null) { [void]$out.Add([pscustomobject]@{hw=$h.Name; hwType="$($h.HardwareType)"; type="$($s.SensorType)"; name=$s.Name; value=[double]$s.Value}) } }; foreach ($sub in $h.SubHardware) { & $walk $sub } }
  foreach ($h in $c.Hardware) { & $walk $h }
  return $out
}

# ---------------------------------------------------------------- smartmontools
function Get-SmartDisks {
  if (-not (Test-Path $Smart)) { return @() }
  $res = @()
  $scan = & $Smart --scan-open -j 2>$null | Out-String | ConvertFrom-Json
  foreach ($d in $scan.devices) {
    $j = & $Smart -a -j $d.name 2>$null | Out-String | ConvertFrom-Json
    if (-not $j -or -not $j.model_name) { continue }
    $o = [ordered]@{ name = "$($j.model_name)".Trim(); serial = "$($j.serial_number)"; fw = "$($j.firmware_version)"
      gb = (& { $g = [math]::Round([double]$j.user_capacity.bytes / 1e9); if (-not $g) { $pd = Get-PhysicalDisk | Where-Object { "$($_.SerialNumber)".Trim() -eq "$($j.serial_number)".Trim() -or "$($_.FriendlyName)" -match [regex]::Escape("$($j.model_name)".Trim()) } | Select-Object -First 1; if ($pd) { $g = [math]::Round($pd.Size / 1e9) } }; $g }); proto = "$($j.device.protocol)"; iface = "$($j.interface_speed.current.string)"
      passed = $j.smart_status.passed; hours = $j.power_on_time.hours; temp = $j.temperature.current; cycles = $j.power_cycle_count; cdiHealth = $null; cdiStatus = $null; cdiVer = $null }
    if ($j.nvme_smart_health_information_log) {
      $n = $j.nvme_smart_health_information_log
      $o.used = $n.percentage_used; $o.health = [math]::Max(0, 100 - [int]$n.percentage_used)
      $o.tbw = [math]::Round([double]$n.data_units_written * 512000 / 1e12, 1)
      $o.mediaErr = $n.media_errors; $o.critical = $n.critical_warning; $o.spare = $n.available_spare; $o.unsafe = $n.unsafe_shutdowns
    } elseif ($j.ata_smart_attributes) {
      $a = @{}; foreach ($x in $j.ata_smart_attributes.table) { $a[[int]$x.id] = $x }
      $o.realloc = $a[5].raw.value; $o.pending = $a[197].raw.value; $o.uncorrect = $a[198].raw.value
      foreach ($id in 231,233,177,202,169) { if ($a[$id]) { $o.health = [int]$a[$id].value; break } }
      if ($a[241]) { $o.tbw = [math]::Round([double]$a[241].raw.value * 512 / 1e12, 1) }
      $o.rotation = $j.rotation_rate
      $o.ff = "$($j.form_factor.name)"; $o.sata = "$($j.sata_version.string)"
      if ($null -eq $o.health) { $o.health = [int][math]::Max(0, 100 - [math]::Min(100, [double]$o.realloc * 0.5 + [double]$o.pending * 5 + [double]$o.uncorrect * 5)) }
    }
    if ($o.tbw -and $o.used -gt 0) { $o.lifeTB = [math]::Round($o.tbw * 100 / $o.used); $o.leftTB = [math]::Round($o.lifeTB - $o.tbw) }
    $res += [pscustomobject]$o
  }
  return $res
}

# ---------------------------------------------------------------- kiem tra phan mem va ban quyen
$SW_FREE = 'Chrome|Firefox|Edge|Cốc Cốc|CocCoc|Zalo|UniKey|EVKey|7-Zip|VLC|Foxit (PDF )?Reader|LibreOffice|Notepad\+\+|UltraViewer|TeamViewer|AnyDesk|Skype|Zoom|Telegram|Steam|Java|\.NET|Visual C\+\+|Python|Git|Visual Studio Code|Acrobat Reader|Adobe Reader|Spotify|Discord|OBS Studio|Audacity|GIMP|paint\.net|K-Lite|PotPlayer|Bandizip|WinMerge|Everything|ShareX|Greenshot|CPUID|HWiNFO|CrystalDisk|Messenger|WhatsApp|Viber|Lark|Microsoft Teams|OneDrive|Google Drive|Dropbox|Intel|Realtek|NVIDIA|AMD|Dell|HP |Lenovo|ASUS|Synaptics|Elan|Microsoft Edge WebView|Windows SDK|Update|Driver|Runtime|Redistributable'
$SW_PAID = @(
  @('Microsoft Office|Microsoft 365|Office 16|Office 15|Visio|Project Professional','Microsoft Office/Visio/Project'),
  @('Adobe (Photoshop|Illustrator|Premiere|After Effects|InDesign|Lightroom|Audition|Animate|Dreamweaver|XD|Acrobat (DC|Pro|Standard))|Adobe Creative Cloud','Adobe'),
  @('AutoCAD|Autodesk|3ds Max|Revit|Inventor|Maya|Civil 3D','Autodesk'),
  @('CorelDRAW|Corel ','Corel'), @('SketchUp','SketchUp'), @('SOLIDWORKS','SolidWorks'), @('MATLAB','MATLAB'), @('ETAP|Proteus|Altium|ArcGIS|SAP2000|ETABS|Tekla|Lumion|V-Ray|Enscape','Phần mềm kỹ thuật'),
  @('Internet Download Manager','IDM'), @('WinRAR','WinRAR'), @('Camtasia|Snagit','TechSmith'), @('Filmora|Wondershare','Wondershare'), @('Bandicam|Bandicut','Bandicam'),
  @('Kaspersky|ESET|Bitdefender|Norton|McAfee|Avast Premium|AVG Internet|BKAV Pro','Diệt virus trả phí'), @('EaseUS|MiniTool Partition Wizard (Pro|Technician)|AOMEI .*(Pro|Technician)|Acronis','Công cụ ổ cứng trả phí'),
  @('Nero|Ashampoo|ProShow|Movavi|PowerDirector|CyberLink','Phần mềm đa phương tiện trả phí'), @('MISA|FAST Accounting|Bravo|Smart Pro','Kế toán'))

# CrystalDiskInfo /CopyExit -> DiskInfo.txt: lay dung % suc khoe CDI tinh, de ghi nguon "theo CrystalDiskInfo"
# 01/12: sep "lam lai de doc dung so... co the doc qua diskinfo" - truoc day bat buoc Is-Admin nen o sau Intel RST/VMD
# (smartctl khong mo duoc) khong bao gio chay CDI du no doc duoc SMART ma khong can admin (da test tren may shop). Bo dieu kien Is-Admin.
function Add-CdiHealth($smart) {
  if (-not $script:HasTT) { return }
  $t = TT-Get 'cdi'; if (-not $t -or (TT-State $t) -ne 'ok') { return }
  $exe = (TT-Kind $t).file; $dir = Split-Path $exe; $txt = Join-Path $dir 'DiskInfo.txt'
  Remove-Item $txt -ErrorAction SilentlyContinue
  if (Test-Path $txt) { return }   # 04/12: khong xoa duoc tep cu (dia chi doc) thi bo qua, khong lay so o cua may khac
  $pr = Start-Process $exe '/CopyExit' -WorkingDirectory $dir -WindowStyle Hidden -PassThru
  if (-not $pr.WaitForExit(90000)) { try { $pr.Kill() } catch {}; return }
  if (-not (Test-Path $txt)) { return }
  $cur = $null; $L = @()
  foreach ($ln in (Get-Content $txt)) {
    if ($ln -match '^\s*Model\s*:\s*(.+)$') { $cur = @{ model = $Matches[1].Trim() }; $L += $cur }
    elseif ($cur -and $ln -match '^\s*Serial Number\s*:\s*(.+)$') { $cur.serial = $Matches[1].Trim() }
    elseif ($cur -and $ln -match '^\s*Health Status\s*:\s*(\S+)(?:\s*\((\d+)\s*%\))?') { $cur.status = $Matches[1]; if ($Matches[2]) { $cur.health = [int]$Matches[2] } }
    elseif ($cur -and $ln -match '^\s*Temperature\s*:\s*(\d+)\s*C') { $cur.temp = [int]$Matches[1] }
    elseif ($cur -and $ln -match '^\s*Disk Size\s*:\s*([\d.]+)\s*GB') { $cur.gb = [math]::Round([double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture)) }
    elseif ($cur -and $ln -match '^\s*Power On Hours\s*:\s*(\d+)') { $cur.hours = [int]$Matches[1] }
    elseif ($cur -and $ln -match '^\s*Interface\s*:\s*(.+?)\s*$') { $cur.iface = $Matches[1] } }
  foreach ($k in $smart) { $m = $L | Where-Object { ($_.serial -and "$($k.serial)".Trim() -eq $_.serial) -or ($_.model -and "$($k.name)".Trim() -eq $_.model) } | Select-Object -First 1
    if ($m -and $m.status) { $k.cdiHealth = $m.health; $k.cdiStatus = $m.status; $k.cdiVer = "CrystalDiskInfo $($t.ver)"; $m.used = $true } }
  # o ma smartctl khong doc duoc (vd NVMe sau Intel VMD): tra them dong tu CDI
  foreach ($m in $L) { if ($m.used -or $m.status -notin 'Good', 'Caution', 'Bad' -or "$($m.model)" -match 'Arsenal|RAM ?disk' -or "$($m.iface)" -match 'USB') { continue }
    [pscustomobject]@{ name = $m.model; serial = $m.serial; gb = $m.gb; proto = $(if ("$($m.iface)" -match 'NVM') { 'NVMe' } else { 'ATA' }); iface = ''; passed = ($m.status -ne 'Bad'); hours = $m.hours; temp = $m.temp; health = $null; cdiHealth = $m.health; cdiStatus = $m.status; cdiVer = "CrystalDiskInfo $($t.ver)" } }
}
# cong cu ben thu ba da co san tren may / USB (chua tai thi tra ve $null, KHONG tu tai de lay so)
function Tool3-Exe($id) { if (-not $script:HasTT) { return $null }; $t = TT-Get $id; if (-not $t -or (TT-State $t) -ne 'ok') { return $null }; $r = TT-Kind $t; $e = $(if ($r.kind -eq 'dl') { TT-DlExe $t } elseif ($t.exe) { Join-Path $script:TTTmn $t.exe } else { $r.file }); if ($e -and (Test-Path $e)) { $e } else { $null } }
function Tool3-Ver($exe) { try { ("$((Get-Item $exe).VersionInfo.FileVersion)" -replace ', ', '.' -replace '(\.0)+$', '').Trim() } catch { '' } }
# 06/12: doc pin THANG tu driver bang IOCTL (lib\TmnPin.cs). Surface SP7+ trong boot: "Surface Battery" Started nhung WMI/LHM/BatteryInfoView ra 0 -> nguon nay doc truc tiep.
function Add-IoctlBattery($r) {
  if (@(@($r.bat) | Where-Object { $_ -and $_.design }).Count) { return }
  $ipCs = Join-Path $LibDir 'TmnPin.cs'; if (-not (Test-Path $ipCs)) { if ($script:InPE) { Write-AppLog 'pin ioctl: khong co lib\TmnPin.cs' }; return }
  if (-not ('TmnPin' -as [type])) { try { Add-Type -Path $ipCs -ErrorAction Stop } catch { Write-AppLog "pin ioctl: nap TmnPin.cs loi: $($_.Exception.Message)"; return } }
  $ipList = @([TmnPin]::Read(3000))
  $ipTxt = @($ipList | ForEach-Object { "tag {0} thiet ke {1} day {2} chu ky {3} con {4} hoa {5} hang '{6}' ten '{7}' loi '{8}'" -f $_.Tag, $_.Design, $_.Full, $_.Cycles, $_.Remaining, $_.Chemistry, $_.Maker, $_.Name, $_.Error }) -join ' ; '; Write-AppLog ("pin ioctl: " + $ipList.Count + " pin | " + $ipTxt)
  $ipOk = @($ipList | Where-Object { $_.Design -gt 0 -and $_.Design -lt 1000000 -and $_.Full -gt 0 -and $_.Full -lt 1000000 })
  if (-not $ipOk.Count) { return }
  $r.bat = @(foreach ($ipB in $ipOk) { [ordered]@{ maker = "$($ipB.Maker)".Trim(); chem = "$($ipB.Chemistry)".Trim(); design = [int]$ipB.Design; full = [int]$ipB.Full; cycles = [int]$ipB.Cycles; name = "$($ipB.Name)".Trim(); serial = '' } })
  $ipB = $ipOk[0]
  if ($ipB.HasStatus -and $ipB.Remaining -gt 0 -and $ipB.Remaining -lt 1000000) { if (-not $r.batRem) { $r.batRem = [int]$ipB.Remaining }; if ($null -eq $r.batNow) { $r.batNow = [int][math]::Min(100, [math]::Round(100.0 * $ipB.Remaining / $ipB.Full)) } }
  if ($ipB.HasStatus -and ($ipB.PowerState -band 1)) { $r.ac = $true }
}
# BatteryInfoView /stext: dung luong thiet ke, sac day, so lan sac
function Add-BivBattery($r) {
  # 05/12 22:00: trong boot (Surface SP7+) WMI khong co dung luong thiet ke nhung driver pin chay -> van doc BatteryInfoView (IOCTL pin) khi chua co muc pin nao
  $exe = Tool3-Exe 'bativ'; if (-not $exe) { if ($script:InPE) { Write-AppLog 'pin bativ: khong co BatteryInfoView tren USB' }; return }; if (-not @($r.bat).Count -and -not $script:InPE) { return }
  $o = Join-Path $env:TEMP 'tmn-biv.txt'; Remove-Item $o -ErrorAction Ignore
  $pr = Start-Process $exe -ArgumentList "/stext `"$o`"" -WindowStyle Hidden -PassThru; if (-not $pr.WaitForExit(20000)) { try { $pr.Kill() } catch {}; return }
  if (-not (Test-Path $o)) { return }; $v = @{}
  foreach ($ln in (Get-Content $o)) { if ($ln -match '^\s*(.+?)\s*:\s*(.+)$') { $v[$Matches[1].Trim()] = $Matches[2].Trim() } }
  $num = { param($s) $d = ("$s" -replace '[^\d]', ''); if ($d) { [double]$d } else { 0 } }
  $dc = & $num $v['Designed Capacity']; $fc = & $num $v['Full Charged Capacity']; $cy = & $num $v['Number of charge/discharge cycles']
  if ($script:InPE) { Write-AppLog ("pin bativ: thiet ke {0} | day {1} | chu ky {2} | so muc pin truoc {3}" -f $dc, $fc, $cy, @($r.bat).Count) }
  if ($dc -gt 0 -and $fc -gt 0 -and -not @(@($r.bat) | Where-Object { $_ -and $_.design }).Count) { $r.bat = @([ordered]@{ maker = "$($v['Manufacture Name'])".Trim(); chem = "$($v['Chemistry'])".Trim(); design = [int]$dc; full = [int]$fc; cycles = [int]$cy; name = "$($v['Battery Name'])".Trim(); serial = '' }) }
  if ($dc -gt 0 -and $fc -gt 0) { $b = @($r.bat)[0]; $b.bivDesign = $dc; $b.bivFull = $fc; if ($cy -gt 0) { $b.bivCycles = $cy }; $b.bivVer = "BatteryInfoView $(Tool3-Ver $exe)" }
}
function Get-DiskLinks {
  $out = @(); $g = { param($id, $k) (Get-PnpDeviceProperty -InstanceId $id -KeyName $k -ErrorAction SilentlyContinue).Data }
  foreach ($dd in (Get-CimInstance Win32_DiskDrive | Where-Object { "$($_.Model)" -notmatch 'Arsenal|RAM ?disk' } | Sort-Object Index)) {
    $o = [ordered]@{ model = "$($dd.Model)".Trim(); gb = [math]::Round($dd.Size / 1e9); bus = ''; gen = $null; w = $null; maxGen = $null; maxW = $null; slotGen = $null; slotW = $null }
    $pd = Get-PhysicalDisk | Where-Object { "$($_.DeviceId)" -eq "$($dd.Index)" } | Select-Object -First 1; if ($pd) { $o.bus = "$($pd.BusType)" }
    $par = & $g $dd.PNPDeviceID 'DEVPKEY_Device_Parent'
    $isNvmeCtl = ("$par" -like 'PCI\*') -and (@(& $g $par 'DEVPKEY_Device_CompatibleIds') -match 'CC_0108').Count -gt 0   # 14/11: chi doc toc do PCIe khi cha la bo dieu khien NVMe (lop 01-08); o SATA tren may AMD (ASUS X512DA) cha la bo dieu khien SATA nam tren duong PCIe noi bo -> truoc day bi ghi "NVMe Gen3 x16"
    if ($isNvmeCtl) {
      $o.gen = & $g $par 'DEVPKEY_PciDevice_CurrentLinkSpeed'; $o.w = & $g $par 'DEVPKEY_PciDevice_CurrentLinkWidth'
      $o.maxGen = & $g $par 'DEVPKEY_PciDevice_MaxLinkSpeed'; $o.maxW = & $g $par 'DEVPKEY_PciDevice_MaxLinkWidth'
      $root = & $g $par 'DEVPKEY_Device_Parent'; if ("$root" -like 'PCI\*') { $o.slotGen = & $g $root 'DEVPKEY_PciDevice_MaxLinkSpeed'; $o.slotW = & $g $root 'DEVPKEY_PciDevice_MaxLinkWidth' }
    }
    if ($o.bus -ne 'USB') { $out += [pscustomobject]$o }
  }
  return $out
}
function Get-SoftwareAudit {
  $a = [ordered]@{}
  $keys = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*','HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
  $list = @(Get-ItemProperty $keys -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -and -not $_.SystemComponent -and -not $_.ParentKeyName -and $_.DisplayName -notmatch '^(KB\d+|Security Update|Update for)' } | Sort-Object DisplayName -Unique)
  $script:UN = @{}
  $a.apps = @(foreach ($x in $list) {
    $n = "$($x.DisplayName)".Trim(); $cat = 'other'; $grp = ''
    $script:UN[$n] = @{ un = "$($x.UninstallString)"; q = "$($x.QuietUninstallString)"; id = "$($x.PSChildName)" }
    foreach ($p in $SW_PAID) { if ($n -match $p[0]) { $cat = 'paid'; $grp = $p[1]; break } }
    if ($cat -eq 'other' -and ($n -match $SW_FREE -or "$($x.Publisher)" -match 'Microsoft Corporation|Intel|Realtek|NVIDIA|Advanced Micro')) { $cat = 'free' }
    [ordered]@{ name = $n; ver = "$($x.DisplayVersion)"; pub = "$($x.Publisher)".Trim(); date = "$($x.InstallDate)"; cat = $cat; grp = $grp }
  })
  # Office
  S {
    $ospp = @("$env:ProgramFiles\Microsoft Office\Office16\ospp.vbs", "${env:ProgramFiles(x86)}\Microsoft Office\Office16\ospp.vbs", "$env:ProgramFiles\Microsoft Office\Office15\ospp.vbs") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($ospp) {
      $o = (cscript //nologo "$ospp" /dstatus) -join "`n"
      $a.office = [ordered]@{ licensed = ($o -match '---LICENSED---'); name = (([regex]::Matches($o, 'LICENSE NAME:\s*(.+)') | ForEach-Object { $_.Groups[1].Value.Trim() }) -join '; '); kms = ([regex]::Match($o, 'KMS machine (name|registered name)[^:]*:\s*(.+)').Groups[2].Value.Trim()); kmsChannel = ($o -match 'KMS_?Client|VOLUME_KMSCLIENT') }
    }
    $c2r = $(if (Test-Path 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration') { Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration' })
    if ($c2r.ProductReleaseIds) { if (-not $a.office) { $a.office = [ordered]@{} }; $a.office.products = "$($c2r.ProductReleaseIds)" }
  }
  # dau hieu crack
  $sig = New-Object System.Collections.ArrayList
  S { Get-Service | Where-Object { $_.Name -match 'KMSELDI|KMSpico|AutoKMS|KMS_VL|AAct|kmsauto' -or $_.DisplayName -match 'KMSpico|KMSAuto|AutoKMS' } | ForEach-Object { [void]$sig.Add("Dịch vụ kích hoạt lậu: $($_.DisplayName)") } }
  S { Get-ScheduledTask | Where-Object { $_.TaskName -match 'AutoPico|KMSAuto|AutoKMS|KMS_VL|KMS ?Activation|Activation_?Renewal|AAct|GenP|SECOH' } | ForEach-Object { [void]$sig.Add("Lịch tự kích hoạt lậu: $($_.TaskName)") } }
  S { foreach ($f in "$env:windir\KMSAutoS","$env:ProgramData\KMSAutoS","$env:ProgramData\KMSAuto","$env:ProgramFiles\KMSpico","${env:ProgramFiles(x86)}\KMSpico","$env:windir\SECOH-QAD.exe","$env:windir\SECOH-QAD.dll","$env:windir\System32\SppExtComObjHook.dll","$env:windir\AAct_Tools","$env:ProgramData\AAct","$env:windir\System32\Tasks\AutoPico Daily Restart") { if (Test-Path $f) { [void]$sig.Add("File công cụ crack: $f") } } }
  S { $mp = Get-MpPreference; foreach ($e in @($mp.ExclusionPath) + @($mp.ExclusionProcess)) { if ($e -match 'KMS|Pico|AAct|crack|GenP|SECOH|activator|patch') { [void]$sig.Add("Windows Defender bị thêm ngoại lệ cho công cụ crack: $e") } } }
  S { $h = Get-Content "$env:windir\System32\drivers\etc\hosts" | Where-Object { $_ -notmatch '^\s*#' -and $_ -match '(0\.0\.0\.0|127\.0\.0\.1)\s+\S*(adobe|autodesk|corel|idm|internetdownloadmanager|tonec|lmlicensing|genuine|activation|licensing\.mp\.microsoft)' }; if ($h) { [void]$sig.Add("File hosts chặn máy chủ bản quyền ($(@($h).Count) dòng, thường do crack Adobe/Autodesk/IDM/Corel)") } }
  $a.cracks = @($sig)
  return $a
}

# ---------------------------------------------------------------- mat khau / khoa BIOS (doc qua WMI cua hang: Dell, HP, Lenovo; con lai doc SMBIOS)
function Get-BiosLock {
  $r = [ordered]@{ admin = $null; power = $null; hdd = $null; src = '' }
  try { $p = @(Get-CimInstance -Namespace root/dcim/sysman/wmisecurity -ClassName PasswordObject -ErrorAction Stop)
    if ($p.Count) { $r.src = 'Dell'; foreach ($x in $p) { switch -Regex ("$($x.NameId)") { 'Admin' { $r.admin = [bool]$x.IsPasswordSet } 'System' { $r.power = [bool]$x.IsPasswordSet } 'HDD|Storage|NVMe' { if ($x.IsPasswordSet) { $r.hdd = $true } elseif ($null -eq $r.hdd) { $r.hdd = $false } } } } } } catch {}
  if (-not $r.src) { try { $s = @(Get-CimInstance -Namespace root/HP/InstrumentedBIOS -ClassName HP_BIOSPassword -ErrorAction Stop)
    if ($s.Count) { $r.src = 'HP'; foreach ($x in $s) { switch -Regex ("$($x.Name)") { 'Setup Password|Administrator' { $r.admin = ([int]$x.IsSet -eq 1) } 'Power-On Password' { $r.power = ([int]$x.IsSet -eq 1) } 'Drive|DriveLock' { if ([int]$x.IsSet -eq 1) { $r.hdd = $true } } } } } } catch {} }
  if (-not $r.src) { try { $l = Get-CimInstance -Namespace root/wmi -ClassName Lenovo_BiosPasswordSettings -ErrorAction Stop | Select-Object -First 1
    if ($l) { $r.src = 'Lenovo'; $st = [int]$l.PasswordState; $r.power = [bool]($st -band 1); $r.admin = [bool]($st -band 2); $r.hdd = [bool]($st -band 4) } } catch {} }
  if (-not $r.src) { $cs = Get-CimInstance Win32_ComputerSystem
    if ($cs.AdminPasswordStatus -in 0, 1) { $r.src = 'SMBIOS'; $r.admin = ($cs.AdminPasswordStatus -eq 1) }
    if ($cs.PowerOnPasswordStatus -in 0, 1) { $r.src = 'SMBIOS'; $r.power = ($cs.PowerOnPasswordStatus -eq 1) } }
  return $r
}
# 01/12: bao khoa khi thu mua - chi doc, khong go. Dau hieu Computrace/Absolute (dich vu rpcnet an duoi may, hay gap may cong ty cu)
function Get-Computrace {
  try {
    if (-not $script:InPE) { if (Get-Service rpcnet, rpcnetp -ErrorAction SilentlyContinue) { return $true } }
    $root = $env:SystemRoot
    if ($script:InPE) { $root = @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne 'X' -and (Test-Path "$($_.Root)Windows\System32\config\SAM") } | ForEach-Object { "$($_.Root)Windows" }) | Select-Object -First 1 }
    if ($root) { foreach ($f in 'rpcnet.exe', 'rpcnetp.exe') { if (Test-Path (Join-Path $root "System32\$f")) { return $true } } }
  } catch {}
  return $false
}

# ---------------------------------------------------------------- quet tong hop
# EDID chi ghi cm nguyen nen 15.6" hay ra 15.3: lam tron ve co man pho bien gan nhat (lech <= 0.6")
function Snap-Inch([double]$d, [double]$tol = 0.6) { if ($d -lt 7 -or $d -gt 40) { return $null }; $std = 10.1, 11.6, 12.3, 12.5, 13, 13.3, 13.5, 14, 15, 15.6, 16, 17.3, 18.4; $b = $std | Sort-Object { [math]::Abs($_ - $d) } | Select-Object -First 1; if ([math]::Abs($b - $d) -le $tol) { $b } else { [math]::Round($d, 1) } }
# 14/11 (Surface Pro 7+ ra 12.5" thay vi 12.3"): uu tien kich thuoc mm trong detailed timing descriptor (byte 66-68) thay cho cm nguyen (byte 21-22), lam tron ve co chuan khi lech <= 0.25"
function Edid-Inch($e) { if (-not $e -or $e.Count -lt 128) { return $null }; $hm = [int]$e[66] -bor (([int]$e[68] -band 0xF0) -shl 4); $vm = [int]$e[67] -bor (([int]$e[68] -band 0x0F) -shl 8)
  if ($hm -ge 150 -and $vm -ge 90 -and $hm -le 900 -and $vm -le 600) { return (Snap-Inch ([math]::Sqrt($hm * $hm + $vm * $vm) / 25.4) 0.25) }
  if ($e[21] -gt 0 -and $e[22] -gt 0) { return (Snap-Inch ([math]::Sqrt([math]::Pow($e[21], 2) + [math]::Pow($e[22], 2)) / 2.54)) }; $null }
# ten card do hoa de hien (sep 12/11 10:42 "o nay hien thong tin VGA"): trong USB boot chua co driver, Windows chi bao "Microsoft Basic Display Adapter"
# -> tra ma PCI (VEN:DEV) trong lib\pci-display.csv; khong co trong bang thi ghi hang + ma (vd "Intel (8086:A7A1)"). Ten tra bang luon kem ma de tho doi chieu.
function Get-GpuLabel([string]$name, [string]$pnp) {
  $vn = ''; $dv = ''; if ($pnp -match 'VEN_(\w{4})&DEV_(\w{4})') { $vn = $Matches[1].ToUpper(); $dv = $Matches[2].ToUpper() }
  if ($name -and $name -notmatch 'Basic Display|Basic Render|Video Controller|^Standard VGA') { return $name }
  if (-not $vn) { return $(if ($name) { $name } else { 'không đọc được' }) }
  if (-not $script:PciDb) { $script:PciDb = @{}; try { foreach ($r in Import-Csv (Join-Path $LibDir 'pci-display.csv') -Encoding UTF8) { $script:PciDb["$($r.ven):$($r.dev)".ToUpper()] = $r.ten } } catch {} }
  $hit = $script:PciDb["${vn}:$dv"]; if ($hit) { return "$hit ($vn`:$dv)" }
  $hg = @{ '8086' = 'Intel'; '10DE' = 'NVIDIA'; '1002' = 'AMD'; '1022' = 'AMD'; '1414' = 'Microsoft' }[$vn]; if (-not $hg) { $hg = 'Hãng' }; "$hg ($vn`:$dv)"
}function Get-LPScan {
  $r = [ordered]@{ v = 2; app = $Version; t = (Get-Date).ToString('yyyy-MM-dd HH:mm') }
  S {
    $cs = Get-CimInstance Win32_ComputerSystem; $bios = Get-CimInstance Win32_BIOS; $bb = Get-CimInstance Win32_BaseBoard; $en = Get-CimInstance Win32_SystemEnclosure
    $r.maker = "$($cs.Manufacturer)".Trim(); $r.model = "$($cs.Model)".Trim(); $r.family = "$($cs.SystemFamily)".Trim(); $r.sku = "$($cs.SystemSKUNumber)".Trim()
    $r.serial = "$($bios.SerialNumber)".Trim(); $r.bios = "$($bios.SMBIOSBIOSVersion)".Trim()
    if ($bios.ReleaseDate) { $r.biosDate = $bios.ReleaseDate.ToString('yyyy-MM-dd') }
    $csp = Get-CimInstance Win32_ComputerSystemProduct; $r.uuid = "$($csp.UUID)"; $r.version = "$($csp.Version)".Trim()
    $r.domain = [bool]$cs.PartOfDomain
    $r.board = [ordered]@{ maker = "$($bb.Manufacturer)".Trim(); product = "$($bb.Product)".Trim(); version = "$($bb.Version)".Trim(); serial = "$($bb.SerialNumber)".Trim() }
    $r.chassis = ($en.ChassisTypes -join ',')
  }
  S { $r.bootMode = $env:firmware_type; if (-not $r.bootMode) { $r.bootMode = if (Test-Path 'HKLM:\SYSTEM\CurrentControlSet\Control\SecureBoot\State') { 'UEFI' } else { 'Legacy' } } }
  S { $r.secureBoot = [bool](Confirm-SecureBootUEFI) }
  S { $t = Get-CimInstance -Namespace root\cimv2\Security\MicrosoftTpm Win32_Tpm; if ($t) { $r.tpm = ("$($t.SpecVersion)" -split ',')[0].Trim(); $r.tpmOn = [bool]$t.IsEnabled_InitialValue } }
  S {
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    $r.cpu = ("$($cpu.Name)" -replace '\s+', ' ').Trim(); $r.cores = $cpu.NumberOfCores; $r.threads = $cpu.NumberOfLogicalProcessors; $r.cpuMHz = $cpu.MaxClockSpeed
    $r.cpuL2 = $cpu.L2CacheSize; $r.cpuL3 = $cpu.L3CacheSize; $r.socket = "$($cpu.SocketDesignation)"; $r.virt = [bool]$cpu.VirtualizationFirmwareEnabled
  }
  S {
    $types = @{20='DDR';21='DDR2';24='DDR3';26='DDR4';27='LPDDR';28='LPDDR2';29='LPDDR3';30='LPDDR4';34='DDR5';35='LPDDR5'}
    $mem = @(Get-CimInstance Win32_PhysicalMemory)
    $r.ramGB = [math]::Round((($mem | Measure-Object Capacity -Sum).Sum) / 1GB, 1)
    $r.ram = @($mem | ForEach-Object { $cm = ("$($_.DeviceLocator) $($_.BankLabel) $($_.PartNumber)" -match 'CAMM') -or ([int]$_.FormFactor -eq 6 -and [int]$_.SMBIOSMemoryType -eq 34); [ordered]@{ slot = "$($_.DeviceLocator)"; gb = [math]::Round($_.Capacity / 1GB, 1); mhz = $_.ConfiguredClockSpeed; maxMhz = $_.Speed; type = "$($types[[int]$_.SMBIOSMemoryType])$(if ($cm) { ' CAMM' })"; maker = "$($_.Manufacturer)".Trim(); part = "$($_.PartNumber)".Trim(); serial = "$($_.SerialNumber)".Trim(); ff = [int]$_.FormFactor; smt = [int]$_.SMBIOSMemoryType; onboard = -not $cm -and (([int]$_.FormFactor -notin 6, 8, 12) -or ("$($_.DeviceLocator) $($_.BankLabel)" -match 'on ?board|solder|ONBOARD|Row|Memory Down') -or ([int]$_.SMBIOSMemoryType -in 29, 30, 35, 36)) } })
    $r.ramSlots = (Get-CimInstance Win32_PhysicalMemoryArray | Measure-Object MemoryDevices -Sum).Sum
    $r.ramMaxGB = [math]::Round(((Get-CimInstance Win32_PhysicalMemoryArray | Measure-Object MaxCapacityEx -Sum).Sum) / 1MB)
  }
  S {
    $vram = @{}
    Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Control\Class\{4d36e968-e325-11ce-bfc1-08002be10318}' | ForEach-Object { try { $p = Get-ItemProperty $_.PSPath; $q = $p.'HardwareInformation.qwMemorySize'; if ($p.DriverDesc -and $q -is [long]) { $vram[$p.DriverDesc] = [math]::Round($q / 1GB, 1) } } catch {} }
    $r.gpu = @(Get-CimInstance Win32_VideoController | ForEach-Object { $g = $vram["$($_.Name)"]; if (-not $g) { $g = [math]::Round([double]$_.AdapterRAM / 1GB, 1) }; $res = ''; if ($_.CurrentHorizontalResolution) { $res = "$($_.CurrentHorizontalResolution)x$($_.CurrentVerticalResolution) $($_.CurrentRefreshRate)Hz" }; [ordered]@{ name = "$($_.Name)"; pci = $(if ("$($_.PNPDeviceID)" -match 'VEN_(\w{4})&DEV_(\w{4})') { "$($Matches[1]):$($Matches[2])".ToUpper() } else { '' }); label = $(try { Get-GpuLabel "$($_.Name)" "$($_.PNPDeviceID)" } catch { "$($_.Name)" }); vramGB = $g; driver = "$($_.DriverVersion)"; driverDate = $(if ($_.DriverDate) { $_.DriverDate.ToString('yyyy-MM-dd') }); res = $res; err = $_.ConfigManagerErrorCode } })
  }
  S { if (-not @($r.gpu).Count) {   # USB boot tren may that: Win32_VideoController co the rong -> lay thiet bi PCI lop Display (giong man Card do hoa)
      $r.gpu = @(Get-CimInstance Win32_PnPEntity -ErrorAction Stop | Where-Object { $_.PNPClass -eq 'Display' -or ("$($_.DeviceID)" -like 'PCI\*' -and (@($_.CompatibleID) -match 'CC_03').Count) } | ForEach-Object { $h = "$(@($_.HardwareID)[0])"; [ordered]@{ name = "$($_.Name)"; pci = $(if ($h -match 'VEN_(\w{4})&DEV_(\w{4})') { "$($Matches[1]):$($Matches[2])".ToUpper() } else { '' }); label = $(try { Get-GpuLabel "$($_.Name)" $h } catch { "$($_.Name)" }); vramGB = 0; driver = ''; res = ''; err = [int]$_.ConfigManagerErrorCode } })
      Write-AppLog "VGA: Win32_VideoController rong, lay tu PnP Display: $(@($r.gpu).Count) thiet bi ($((@($r.gpu) | ForEach-Object { $_.pci }) -join ', '))" } }
  S { if ($script:InPE) { Write-AppLog ("VGA thay: " + ((@($r.gpu) | ForEach-Object { "$($_.pci)=$($_.name) -> $($_.label)" }) -join ' ; ') + " | PnP Display/CC_03: " + ((@(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.PNPClass -eq 'Display' -or ("$($_.DeviceID)" -like 'PCI\*' -and (@($_.CompatibleID) -match 'CC_03').Count) }) | ForEach-Object { "$(@($_.HardwareID)[0]) loi $($_.ConfigManagerErrorCode)" }) -join ' ; ')) } }   # bang chung cho may that
  S {
    $dec = { param($a) (-join ($a | Where-Object { $_ -gt 0 } | ForEach-Object { [char]$_ })).Trim() }
    $conn = @(Get-CimInstance -Namespace root\wmi WmiMonitorConnectionParams)
    $isInt = { param($inst) $c = $conn | Where-Object { $_.InstanceName -eq $inst } | Select-Object -First 1; if ($c) { return ([uint32]$c.VideoOutputTechnology -in @(6, 11, 13, 2147483648)) }; return ($inst -notmatch 'DISPLAY\\(DEL|SAM|GSM|ACR|AOC|BNQ|VSC|HKC|VSP|HWP|PHL|AUS|MSI|SNY|IVM|HPN|XMI|KOS)[0-9A-F]{4}\\') }
    $ids = @(Get-CimInstance -Namespace root\wmi WmiMonitorID); $ps = @(Get-CimInstance -Namespace root\wmi WmiMonitorBasicDisplayParams)
    $r.panels = @(for ($i = 0; $i -lt $ids.Count; $i++) { $m = $ids[$i]; $p = $ps | Where-Object { $_.InstanceName -eq $m.InstanceName } | Select-Object -First 1
      $inch = $null; if ($p.MaxHorizontalImageSize) { $inch = Snap-Inch ([math]::Sqrt([math]::Pow($p.MaxHorizontalImageSize, 2) + [math]::Pow($p.MaxVerticalImageSize, 2)) / 2.54) }
      $part = @(); $week = $m.WeekOfManufacture; $nres = $null
      try { $inst = ($m.InstanceName -replace '_\d+$', ''); $e = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Enum\$inst\Device Parameters" -Name EDID -ErrorAction Stop).EDID
        if ($e.Count -ge 62 -and ($e[54] -or $e[55])) { $nW = [int]$e[56] -bor (([int]$e[58] -band 0xF0) -shl 4); $nH = [int]$e[59] -bor (([int]$e[61] -band 0xF0) -shl 4); if ($nW -gt 0 -and $nH -gt 0) { $nres = "$nW x $nH" } }
        for ($o = 54; $o -le 108; $o += 18) { if ($e[$o] -eq 0 -and $e[$o+1] -eq 0 -and ($e[$o+3] -eq 0xFE -or $e[$o+3] -eq 0xFC)) { $t = ([Text.Encoding]::ASCII.GetString($e, $o + 5, 13) -replace '[\x00-\x1F]', '').Trim(); if ($t) { $part += $t } } }; $ei = Edid-Inch $e; if ($ei) { $inch = $ei } } catch {}
      [ordered]@{ maker = (& $dec $m.ManufacturerName); name = (& $dec $m.UserFriendlyName); code = (& $dec $m.ProductCodeID); inch = $inch; year = $m.YearOfManufacture; week = $week; part = ($part -join ' / '); nres = $nres; internal = (& $isInt $m.InstanceName) } })
  }
  S { if (-not @($r.panels | Where-Object { $_.nres }).Count) { $ep = @(); foreach ($dk in @(Get-ChildItem 'HKLM:\SYSTEM\CurrentControlSet\Enum\DISPLAY' -ErrorAction SilentlyContinue)) { foreach ($ik in @(Get-ChildItem $dk.PSPath -ErrorAction SilentlyContinue)) { try { $e = (Get-ItemProperty (Join-Path $ik.PSPath 'Device Parameters') -Name EDID -ErrorAction Stop).EDID } catch { continue }; if ($e.Count -lt 128) { continue }
        $mk = [string][char](64 + (($e[8] -shr 2) -band 31)) + [char](64 + ((($e[8] -band 3) -shl 3) -bor ($e[9] -shr 5))) + [char](64 + ($e[9] -band 31)); $pc = '{0:X2}{1:X2}' -f $e[11], $e[10]; $nW = [int]$e[56] -bor (([int]$e[58] -band 0xF0) -shl 4); $nH = [int]$e[59] -bor (([int]$e[61] -band 0xF0) -shl 4)
        $pt = @(); for ($o = 54; $o -le 108; $o += 18) { if ($e[$o] -eq 0 -and $e[$o+1] -eq 0 -and ($e[$o+3] -eq 0xFE -or $e[$o+3] -eq 0xFC)) { $tt = ([Text.Encoding]::ASCII.GetString($e, $o + 5, 13) -replace '[\x00-\x1F]', '').Trim(); if ($tt) { $pt += $tt } } }
        $inch = Edid-Inch $e
        $ep += [ordered]@{ maker = $mk; name = ''; code = $pc; inch = $inch; year = 1990 + $e[17]; week = $e[16]; part = ($pt -join ' / '); nres = $(if ($nW -gt 0 -and $nH -gt 0) { "$nW x $nH" }); internal = $true } } }
      if ($ep.Count) { $r.panels = @($ep | Sort-Object { if ($_.maker -match '^(DEL|SAM|GSM|ACR|AOC|BNQ|VSC|HKC|PHL|AUS|MSI)$') { 1 } else { 0 } }) } } }
  S { $r.disks = @(Get-PhysicalDisk | Where-Object { "$($_.FriendlyName)" -notmatch 'Arsenal|RAM ?disk' } | ForEach-Object { $c = $_ | Get-StorageReliabilityCounter; [ordered]@{ name = "$($_.FriendlyName)".Trim(); media = "$($_.MediaType)"; bus = "$($_.BusType)"; gb = [math]::Round($_.Size / 1GB); health = "$($_.HealthStatus)"; wear = $(if ($c -and ($c.Wear -gt 0 -or $c.PowerOnHours -or $c.Temperature)) { $c.Wear } else { $null }); temp = $c.Temperature; hours = $c.PowerOnHours; rerr = $c.ReadErrorsTotal; werr = $c.WriteErrorsTotal } }) }
  S { $r.real = Get-RealConfig }
  S { $r.smart = @(Get-SmartDisks) }
  S { $them = @(Add-CdiHealth $r.smart); if ($them.Count) { $r.smart = @(@($r.smart) + $them | Where-Object { $_ }) } }
  S { $r.links = @(Get-DiskLinks) }
  S { if (-not $script:InPE) { $r.sw = Get-SoftwareAudit } }
  S { $r.biosLock = Get-BiosLock }
  S { $r.computrace = Get-Computrace }
  S { $r.volumes = @(Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveType -eq 'Fixed' } | ForEach-Object { [ordered]@{ letter = "$($_.DriveLetter)"; fs = "$($_.FileSystem)"; gb = [math]::Round($_.Size / 1GB); freeGB = [math]::Round($_.SizeRemaining / 1GB) } }) }
  S {
    # 06/12 anh chot: trong boot doc pin bang 1 huong (IOCTL driver pin, TmnPin.cs) truoc; doc duoc thi bo qua WMI/BatteryInfoView (nhe boot). Huong cu chi chay khi IOCTL khong ra so.
    $script:IpPinOk = $false; if ($script:InPE) { try { Add-IoctlBattery $r } catch {}; $script:IpPinOk = [bool]@(@($r.bat) | Where-Object { $_ -and $_.design }).Count }
    if (-not $script:InPE) {
    $f = Join-Path $env:TEMP 'lp-bat.xml'; Remove-Item $f -ErrorAction Ignore; powercfg /batteryreport /xml /output "$f" | Out-Null
    }
    if (Test-Path $f) {
    [xml]$x = Get-Content $f -Raw
    $r.bat = @($x.BatteryReport.Batteries.Battery | ForEach-Object { [ordered]@{ maker = "$($_.Manufacturer)".Trim(); chem = "$($_.Chemistry)"; design = [int]$_.DesignCapacity; full = [int]$_.FullChargeCapacity; cycles = [int]$_.CycleCount; name = "$($_.Id)".Trim(); serial = "$($_.SerialNumber)".Trim() } })
    try { $re = $x.BatteryReport.RuntimeEstimates
      $hf = $(if ("$($re.FullChargeCapacity.ActiveRuntime)") { [Xml.XmlConvert]::ToTimeSpan("$($re.FullChargeCapacity.ActiveRuntime)").TotalHours } else { 0 }); if ($hf -gt 0.1) { $r.batRunFull = [math]::Round($hf, 1) }
      $hd = $(if ("$($re.DesignCapacity.ActiveRuntime)") { [Xml.XmlConvert]::ToTimeSpan("$($re.DesignCapacity.ActiveRuntime)").TotalHours } else { 0 }); if ($hd -gt 0.1) { $r.batRunDesign = [math]::Round($hd, 1) } } catch {}
    Remove-Item $f -ErrorAction Ignore
    }
    if (-not $script:IpPinOk) {
    $b = Get-CimInstance Win32_Battery | Select-Object -First 1; if ($b) { $r.batNow = $b.EstimatedChargeRemaining; $r.ac = ($b.BatteryStatus -eq 2) }
    try { $bs = Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction Stop | Select-Object -First 1
      if ($bs) { $r.batRem = [int]$bs.RemainingCapacity; $r.batRate = [int]$bs.DischargeRate; $r.batDis = [bool]$bs.Discharging; if ($bs.PowerOnline) { $r.ac = $true } } } catch {}
    }
    # WinPE khong co powercfg /batteryreport: doc pin truc tiep tu driver ACPI (root\wmi)
    if (-not @(@($r.bat) | Where-Object { $_.design })) { try {
      $sd = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction SilentlyContinue)
      $fc = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue)
      $cc = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryCycleCount -ErrorAction SilentlyContinue)
      $wb = @(); $n = [math]::Max($sd.Count, $fc.Count)
      for ($i = 0; $i -lt $n; $i++) { $s = $(if ($i -lt $sd.Count) { $sd[$i] })
        $ch = ''; if ($s -and $s.Chemistry) { $ch = ([Text.Encoding]::ASCII.GetString([BitConverter]::GetBytes([uint32]$s.Chemistry))).Trim([char]0, ' ') }
        $wb += [ordered]@{ maker = "$($s.ManufactureName)".Trim(); chem = $ch; design = [int]$s.DesignedCapacity; full = [int]$(if ($i -lt $fc.Count) { $fc[$i].FullChargedCapacity }); cycles = [int]$(if ($i -lt $cc.Count) { $cc[$i].CycleCount }); name = "$($s.DeviceName)".Trim(); serial = "$($s.SerialNumber)".Trim() } }
      if ($wb.Count) { $r.bat = $wb } } catch {} }
    # 05/12: Surface Pro 7+ trong boot khong doc duoc pin. Ghi chan doan 1 lan vao nhat ky (tep driver pin co trong PE khong, thiet bi pin + loi) de sua theo loai may, khong can tho lam gi
    if ($script:InPE -and -not $script:BatDiagDone -and -not @(@($r.bat) | Where-Object { $_.design -or $_.full }).Count) { $script:BatDiagDone = $true; try {
      $batDg = @(foreach ($sy in 'battc.sys', 'cmbatt.sys', 'SurfaceBattery.sys', 'SurfaceSerialHubDriver.sys') { "$sy=$([bool](Test-Path (Join-Path $env:SystemRoot "System32\drivers\$sy")))" }) -join ' '
      $batPn = @(& pnputil.exe /enum-devices /class Battery 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ -match '(?i)instance|description|status|problem' }) -join ' ; '
      $batPr = @(& pnputil.exe /enum-devices /problem 2>&1 | ForEach-Object { "$_".Trim() } | Where-Object { $_ -match '(?i)instance|description|problem' }) | Select-Object -First 40
      Write-AppLog ("pin chan doan: {0} | lop Battery: {1} | thiet bi loi: {2}" -f $batDg, $batPn, ($batPr -join ' ; ')) } catch { Write-AppLog "pin chan doan loi: $($_.Exception.Message)" } }
  }
  if (-not $script:InPE) { # trong WinPE cac muc nay la cua ban PE, khong phai Windows cua may -> bo qua
  S {
    $os = Get-CimInstance Win32_OperatingSystem; $r.os = "$($os.Caption)".Trim(); $r.build = "$($os.Version)"; $r.osInstalled = $os.InstallDate.ToString('yyyy-MM-dd'); $r.osArch = "$($os.OSArchitecture)"
    $lic = Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" | Select-Object -First 1
    $svc = Get-CimInstance SoftwareLicensingService
    $r.lic = [ordered]@{ status = [int]$lic.LicenseStatus; channel = "$($lic.Description)"; kmsHost = "$($lic.KeyManagementServiceMachine)"; biosKey = "$($svc.OA3xOriginalProductKeyDescription)" }
  }
  S { $d = (dsregcmd /status) -join ' '; $r.aad = ($d -match 'AzureAdJoined\s*:\s*YES') }
  S { $r.mdm = (@(Get-ChildItem HKLM:\SOFTWARE\Microsoft\Enrollments | ForEach-Object { (Get-ItemProperty $_.PSPath).UPN } | Where-Object { $_ }).Count -gt 0) }
  S { $r.bitlocker = "$((Get-BitLockerVolume -MountPoint 'C:').ProtectionStatus)" }
  }
  S {
    $pnp = @(Get-CimInstance Win32_PnPEntity)
    $r.devErr = @($pnp | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 45 } | ForEach-Object { [ordered]@{ name = "$($_.Name)"; code = [int]$_.ConfigManagerErrorCode } })
    $r.cam = @($pnp | Where-Object { $_.PNPClass -eq 'Camera' -or $_.PNPClass -eq 'Image' } | ForEach-Object { "$($_.Name)" })
    $r.bt = @($pnp | Where-Object { $_.PNPClass -eq 'Bluetooth' -and $_.Name -match 'Bluetooth|Wireless' -and $_.Name -notmatch 'Enumerator|RFCOMM|LE |Avrcp|Device' } | Select-Object -First 1 | ForEach-Object { "$($_.Name)" })
    $r.touch = [bool]($pnp | Where-Object { $_.Name -match 'touch ?screen' })
    $r.finger = @($pnp | Where-Object { $_.PNPClass -eq 'Biometric' } | ForEach-Object { "$($_.Name)" })
    $r.sound = @(Get-CimInstance Win32_SoundDevice | ForEach-Object { "$($_.Name)" })
    $r.pointing = @(Get-CimInstance Win32_PointingDevice | ForEach-Object { "$($_.Name)" } | Select-Object -Unique)
    $r.nics = @(Get-NetAdapter -Physical | ForEach-Object { [ordered]@{ name = "$($_.InterfaceDescription)"; mac = "$($_.MacAddress)"; speed = "$($_.LinkSpeed)"; status = "$($_.Status)" } })
  }
  S { $w = (netsh wlan show drivers) | Where-Object { $_ -match 'Radio types|Loại radio' } | Select-Object -First 1; if ($w) { $r.wifiRadio = ($w -split ':', 2)[1].Trim() } }
  S {
    $sn = Get-Sensors
    $t = $sn | Where-Object { $_.hwType -eq 'Cpu' -and $_.type -eq 'Temperature' -and $_.name -match 'Package|Tctl|Core Max|Average' } | Select-Object -First 1
    if ($t) { $r.cpuTempIdle = [math]::Round($t.value) }
    if (-not $t -and $script:InPE) { try { $ld = Join-Path $Root 'logs'; New-Item -ItemType Directory -Force $ld | Out-Null; $cs0 = Get-CimInstance Win32_ComputerSystem; $rp = ''; if ($script:LHM) { $rp = $script:LHM.GetReport() } else { $rp = 'LHM khong mo duoc (Open-LHM tra ve null)' }; (("may: $($cs0.Manufacturer) $($cs0.Model) | $(Get-Date -Format 'yyyy-MM-dd HH:mm')"), $rp) | Set-Content (Join-Path $ld ("lhm-$($cs0.Model -replace '[^\w\-]', '_').txt")) -Encoding UTF8 } catch {} }
    if (-not $t) { try { $tz = Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop | Sort-Object CurrentTemperature -Descending | Select-Object -First 1; if ($tz -and $tz.CurrentTemperature -gt 2732) { $r.cpuTempIdle = [math]::Round($tz.CurrentTemperature / 10 - 273.15); $r.cpuTempSrc = 'ACPI' } } catch {} }   # USB boot: LHM thieu driver -> doc cam bien nhiet ACPI cua mainboard
    if (-not $r.cpuTempIdle) { try { $ndF = Join-Path $Root 'tools\nhiet-do-du-phong.ps1'; if (Test-Path $ndF) { . $ndF; $nd = Lay-NhietCpuDuPhong; if ($nd) { $r.cpuTempIdle = [math]::Round($nd.Do); $r.cpuTempSrc = 'PerfCounter' } } } catch {} }   # khong admin: MSAcpi bi chan -> doc bo dem vung nhiet (03/12)
    $r.fans = @($sn | Where-Object { $_.type -eq 'Fan' -and $_.value -gt 0 } | ForEach-Object { [math]::Round($_.value) })
    $r.sensors = @($sn | Where-Object { $_.type -in 'Temperature','Fan','Power','Voltage','Clock' } | ForEach-Object { [ordered]@{ hw = $_.hw; type = $_.type; name = $_.name; value = [math]::Round($_.value, 1) } })
    # pin: neu WMI/powercfg khong doc duoc dung luong thiet ke (hay gap trong WinPE) thi lay tu LibreHardwareMonitor (doc thang driver pin)
    if (-not @(@($r.bat) | Where-Object { $_.design }).Count) {
      $lb = @($sn | Where-Object { $_.hwType -eq 'Battery' } | Group-Object hw)
      $nb = @(foreach ($g in $lb) { $v = @{}; foreach ($s in $g.Group) { $v[$s.name] = $s.value }
        $des = [int]$v['Designed Capacity']; $ful = [int]$(if ($v['Fully-Charged Capacity']) { $v['Fully-Charged Capacity'] } else { $v['Full Charged Capacity'] })
        if ($des -gt 0) { $old = @($r.bat) | Select-Object -First 1
          [ordered]@{ maker = $(if ($old -and "$($old.maker)") { $old.maker } else { '' }); chem = ''; design = $des; full = $ful; cycles = [int]$(if ($old) { $old.cycles }); name = "$($g.Name)".Trim(); serial = $(if ($old) { "$($old.serial)" } else { '' }) }
          if ($v['Remaining Capacity'] -and -not $r.batRem) { $r.batRem = [int]$v['Remaining Capacity'] }
          if ($null -ne $v['Charge Level'] -and $null -eq $r.batNow) { $r.batNow = [int][math]::Round($v['Charge Level']) } } })
      if ($nb.Count) { $r.bat = $nb }
    }
    S { Add-IoctlBattery $r }
    S { if (-not $script:IpPinOk) { Add-BivBattery $r } }   # 06/12: IOCTL doc duoc thi khong chay BatteryInfoView (toi 20 giay)
    # muc pin hien tai: lay MOT nguon (LHM, doc thang driver) cho ca bang tong quan lan man PIN, tranh 2 cho 2 so
    $lv = @{}; foreach ($s in @($sn | Where-Object { $_.hwType -eq 'Battery' })) { $lv[$s.name] = $s.value }
    if ($lv['Remaining Capacity']) { $r.batRem = [int]$lv['Remaining Capacity'] }
    if ($null -ne $lv['Charge Level']) { $r.batNow = [int][math]::Round($lv['Charge Level']) }
  }
  return $r
}

# ---------------------------------------------------------------- danh gia (tab tong quan)
$ERRCODE = @{1='chưa cấu hình';3='driver lỗi';10='không khởi động được';12='thiếu tài nguyên';14='cần khởi động lại máy';18='cần cài lại driver';19='cấu hình hỏng';21='đang gỡ, cần khởi động lại';22='đang bị tắt';24='chưa đủ driver';28='chưa cài driver';31='driver lỗi';32='dịch vụ driver bị tắt';37='driver không chạy được';39='driver hỏng hoặc thiếu';41='driver không nhận thiết bị';43='thiết bị báo lỗi phần cứng';45='không cắm vào máy';47='đang chờ tháo an toàn';48='driver bị chặn';52='driver chưa ký'}
$script:TRes = [ordered]@{}; $script:KeyLog = New-Object Collections.ArrayList
$TESTS = @(
  @{ id='kb';    name='Bàn phím' },
  @{ id='screen';name='Màn hình (điểm chết, hở sáng, ám màu, cảm ứng)' },
  @{ id='spk';   name='Loa trái, loa phải' },
  @{ id='mic';   name='Micro (ghi âm rồi phát lại)' },
  @{ id='cam';   name='Webcam' },
  @{ id='touch'; name='Touchpad, chuột' },
  @{ id='usb';   name='Cổng USB (cắm thử từng cổng)' },
  @{ id='wifi';  name='Wi‑Fi và Internet' },
  @{ id='bt';    name='Bluetooth' },
  @{ id='charge';name='Sạc pin, hao pin' },
  @{ id='stress';name='Test nóng CPU 60 giây' },
  @{ id='hdmi';  name='Cổng HDMI / xuất hình' },
  @{ id='jack';  name='Jack tai nghe' },
  @{ id='lan';   name='Cổng mạng LAN' },
  @{ id='hinge'; name='Bản lề, vỏ, ốc vít' },
  @{ id='swell'; name='Không phồng pin (touchpad không cộm, đáy không phồng)' },
  @{ id='biosPw';name='BIOS không đặt mật khẩu' },
  @{ id='disk';  name='Quét bề mặt và tốc độ ổ (chỉ đọc)' },
  @{ id='ram';   name='Test RAM trong Windows' },
  @{ id='gpu';   name='Test nóng card đồ hoạ' },
  @{ id='batlog';name='Đo pin thực tế (biểu đồ xả/sạc)' },
  @{ id='events';name='Lịch sử lỗi máy (màn xanh, sập nguồn, lỗi phần cứng)' },
  @{ id='diskw'; name='Tốc độ ghi và đọc thật của ổ (file tạm)' },
  @{ id='smartst';name='Ổ tự kiểm SMART (short self-test)' },
  @{ id='cpubench';name='Điểm hiệu năng CPU (đơn nhân, đa nhân)' }
)
# ---------------------------------------------------------------- go Telex trong o ghi chu (khong can bo go ngoai, chay ca trong USB boot)
try { if (-not ('TmnTelex' -as [type])) { Add-Type -TypeDefinition @'
using System;
using System.Text;
// Bo go Telex nho cho o ghi chu cua app (khong can phan mem ngoai). Convert(chuoi phim da go cua 1 tu) -> tu co dau.
public static class TmnTelex {
    const string V = "aăâeêioôơuưy";
    // bang dau: moi nguyen am goc -> [khong dau, sac, huyen, hoi, nga, nang]
    static readonly string[] T = {
        "aáàảãạ", "ăắằẳẵặ", "âấầẩẫậ", "eéèẻẽẹ", "êếềểễệ", "iíìỉĩị", "oóòỏõọ", "ôốồổỗộ", "ơớờởỡợ", "uúùủũụ", "ưứừửữự", "yýỳỷỹỵ" };
    static int Tone(char c) { c = char.ToLower(c); foreach (var row in T) { int i = row.IndexOf(c); if (i >= 0) return i; } return -1; }
    static char Base(char c) { bool up = char.IsUpper(c); char l = char.ToLower(c); foreach (var row in T) if (row.IndexOf(l) >= 0) return up ? char.ToUpper(row[0]) : row[0]; return c; }
    static bool IsV(char c) { return V.IndexOf(char.ToLower(Base(c))) >= 0; }
    static char WithTone(char c, int tone) { bool up = char.IsUpper(c); char b = char.ToLower(Base(c)); foreach (var row in T) if (row[0] == b) { char r = row[tone]; return up ? char.ToUpper(r) : r; } return c; }
    static char Up(char src, char r) { return char.IsUpper(src) ? char.ToUpper(r) : r; }

    // vi tri nguyen am nhan dau
    static int TonePos(StringBuilder s) {
        int st = -1, en = -1;
        for (int i = 0; i < s.Length; i++) { if (IsV(s[i])) { if (st < 0) st = i; en = i; } else if (st >= 0) break; }
        if (st < 0) return -1;
        string lw = s.ToString().ToLower();
        // qu, gi: u / i la phu am
        if (st > 0 && ((lw[st - 1] == 'q' && Base(lw[st]) == 'u') || (lw[st - 1] == 'g' && Base(lw[st]) == 'i')) && en > st) st++;
        // nguyen am co mu/rau uu tien (uo -> o)
        for (int i = en; i >= st; i--) { char b = char.ToLower(Base(s[i])); if (b == 'ơ' || b == 'ê' || b == 'â' || b == 'ă' || b == 'ô') return i; }
        for (int i = st; i <= en; i++) { char b = char.ToLower(Base(s[i])); if (b == 'ư') return (i < en && char.ToLower(Base(s[i + 1])) == 'ơ') ? i + 1 : i; }
        int n = en - st + 1;
        bool closed = en < s.Length - 1; // co phu am cuoi
        if (n == 1) return st;
        if (closed) return en;
        if (n == 2) return st;
        return st + 1;
    }
    public static string Convert(string raw) {
        var s = new StringBuilder();
        for (int k = 0; k < raw.Length; k++) {
            char c = raw[k]; char l = char.ToLower(c);
            int tone = "zsfrxj".IndexOf(l); // z = bo dau
            if (tone >= 0 && s.Length > 0) {
                int p = TonePos(s);
                if (p >= 0) {
                    int cur = Tone(s[p]);
                    if (tone == 0) { if (cur > 0) { s[p] = WithTone(s[p], 0); continue; } }
                    else if (cur == tone) { s[p] = WithTone(s[p], 0); s.Append(c); continue; } // go lap -> bo dau, giu chu
                    else { s[p] = WithTone(s[p], tone); continue; }
                }
            }
            if (s.Length > 0) {
                char prev = s[s.Length - 1]; char pb = char.ToLower(Base(prev)); int pt = Tone(prev); if (pt < 0) pt = 0;
                if (l == 'd' && pb == 'd' && prev != 'đ' && prev != 'Đ') { s[s.Length - 1] = Up(prev, 'đ'); continue; }
                if ((l == 'a' && pb == 'a') || (l == 'e' && pb == 'e') || (l == 'o' && pb == 'o')) { char r = l == 'a' ? 'â' : l == 'e' ? 'ê' : 'ô'; s[s.Length - 1] = WithTone(Up(prev, r), pt); continue; }
                if (l == 'w') {
                    int i = s.Length - 1;
                    // uo + w -> ươ
                    if (i >= 1 && char.ToLower(Base(s[i])) == 'o' && char.ToLower(Base(s[i - 1])) == 'u') { int t1 = Math.Max(0, Tone(s[i - 1])), t2 = Math.Max(0, Tone(s[i])); s[i - 1] = WithTone(Up(s[i - 1], 'ư'), t1); s[i] = WithTone(Up(s[i], 'ơ'), t2); continue; }
                    // tim nguyen am gan nhat de them rau/trang
                    for (int j = s.Length - 1; j >= 0 && j >= s.Length - 3; j--) {
                        char b = char.ToLower(Base(s[j])); int tt = Math.Max(0, Tone(s[j]));
                        if (b == 'a') { s[j] = WithTone(Up(s[j], 'ă'), tt); goto next; }
                        if (b == 'o') { s[j] = WithTone(Up(s[j], 'ơ'), tt); goto next; }
                        if (b == 'u') { s[j] = WithTone(Up(s[j], 'ư'), tt); goto next; }
                        if (IsV(s[j])) break;
                    }
                }
            }
            s.Append(c);
            next:;
        }
        return s.ToString();
    }
}

'@ -ErrorAction Stop } } catch { Write-AppLog "Telex: $($_.Exception.Message)" }
function Enable-Telex($tb, $vnBtn) {
  $tb.Tag = @{ vn = $vnBtn; raw = '' }
  $tb.Add_KeyPress({ param($s, $e) Telex-OnKey $s $e })
}
function Telex-OnKey($s, $e) {
    try {
      $st = $s.Tag; if (-not ('TmnTelex' -as [type]) -or -not $st.vn.Tag) { return }
      $ch = $e.KeyChar; $txt = $s.Text; $atEnd = ($s.SelectionStart -eq $txt.Length -and $s.SelectionLength -eq 0)
      $ws = $txt.LastIndexOfAny(" ,.;:/-()`t".ToCharArray()) + 1
      if ([char]::IsLetter($ch)) {
        if (-not $atEnd) { $st.raw = ''; return }
        if ($st.raw -eq '') { $st.raw = $txt.Substring($ws) }
        $st.raw += $ch; $s.Text = $txt.Substring(0, $ws) + $(if ($st.raw -cmatch '^[A-Z]{2,}$') { $st.raw } else { [TmnTelex]::Convert($st.raw) }); $s.SelectionStart = $s.Text.Length; $e.Handled = $true
      } elseif ($ch -eq [char]8 -and $atEnd -and $st.raw.Length -gt 0) {
        $st.raw = $st.raw.Substring(0, $st.raw.Length - 1); $s.Text = $txt.Substring(0, $ws) + $(if ($st.raw -cmatch '^[A-Z]{2,}$') { $st.raw } else { [TmnTelex]::Convert($st.raw) }); $s.SelectionStart = $s.Text.Length; $e.Handled = $true
      } else { $st.raw = '' }
    } catch {}
}
$SHORTNAME = @{ kb = 'Bàn phím'; screen = 'Màn hình, cảm ứng'; spk = 'Loa'; mic = 'Micro'; cam = 'Webcam'; touch = 'Touchpad, chuột'; usb = 'Cổng USB'; wifi = 'Wi‑Fi'; bt = 'Bluetooth'; charge = 'Sạc pin'
  stress = 'Test nóng CPU'; hdmi = 'Cổng HDMI'; jack = 'Jack tai nghe'; lan = 'Cổng LAN'; hinge = 'Bản lề, vỏ'; swell = 'Pin phồng'; biosPw = 'Mật khẩu BIOS'; disk = 'Quét bề mặt ổ'; ram = 'Test RAM'
  gpu = 'Test nóng card đồ hoạ'; batlog = 'Đo pin (xả/sạc)'; events = 'Lịch sử lỗi máy'; diskw = 'Tốc độ ghi/đọc ổ'; smartst = 'Ổ tự kiểm SMART'; cpubench = 'Điểm CPU' }
foreach ($t in $TESTS) { $t.full = $t.name; if ($SHORTNAME.ContainsKey($t.id)) { $t.name = $SHORTNAME[$t.id] } }
# bai app tu do va tu cham (co o ket qua, tinh diem); con lai la bai tu xem bang mat (khong ket qua, khong tinh)
$AUTOTEST = @('biosPw', 'kb', 'mic', 'wifi', 'charge', 'stress', 'gpu', 'disk', 'diskw', 'smartst', 'ram', 'cpubench', 'events', 'batlog')
function Is-AutoTest($id) { $AUTOTEST -contains $id }
function Ask-Result([string]$id) {
  if ($script:SkipAsk -eq $id) { $script:SkipAsk = $null; return }
  $t = T $id; if (-not $t) { return }
  $f = New-Object Windows.Forms.Form; $f.Text = $AppName; $f.FormBorderStyle = 'FixedDialog'; $f.MinimizeBox = $false; $f.MaximizeBox = $false; $f.StartPosition = 'CenterParent'; $f.TopMost = $true; $f.KeyPreview = $true
  $f.BackColor = $TH.bg; $f.ForeColor = $TH.fg; $f.Font = New-Object Drawing.Font('Segoe UI', 11)
  $q = New-Object Windows.Forms.Label; $q.Text = "$($t.name): kết quả?"; $q.AutoSize = $true; $q.Location = '18,16'; $q.Font = New-Object Drawing.Font('Segoe UI Semibold', 12)
  $mk = { param($txt, $col, $x, $res) $b = New-Object Windows.Forms.Button; $b.Text = $txt; $b.FlatStyle = 'Flat'; $b.BackColor = $col; $b.ForeColor = 'White'; $b.Font = New-Object Drawing.Font('Segoe UI Semibold', 12); $b.FlatAppearance.BorderSize = 2; $b.FlatAppearance.BorderColor = $(if ($script:STP -and $script:STP.light) { $script:STP.fg } else { [Drawing.Color]::White }); $b.Font = New-Object Drawing.Font('Segoe UI', 12, [Drawing.FontStyle]::Bold); $b.Size = New-Object Drawing.Size(150, 48); $b.Location = New-Object Drawing.Point($x, 60); $b.DialogResult = $res; $b }
  $bOk = & $mk 'Đạt (Enter)' ([Drawing.Color]::FromArgb(23, 150, 90)) 18 'Yes'; $bBad = & $mk 'Lỗi' ([Drawing.Color]::FromArgb(200, 50, 60)) 178 'No'; $bSkip = & $mk 'Bỏ qua (Esc)' ([Drawing.Color]::FromArgb(90, 100, 118)) 338 'Cancel'; $bSkip.Font = New-Object Drawing.Font('Segoe UI', 10)
  $f.Controls.AddRange(@($q, $bOk, $bBad, $bSkip)); $f.AcceptButton = $bOk; $f.CancelButton = $bSkip
  $w = [math]::Max(520, $q.PreferredWidth + 40); $f.ClientSize = New-Object Drawing.Size($w, 126)
  if ($out) { "uiMs=$($script:SW0.ElapsedMilliseconds)" | Set-Content (Join-Path $out 'timing.txt') }
if ($env:LPCHECK_ASKSHOT) { $f.StartPosition = 'Manual'; $f.Location = '0,0'; $f.Show(); [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 300; [Windows.Forms.Application]::DoEvents(); $bm = New-Object Drawing.Bitmap($f.Width, $f.Height); $f.DrawToBitmap($bm, (New-Object Drawing.Rectangle(0, 0, $f.Width, $f.Height))); $bm.Save((Join-Path $env:LPCHECK_ASKSHOT "ask-result.png")); $f.Close(); $f.Dispose(); [void](Ask-Note $t.name "$($script:Note[$id])"); return }
  $r = $(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)); $f.Dispose()
  if ($r -eq 'Yes') {
    # 03/12: man hinh - neu phan cam ung co tong o (>0) nhung to duoc 0 o (tho khong thuc test, chi bam qua), khong tinh Dat cho ca bai; de "Chua test" thay vi Dat sai.
    if ($id -eq 'screen' -and $script:TouchChecked -and $script:TouchChecked.total -gt 0 -and $script:TouchChecked.filled -eq 0) { Set-Test $id 'chua' $script:Note[$id] }
    else { Set-Test $id 'ok' $script:Note[$id] }
  }
  elseif ($r -eq 'No') { $nt = Ask-Note $t.name "$($script:Note[$id])"; if ($null -ne $nt) { $script:Note[$id] = $nt }; Set-Test $id 'bad' $script:Note[$id] }
}
# o ghi chu khi chon Loi: Enter luu, Esc bo qua ghi chu; go Telex (nut VN/EN); 3 nut chon nhanh
function Ask-Note([string]$title, [string]$pre) {
  $f = New-Object Windows.Forms.Form; $f.Text = "$AppName · ghi chú lỗi"; $f.FormBorderStyle = 'FixedDialog'; $f.MinimizeBox = $false; $f.MaximizeBox = $false; $f.StartPosition = 'CenterParent'; $f.TopMost = $true
  $f.BackColor = $TH.bg; $f.ForeColor = $TH.fg; $f.Font = New-Object Drawing.Font('Segoe UI', 11); $f.ClientSize = New-Object Drawing.Size(560, 150)
  $q = New-Object Windows.Forms.Label; $q.Text = "$title · ghi chú lỗi (không bắt buộc)"; $q.AutoSize = $true; $q.Location = '16,12'
  $tb = New-Object Windows.Forms.TextBox; $tb.Location = '16,42'; $tb.Size = New-Object Drawing.Size(460, 30); $tb.Text = $pre; $tb.BackColor = $TH.card; $tb.ForeColor = $TH.fg; $tb.BorderStyle = 'FixedSingle'
  $vn = New-Object Windows.Forms.Button; $vn.Text = 'VN'; $vn.Location = '484,41'; $vn.Size = New-Object Drawing.Size(60, 30); $vn.FlatStyle = 'Flat'; $vn.Tag = $true; $vn.BackColor = [Drawing.Color]::FromArgb(0, 110, 160); $vn.ForeColor = 'White'
  $vn.Add_Click({ $this.Tag = -not $this.Tag; $this.Text = $(if ($this.Tag) { 'VN' } else { 'EN' }); $this.BackColor = $(if ($this.Tag) { [Drawing.Color]::FromArgb(0, 110, 160) } else { [Drawing.Color]::FromArgb(90, 100, 118) }); $tb.Focus() }.GetNewClosure())
  Enable-Telex $tb $vn
  $x = 16; foreach ($qk in @('liệt', 'chập chờn', 'nứt vỡ')) { $b = New-Object Windows.Forms.Button; $b.Text = $qk; $b.FlatStyle = 'Flat'; $b.Font = New-Object Drawing.Font('Segoe UI', 9); $b.AutoSize = $true; $b.Location = New-Object Drawing.Point($x, 84); $b.Tag = $tb
    $b.Add_Click({ $t2 = $this.Tag; $t2.Text = ((@($t2.Text.Trim(), $this.Text) | Where-Object { $_ }) -join ', '); $t2.SelectionStart = $t2.Text.Length; $t2.Focus() }); $f.Controls.Add($b); $x += $b.PreferredSize.Width + 8 }
  $ok = New-Object Windows.Forms.Button; $ok.Text = 'Lưu (Enter)'; $ok.DialogResult = 'OK'; $ok.Location = '330,104'; $ok.Size = New-Object Drawing.Size(110, 34); $ok.FlatStyle = 'Flat'; $ok.BackColor = [Drawing.Color]::FromArgb(23, 150, 90); $ok.ForeColor = 'White'
  $cc = New-Object Windows.Forms.Button; $cc.Text = 'Bỏ qua (Esc)'; $cc.DialogResult = 'Cancel'; $cc.Location = '446,104'; $cc.Size = New-Object Drawing.Size(98, 34); $cc.FlatStyle = 'Flat'
  $f.Controls.AddRange(@($q, $tb, $vn, $ok, $cc)); $f.AcceptButton = $ok; $f.CancelButton = $cc
  $f.Add_Shown({ $tb.Focus(); $tb.SelectionStart = $tb.Text.Length }.GetNewClosure())
  if ($out) { "uiMs=$($script:SW0.ElapsedMilliseconds)" | Set-Content (Join-Path $out 'timing.txt') }
if ($env:LPCHECK_ASKSHOT) { $f.StartPosition = 'Manual'; $f.Location = '0,0'; $f.Show(); [Windows.Forms.Application]::DoEvents(); foreach ($ch in ('lieejt phims Q A').ToCharArray()) { $ev = New-Object Windows.Forms.KeyPressEventArgs($ch); Telex-OnKey $tb $ev; if (-not $ev.Handled) { $tb.Text += $ch; $tb.SelectionStart = $tb.Text.Length } }; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 300; [Windows.Forms.Application]::DoEvents(); $bm = New-Object Drawing.Bitmap($f.Width, $f.Height); $f.DrawToBitmap($bm, (New-Object Drawing.Rectangle(0, 0, $f.Width, $f.Height))); $bm.Save((Join-Path $env:LPCHECK_ASKSHOT "ask-note.png")); $f.Close(); $f.Dispose(); return $null }
  $r = $(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)); $txt = $tb.Text.Trim(); $f.Dispose()
  if ($r -eq 'OK') { return $txt } else { return $null }
}
$script:TT = New-Object Windows.Forms.ToolTip; $script:TT.AutoPopDelay = 15000; $script:TT.InitialDelay = 300
# ---------------------------------------------------------------- linh kien zin hay da thay (suy luan, khong khang dinh 100%)
function Get-CpuYear($cpu) {
  if ($cpu -match 'Core\(TM\) Ultra \d (\d)\d\d') { return @{ '1' = 2023; '2' = 2024 }[$matches[1]] }
  if ($cpu -match 'i[3579]-(\d{4,5})') { $n = $matches[1]; $g = if ($n.Length -eq 5) { [int]$n.Substring(0,2) } else { [int]$n.Substring(0,1) }
    $Y = @{ 2=2011; 3=2012; 4=2013; 5=2015; 6=2015; 7=2016; 8=2017; 9=2018; 10=2019; 11=2020; 12=2022; 13=2023; 14=2024 }; return $Y[$g] }
  if ($cpu -match 'Ryzen \d (\d)\d{3}') { return @{ '2'=2018; '3'=2019; '4'=2020; '5'=2021; '6'=2022; '7'=2023; '8'=2024 }[$matches[1]] }
  return $null
}
$OEM_SSD = 'MZVL|MZVLB|MZVLQ|MZ9L|MZNLN|MZNTY|PM9|PM98|SK ?hynix (PC|BC|HFS|HFM)|HFS\d|HFM\d|BC\d{3}|PC\d{3}|KBG|KXG|THNSN|KIOXIA (KBG|KXG|BG)|TOSHIBA (KBG|KXG|THN|XG)|Micron (2[0-9]{3}|MTFD)|MTFD|SDBPN|SDAPN|SDBQN|PC SN\d|WDC PC|INTEL SSDPEK|SSDPEM|LITEON|LITE-ON|CA\d-8D|CL1-|SSSTC|Lenovo|Union Memory|UMIS|RPFT|AM6|BIWIN|YMTC (PC|AM)|FORESEE'
$RETAIL_SSD = 'Samsung SSD (8[56]0|870|9[789]0)|980|990|970 EVO|Kingston|KINGSTON|WD Blue|WD_BLACK|WDS\d|CT\d+P|Crucial|Lexar|Netac|Hiksemi|HS-SSD|Colorful|KingSpec|Kingfast|ADATA|XPG|Transcend|TeamGroup|T-FORCE|Gigabyte|PNY|Silicon Power|Patriot|Apacer|Fanxiang|Walram|Verbatim|MSI M'
$BAT_OEM = 'SMP|Simplo|LGC|LG|SANYO|Panasonic|PANASONIC|SDI|Samsung|SONY|Sony|Celxpert|CPT|Dynapack|DYNAPACK|SWD|Sunwoda|SUNWODA|BYD|ATL|COSMX|Cosmx|Desay|DESAY|NVT|Hewlett|HP|Dell|DELL|Lenovo|LENOVO|ASUS|ASUSTeK|Acer|MSI|Apple|Microsoft|Getac|Toshiba|TOSHIBA|Fujitsu|Murata|Highpower'
$PANEL_MAKER = @{ LGD = 'LG Display'; AUO = 'AU Optronics'; BOE = 'BOE'; CMN = 'Innolux (Chimei)'; INX = 'Innolux'; SHP = 'Sharp'; SDC = 'Samsung Display'; SEC = 'Samsung'; IVO = 'InfoVision'; CSO = 'CSOT'; NCP = 'Nanjing CEC Panda'; LEN = 'Lenovo (mã riêng)'; APP = 'Apple'; CHI = 'Chunghwa'; HSD = 'HannStar'; TMX = 'Tianma'; BOEhf = 'BOE' }
# Danh sach man zin theo dong may: lib\panel-db.json {"regex model": ["LP140WF7","B140HAN04", "AUO403D"]}; shop bo sung dan, cap nhat online cung app
function Get-PanelDb { $f = Join-Path $LibDir 'panel-db.json'; if (Test-Path $f) { try { return (Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {} }; return $null }
function Get-SlotDb { if ($script:SlotDb) { return $script:SlotDb }; $f = Join-Path $LibDir 'slot-db.json'; if (Test-Path $f) { try { $script:SlotDb = (Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json); return $script:SlotDb } catch {} }; return $null }
function Find-Slot($d) { $db = Get-SlotDb; if (-not $db) { return $null }; $who = "$($d.maker) $($d.model) $($d.family) $($d.version)"; foreach ($m in $db.models) { try { if ($who -match $m.k) { return $m } } catch {} }; return $null }
function Add-OrigRows($d) {
  $G = 'Linh kiện zin hay đã thay (tham khảo, chưa xác minh)'
  $cy = Get-CpuYear $d.cpu
  # mainboard
  $bad = @(); $sn = "$($d.serial)"
  if (-not $sn -or $sn -match 'O\.?E\.?M|Default|To be filled|System Serial|^0+$|^1234|None|Not Specified') { $bad += "Serial BIOS trống/mặc định" }
  if ("$($d.uuid)" -match '^(F{8}-F{4}|0{8}-0{4}|03000200-0400-0500-0006-000700080009)') { $bad += 'UUID mặc định' }
  if (-not $d.model -or "$($d.model)" -match 'O\.?E\.?M|Default|To be filled|System Product') { $bad += 'Model BIOS trống' }
  $oa3 = $d.lic -and $d.lic.biosKey
  if ($cy -and $cy -ge 2013 -and -not $oa3 -and "$($d.maker)" -match 'Dell|HP|Hewlett|Lenovo|ASUS|Acer|MSI|Microsoft|Samsung|Toshiba|Dynabook|LG') { $bad += 'BIOS không có key Win' }
  if ($bad.Count) { & $add $G 'Mainboard' 'Nghi đã thay/sửa' 'warn' ($bad -join ' · ') } else { & $add $G 'Mainboard' 'Thông tin BIOS đầy đủ' 'ok' '' }
  # man hinh
  foreach ($p in (A $d.panels)) {
    if (-not $p.year) { continue }
    $pn = $PANEL_MAKER["$($p.maker)"]; if (-not $pn) { $pn = $p.maker }
    $n = "$pn $(if ($p.part) { ("$($p.part)" -replace '[^\x20-\x7E]+|\?', ' / ') } else { "$($p.maker)$($p.code)" }) · $($p.year)"; $st = 'ok'; $v = 'Có vẻ zin'
    $db = Get-PanelDb
    if ($db -and $db.models) {
      $who = "$($d.maker) $($d.model) $($d.family) $($d.version)"; $hay = "$($p.part) $($p.maker)$($p.code)"; $pnpId = "$($p.maker)$($p.code)"
      $hit = $null; foreach ($m in $db.models) { try { if ($who -match $m.k) { $hit = $m; break } } catch {} }
      if ($hit) {
        $okId = @($hit.id) -contains $pnpId
        $okP = @(@($hit.p) | Where-Object { $_ -and $(if ($_.Length -lt 6) { $hay -match "(^|[^A-Za-z0-9])$([regex]::Escape($_))([^A-Za-z0-9]|$)" } else { $hay.IndexOf($_, [StringComparison]::OrdinalIgnoreCase) -ge 0 }) }).Count -gt 0
        if ($okId -or $okP -or $hit.c -eq 'l') { }
        else { $st = 'warn'; $v = 'Nghi đã thay'; $n += ' · không khớp màn zin' }
        if ("$($d.maker)" -match 'Dell' -and $hay -match 'NV1[45]6?0?FHM-N') { $st = 'warn'; $v = 'Nghi đã thay'; $n += ' · mã màn bán lẻ' }
      }
    }
    if ($cy) { if ([int]$p.year -gt $cy + 2) { $st = 'warn'; $v = 'Nghi đã thay'; $n += " · màn mới hơn CPU" } elseif ([int]$p.year -lt $cy - 2) { $st = 'warn'; $v = 'Nghi đã thay'; $n += " · màn cũ hơn CPU" } }
    if ("$($p.name)" -match 'Generic|Default') { $st = 'warn'; $n += ' · EDID chung chung' }
    & $add $G "Màn hình $($p.maker) $($p.code)" $v $st $n; break
  }
  # pin
  foreach ($b in @()) { # sep 10/11: pin may cu thuong da thay / lam lai cell -> khong danh gia zin hay thay
    $n = "$($b.maker) $($b.name)".Trim(); $st = 'ok'; $v = 'Có vẻ zin'
    if ($b.maker -and $b.maker -notmatch $BAT_OEM) { $st = 'warn'; $v = 'Nghi pin thay'; $n += ' · hãng pin lạ' }
    if (-not $b.maker -or $b.maker -match '^(Unknown|Generic|OEM|NoName)$') { $st = 'warn'; $v = 'Nghi pin thay'; $n += ' · không tên hãng' }
    if ($b.design -and $b.full -gt $b.design * 1.05) { $st = 'warn'; $n += ' · báo dung lượng ảo' }
    if ($cy -and ((Get-Date).Year - $cy) -ge 3 -and $b.cycles -ge 0 -and $b.cycles -lt 30 -and $b.design -and $b.full -ge $b.design * 0.95) { $n += ' · pin mới thay' ; if ($st -eq 'ok') { $v = 'Đã thay pin mới' } }
    & $add $G 'Pin' $v $st $n
  }
  # o cung
  foreach ($k in (A $d.smart)) {
    $n = @(); $v = 'Có vẻ zin theo máy'; $st = 'ok'
    if ($k.name -match $RETAIL_SSD) { $v = 'Ổ đã nâng cấp/thay'; $st = 'info'; $n += 'ổ bán lẻ' }
    elseif ($k.name -match $OEM_SSD) { }
    if ($cy -and ((Get-Date).Year - $cy) -ge 2 -and $k.hours -ne $null -and $k.hours -lt 300) { $v = 'Ổ mới thay'; $st = 'info'; $n += "mới chạy $($k.hours) giờ" }
    & $add $G "Ổ $($k.name)" $v $st ($n -join ' · ')
  }
  # RAM
  $rams = A $d.ram
  if ($rams.Count -gt 1) { $mk = @($rams | ForEach-Object { "$($_.maker)|$($_.part)" } | Select-Object -Unique)
    if ($mk.Count -gt 1) { & $add $G 'RAM' 'Đã nâng cấp hoặc thay' 'info' 'các thanh khác hãng/mã' }
    else { & $add $G 'RAM' 'Các thanh cùng loại' 'ok' '' } }
  # ban phim, vo
  & $add $G 'Bàn phím, vỏ, bản lề' 'Xem bằng mắt' 'info' 'phím, ốc, tem đáy'
}

function Get-Rows($d) {
  $R = New-Object System.Collections.ArrayList
  $add = { param($g,$l,$v,$s,$n,$src) [void]$R.Add([pscustomobject]@{g=$g;l=$l;v="$v";s=$s;n="$n";src=$(if ($src) { "$src" } else { 'TMN' })}) }
  if ($d) {
    & $add 'Máy' 'Hãng / Model' $(if ("$($d.model)" -like "$($d.maker)*") { "$($d.model)" } else { "$($d.maker) $($d.model)" }) 'info' ''
    # chi kiem dinh dang voi hang da chac quy cach: Dell service tag = 7 ky tu chu/so. Hang khac chi bat trong / mac dinh
    $sn = "$($d.serial)".Trim(); $snBad = $(if (-not $sn) { 'serial trống' } elseif ($sn -match 'O\.?E\.?M|Default|To be filled|System Serial|Not Specified|^None$|^0+$|^1234567') { 'serial mặc định' } elseif ("$($d.maker)" -match '^Dell' -and $sn -notmatch '^[A-Z0-9]{7}$') { 'sai kiểu Dell' } else { '' })
    & $add 'Máy' 'Số serial' $(if ($sn) { $sn } else { '(trống)' }) $(if ($snBad) { 'warn' } else { 'info' }) $snBad
    if ($sn -and -not $snBad) { $wu = Get-WarrantyUrl "$($d.maker)" $sn; if ($wu) { & $add 'Máy' 'Bảo hành hãng' $(if ($wu.pre) { 'Bấm đúp: mở trang hãng (serial điền sẵn)' } else { 'Bấm đúp: mở trang hãng, serial đã chép sẵn để dán' }) 'info' 'theo nước mua; máy xách tay có thể không được bảo hành ở VN' 'Trang hãng' } }
    $cpuS = ("$($d.cpu)" -replace '\((R|TM|tm|r)\)', '' -replace '\bCPU\b', '' -replace '@.*$', '' -replace '\b(\d+(th|st|nd|rd) Gen|Processor)\b', '' -replace '\s+', ' ').Trim()
    $rc = $d.real; if ($rc -and $rc.cpuid) { $cpuS = ("$($rc.cpuid)" -replace '\((R|TM|tm|r)\)', '' -replace '\bCPU\b', '' -replace '@.*$', '' -replace '\b(\d+(th|st|nd|rd) Gen|Processor)\b', '' -replace '\s+', ' ').Trim() }
    & $add 'Cấu hình' 'CPU' "$cpuS · $(if ($rc -and $rc.cores) { "$($rc.cores)C/$($rc.threads)T" } else { "$($d.cores)C/$($d.threads)T" })" 'info' '' $(if ($rc -and $rc.cpuid) { 'CPUID (đọc thẳng từ CPU)' } else { 'TMN (Windows)' })
    $isVM = ((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Model -match 'Virtual Machine|VMware|VirtualBox|KVM|QEMU'); if ($rc -and @($rc.issues).Count -and -not $isVM) { & $add 'Máy' 'Cấu hình thật' 'Nghi fake cấu hình' 'bad' (@($rc.issues) -join ' · ') 'CPUID + SMBIOS' }
    # ---- RAM: gon, moi dong 1 y (chi tiet hang/ma thanh RAM o the Cau hinh chi tiet)
    $rams = @($d.ram | Where-Object { $_ }); $sl = Find-Slot $d
    $run = @($rams | ForEach-Object { [int]$_.mhz } | Where-Object { $_ -gt 0 } | Sort-Object | Select-Object -First 1)
    $onb = [math]::Round((@($rams | Where-Object { $_.onboard } | ForEach-Object { [double]$_.gb }) | Measure-Object -Sum).Sum, 1); $rem = [math]::Round((@($rams | Where-Object { -not $_.onboard } | ForEach-Object { [double]$_.gb }) | Measure-Object -Sum).Sum, 1)
    $free = [math]::Max(0, [int]$d.ramSlots - $rams.Count)
    $rn = @(); if ($free) { $rn += "trống $free khe" }
    $allOnb = (@($rams).Count -gt 2 -and -not @($rams | Where-Object { -not $_.onboard }).Count -and -not $free)   # 14/11 (Surface): RAM han nhieu chip -> gop 1 dong
    if ($allOnb) { & $add 'Cấu hình' 'RAM' "$($d.ramGB) GB $(@($rams)[0].type) hàn · không nâng cấp được" 'info' "$(@($rams)[0].maker) $(if (@($rams)[0].maxMhz) { @($rams)[0].maxMhz } else { @($rams)[0].mhz }) MHz" } else {
    & $add 'Cấu hình' 'RAM' "$($d.ramGB) GB $(@($rams)[0].type) · $($rams.Count)/$($d.ramSlots) khe" 'info' ($rn -join ' · ')
    & $add 'Cấu hình' '   Onboard / rời' "Onboard $onb GB · rời $rem GB" 'info' $(if ($onb -gt 0 -and $rem -eq 0 -and -not $free) { 'không nâng cấp được' } else { '' })
    $i = 0
    foreach ($m in $rams) { $i++
      $nn = if ($m.maxMhz -and $m.mhz -and [int]$m.mhz -lt [int]$m.maxMhz * 0.8) { 'chạy thấp hơn định mức' } else { '' }
      & $add 'Cấu hình' "   Khe $i" "$(if ($m.onboard) { 'Hàn ' })$($m.gb) GB $(if ($m.maxMhz) { $m.maxMhz } else { $m.mhz })$(if (-not $m.onboard -and "$($m.part)".Trim()) { ' · ' + "$($m.part)".Trim() })" 'info' $nn }
    for ($k = 1; $k -le $free; $k++) { & $add 'Cấu hình' "   Khe $($rams.Count + $k)" 'Trống' 'info' '' } }
    if ($run.Count) {
      $mx = @($rams | ForEach-Object { [int]$_.maxMhz } | Sort-Object -Descending | Select-Object -First 1)[0]
      $bn = @(); if ($rams.Count -eq 1 -and $free) { $bn += 'kênh đơn' }; if (@($rams | ForEach-Object { [double]$_.gb } | Select-Object -Unique).Count -gt 1) { $bn += 'lệch dung lượng' }
      & $add 'Cấu hình' '   Bus máy đang chạy' "$($run[0]) MHz" 'info' ($bn -join ' · ') }
    $pnl = @($d.panels | Where-Object { $_.internal -and $_.nres }) | Select-Object -First 1; if (-not $pnl) { $pnl = @($d.panels | Where-Object { $_.nres }) | Select-Object -First 1 }
    $scr = [Windows.Forms.Screen]::PrimaryScreen.Bounds; & $add 'Cấu hình' 'Màn hình' $(if ($pnl) { "$($pnl.nres)$(if ($pnl.inch) { ' · ' + $pnl.inch + ' inch' })" } else { "$($scr.Width) x $($scr.Height)" }) 'info' ''
    # ---- O cung: moi o 1 dong (suc khoe + chuan), ghi chu chi so chinh
    $GEN = @{ 1 = 'Gen1'; 2 = 'Gen2'; 3 = 'Gen3'; 4 = 'Gen4'; 5 = 'Gen5'; 6 = 'Gen6' }
    $linkTxt = { param($l)
      if ($l.bus -eq 'SATA' -or $l.bus -eq 'ATA') { 'SATA' }
      elseif ($l.bus -eq 'NVMe' -or $l.gen) { if ($l.gen) { $t = "NVMe $($GEN[[int]$l.gen]) x$($l.w)"; if ($l.maxGen -and [int]$l.gen -lt [int]$l.maxGen) { $t += " (ổ hỗ trợ $($GEN[[int]$l.maxGen]))" }; $t } else { 'NVMe' } }
      elseif ($l.bus -eq 'SATA' -or $l.bus -eq 'ATA') { 'SATA' } else { "$($l.bus)" } }
    $usedLinks = @()
    $smart = @($d.smart | Where-Object { $_ })
    if ($smart.Count) {
      foreach ($k in $smart) {
        $st = 'ok'; $n = @()
        if ($k.passed -eq $false) { $st = 'bad'; $n += 'SMART HỎNG' }
        $hh = Disk-Health $k; if ($null -ne $hh) { if ($hh -lt 50) { $st = 'bad' } elseif ($hh -lt 80 -and $st -eq 'ok') { $st = 'warn' } }
        if ($k.cdiStatus -eq 'Bad') { $st = 'bad' } elseif ($k.cdiStatus -eq 'Caution' -and $st -eq 'ok') { $st = 'warn' }
        if ($k.mediaErr -gt 0) { $n += "$($k.mediaErr) lỗi media"; $st = 'bad' }
        if ($k.critical -gt 0) { $n += 'cảnh báo nghiêm trọng'; $st = 'bad' }
        if ($k.pending -gt 0) { $n += "$($k.pending) sector chờ"; $st = 'bad' }
        if ($k.realloc -gt 0) { $n += "$($k.realloc) sector bad"; if ($k.realloc -gt 50) { $st = 'bad' } elseif ($st -eq 'ok') { $st = 'warn' } }
        if ($k.hours -gt 20000) { $n += "chạy $(([double]$k.hours).ToString('N0', [Globalization.CultureInfo]::GetCultureInfo('vi-VN'))) giờ"; if ($st -eq 'ok') { $st = 'warn' } }
        if ($k.temp -gt 65) { $n += "nóng $($k.temp)°C"; if ($st -eq 'ok') { $st = 'warn' } }
        if ($k.rotation -gt 0) { $n += 'HDD, nên lên SSD' }
        $l = @($d.links) | Where-Object { $_.model -and $k.name -and ($_.model -match [regex]::Escape(($k.name -split ' ')[-1]) -or $k.name -match [regex]::Escape(($_.model -split ' ')[-1])) } | Select-Object -First 1
        $std = if ($l) { $usedLinks += $l; & $linkTxt $l } elseif ($k.proto) { "$($k.proto)" } else { '' }
        $v = (@($(if ($null -ne $hh) { "$hh%" }), $std) | Where-Object { $_ }) -join ' · '
        $dn = ("$($k.name)" -replace '\b(NVMe|INTEL|SSD|\d+GB)\b', '' -replace '\s+', ' ').Trim()
        if ($st -ne 'bad') { $st = 'info'; $n = @() }   # sep 13/11: o cung chi ghi %, khong ghi canh bao (loi that nhu SMART hong van bao)
        & $add 'Ổ cứng' "$dn ($($k.gb) GB)" $v $st ($n -join ' · ') (Disk-Src $k)
      }
    } else {
      # B14.3 (15/11, Latitude 7420): khong co SMART thi tung o 1 dong, ghep voi dong PCIe cung model (truoc day NVMe hien 2 dong); bo USB / o ao (khong phai o trong may)
      foreach ($k in (A $d.disks)) { if ("$($k.bus)" -match 'USB|Virtual' -or "$($k.name)" -match 'Virtual Disk') { continue }
        $st = 'ok'; $n = @(); if ($k.health -and $k.health -ne 'Healthy') { $st = 'bad'; $n += "Windows báo không khoẻ" }; if ($null -ne $k.wear) { $n += "hao mòn $($k.wear)%" }; if ($k.hours) { $n += (([double]$k.hours).ToString('N0', [Globalization.CultureInfo]::GetCultureInfo('vi-VN')) + ' giờ') }
        $l = @($d.links) | Where-Object { $_.model -and $k.name -and ($usedLinks -notcontains $_) -and ($_.model -match [regex]::Escape(($k.name -split ' ')[-1]) -or $k.name -match [regex]::Escape(($_.model -split ' ')[-1]) -or $_.model -match [regex]::Escape(($k.name -split ' ')[0])) } | Select-Object -First 1
        $std = if ($l) { $usedLinks += $l; "$($k.media) · $(& $linkTxt $l)" } else { "$($k.media) $($k.bus)".Trim() }
        & $add 'Ổ cứng' "$($k.name) ($($k.gb) GB)" $std $st ($n -join ' · ') }
    }
    foreach ($l in (A $d.links)) { if ($usedLinks -notcontains $l -and "$($l.model)" -notmatch 'Virtual Disk' -and "$($l.bus)" -ne 'USB') { & $add 'Ổ cứng' "$($l.model) ($($l.gb) GB)" (& $linkTxt $l) 'info' '' } }
    $slot = Find-Slot $d
    if ($slot) {
      $m2 = @($slot.m2); $nvme = [math]::Max(@($d.links | Where-Object { "$($_.bus)" -match 'NVMe|RAID' }).Count, @($d.smart | Where-Object { "$($_.proto)" -match 'NVMe' }).Count)
      if ($m2.Count) { $fr = [math]::Max(0, $m2.Count - $nvme)
        & $add 'Ổ cứng' '   Khe ổ trên máy' "$($m2.Count) M.2$(if ($slot.bay25) { ' + 1 khay 2.5"' })" 'info' $(if ($fr) { "trống $fr M.2" } else { '' }) }
      elseif ($slot.bay25) { & $add 'Ổ cứng' '   Khe ổ trên máy' 'Khay 2.5"' 'info' '' }
    }
    foreach ($g in (A $d.gpu)) { $st = 'info'; $n = ''; if ($g.err -and -not ($script:InPE -and [int]$g.err -in 1, 3, 10, 18, 28, 31, 52)) { $st = 'bad'; $n = "Card báo lỗi ($($ERRCODE[[int]$g.err]))" }; & $add 'Cấu hình' 'Card đồ hoạ' "$(if ($g.label) { $g.label } else { $g.name })$(if ($g.vramGB -ge 1 -and "$($g.name)" -notmatch 'Basic Display') { " · $($g.vramGB) GB" })" $st $n }
    $bats = A $d.bat
    if (-not $bats.Count) { & $add 'Pin' 'Pin' $(if ($script:InPE) { 'Chưa đọc được trong USB boot' } else { 'Không thấy pin' }) 'info' $(if ($script:InPE) { 'xem lại trong Windows' } else { '' }) }
    foreach ($b in $bats) {
      if (-not $b.design) { & $add 'Pin' 'Pin' "$($b.maker) $($b.name)" 'info' ''; continue }
      $bD = $(if ($b.bivDesign) { $b.bivDesign } else { $b.design }); $bF = $(if ($b.bivFull) { $b.bivFull } else { $b.full }); $bSrc = $(if ($b.bivVer) { $b.bivVer } else { 'TMN (Windows)' })
      $h = [math]::Round($bF * 100 / $bD); $st = 'info'   # sep 13/11 09:04: o va pin chi ghi %, khong ghi canh bao
      $msg = ''
      $vn = [Globalization.CultureInfo]::GetCultureInfo('vi-VN')
      $hc = [math]::Min(100, [math]::Max(0, $h)); & $add 'Pin' 'Sức khoẻ pin' "Còn $hc% so với lúc mới · chai $(100 - $hc)% · Thực tế $(([double]$bF).ToString('N0', $vn)) · Thiết kế $(([double]$bD).ToString('N0', $vn)) mWh" $st $msg $bSrc
      & $add 'Pin' '   Dung lượng full' "$(([double]$bF).ToString('N0', $vn)) mWh" 'info' "lúc mới $(([double]$bD).ToString('N0', $vn)) mWh" $bSrc
      if ($d.batRem -gt 0) { & $add 'Pin' '   Dung lượng hiện tại' "$(([double]$d.batRem).ToString('N0', $vn)) mWh$(if ($null -ne $d.batNow) { " · $($d.batNow)%" })" 'info' $(if ($d.ac) { 'đang cắm sạc' } else { 'đang chạy pin' }) }
      elseif ($null -ne $d.batNow) { & $add 'Pin' '   Dung lượng hiện tại' "$($d.batNow)%" 'info' $(if ($d.ac) { 'đang cắm sạc' } else { 'đang chạy pin' }) }
      # uoc thoi gian dung: uu tien so Windows tinh theo lich su dung may, roi den tai hien tai, cuoi cung la muc van phong 8-12 W
      $fmtH = { param($x) ([double]$x).ToString('0.#', $vn) + ' giờ' }
      # uoc thoi gian dung: lay tu bai test pin (rut sac). Chua test thi chi ghi so Windows de tham khao.
      $bm = $script:BatMeas
      if ($bm -and $bm.w -gt 0.5) {
        $hF = $b.full / ($bm.w * 1000)
        & $add 'Pin' '   Ước thời gian dùng' "~$(& $fmtH $hF) khi sạc đầy" 'ok' "đo khi test pin: $(([double]$bm.w).ToString('0.#', $vn)) W trong $(([double]$bm.min).ToString('0.#', $vn)) phút$(if ($bm.rem -gt 0) { ' · còn ~' + (& $fmtH ($bm.rem / ($bm.w * 1000))) })" }
      else {
        $ref = @(); if ($d.batRunFull) { $ref += "Windows ước ~$(& $fmtH $d.batRunFull)" }
        & $add 'Pin' '   Ước thời gian dùng' 'Chưa test pin' 'info' ((@('rút sạc, chạy bài Đo pin hoặc Sạc, hao pin') + $ref) -join ' · ') }
      if ($b.bivCycles -gt 0 -and -not ($b.cycles -gt 0)) { $b.cycles = $b.bivCycles }
      if ($b.cycles -gt 0) { $c = $b.cycles; & $add 'Pin' '   Số lần sạc' "$c lần" 'info' '' } else { & $add 'Pin' '   Số lần sạc' 'Máy không báo' 'info' 'một số hãng không ghi' }
    }
    if ($d.lic) {
      $L = $d.lic
      if ($L.status -ne 1) { & $add 'Windows' 'Bản quyền' 'Chưa kích hoạt' 'warn' '' }
      elseif (($L.channel -match 'KMS' -or $L.kmsHost) -and -not $d.domain) { & $add 'Windows' 'Bản quyền' 'Kích hoạt kiểu KMS' 'bad' 'thường là crack' }
      elseif ($L.channel -match 'OEM') { & $add 'Windows' 'Bản quyền' 'OEM theo máy' 'ok' '' }
      else { & $add 'Windows' 'Bản quyền' 'Đã kích hoạt' 'ok' '' }
    }
    if ($script:InPE) { & $add 'Windows' 'Windows của máy' 'Không kiểm tra' 'info' 'USB boot' }
    elseif ($d.domain -or $d.aad -or $d.mdm) { & $add 'Windows' 'Máy công ty / bị quản lý' 'Có' 'bad' 'có thể bị khoá' } else { & $add 'Windows' 'Máy công ty / bị quản lý' 'Không' 'ok' '' }
    if ($d.bitlocker -eq 'On') { & $add 'Windows' 'BitLocker ổ C' 'Đang bật' 'warn' 'cần khoá khôi phục' }
    if ($d.computrace) { & $add 'Khoá máy' 'Computrace / Absolute' 'Có dấu hiệu' 'warn' 'hỏi nơi bán, không chắc 100%' }
    $errs = A $d.devErr
    $bl = $d.biosLock
    if ($bl -and $bl.src) {
      $on = @(); if ($bl.admin) { $on += 'mật khẩu quản trị (Setup)' }; if ($bl.power) { $on += 'mật khẩu khi bật máy' }; if ($bl.hdd) { $on += 'mật khẩu ổ cứng' }
      if ($on.Count) { & $add 'Khoá máy' 'Mật khẩu BIOS' "CÓ: $($on -join ', ')" 'bad' 'gỡ trước khi mua' }
      elseif ($null -ne $bl.admin -or $null -ne $bl.power) { & $add 'Khoá máy' 'Mật khẩu BIOS' 'Không đặt' 'ok' '' "BIOS ($($bl.src))" }
    } else { & $add 'Khoá máy' 'Mật khẩu BIOS' 'Không đọc được' 'info' 'kiểm tay trong BIOS' }
    if ($errs.Count -and $script:InPE) { & $add 'Thiết bị' 'Thiết bị chưa có driver (USB boot)' "$($errs.Count) thiết bị" 'info' 'bình thường trong USB boot' }
    elseif ($errs.Count) { & $add 'Thiết bị' 'Thiết bị lỗi (Device Manager)' "$($errs.Count) thiết bị" 'bad' (($errs | Select-Object -First 2 | ForEach-Object { "$($_.name)" }) -join '; ') } else { & $add 'Thiết bị' 'Thiết bị lỗi (Device Manager)' 'Không có' 'ok' '' }
    if ($d.cpuTempIdle) { $st = if ($d.cpuTempIdle -le 60) { 'ok' } else { 'warn' }; & $add 'Nhiệt độ' 'CPU lúc nghỉ' "$($d.cpuTempIdle)°C" $st $(if ($st -eq 'warn') { 'tản nhiệt kém' } else { '' }) }
  }
  if ($d -and $d.sw) {
    $sw = $d.sw; $apps = A $sw.apps; $paid = @($apps | Where-Object { $_.cat -eq 'paid' })
    & $add 'Bản quyền phần mềm' 'Phần mềm đã cài' "$($apps.Count) phần mềm" 'info' "$($paid.Count) cần bản quyền"
    $cr = A $sw.cracks
    if ($cr.Count) { & $add 'Bản quyền phần mềm' 'Dấu hiệu dùng crack' "$($cr.Count) dấu hiệu" 'bad' (($cr | Select-Object -First 2) -join ' · ') } else { & $add 'Bản quyền phần mềm' 'Dấu hiệu dùng crack' 'Không thấy' 'ok' '' }
    if ($sw.office) { $o = $sw.office
      if ($o.kms -or $o.kmsChannel) { & $add 'Bản quyền phần mềm' 'Microsoft Office' ("Kích hoạt kiểu KMS $($o.kms)").Trim() $(if ($d.domain) { 'info' } else { 'bad' }) 'thường là crack' }
      elseif ($o.licensed) { & $add 'Bản quyền phần mềm' 'Microsoft Office' 'Đã kích hoạt' 'ok' '' }
      elseif ($o.products) { & $add 'Bản quyền phần mềm' 'Microsoft Office' $o.products 'warn' 'xem Word > Tài khoản' }
      else { & $add 'Bản quyền phần mềm' 'Microsoft Office' 'Chưa kích hoạt' 'warn' '' } }
    foreach ($g in ($paid | Group-Object { $_.grp })) { if ($g.Name -match 'Office') { continue }; & $add 'Bản quyền phần mềm' $g.Name (($g.Group | ForEach-Object { $_.name }) -join ', ') 'warn' 'hỏi key' }
  }
  foreach ($kl in $script:KeyLog) { & $add 'Bản quyền phần mềm' 'Nhập key trên app' $kl 'ok' '' }
  if ($d) { Add-OrigRows $d }
  foreach ($t in @($TESTS | Where-Object { (Is-AutoTest $_.id) -or $script:TRes.Contains($_.id) })) { $x = $script:TRes[$t.id]; if ($x) { $v = switch ($x.s) { 'ok' { 'Đạt' } 'warn' { 'Lưu ý' } 'bad' { 'Lỗi' } 'chua' { 'Chưa test' } default { 'Không có' } }; & $add 'Test chức năng' $t.name $v $x.s $x.n $script:TSrc[$t.id] } else { & $add 'Test chức năng' $t.name 'Chưa test' 'info' '' } }
  # sep 10/11: muc Pin o tong quan chi giu do chai (chi tiet xem o man PIN)
  foreach ($x in @($R | Where-Object { $_.g -eq 'Pin' -and $_.l -notin 'Sức khoẻ pin', 'Pin' })) { [void]$R.Remove($x) }
  return $R
}

# ---------------------------------------------------------------- cau hinh chi tiet
function Get-Detail($d) {
  $R = New-Object System.Collections.ArrayList
  $add = { param($g,$l,$v) if ("$v".Trim() -ne '') { [void]$R.Add([pscustomobject]@{g=$g;l=$l;v="$v"}) } }
  if (-not $d) { return $R }
  & $add 'Hệ thống' 'Hãng' $d.maker; & $add 'Hệ thống' 'Model' $d.model; & $add 'Hệ thống' 'Dòng máy' $d.family; & $add 'Hệ thống' 'SKU' $d.sku; & $add 'Hệ thống' 'Serial' $d.serial
  if ($d.real) { & $add 'Hệ thống' 'CPU (CPUID)' "$($d.real.cpuid) · $($d.real.cores) nhân / $($d.real.threads) luồng · family/model/stepping $($d.real.fms)"; & $add 'Hệ thống' 'CPU (BIOS khai)' "$($d.real.smbCpu)$(if ($d.real.smbThreads) { " · $($d.real.smbCores) nhân / $($d.real.smbThreads) luồng" })"; if ($d.real.smbRamMB) { & $add 'Hệ thống' 'RAM (BIOS khai / máy thấy)' "$([math]::Round($d.real.smbRamMB / 1024)) GB / $([math]::Round($d.real.osRamMB / 1024, 1)) GB" } }
  & $add 'Hệ thống' 'BIOS' $(if ("$($d.model)" -match '^Surface' -or "$($d.sku)" -match '^Surface') { "$($d.bios)" } elseif ($d.biosDate) { "$($d.bios) ($($d.biosDate))" } else { "$($d.bios)" });   # B14.8: Surface bao ngay BIOS sai (Pro 6: 2015-08-11 du firmware 239.779.768 ngay 11/08/2023) -> chi hien so phien ban & $add 'Hệ thống' 'Chế độ khởi động' $d.bootMode; & $add 'Hệ thống' 'Secure Boot' $(if ($d.secureBoot) { 'Bật' } else { 'Tắt' })
  & $add 'Hệ thống' 'TPM' $(if ($d.tpm) { "TPM $($d.tpm)" } elseif (-not $script:InPE -and -not (Is-Admin)) { 'Cần mở app bằng quyền quản trị để đọc TPM' } else { 'Không thấy' })
  if ($d.board) { & $add 'Mainboard' 'Hãng' $d.board.maker; & $add 'Mainboard' 'Mã main' $d.board.product; & $add 'Mainboard' 'Phiên bản' $d.board.version; & $add 'Mainboard' 'Serial main' $d.board.serial }
  & $add 'CPU' 'Tên' $d.cpu; & $add 'CPU' 'Nhân / luồng' "$($d.cores) / $($d.threads)"; & $add 'CPU' 'Xung tối đa (Windows báo)' "$($d.cpuMHz) MHz"
  & $add 'CPU' 'Cache L2 / L3' "$($d.cpuL2) KB / $($d.cpuL3) KB"; & $add 'CPU' 'Socket' $d.socket; & $add 'CPU' 'Ảo hoá (VT-x/AMD-V)' $(if ($d.virt) { 'Bật' } else { 'Tắt' })
  & $add 'RAM' 'Tổng' "$($d.ramGB) GB"; & $add 'RAM' 'Số khe' "$((A $d.ram).Count) / $($d.ramSlots) đã dùng"; $slD = $null; try { $slD = Find-Slot $d } catch {}
  $mx = @(); if ($slD -and $slD.ramMax) { $mx += "$($slD.ramMax) (thông số hãng)" }
  if ($d.ramMaxGB) { if ([double]$d.ramMaxGB -lt [double]$d.ramGB) { $mx += "BIOS ghi $($d.ramMaxGB) GB, thấp hơn RAM đang chạy nên không chính xác" } elseif (-not $mx.Count) { $mx += "$($d.ramMaxGB) GB (BIOS ghi)" } else { $mx += "BIOS ghi $($d.ramMaxGB) GB" } }
  & $add 'RAM' 'Hỗ trợ tối đa' ($mx -join ' · ')
  foreach ($m in (A $d.ram)) { & $add 'RAM' $m.slot "$($m.gb) GB $($m.type) $($m.mhz) MHz (tối đa $($m.maxMhz)) · $($m.maker) $($m.part)" }
  foreach ($g in (A $d.gpu)) { & $add 'Card đồ hoạ' $g.name "VRAM $($g.vramGB) GB · driver $($g.driver) ($($g.driverDate)) · $($g.res)" }
  foreach ($p in (A $d.panels)) { & $add 'Màn hình' "$($p.maker) $($p.code)" "$($p.name) · mã tấm nền $($p.part) · ~$($p.inch) inch · sản xuất tuần $($p.week)/$($p.year)" }
  foreach ($k in (A $d.smart)) { & $add 'Ổ cứng' $k.name "$($k.gb) GB · $($k.proto) $($k.iface) · FW $($k.fw) · S/N $($k.serial)"; & $add 'Ổ cứng' '   Sức khoẻ' "$($k.health)% · SMART $(if ($k.passed -eq $false) { 'HỎNG' } else { 'đạt' }) · $($k.hours) giờ · $($k.cycles) lần bật · đã ghi $($k.tbw) TB · $($k.temp)°C" }
  if (-not (A $d.smart).Count) { foreach ($k in (A $d.disks)) { & $add 'Ổ cứng' $k.name "$($k.gb) GB · $($k.media) $($k.bus) · $($k.health) · $($k.hours) giờ" } }
  foreach ($v in (A $d.volumes)) { & $add 'Ổ cứng' "Phân vùng $($v.letter):" "$($v.gb) GB, trống $($v.freeGB) GB ($($v.fs))" }
  $vn2 = [Globalization.CultureInfo]::GetCultureInfo('vi-VN')
  foreach ($b in (A $d.bat)) { & $add 'Pin' 'Pin' "$($b.maker) $($b.name) $($b.chem) S/N $($b.serial)"; & $add 'Pin' 'Dung lượng' "$(([double]$b.full).ToString('N0', $vn2)) / $(([double]$b.design).ToString('N0', $vn2)) mWh"; & $add 'Pin' 'Số lần sạc' $b.cycles }
  & $add 'Pin' 'Mức pin hiện tại' $(if ($null -ne $d.batNow) { "$($d.batNow)%$(if ($d.batRem -gt 0) { ' · ' + ([double]$d.batRem).ToString('N0', $vn2) + ' mWh' }) · $(if ($d.ac) { 'cắm sạc' } else { 'chạy pin' })" })
  if ($d.batRunFull) { & $add 'Pin' 'Windows ước thời gian dùng' "$(([double]$d.batRunFull).ToString('0.#', $vn2)) giờ khi sạc đầy$(if ($d.batRunDesign) { ' (pin mới ' + ([double]$d.batRunDesign).ToString('0.#', $vn2) + ' giờ)' })" }
  foreach ($s in (A $d.sound)) { & $add 'Âm thanh' 'Thiết bị' $s }
  foreach ($n in (A $d.nics)) { & $add 'Mạng' $n.name "MAC $($n.mac) · $($n.speed) · $($n.status)" }
  & $add 'Mạng' 'Chuẩn Wi‑Fi hỗ trợ' $d.wifiRadio
  & $add 'Thiết bị khác' 'Webcam' ((A $d.cam) -join ', '); & $add 'Thiết bị khác' 'Bluetooth' ((A $d.bt) -join ', ')
  & $add 'Thiết bị khác' 'Vân tay / nhận diện' ((A $d.finger) -join ', '); & $add 'Thiết bị khác' 'Màn cảm ứng' $(if ($d.touch) { 'Có' } else { 'Không' }); & $add 'Thiết bị khác' 'Chuột / touchpad' ((A $d.pointing) -join ', ')
  & $add 'Windows' 'Hệ điều hành' "$($d.os) $($d.osArch) ($($d.build))"; & $add 'Windows' 'Ngày cài' $d.osInstalled
  if ($d.lic) { & $add 'Windows' 'Kênh bản quyền' $d.lic.channel; & $add 'Windows' 'Key trong BIOS' $d.lic.biosKey }
  foreach ($s in (A $d.sensors)) { $u = switch ($s.type) { 'Temperature' { '°C' } 'Fan' { ' vòng/phút' } 'Power' { ' W' } 'Voltage' { ' V' } 'Clock' { ' MHz' } }; & $add 'Cảm biến' "$($s.hw) · $($s.name)" "$($s.value)$u" }
  return $R
}

# ---------------------------------------------------------------- giao dien chinh
$RED = [Drawing.Color]::FromArgb(227, 6, 19)   # do kieu A #E30613
$form = New-Object Windows.Forms.Form
$form.Text = "$AppName $Version$(if ($Edition -eq 'shop') { ' (bản định giá)' }) - Kiểm tra laptop cũ, cài driver"; $form.Size = New-Object Drawing.Size(1040, 740); $form.StartPosition = 'CenterScreen'
$form.Font = New-Object Drawing.Font('Segoe UI', 9); $form.BackColor = [Drawing.Color]::White

$top = New-Object Windows.Forms.Panel; $top.Dock = 'Top'; $top.Height = 86; $top.BackColor = $RED
$title = New-Object Windows.Forms.Label; $title.Text = $AppName.ToUpper(); $title.ForeColor = 'White'; $title.Font = New-Object Drawing.Font('Segoe UI', 18, [Drawing.FontStyle]::Bold); $title.AutoSize = $true; $title.Location = '16,8'
$sub = New-Object Windows.Forms.Label; $sub.Text = 'Kiểm tra laptop cũ, cài driver · miễn phí'; $sub.ForeColor = 'White'; $sub.AutoSize = $true; $sub.Location = '18,50'
$top.Controls.AddRange(@($title, $sub))

function Btn($t, $w) { $b = New-Object Windows.Forms.Button; $b.Text = $t; $b.AutoSize = $true; $b.AutoSizeMode = 'GrowAndShrink'; $b.MinimumSize = New-Object Drawing.Size(([math]::Min($w, 96)), 30); $b.Padding = '6,0,6,0'; $b.Height = 30; $b.FlatStyle = 'Flat'; $b.Margin = '0,0,8,6'; return $b }
$bar = New-Object Windows.Forms.FlowLayoutPanel; $bar.Dock = 'Top'; $bar.AutoSize = $true; $bar.AutoSizeMode = 'GrowAndShrink'; $bar.WrapContents = $true; $bar.MinimumSize = New-Object Drawing.Size(0, 50); $bar.Padding = '10,8,10,2'
$bScan = Btn 'QUÉT MÁY' 130; $bScan.BackColor = $RED; $bScan.ForeColor = 'White'
$bSave = Btn 'Lưu phiếu kết quả' 170; $bCopy = Btn 'Sao chép mã' 130
if ($Edition -eq 'shop') {
  $bCopy.Text = 'Gửi shop định giá'; $bCopy.Width = 170
  $bar.Controls.AddRange(@($bScan, $bSave, $bCopy))
} else { $bar.Controls.AddRange(@($bScan, $bSave)) }

$status = New-Object Windows.Forms.Label; $status.Dock = 'Bottom'; $status.Height = 30; $status.AutoEllipsis = $true; $status.Padding = '12,4,0,0'; $status.ForeColor = 'DimGray'; $status.Text = 'Bấm QUÉT MÁY để bắt đầu, sau đó sang thẻ "Test chức năng".'

$tabs = New-Object Windows.Forms.TabControl; $tabs.Dock = 'Fill'
$tp1 = New-Object Windows.Forms.TabPage('Tổng quan'); $tp2 = New-Object Windows.Forms.TabPage('Cấu hình'); $tp3 = New-Object Windows.Forms.TabPage('Test chức năng')
$tp4 = New-Object Windows.Forms.TabPage('Driver'); $tp5 = New-Object Windows.Forms.TabPage('Phần mềm'); $tp6 = New-Object Windows.Forms.TabPage('Test sâu')
$tabs.TabPages.AddRange(@($tp1, $tp2, $tp3, $tp6, $tp5, $tp4))

$script:LVs = @(); $script:LVHdr = @{}
$script:GRPFONT = New-Object Drawing.Font('Segoe UI Semibold', 9.5)
function NewLV($cols) {
  $lv = New-Object Windows.Forms.ListView; $lv.Dock = 'Fill'; $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.ShowGroups = $false; $lv.HeaderStyle = 'None'
  foreach ($c in $cols) { [void]$lv.Columns.Add($c[0], $c[1]) }
  # hang tieu de cot tu ve (tieu de cua Windows khong doi mau duoc o giao dien Toi)
  $hdr = New-Object LPCanvas; $hdr.Dock = 'Top'; $hdr.Height = 28; $hdr.Tag = $lv
  $hdr.Add_Paint({ param($s, $e)
    $l = $s.Tag; $g = $e.Graphics; $g.TextRenderingHint = 'ClearTypeGridFit'
    $g.FillRectangle((New-Object Drawing.SolidBrush($TH.side)), 0, 0, $s.Width, $s.Height)
    $g.DrawLine((New-Object Drawing.Pen($TH.line)), 0, ($s.Height - 1), $s.Width, ($s.Height - 1))
    $sf = New-Object Drawing.StringFormat; $sf.LineAlignment = 'Center'; $sf.Trimming = 'EllipsisCharacter'; $sf.FormatFlags = 'NoWrap'
    $x = 0; if ($l.CheckBoxes) { $x = 0 }
    $f = New-Object Drawing.Font('Segoe UI Semibold', 9); $br = New-Object Drawing.SolidBrush($TH.navText)
    foreach ($c in $l.Columns) { $g.DrawString("$($c.Text)", $f, $br, (New-Object Drawing.RectangleF(($x + 7), 0, [math]::Max(1, $c.Width - 10), $s.Height)), $sf); $x += $c.Width }
  })
  $lv.Add_ColumnWidthChanged({ param($s, $e) foreach ($h in $s.Parent.Controls) { if ($h.Tag -eq $s) { $h.Invalidate() } } })
  $lv.Add_ParentChanged({ param($s, $e) if ($s.Parent) { $h = $script:LVHdr[$s.GetHashCode()]; if ($h -and $h.Parent -ne $s.Parent) { $s.Parent.Controls.Add($h); $h.BringToFront(); $s.BringToFront() } } })
  # khong cho tick vao dong tieu de nhom
  $lv.Add_ItemCheck({ param($s, $e) if ("$($s.Items[$e.Index].Tag)" -eq '__grp') { $e.NewValue = $e.CurrentValue } })
  $script:LVHdr[$lv.GetHashCode()] = $hdr
  $script:LVs += $lv
  return $lv
}
# o tick tu ve: 0 = chua tick, 1 = da tick, 2 = trong (dong tieu de nhom khong co o tick)
function Enable-GroupDraw($lv) {
  if ($lv.OwnerDraw) { return }
  $lv.OwnerDraw = $true
  $lv.Add_DrawColumnHeader({ param($s, $e) $e.DrawDefault = $true })
  $lv.Add_DrawItem({ param($s, $e)
    if ("$($e.Item.Tag)" -ne '__grp') { $e.DrawDefault = $true; return }
    $e.DrawDefault = $false
    $r = $e.Bounds; $e.Graphics.FillRectangle((New-Object Drawing.SolidBrush($e.Item.BackColor)), $r)
    $inm = $(if (Get-Command Get-TmnIconName -ErrorAction Ignore) { Get-TmnIconName $e.Item.Text }); $ix = 6; if ($inm) { Draw-TmnIcon $e.Graphics $inm ($r.X + 6) ($r.Y + [int](($r.Height - 16) / 2)) 16 $e.Item.ForeColor; $ix = 28 } else { $e.Graphics.FillRectangle((New-Object Drawing.SolidBrush($e.Item.ForeColor)), ($r.X + 9), ($r.Y + [int]($r.Height / 2) - 4), 8, 8); $ix = 26 }
    $tr = New-Object Drawing.Rectangle(($r.X + $ix), $r.Y, [math]::Max(1, $r.Width - $ix - 2), $r.Height)
    [Windows.Forms.TextRenderer]::DrawText($e.Graphics, $e.Item.Text, $e.Item.Font, $tr, $e.Item.ForeColor, [Windows.Forms.TextFormatFlags]'VerticalCenter, Left, SingleLine, EndEllipsis, NoPrefix') })
  $lv.Add_DrawSubItem({ param($s, $e) $e.DrawDefault = ("$($e.Item.Tag)" -ne '__grp') })
}
function Set-CheckImages($lv) {
  if ($lv.StateImageList) { return }
  $il = New-Object Windows.Forms.ImageList; $il.ImageSize = New-Object Drawing.Size(16, 16); $il.ColorDepth = 'Depth32Bit'
  foreach ($st in 'UncheckedNormal', 'CheckedNormal', '') {
    $bm = New-Object Drawing.Bitmap(16, 16); $g = [Drawing.Graphics]::FromImage($bm); $g.Clear([Drawing.Color]::Transparent)
    if ($st) { [Windows.Forms.CheckBoxRenderer]::DrawCheckBox($g, (New-Object Drawing.Point(1, 1)), [Windows.Forms.VisualStyles.CheckBoxState]$st) }
    $g.Dispose(); $il.Images.Add($bm) }
  $lv.StateImageList = $il
}
# doi nhom cua Windows (chu xanh dam, khong doi mau duoc) thanh dong tieu de tu to mau
function Flatten-Groups($lv) {
  if (-not $lv.Groups.Count) { return }
  $plan = @(); foreach ($g in $lv.Groups) { $plan += ,@($g.Header, @($g.Items | ForEach-Object { $_ })) }
  $loose = @($lv.Items | Where-Object { -not $_.Group })
  $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear()
  foreach ($p in $plan) { if (-not @($p[1]).Count) { continue }
    $h = New-Object Windows.Forms.ListViewItem(("$($p[0])".ToUpper())); $h.Tag = '__grp'; $h.Font = $script:GRPFONT; $h.ForeColor = $(if ($TH -and $TH.cyan) { $TH.cyan } else { [Drawing.Color]::FromArgb(0,200,255) }); $h.BackColor = $(if ($TH -and $TH.bg) { $TH.bg } else { [Drawing.Color]::FromArgb(11,16,24) })
    [void]$lv.Items.Add($h)
    foreach ($i in @($p[1])) { $i.Group = $null; if ($i.ListView) { $i = $i.Clone() }; [void]$lv.Items.Add($i) } }
  # B15 phan 2: muc da nam trong 1 danh sach thi them ban sao (truoc bao "Cannot add or insert the item ... in more than one place")
  foreach ($i in $loose) { $i.Group = $null; if ($i.ListView) { $i = $i.Clone() }; [void]$lv.Items.Add($i) }
  $lv.EndUpdate()
  try { Enable-GroupDraw $lv; $lv.Invalidate() } catch { Write-AppLog "GroupDraw: $($_.Exception.Message)" }
}
$lv1 = NewLV @(@('Mục', 240), @('Kết quả', 300), @('Đánh giá', 90), @('Ghi chú', 360)); $tp1.Controls.Add($lv1)
$lv1.Add_Resize({ try { $cw = $this.ClientSize.Width; $a = [math]::Max(170, [int]($cw * 0.24)); $b = [math]::Max(200, [int]($cw * 0.30)); $this.Columns[0].Width = $a; $this.Columns[1].Width = $b; $rw = [math]::Max(90, [Windows.Forms.TextRenderer]::MeasureText('Đánh giá', $this.Font).Width + 24); $this.Columns[2].Width = $rw; $this.Columns[3].Width = [math]::Max(200, $cw - $a - $b - $rw - 4) } catch {} })
$lv2 = NewLV @(@('Thông tin', 300), @('Giá trị', 680)); $tp2.Controls.Add($lv2)
$lv5 = NewLV @(@('Phần mềm', 380), @('Phiên bản', 120), @('Nhà phát hành', 220), @('Ngày cài', 90), @('Bản quyền', 170)); $tp5.Controls.Add($lv5)
$swNote = New-Object Windows.Forms.Label; $swNote.Dock = 'Bottom'; $swNote.Height = 46; $swNote.Padding = '10,4,10,0'; $swNote.ForeColor = 'DimGray'; $swNote.Text = "Nhập key: App không lưu key và không gửi key đi đâu. Phiếu kết quả chỉ ghi `"đã kích hoạt`" kèm 5 ký tự cuối của key.`nCần bản quyền Windows, Office, diệt virus chính hãng có hoá đơn, giá tốt: liên hệ shop qua Zalo."; $tp5.Controls.Add($swNote)
$lv5.CheckBoxes = $true
$swBar = New-Object Windows.Forms.FlowLayoutPanel; $swBar.Dock = 'Bottom'; $swBar.Height = 46; $swBar.Padding = '8,6,8,0'
$bUn = Btn 'Gỡ phần mềm đã tick' 190; $bUn.BackColor = $RED; $bUn.ForeColor = 'White'; $bApps = Btn 'Mở Cài đặt > Ứng dụng' 200
$swBar.Controls.AddRange(@($bUn, $bApps)); $tp5.Controls.Add($swBar)
# --- cai phan mem mien phi (sep 12/11: 12:10 tick san hay dung; 12:37 logo, it chu; 12:50 "o nho gon + ben duoi list cuon kieu Programs trong Control Panel").
# Danh sach lib\phan-mem.json (cap nhat online duoc), logo lib\logo\<id>.png (nguon: lib\logo\NGUON-LOGO.txt). Nguon cai: winget, chinh hang. App khong chua file cai.
$swI = New-Object Windows.Forms.Panel; $swI.Dock = 'Fill'; $swI.Padding = '14,8,14,4'
$swTop = New-Object Windows.Forms.FlowLayoutPanel; $swTop.Dock = 'Top'; $swTop.Height = 48; $swTop.WrapContents = $false
$bSwInst = Btn 'Cài' 150; $bSwInst.BackColor = $RED; $bSwInst.ForeColor = 'White'
$swQ = New-Object Windows.Forms.TextBox; $swQ.Width = 240; $swQ.Margin = '18,9,4,0'
$bSwFind = Btn 'Tìm thêm trên kho' 160
$bSwHave = Btn 'Phần mềm đã cài' 160
$swTop.Controls.AddRange(@($bSwInst, $swQ, $bSwFind, $bSwHave))
$swG = New-Object Windows.Forms.FlowLayoutPanel; $swG.Dock = 'Top'; $swG.Height = 92; $swG.WrapContents = $false; $swG.AutoScroll = $true
$swS = New-Object Windows.Forms.Label; $swS.Dock = 'Bottom'; $swS.Height = 26; $swS.Tag = 'mut'
$swImg = New-Object Windows.Forms.ImageList; $swImg.ImageSize = New-Object Drawing.Size(20, 20); $swImg.ColorDepth = 'Depth32Bit'
$swV = New-Object Windows.Forms.ListView; $swV.Dock = 'Fill'; $swV.View = 'Details'; $swV.CheckBoxes = $true; $swV.FullRowSelect = $true; $swV.SmallImageList = $swImg; $swV.HeaderStyle = 'Nonclickable'; $swV.BorderStyle = 'FixedSingle'
[void]$swV.Columns.Add('Phần mềm khác', 360); [void]$swV.Columns.Add('Loại', 180)
$swI.Controls.Add($swV); $swI.Controls.Add($swS); $swI.Controls.Add($swG); $swI.Controls.Add($swTop)
$tp5.Controls.Add($swI); $swI.BringToFront()
$lv5.Visible = $false; foreach ($c0 in @($tp5.Controls)) { if ($c0 -ne $swI -and $c0 -ne $lv5) { $c0.Visible = $false; $script:SwHideCtl += , $c0 } }
$script:SwItems = @(); $script:SwSearched = @(); $script:SwTiles = @(); $script:SwD = @{}; $script:SwN = 0; $script:SwLogo = @{}
# B15: logo doc vao bo nho, khong giu khoa tep (truoc day khoa lib\logo\*.png -> cap nhat luc app dang mo bi robocopy 11)
function Sw-Logo($m) { $k = "$($m.id)"; if (-not $script:SwLogo.ContainsKey($k)) { $lp = Join-Path $LibDir "logo\$k.png"; $script:SwLogo[$k] = $(if (Test-Path $lp) { try { [Drawing.Image]::FromStream((New-Object IO.MemoryStream(, [IO.File]::ReadAllBytes($lp)))) } catch { $null } } else { $null }) }
  if ($script:SwLogo[$k]) { return $script:SwLogo[$k] }
  $bm = New-Object Drawing.Bitmap(64, 64); $g = [Drawing.Graphics]::FromImage($bm); $g.SmoothingMode = 'AntiAlias'; $g.FillEllipse((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(96, 125, 139))), 2, 2, 60, 60); $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'; $g.DrawString("$($m.ten)".Substring(0, 1).ToUpper(), (New-Object Drawing.Font('Segoe UI Semibold', 26)), [Drawing.Brushes]::White, (New-Object Drawing.RectangleF(0, 0, 64, 64)), $sf); $g.Dispose(); $script:SwLogo[$k] = $bm; $bm }
# 02/12 sep: phan mem da cai tren may thi khong tick san nua (doc Uninstall registry, khop ten theo id winget)
# 02/12 sua: boc try/catch toan ham - loi gi cung tra ve rong (khong danh dau mon nao la da cai), KHONG duoc de loi
# lam gay vong lap tao tile o Load-SwList (truoc day lam tab Phan mem trong het tren may Dell thu nghiem)
$script:SwDaCai = $null
function Tmn-LayPhanMemDaCai {
  if ($null -ne $script:SwDaCai) { return ,$script:SwDaCai }
  $da = New-Object 'System.Collections.Generic.HashSet[string]'
  try {
    $ten = @()
    foreach ($hv in 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall', 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall') {
      try { $ten += @(Get-ItemProperty "$hv\*" -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } | Select-Object -ExpandProperty DisplayName) } catch {}
    }
    $map = @{
      'Google.Chrome' = 'Google Chrome'; 'VNGCorp.Zalo' = '^Zalo'; 'UniKey.UniKey' = 'UniKey'; '7zip.7zip' = '^7-Zip'
      'VideoLAN.VLC' = 'VLC media player'; 'Foxit.FoxitReader' = 'Foxit.*Reader'; 'DucFabulous.UltraViewer' = 'UltraViewer'
      'CocCoc.CocCoc' = 'Cốc Cốc|Coc Coc'; 'TheDocumentFoundation.LibreOffice' = 'LibreOffice'; 'Kingsoft.WPSOffice' = 'WPS Office'
      'Mozilla.Firefox' = 'Mozilla Firefox'; 'Notepad++.Notepad++' = 'Notepad\+\+'; 'TeamViewer.TeamViewer' = 'TeamViewer'
      'AnyDesk.AnyDesk' = 'AnyDesk'; 'Telegram.TelegramDesktop' = 'Telegram Desktop'; 'Rakuten.Viber' = '^Viber'
      'Zoom.Zoom' = 'Zoom(?! Rooms)'; 'Google.GoogleDrive' = 'Google Drive'; 'Adobe.Acrobat.Reader.64-bit' = 'Adobe Acrobat.*Reader'
      'CodecGuide.K-LiteCodecPack.Standard' = 'K-Lite Codec'; 'Daum.PotPlayer' = 'PotPlayer'; 'qBittorrent.qBittorrent' = 'qBittorrent'
      'OBSProject.OBSStudio' = 'OBS Studio'; 'CPUID.CPU-Z' = '^CPU-Z'; 'CrystalDewWorld.CrystalDiskInfo' = 'CrystalDiskInfo'
      'CPUID.HWMonitor' = '^HWMonitor'; 'Tuyenvm.OpenKey' = '^OpenKey'; 'Oracle.JavaRuntimeEnvironment' = 'Java \d+ Update|^Java SE'
      'Microsoft.VCRedist.2015+.x64' = 'Visual C\+\+ 20(15|17|19|22)'; 'Microsoft.DotNet.DesktopRuntime.8' = 'Windows Desktop Runtime - 8'
    }
    foreach ($id in $map.Keys) { if ($ten -match $map[$id]) { [void]$da.Add($id) } }
  } catch { $da = New-Object 'System.Collections.Generic.HashSet[string]' }
  $script:SwDaCai = $da; return ,$da
}
function Tmn-DaCaiCo($id) { try { return (Tmn-LayPhanMemDaCai).Contains("$id") } catch { return $false } }
function Sw-Count { $n = @($script:SwTiles | Where-Object { $script:SwD[$_.Name].on }).Count + @($swV.Items | Where-Object { $_.Checked }).Count; $bSwInst.Text = $(if ($n) { "Cài ($n)" } else { 'Cài' }); $n }
function New-SwTile($m) {
  $p = New-Object Windows.Forms.Panel; $p.Size = New-Object Drawing.Size(96, 82); $p.Margin = '0,0,8,0'; $p.Cursor = 'Hand'
  $script:SwN++; $p.Name = "swt$($script:SwN)"; $daCai0 = Tmn-DaCaiCo "$($m.id)"
  $script:SwD[$p.Name] = @{ m = $m; on = ([bool]$m.tick -and -not $daCai0); st = $(if ($daCai0) { 'Đã cài ✓' } else { '' }) }
  $p.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $tg = $script:SwD[$s.Name]; $m = $tg.m
    $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'; $sf.Trimming = 'EllipsisCharacter'; $sf.FormatFlags = 'NoWrap'
    if ($TH -and $TH.card) { $g.FillRectangle((New-Object Drawing.SolidBrush($TH.card)), 1, 1, ($s.Width - 3), ($s.Height - 3)) }; $bc = $(if ($tg.on) { [Drawing.Color]::FromArgb(227, 6, 19) } elseif ($TH -and $TH.line) { $TH.line } else { [Drawing.Color]::FromArgb(210, 216, 226) }); $g.DrawRectangle((New-Object Drawing.Pen($bc, $(if ($tg.on) { 2 } else { 1 }))), 1, 1, ($s.Width - 3), ($s.Height - 3))
    $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage((Sw-Logo $m), [int](($s.Width - 32) / 2), 10, 32, 32)
    $g.DrawString($(if ($tg.st) { $tg.st } else { "$($m.ten)" }), (New-Object Drawing.Font('Segoe UI', 9)), (New-Object Drawing.SolidBrush($(if ($tg.st -like '*✓*') { [Drawing.Color]::FromArgb(23, 131, 74) } elseif ($tg.st -like 'Lỗi*') { [Drawing.Color]::FromArgb(200, 40, 40) } elseif ($TH -and $TH.fg) { $TH.fg } else { [Drawing.Color]::FromArgb(23, 32, 51) }))), (New-Object Drawing.RectangleF(2, 50, ($s.Width - 4), 22)), $sf)
    if ($tg.on) { $g.FillEllipse((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(227, 6, 19))), ($s.Width - 20), 4, 15, 15); $g.DrawString('✓', (New-Object Drawing.Font('Segoe UI', 7, [Drawing.FontStyle]::Bold)), [Drawing.Brushes]::White, (New-Object Drawing.RectangleF(($s.Width - 20), 4, 15, 15)), $sf) } })
  try { $script:TT.SetToolTip($p, "$($m.ten) · $($m.loai)") } catch {}
  $p.Add_Click({ $d0 = $script:SwD[$this.Name]; $d0.on = -not $d0.on; $this.Invalidate(); [void](Sw-Count) }); $p }
function Fill-SwList { $q = $swQ.Text.Trim(); $swV.BeginUpdate(); $keep = @{}; foreach ($it in $swV.Items) { $keep["$($it.Tag.id)"] = $it.Checked }; $swV.Items.Clear()
  foreach ($m in ($script:SwItems | Where-Object { $_.nhom -ne 'hay' } | Sort-Object ten)) { if ($q -and "$($m.ten) $($m.loai)" -notlike "*$q*") { continue }
    if (-not $swImg.Images.ContainsKey("$($m.id)")) { $swImg.Images.Add("$($m.id)", (Sw-Logo $m)) }
    $daCai1 = Tmn-DaCaiCo "$($m.id)"
    $it = New-Object Windows.Forms.ListViewItem("$($m.ten)"); $it.ImageKey = "$($m.id)"; [void]$it.SubItems.Add("$(if ($daCai1) { "$($m.loai) · đã cài" } else { $m.loai })"); $it.Tag = $m; $it.Checked = (-not $daCai1) -and [bool]$keep["$($m.id)"]; if ($daCai1) { $it.ForeColor = [Drawing.Color]::FromArgb(23, 131, 74) }; [void]$swV.Items.Add($it) }
  $swV.EndUpdate(); [void](Sw-Count) }
function Load-SwList { $swG.Controls.Clear(); $script:SwItems = @(); $script:SwTiles = @()
  try { $js = Get-Content (Join-Path $LibDir 'phan-mem.json') -Raw -Encoding UTF8 | ConvertFrom-Json; foreach ($m in $js.muc) { if ($m.cho_duyet -and $env:TMN_SW_PREVIEW -ne '1') { continue }; $script:SwItems += $m; if ($m.nhom -eq 'hay') { $tl = New-SwTile $m; $script:SwTiles += $tl; $swG.Controls.Add($tl) } } } catch { $swS.Text = "Không đọc được danh sách phần mềm (lib\phan-mem.json) (mã lỗi $('0x{0:X8}' -f $_.Exception.HResult))" }
  if (-not $script:SwItems.Count) { $swS.Text = 'Danh sách phần mềm trống.' }; Fill-SwList }
function Get-Winget { $wg = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source; if (-not $wg) { try { Add-AppxPackage -RegisterByFamilyName -MainPackage Microsoft.DesktopAppInstaller_8wekyb3d8bbwe -ErrorAction Stop; Start-Sleep 2; $wg = (Get-Command winget.exe -ErrorAction SilentlyContinue).Source } catch {} }; if (-not $wg) { $wg = @(Get-ChildItem "$env:ProgramFiles\WindowsApps\Microsoft.DesktopAppInstaller_*\winget.exe" -ErrorAction SilentlyContinue | Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName)[0] }; $wg }
Load-SwList
$swQ.Add_TextChanged({ Fill-SwList }); $swV.Add_ItemChecked({ [void](Sw-Count) })
if (-not $script:InPE -and (Test-Path (Join-Path $Root 'tools\kho-tich-hop.ps1'))) { try { . (Join-Path $Root 'tools\kho-tich-hop.ps1') } catch { Write-AppLog "kho: $($_.Exception.Message)" } }
$swV.Add_MouseClick({ param($s, $e) $h = $swV.HitTest($e.Location); if ($h.Item -and $h.Location -ne 'StateImage') { $h.Item.Checked = -not $h.Item.Checked } })
$bSwHave.Add_Click({ $show = -not $lv5.Visible; $lv5.Visible = $show; foreach ($c0 in $script:SwHideCtl) { $c0.Visible = $show }; $swI.Visible = -not $show; if ($show) { $lv5.BringToFront(); $bSwBack.Visible = $true } })
$bSwBack = Btn '◂ Cài phần mềm' 150; $bSwBack.Visible = $false; $bSwBack.Dock = 'Top'; $tp5.Controls.Add($bSwBack); $bSwBack.Add_Click({ $lv5.Visible = $false; foreach ($c0 in $script:SwHideCtl) { $c0.Visible = $false }; $swI.Visible = $true; $this.Visible = $false })
$bSwInst.Add_Click({
  if ($script:InPE) { $swS.Text = 'Cài phần mềm chạy trên Windows đã cài (không chạy trong USB boot).'; return }
  $job = @(); foreach ($tl in $script:SwTiles) { if ($script:SwD[$tl.Name].on) { $job += @{ m = $script:SwD[$tl.Name].m; tile = $tl; it = $null } } }; foreach ($it in $swV.Items) { if ($it.Checked) { $job += @{ m = $it.Tag; tile = $null; it = $it } } }
  if (-not $job.Count) { $swS.Text = 'Chưa chọn phần mềm nào.'; return }
  if (-not [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable()) { $swS.Text = 'Chưa có mạng. Nối mạng rồi bấm lại.'; return }
  $wg = Get-Winget; if (-not $wg) { Write-AppLog 'cai phan mem: chua co winget -> tu tai App Installer tu Microsoft' }
  $ok = 0; $bad = 0; $done = @(); $n = 0
  # mot lan hoi quyen UAC cho ca dot (13/11): app chay quyen thuong thi mo 1 tien trinh quyen admin nhan tung ma goi qua thu muc tam; app da la admin thi cai thang nhu cu
  $script:SwH = $null; if (-not (Is-Admin) -or -not $wg) { try { $hd = Join-Path $env:TEMP ('tmn-sw-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); New-Item -ItemType Directory -Force $hd | Out-Null; $hs = Join-Path $LibDir 'cai-phan-mem.ps1'
      $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$hs`" -hd `"$hd`" -wg `"$wg`""
      if (Is-Admin) { Start-Process powershell.exe -WindowStyle Hidden -ArgumentList $arg -ErrorAction Stop | Out-Null } else { Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $arg -ErrorAction Stop | Out-Null }
      $script:SwH = $hd; Write-AppLog 'cai phan mem: da hoi quyen 1 lan cho ca dot' } catch { $script:SwH = 'no'; Write-AppLog "cai phan mem: khong duoc cap quyen ($($_.Exception.Message))" } }  foreach ($jb in $job) { $m = $jb.m; $n++; $swS.Text = "Đang cài $($m.ten) ($n/$($job.Count))"; if ($jb.it) { $jb.it.SubItems[1].Text = 'Đang cài…' }; if ($jb.tile) { $script:SwD[$jb.tile.Name].st = 'Đang cài…'; $jb.tile.Invalidate() }; $form.Refresh()
    if ($script:SwH -eq 'no') { $res = 'Lỗi (mã 1223)' }
    elseif ($script:SwH) { $rq = Join-Path $script:SwH ('{0:000}.req' -f $n); Set-Content $rq $m.id -Encoding ASCII; $rs = $rq -replace '\.req$', '.res'
      $t0 = Get-Date; while (-not (Test-Path $rs) -and ((Get-Date) - $t0).TotalMinutes -lt 25) { $bc = "$(Get-Content (Join-Path $script:SwH 'buoc.txt') -ErrorAction SilentlyContinue)".Trim(); $sec = [int]((Get-Date) - $t0).TotalSeconds; $swS.Text = $(switch ($bc) { 'winget-tai' { "Đang tải trình cài phần mềm của Microsoft (App Installer) · $sec giây" } 'winget-dangky' { "Đang cài trình cài phần mềm của Microsoft · $sec giây" } default { "Đang cài $($m.ten) ($n/$($job.Count)) · $sec giây" } }); [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 300 }
      $cd = $(if (Test-Path $rs) { "$(Get-Content $rs -Raw)".Trim() } else { 'timeout' }); $res = $(if ($cd -eq 'nowinget') { 'Lỗi: chưa tải được trình cài' } elseif ($cd -eq 'timeout') { 'Lỗi: quá 15 phút' } elseif ($cd -eq '0' -or $cd -eq '-1978335189') { 'Đã cài ✓' } else { "Lỗi (mã $cd)" }) }
    else {
    $p = Start-Process $wg -ArgumentList "install --id $($m.id) -e --silent --source winget --accept-package-agreements --accept-source-agreements --disable-interactivity" -PassThru -WindowStyle Hidden
    $t0 = Get-Date; while (-not $p.HasExited -and ((Get-Date) - $t0).TotalMinutes -lt 15) { $swS.Text = "Đang cài $($m.ten) ($n/$($job.Count)) · $([int]((Get-Date) - $t0).TotalSeconds) giây"; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 300 }
    $res = $(if (-not $p.HasExited) { try { $p.Kill() } catch {}; 'Lỗi: quá 15 phút' } elseif ($p.ExitCode -eq 0 -or $p.ExitCode -eq -1978335189) { 'Đã cài ✓' } else { "Lỗi (mã $($p.ExitCode))" })
    }
    if ($res -like '*✓*') { $ok++; $done += $m.id } else { $bad++ }
    if ($jb.it) { $jb.it.SubItems[1].Text = $res; $jb.it.Checked = $false; $jb.it.ForeColor = $(if ($res -like '*✓*') { [Drawing.Color]::FromArgb(23, 131, 74) } else { [Drawing.Color]::FromArgb(200, 40, 40) }) }
    if ($jb.tile) { $script:SwD[$jb.tile.Name].st = $res; $script:SwD[$jb.tile.Name].on = $false; $jb.tile.Invalidate() }
    Write-AppLog "cai phan mem $($m.id): $res" }
  if ($script:SwH -and $script:SwH -ne 'no') { try { New-Item -ItemType File -Force (Join-Path $script:SwH 'stop') | Out-Null } catch {} }
  [void](Sw-Count); $swS.Text = "Đã cài $ok/$($job.Count)." + $(if ($bad) { " $bad mục lỗi. Kiểm tra mạng rồi bấm Cài lại." } else { '' }); Queue-SwMsg $done
})
$bSwFind.Add_Click({
  $q = $swQ.Text.Trim(); if ($q.Length -lt 2) { $swS.Text = 'Gõ tên phần mềm vào ô bên cạnh.'; return }
  $wg = Get-Winget; if (-not $wg) { $swS.Text = 'Windows chưa có winget, chưa tìm được. Bấm lại sau khi có mạng.'; return }
  $kw = ($q -replace '\S+@\S+', '' -replace '\b\d{8,}\b', '' -replace '[A-Za-z]:\\\S*', '' -replace '(?i)\b[A-Z0-9]{5}(-[A-Z0-9]{5}){4}\b', '').Trim(); if ($kw.Length -gt 40) { $kw = $kw.Substring(0, 40) }
  if ($kw -and $script:SwSearched.Count -lt 10) { $script:SwSearched += $kw }
  $swS.Text = "Đang tìm ""$q"" trên kho…"; $form.Refresh(); $o = @(& $wg search $q --source winget --accept-source-agreements 2>$null)
  $rows = @($o | Where-Object { $_ -match '^\S.*\s{2,}\S+\.\S+\s{2,}\S' } | Select-Object -Skip 1 -First 6); $nAdd = 0
  foreach ($ln in $rows) { $cols = $ln -split '\s{2,}'; if ($cols.Count -ge 2 -and -not ($script:SwItems | Where-Object { $_.id -eq $cols[1] })) { $script:SwItems += [pscustomobject]@{ id = $cols[1]; ten = "$($cols[0])"; loai = "kho winget · $($cols[1])"; nhom = 'khac'; tick = $false }; $nAdd++ } }
  $swQ.Text = ''; Fill-SwList; $swS.Text = $(if ($nAdd) { "Đã thêm $nAdd kết quả vào danh sách (cột Loại ghi mã gói). Xem đúng hãng rồi tick." } else { "Không thấy ""$q"" trên kho winget." })
})# hoc tu khach (chi khi o gui du lieu con tick; CHUA bat gui): ma muc da cai qua app + tu khoa tim chua co trong danh sach. Khong quet phan mem tren may khach.
$SwShareEnabled = $false
function Queue-SwMsg($ids) { try { if (-not $SwShareEnabled -or (Get-IniVal 'share_logs') -ne '1' -or (-not @($ids).Count -and -not $script:SwSearched.Count)) { return }
    $idf = Join-Path $script:LogDir 'id.txt'; if (-not (Test-Path $idf)) { return }
    $msg = [ordered]@{ e = 'sw'; id = "$((Get-Content $idf -Raw))".Trim(); d = (Get-Date -Format 'yyyy-MM-dd'); v = $Version; m = $(if ($script:InPE) { 'usb' } else { 'win' }); installed = @($ids); searched = @($script:SwSearched) }
    $q = Join-Path $script:LogDir 'log-hang-cho.txt'; Add-Content $q ($msg | ConvertTo-Json -Compress) -Encoding UTF8; $script:SwSearched = @() } catch {} }
$bApps.Add_Click({ Start-Process 'ms-settings:appsfeatures' })
# --- don cong cu crack (co xac nhan, sao luu file hosts)
$bCrack = Btn 'Dọn công cụ crack' 170; $swBar.Controls.Add($bCrack)
$bCrack.Add_Click({
  $svc = @(Get-Service | Where-Object { $_.Name -match 'KMSELDI|KMSpico|AutoKMS|KMS_VL|AAct|kmsauto' -or $_.DisplayName -match 'KMSpico|KMSAuto|AutoKMS' })
  $tsk = @(Get-ScheduledTask -ErrorAction SilentlyContinue | Where-Object { $_.TaskName -match 'AutoPico|KMSAuto|AutoKMS|KMS_VL|KMS ?Activation|Activation_?Renewal|AAct|GenP|SECOH' })
  $fil = @("$env:windir\KMSAutoS","$env:ProgramData\KMSAutoS","$env:ProgramData\KMSAuto","$env:ProgramFiles\KMSpico","${env:ProgramFiles(x86)}\KMSpico","$env:windir\SECOH-QAD.exe","$env:windir\SECOH-QAD.dll","$env:windir\System32\SppExtComObjHook.dll","$env:windir\AAct_Tools","$env:ProgramData\AAct") | Where-Object { Test-Path $_ }
  $mp = Get-MpPreference; $exc = @(@($mp.ExclusionPath) + @($mp.ExclusionProcess) | Where-Object { $_ -match 'KMS|Pico|AAct|crack|GenP|SECOH|activator|patch' })
  $hostsF = "$env:windir\System32\drivers\etc\hosts"; $pat = '(0\.0\.0\.0|127\.0\.0\.1)\s+\S*(adobe|autodesk|corel|idm|internetdownloadmanager|tonec|lmlicensing|genuine|activation|licensing\.mp\.microsoft)'
  $hl = @(Get-Content $hostsF -ErrorAction SilentlyContinue | Where-Object { $_ -notmatch '^\s*#' -and $_ -match $pat })
  $tot = $svc.Count + $tsk.Count + $fil.Count + $exc.Count + $hl.Count
  if (-not $tot) { Msg 'Không thấy công cụ crack nào để dọn.'; return }
  $w = "Sẽ xoá:`n- $($svc.Count) dịch vụ, $($tsk.Count) lịch chạy, $($fil.Count) file/thư mục crack`n- $($exc.Count) ngoại lệ Defender`n- $($hl.Count) dòng chặn bản quyền trong file hosts (có sao lưu)`n`nPhần mềm đang dùng bản crack có thể không mở được nữa. Tiếp tục?"
  if ([TmnBox]::Show($w, $AppName, 'YesNo', 'Warning') -ne 'Yes') { return }
  $script:CLog = New-Object System.Collections.ArrayList
  foreach ($s in $svc) { S { Stop-Service $s.Name -Force; sc.exe delete $s.Name | Out-Null; [void]$script:CLog.Add("Dịch vụ: $($s.Name)") } }
  foreach ($t in $tsk) { S { Unregister-ScheduledTask -TaskName $t.TaskName -TaskPath $t.TaskPath -Confirm:$false; [void]$script:CLog.Add("Lịch chạy: $($t.TaskName)") } }
  foreach ($f in $fil) { S { Remove-Item -LiteralPath $f -Recurse -Force; [void]$script:CLog.Add("File: $f") } }
  foreach ($e in $exc) { S { Remove-MpPreference -ExclusionPath $e; Remove-MpPreference -ExclusionProcess $e; [void]$script:CLog.Add("Ngoại lệ Defender: $e") } }
  if ($hl.Count) { S { Copy-Item $hostsF "$hostsF.laptopplus-backup-$(Get-Date -Format yyyyMMddHHmm)" -Force; (Get-Content $hostsF | Where-Object { -not ($_ -notmatch '^\s*#' -and $_ -match $pat) }) | Set-Content $hostsF -Encoding ASCII; [void]$script:CLog.Add("hosts: bỏ $($hl.Count) dòng (đã sao lưu)") } }
  if ([TmnBox]::Show("Xoá luôn cấu hình kích hoạt KMS lậu?`nWindows/Office đang kích hoạt KMS sẽ chuyển thành CHƯA KÍCH HOẠT, cần nhập key bản quyền thật.", $AppName, 'YesNo', 'Question') -eq 'Yes') {
    S { cscript //nologo "$env:windir\System32\slmgr.vbs" /ckms | Out-Null; [void]$script:CLog.Add('Windows: xoá máy chủ KMS') }
    $ospp = @("$env:ProgramFiles\Microsoft Office\Office16\ospp.vbs", "${env:ProgramFiles(x86)}\Microsoft Office\Office16\ospp.vbs") | Where-Object { Test-Path $_ } | Select-Object -First 1
    if ($ospp) { S { cscript //nologo "$ospp" /remhst | Out-Null; [void]$script:CLog.Add('Office: xoá máy chủ KMS') } }
  }
  if ($script:Data) { S { $script:Data.sw = Get-SoftwareAudit; $script:Data.lic = $script:Data.lic }; Refresh-All }
  Msg ("Đã dọn:`n" + ($script:CLog -join "`n") + "`n`nNên khởi động lại máy. Cần key bản quyền chính hãng: liên hệ shop qua Zalo.")
})
$bUn.Add_Click({
  $sel = @($lv5.CheckedItems | ForEach-Object { $_.Text } | Where-Object { $script:UN -and $script:UN.ContainsKey($_) })
  if (-not $sel.Count) { Msg 'Tick chọn phần mềm cần gỡ trong danh sách trước.'; return }
  $sys = @($sel | Where-Object { $_ -match 'Intel|Realtek|NVIDIA|AMD |Synaptics|Elan|Driver|Visual C\+\+|\.NET|Runtime|WebView' })
  $w = "Sẽ gỡ $($sel.Count) phần mềm:`n- " + ($sel -join "`n- ")
  if ($sys.Count) { $w += "`n`nCHÚ Ý: có driver hoặc thành phần hệ thống ($($sys -join ', ')). Gỡ có thể làm mất âm thanh, Wi-Fi, touchpad hoặc làm phần mềm khác lỗi." }
  $w += "`n`nNên lưu dữ liệu trước. Tiếp tục?"
  if ([TmnBox]::Show($w, $AppName, 'YesNo', 'Warning') -ne 'Yes') { return }
  $done = @(); $fail = @()
  foreach ($n in $sel) {
    $u = $script:UN[$n]; $status.Text = "Đang gỡ: $n ..."; $form.Refresh()
    try {
      if ($u.id -match '^\{[0-9A-Fa-f-]{36}\}$' -and $u.un -match 'msiexec') { $p = Start-Process msiexec.exe -ArgumentList "/x $($u.id) /qb /norestart" -Wait -PassThru }
      elseif ($u.q) { $p = Start-Process cmd.exe -ArgumentList "/c `"$($u.q)`"" -Wait -PassThru -WindowStyle Hidden }
      elseif ($u.un) { $p = Start-Process cmd.exe -ArgumentList "/c `"$($u.un)`"" -Wait -PassThru -WindowStyle Hidden }
      else { throw 'no uninstaller' }
      if ($p.ExitCode -in 0, 1605, 3010) { $done += $n } else { $fail += "$n (mã $($p.ExitCode))" }
    } catch { $fail += "$n (không có trình gỡ)" }
  }
  if ($script:Data) { S { $script:Data.sw = Get-SoftwareAudit }; Refresh-All }
  Msg ("Đã gỡ: $($done.Count)" + $(if ($fail.Count) { "`nKhông gỡ được: " + ($fail -join '; ') + "`nThử gỡ trong Cài đặt > Ứng dụng." } else { '' }) + $(if (@($done | Where-Object { $_ -match 'Intel|Realtek|NVIDIA|AMD|Driver' }).Count) { "`nNên khởi động lại máy." } else { '' }))
})

# ---------------------------------------------------------------- nhap key ban quyen da mua (KHONG luu key, KHONG gui key di dau)
function Find-Ospp { @("$env:ProgramFiles\Microsoft Office\Office16\ospp.vbs", "${env:ProgramFiles(x86)}\Microsoft Office\Office16\ospp.vbs", "$env:ProgramFiles\Microsoft Office\Office15\ospp.vbs", "${env:ProgramFiles(x86)}\Microsoft Office\Office15\ospp.vbs") | Where-Object { Test-Path $_ } | Select-Object -First 1 }
$SLERR = [ordered]@{
  'C004F050' = 'Key không hợp lệ hoặc không đúng phiên bản (ví dụ key Pro mà máy đang Home).'
  'C004F069' = 'Key không đúng phiên bản Windows đang cài.'
  'C004E016' = 'Key sai phiên bản.'
  'C004C003' = 'Key bị Microsoft chặn (key lậu hoặc đã bị thu hồi).'
  'C004C008' = 'Key đã dùng hết lượt kích hoạt. Liên hệ nơi bán key.'
  'C004C020' = 'Key MAK đã hết lượt kích hoạt.'
  'C004C060' = 'Key không còn dùng được.'
  'C004F074' = 'Không liên lạc được máy chủ kích hoạt. Key KMS/volume chỉ dùng trong mạng doanh nghiệp.'
  '8007232B' = 'Đây là key volume (KMS) của doanh nghiệp, không dùng cho máy cá nhân.'
  '80072EE7' = 'Không có Internet. Nối mạng rồi bấm lại.'
  '8007007B' = 'Key chưa được nhận (có thể là key KMS). Kiểm tra lại loại key.'
  'C004F035' = 'Máy không có bản quyền OEM gốc phù hợp với key này.'
}
function Explain-SL($txt) { foreach ($k in $SLERR.Keys) { if ("$txt" -match $k) { return "$($SLERR[$k]) (mã 0x$k)" } }; return "$txt" }
function Get-CimErr($ex) {
  $c = ''; try { $v = $ex.ErrorData.CimInstanceProperties['error_Code'].Value; if ($v -ne $null) { $c = '{0:X8}' -f [uint32]$v } } catch {}
  if (-not $c) { $c = '{0:X8}' -f $ex.HResult }
  return "$c $($ex.Message)"
}
function Tail5($k) { if ("$k".Length -ge 5) { return "...$("$k".Substring("$k".Length - 5))" } else { return '' } }
function Activate-Windows($key) {
  $svc = Get-CimInstance SoftwareLicensingService
  try { Invoke-CimMethod -InputObject $svc -MethodName InstallProductKey -Arguments @{ ProductKey = $key } -ErrorAction Stop | Out-Null } catch { return @($false, "Không nạp được key: $(Explain-SL (Get-CimErr $_.Exception))") }
  try { Invoke-CimMethod -InputObject $svc -MethodName RefreshLicenseStatus -ErrorAction SilentlyContinue | Out-Null } catch {}
  $p = Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" | Select-Object -First 1
  if (-not $p) { return @($false, 'Đã nạp key nhưng không thấy bản Windows tương ứng.') }
  try { Invoke-CimMethod -InputObject $p -MethodName Activate -ErrorAction Stop | Out-Null } catch { return @($false, "Đã nạp key nhưng chưa kích hoạt được: $(Explain-SL (Get-CimErr $_.Exception))") }
  $p = Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" | Select-Object -First 1
  if ($p.LicenseStatus -eq 1) { return @($true, "Đã kích hoạt $($p.Name) (key $(Tail5 $key)).", (Tail5 $key)) } else { return @($false, "Chưa kích hoạt, trạng thái $($p.LicenseStatus).") }
}
function Activate-Office($key) {
  $o = Find-Ospp; if (-not $o) { return @($false, 'Không tìm thấy công cụ kích hoạt của Office (ospp.vbs). Office bản Microsoft 365 hoặc bản mua kèm tài khoản thì kích hoạt bằng đăng nhập: chọn mục "Microsoft 365 / Office theo tài khoản".') }
  $r1 = (cscript //nologo "$o" "/inpkey:$key") -join "`n"
  if ($r1 -match 'ERROR CODE:\s*0x([0-9A-F]+)') { return @($false, "Không nạp được key: $(Explain-SL $matches[1]) Nếu là key Office bán lẻ (Home & Student, Home & Business 2019–2024) thì đổi key tại setup.office.com bằng tài khoản Microsoft.") }
  $r2 = (cscript //nologo "$o" /act) -join "`n"
  if ($r2 -match 'Product activation successful|activation successful') { return @($true, "Đã kích hoạt Office (key $(Tail5 $key)).", (Tail5 $key)) }
  if ($r2 -match 'ERROR CODE:\s*0x([0-9A-F]+)') { return @($false, "Đã nạp key nhưng chưa kích hoạt: $(Explain-SL $matches[1])") }
  return @($false, 'Không rõ kết quả, mở Word > Tài khoản để kiểm tra.')
}
function Install-RarKey($file) {
  if ((Get-Item $file).Length -gt 8192 -or -not ((Get-Content $file -Raw) -match 'RAR registration data')) { return @($false, 'File này không phải rarreg.key của WinRAR.') }
  $dirs = @("$env:ProgramFiles\WinRAR", "${env:ProgramFiles(x86)}\WinRAR") | Where-Object { Test-Path $_ }
  if (-not $dirs) { return @($false, 'Máy chưa cài WinRAR.') }
  try { foreach ($d in $dirs) { Copy-Item $file (Join-Path $d 'rarreg.key') -Force -ErrorAction Stop }; return @($true, 'Đã nạp bản quyền WinRAR. Mở WinRAR, tiêu đề không còn chữ "evaluation copy".') } catch { return @($false, "Không chép được: $($_.Exception.Message)") }
}
$KEYTYPES = @('Windows', 'Office 2016 / 2019 / 2021 / 2024 (key 25 ký tự)', 'WinRAR (file rarreg.key)', 'Microsoft 365 / Office theo tài khoản', 'Diệt virus, MISA, phần mềm khác')
function Show-KeyDialog($preset) {
  $f = New-Object Windows.Forms.Form; $f.Text = 'Nhập key bản quyền đã mua'; $f.Size = '640,330'; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.Font = $form.Font
  $l1 = New-Object Windows.Forms.Label; $l1.Text = 'Loại phần mềm:'; $l1.Location = '16,18'; $l1.Size = '140,24'
  $cb = New-Object Windows.Forms.ComboBox; $cb.DropDownStyle = 'DropDownList'; $cb.Location = '160,14'; $cb.Size = '440,26'; [void]$cb.Items.AddRange($KEYTYPES); $cb.SelectedIndex = [math]::Max(0, [int]$preset)
  $l2 = New-Object Windows.Forms.Label; $l2.Text = 'Key (25 ký tự):'; $l2.Location = '16,58'; $l2.Size = '140,24'
  $tb = New-Object Windows.Forms.TextBox; $tb.Location = '160,54'; $tb.Size = '440,26'; $tb.UseSystemPasswordChar = $true; $tb.CharacterCasing = 'Upper'
  $sh = New-Object Windows.Forms.CheckBox; $sh.Text = 'Hiện key'; $sh.Location = '160,84'; $sh.Size = '120,24'; $sh.Add_CheckedChanged({ $tb.UseSystemPasswordChar = -not $sh.Checked })
  $go = New-Object Windows.Forms.Button; $go.Text = 'Kích hoạt'; $go.Location = '160,116'; $go.Size = '160,36'; $go.BackColor = $RED; $go.ForeColor = 'White'; $go.Tag = 'red'
  $res = New-Object Windows.Forms.Label; $res.Location = '16,162'; $res.Size = '590,92'; $res.Tag = 'fg'
  $nt = New-Object Windows.Forms.Label; $nt.Location = '16,256'; $nt.Size = '590,36'; $nt.Tag = 'mut'; $nt.Text = 'App không lưu key và không gửi key đi đâu. Phiếu kết quả chỉ ghi "đã kích hoạt" kèm 5 ký tự cuối của key.'
  $upd = { $i = $cb.SelectedIndex; $tb.Visible = ($i -le 1); $sh.Visible = ($i -le 1); $l2.Visible = ($i -le 1)
    $go.Text = @('Kích hoạt', 'Kích hoạt', 'Chọn file rarreg.key', 'Mở trang kích hoạt', 'Xem hướng dẫn')[$i]; $res.Text = '' }
  $cb.Add_SelectedIndexChanged($upd); & $upd
  $go.Add_Click({
    $i = $cb.SelectedIndex
    if ($i -le 1) {
      $k = ($tb.Text -replace '\s', '').Trim()
      if ($k -notmatch '^[A-Z0-9]{5}(-[A-Z0-9]{5}){4}$') { $res.ForeColor = $COL.bad; $res.Text = 'Key phải có dạng XXXXX-XXXXX-XXXXX-XXXXX-XXXXX (25 ký tự, 4 dấu gạch).'; return }
      if (-not (Is-Admin)) { $res.ForeColor = $COL.bad; $res.Text = 'Cần quyền quản trị: đóng app, mở lại bằng file TestMayNhanh.bat và chọn Yes.'; return }
      $f.Cursor = 'WaitCursor'; $res.ForeColor = $TH.fg; $res.Text = 'Đang kích hoạt, cần Internet (10–60 giây)...'; $f.Refresh()
      $r = if ($i -eq 0) { Activate-Windows $k } else { Activate-Office $k }
      $k = $null; $tb.Text = ''; $f.Cursor = 'Default'
      $res.ForeColor = $(if ($r[0]) { $COL.ok } else { $COL.bad }); $res.Text = $r[1]
      if (-not $r[0] -and $i -eq 0 -and $r[1] -match 'C004F050|C004F069|phiên bản') { $res.Text += "`nNếu key là bản Pro mà máy đang Home: Cài đặt > Kích hoạt > Đổi khóa sản phẩm (app vừa mở) sẽ nâng cấp lên Pro, máy tự khởi động lại."; Start-Process 'ms-settings:activation' }
      if ($r[0]) { [void]$script:KeyLog.Add("$(@('Windows','Office')[$i]): đã kích hoạt, key $($r[2]) lúc $(Get-Date -Format 'HH:mm dd/MM')"); $status.Text = $r[1]; if ($script:Data) { S { $script:Data.sw = Get-SoftwareAudit }; Refresh-All } }
    }
    elseif ($i -eq 2) { $d = New-Object Windows.Forms.OpenFileDialog; $d.Filter = 'rarreg.key|rarreg.key;*.key|Tất cả|*.*'; if ($d.ShowDialog() -eq 'OK') { if (-not (Is-Admin)) { $res.ForeColor = $COL.bad; $res.Text = 'Cần quyền quản trị: mở lại app bằng TestMayNhanh.bat.'; return }; $r = Install-RarKey $d.FileName; if ($r[0]) { [void]$script:KeyLog.Add("WinRAR: đã nạp bản quyền lúc $(Get-Date -Format 'HH:mm dd/MM')") }; $res.ForeColor = $(if ($r[0]) { $COL.ok } else { $COL.bad }); $res.Text = $r[1] } }
    elseif ($i -eq 3) { Start-Process 'https://setup.office.com'; $res.ForeColor = $TH.fg; $res.Text = "Microsoft 365 và Office mua kèm tài khoản không nhập key vào máy:`n1. Trang setup.office.com (vừa mở): đăng nhập tài khoản Microsoft của khách, nhập key một lần để gắn vào tài khoản.`n2. Mở Word > Đăng nhập cùng tài khoản đó, Office tự kích hoạt." }
    else { $res.ForeColor = $TH.fg; $res.Text = "Mỗi hãng có màn hình kích hoạt riêng:`n- Kaspersky, ESET, BKAV, Norton...: mở phần mềm > mục Giấy phép / License / Kích hoạt > dán mã.`n- MISA và phần mềm kế toán: mở phần mềm > Trợ giúp > Đăng ký / Kích hoạt bản quyền, hoặc đăng nhập tài khoản MISA ID.`nKhông dùng công cụ kích hoạt lạ trên mạng (thường kèm mã độc)." }
  })
  $f.Controls.AddRange(@($l1, $cb, $l2, $tb, $sh, $go, $res, $nt))
  Tag-Labels $f; Set-Theme $f; $f.BackColor = $TH.bg; $go.BackColor = $TH.red; $go.ForeColor = 'White'
  [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)); $tb.Text = ''
}
$bKey = Btn 'Nhập key bản quyền' 180; $swBar.Controls.Add($bKey); $swBar.Controls.SetChildIndex($bKey, 0)
$bKey.Add_Click({ Show-KeyDialog 0 })
$lv5.Add_DoubleClick({ $it = @($lv5.SelectedItems)[0]; if (-not $it -or "$($it.Tag)" -eq '__grp') { return }
  $n = "$($it.Text)"; $pre = if ($n -match 'Microsoft 365') { 3 } elseif ($n -match 'Office|Word|Excel') { 1 } elseif ($n -match 'WinRAR') { 2 } elseif ($n -match 'Windows') { 0 } else { 4 }
  Show-KeyDialog $pre })

$tabHost = New-Object Windows.Forms.Panel; $tabHost.Dock = 'Fill'; $tabs.Dock = 'None'; $tabHost.Controls.Add($tabs)
$fitTabs = { $tabs.Bounds = New-Object Drawing.Rectangle(-4, -7, ($tabHost.ClientSize.Width + 8), ($tabHost.ClientSize.Height + 11)) }
$tabHost.Add_Resize($fitTabs); $tabHost.Add_SizeChanged($fitTabs)
$form.Controls.Add($tabHost); $form.Controls.Add($status); $form.Controls.Add($bar); $form.Controls.Add($top)
$tabs.Add_SelectedIndexChanged({ $bar.Visible = ($tabs.SelectedTab -eq $tp1) })   # thanh nut chung chi o Tong quan; cac muc khac chi hien viec cua muc do (sep 11/11 11:45)
# tieu de + dong trang thai theo tung tab (may that 13/11: tab Phan mem/Cau hinh van hien chu ve driver); tab can du lieu quet ma chua quet thi tu quet (khong de bang trang)
$script:TabTxt = @{}; $script:PrevTab = $tabs.SelectedTab
$tabs.Add_SelectedIndexChanged({ try { if ($script:PrevTab) { $script:TabTxt[$script:PrevTab.GetHashCode()] = @($title.Text, $sub.Text, $status.Text) }
    $nt = $tabs.SelectedTab; $sv = $script:TabTxt[$nt.GetHashCode()]
    if ($sv) { $title.Text = $sv[0]; $sub.Text = $sv[1]; $status.Text = $sv[2] } elseif ($script:HomeTxt) { $title.Text = $script:HomeTxt[0]; $sub.Text = $script:HomeTxt[1]; $status.Text = '' } else { $title.Text = 'Chưa quét máy'; $sub.Text = 'Bấm QUÉT MÁY để bắt đầu'; $status.Text = '' }
    $script:PrevTab = $nt
    if (-not $script:Data -and -not $script:InPE -and ($nt -eq $tp1 -or $nt.Text -like 'Cấu hình*')) { $script:ScanT = New-Object Windows.Forms.Timer; $script:ScanT.Interval = 300; $script:ScanT.Add_Tick({ $script:ScanT.Stop(); if (-not $script:Data) { $bScan.PerformClick() } }); $script:ScanT.Start() } } catch {} })
$script:Data = $null; $script:Rows = @()
$COL = @{ ok = [Drawing.Color]::FromArgb(23,131,74); warn = [Drawing.Color]::FromArgb(178,106,0); bad = [Drawing.Color]::FromArgb(198,40,40); info = [Drawing.Color]::DimGray; na = [Drawing.Color]::DimGray; chua = [Drawing.Color]::DimGray }
$LBL = @{ ok = 'Tốt'; warn = 'Lưu ý'; bad = 'Lỗi'; info = ''; na = ''; chua = '' }
$BOLD = New-Object Drawing.Font('Segoe UI', 10, [Drawing.FontStyle]::Bold)

function Fill-LV($lv, $rows, $withStatus) {
  $lv.BeginUpdate(); $lv.Items.Clear(); $lv.Groups.Clear(); $groups = @{}
  foreach ($x in $rows) {
    if (-not $groups[$x.g]) { $groups[$x.g] = New-Object Windows.Forms.ListViewGroup($x.g, $x.g); [void]$lv.Groups.Add($groups[$x.g]) }
    $it = New-Object Windows.Forms.ListViewItem($x.l, $groups[$x.g]); $it.UseItemStyleForSubItems = $false
    [void]$it.SubItems.Add($x.v)
    if ($withStatus) { $s = $it.SubItems.Add($LBL[$x.s]); $s.ForeColor = $COL[$x.s]; $s.Font = $BOLD; [void]$it.SubItems.Add($x.n) }
    if ("$($x.v)$($x.n)".Length -gt 45) { $lv.ShowItemToolTips = $true; $it.ToolTipText = "$($x.l): $($x.v)$(if ("$($x.n)".Trim()) { "`n" + $x.n })" }   # ghi chu dai bi cat: re chuot de doc du
    [void]$lv.Items.Add($it)
  }
  $lv.EndUpdate()
  Flatten-Groups $lv
}
function Refresh-Battery {
  try { if ($script:Data) { $script:Rows = Get-Rows $script:Data; Fill-LV $lv1 $script:Rows $true } } catch { Write-AppLog "Refresh-Battery: $($_.Exception.Message)" }
}
function Refresh-All {
  $script:Rows = Get-Rows $script:Data
  Fill-LV $lv1 $script:Rows $true
  if ($script:Data) { Fill-LV $lv2 (Get-Detail $script:Data) $false }
  if ($script:Data -and $script:Data.sw) {
    $lv5.BeginUpdate(); $lv5.Items.Clear(); $lv5.Groups.Clear()
    $gp = @{ paid = (New-Object Windows.Forms.ListViewGroup('paid','Cần bản quyền (trả phí)')); other = (New-Object Windows.Forms.ListViewGroup('other','Chưa phân loại, nên tự kiểm tra')); free = (New-Object Windows.Forms.ListViewGroup('free','Miễn phí, driver, thành phần hệ thống')) }
    foreach ($k in 'paid','other','free') { [void]$lv5.Groups.Add($gp[$k]) }
    $crg = New-Object Windows.Forms.ListViewGroup('crack','Dấu hiệu crack'); [void]$lv5.Groups.Insert(0, $crg)
    foreach ($c in (A $script:Data.sw.cracks)) { $it = New-Object Windows.Forms.ListViewItem($c, $crg); $it.ForeColor = $COL.bad; [void]$lv5.Items.Add($it) }
    foreach ($x in (A $script:Data.sw.apps)) { $it = New-Object Windows.Forms.ListViewItem($x.name, $gp[$x.cat]); foreach ($v in $x.ver, $x.pub, $x.date) { [void]$it.SubItems.Add("$v") }; [void]$it.SubItems.Add($(switch ($x.cat) { 'paid' { "Cần key ($($x.grp))" } 'free' { 'Miễn phí' } default { '?' } })); if ($x.cat -eq 'paid') { $it.ForeColor = $COL.warn }; [void]$lv5.Items.Add($it) }
    $lv5.EndUpdate(); Flatten-Groups $lv5
  }

  $bad = @($script:Rows | Where-Object { $_.s -eq 'bad' }).Count; $warn = @($script:Rows | Where-Object { $_.s -eq 'warn' }).Count
  $done = $script:TRes.Count
  $status.Text = "$bad mục lỗi · $warn mục cần lưu ý · đã test $done/$($TESTS.Count) bài."
  if (Test-Path function:Update-Dash) { Update-Dash }
}

function Test-AutoScan { return [bool]($bScan -and -not $bScan.IsDisposed -and -not @([Windows.Forms.Application]::OpenForms | Where-Object { $_.Modal -and $_ -ne $form }).Count) }
$bScan.Add_Click({
  $form.Cursor = 'WaitCursor'; $status.Text = 'Đang quét... khoảng 30–60 giây'; if ($title.Text -eq 'Chưa quét máy') { $title.Text = 'Đang quét máy'; $sub.Text = 'Khoảng 30–60 giây' }; $form.Refresh()
  $script:Data = Get-LPScan
  try { $script:Data | ConvertTo-Json -Depth 6 -Compress | Set-Content (Join-Path $env:TEMP 'tmn-scan.json') -Encoding UTF8 } catch {}   # cho o thong tin tren TMN Desktop dung chung, khong quet lai
  $bl = $script:Data.biosLock; if ($bl -and $bl.src -and ($null -ne $bl.admin -or $null -ne $bl.power)) { $script:TRes['biosPw'] = @{ s = $(if ($bl.admin -or $bl.power -or $bl.hdd) { 'bad' } else { 'ok' }); n = "tự đọc từ BIOS ($($bl.src))" } }
  # ghi nho ma man theo dong may vao file tren may nay (khong gui di dau) de bo sung danh sach man zin
  S { $d = $script:Data; foreach ($p in @(@($d.panels) | Where-Object { $_.internal })) { $line = "{0}`t{1} {2} {3}`t{4}`t{5}{6}`t{7}`t{8}" -f (Get-Date -Format 'yyyy-MM-dd'), $d.maker, $d.model, $d.family, $p.part, $p.maker, $p.code, $p.year, $d.serial; Add-Content (Join-Path $LibDir 'panel-log.tsv') $line -Encoding UTF8 } }
  Refresh-All; $form.Cursor = 'Default'
})

# ---------------------------------------------------------------- tab test chuc nang
$testPanel = New-Object Windows.Forms.FlowLayoutPanel; $testPanel.Dock = 'Fill'; $testPanel.FlowDirection = 'TopDown'; $testPanel.WrapContents = $false; $testPanel.AutoScroll = $true; $testPanel.Padding = '10,10,10,10'
$tp3.Controls.Add($testPanel)
$script:TestLbl = @{}
function Set-Test($id, $s, $n) {
  $cuKq = $script:TRes[$id]; $doiKq = (-not $cuKq -or $cuKq.s -ne $s -or "$($cuKq.n)" -ne "$n")
  $script:TRes[$id] = @{ s = $s; n = $n }
  if ($doiKq) { try { Write-AppLog ("ket qua {0}: {1}{2}" -f $id, $s, $(if ("$n".Trim()) { ' | ' + "$n".Trim() })) } catch {} }   # 05/12: ghi MOI ket qua test khi doi (camera, card, cam ung...) de nhat ky online doc duoc; 26/11 chi loa/mic/jack
  $l = $script:TestLbl[$id]; if ($l) { $l.Text = $(switch ($s) { 'ok' { '✓ Đạt' } 'warn' { '! Lưu ý' } 'bad' { '✗ Lỗi' } 'chua' { 'Chưa test' } default { 'Không đo được' } }) + $(if ("$n".Trim()) { '  ·  ' + "$n".Trim() }); $l.ForeColor = $COL[$s]; if ($script:TT -and "$n".Trim()) { $script:TT.SetToolTip($l, "$n") } }
  Refresh-All
}
$script:Note = @{}
# USB boot (WinPE) khong co am thanh, camera, Wi-Fi, Bluetooth -> bai test bao ro thay vi loi kho hieu
$script:PENA = @{ cam = @('Camera', 'Image'); mic = @('AudioEndpoint', 'MEDIA'); spk = @('AudioEndpoint', 'MEDIA'); jack = @('MEDIA'); wifi = @('Net'); bt = @('Bluetooth') }
# 22/11: loi USB boot moi (WinRE 26100) co dich vu am thanh / Wi-Fi -> mo lai bai loa, mic, Wi-Fi that
if ($script:InPE) { if (Get-Service AudioSrv -ErrorAction Ignore) { foreach ($k in 'mic', 'spk', 'jack') { $script:PENA.Remove($k) } }; if (Get-Service WlanSvc -ErrorAction Ignore) { $script:PENA.Remove('wifi') } }
$script:PEStub = {
  $id = "$($this.Tag)"; $cls = $script:PENA[$id]
  # 25/11: muc 'TMN Boot (thu camera)' co driver usbvideo -> xem camera truc tiep bang Kernel Streaming (desktop\tmn-camera-xem.ps1)
  if ($id -eq 'cam' -and @(Get-ChildItem "$env:SystemRoot\System32\DriverStore\FileRepository" -Directory -Filter 'usbvideo.inf_*' -ErrorAction SilentlyContinue).Count -and (Test-Path (Join-Path $Root 'desktop\tmn-camera-xem.ps1'))) {
    # 05/12 (sep: test camera trong Win mini): camera Intel IPU/MIPI -> nap driver theo linh kien NGAY LUC BAM (khong nap luc boot vi tung hong Wi-Fi)
    $napCam = Join-Path $Root 'desktop\tmn-camera-nap.ps1'
    if ($script:InPE -and (Test-Path $napCam)) { $status.Text = 'Đang nạp driver camera theo linh kiện (tối đa 2 phút)...'; $pnc = $null; try { $pnc = Start-Process powershell -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$napCam`"") -WindowStyle Hidden -PassThru -ErrorAction Stop } catch {}; if ($pnc) { $null = $pnc.Handle; $t0c = Get-Date; while (-not $pnc.HasExited -and ((Get-Date) - $t0c).TotalSeconds -lt 120) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 } } }
    $status.Text = 'Đang mở camera...'; $a = @('-NoProfile', '-STA', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $Root 'desktop\tmn-camera-xem2.ps1')`""); if ($TH.bg.GetBrightness() -lt 0.5) { $a += '-Dark' }; $p = $null; try { $p = Start-Process powershell -ArgumentList $a -WindowStyle Hidden -PassThru -ErrorAction Stop } catch {}; if (-not $p) { $status.Text = 'Không mở được màn xem camera.'; return };  $null = $p.Handle; while (-not $p.HasExited) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 }
    switch ($p.ExitCode) { 0 { Set-Test 'cam' 'ok' 'Thợ xác nhận camera lên hình (xem trong USB boot)' } 2 { Set-Test 'cam' 'bad' 'Thợ báo camera lỗi (xem trong USB boot)' } default { $status.Text = 'Đã đóng màn xem camera, chưa chọn Đạt hoặc Lỗi.' } }; return }
  $dev = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $cls -contains "$($_.PNPClass)" -and ($id -ne 'wifi' -or "$($_.Name)" -match 'Wi-?Fi|Wireless|WLAN|802\.11') } | ForEach-Object { "$($_.Name)" } | Select-Object -Unique)
  $hw = if ($dev.Count) { "Máy CÓ nhận phần cứng: $(($dev | Select-Object -First 2) -join ', ')." } else { 'Chưa thấy phần cứng (USB boot thiếu driver nên có thể không hiện).' }
  $n = "USB boot không hỗ trợ bài này (Windows PE không có $(switch ($id) { 'cam' { 'camera' } 'wifi' { 'Wi-Fi' } 'bt' { 'Bluetooth' } default { 'âm thanh' } })). $hw Test lại trong Windows."
  if ($id -eq 'cam' -and (Get-Volume -ErrorAction SilentlyContinue | Where-Object { $_.FileSystemLabel -eq 'TMN-CAM' })) { $n = "Test camera bằng mục camera trên USB này: tắt máy, bật lại và bấm phím chọn boot. Máy có dòng USB 'Partition 3' thì chọn dòng đó. Máy HP: F9 > Boot From EFI File > chọn TMN-CAM > EFI > BOOT > BOOTX64.EFI. $hw" }   # 25/11
  if (-not $script:QRunning) { Msg $n }; Set-Test $id 'na' $n   # 14/11: dang "Test tat ca" thi khong hien hop chan, chi ghi dong ket qua
}
$script:TestCB = @{}; $script:TestBtn = @{}; $script:QRunning = $false; $script:QStop = $false
$script:QFile = Join-Path $Root 'test-bo-chon.txt'; $script:QOff = @(); if (Test-Path $script:QFile) { $script:QOff = @(Get-Content $script:QFile -ErrorAction SilentlyContinue | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
function Save-QueueTicks { if ($script:QLoading) { return }; try { @($script:TestCB.Keys | Where-Object { $script:TestCB[$_].Enabled -and -not $script:TestCB[$_].Checked }) | Set-Content $script:QFile -Encoding ASCII } catch {} }
function Run-TestQueue($panel, [bool]$all) {
  if ($script:QRunning) { return }
  $ids = @(foreach ($ctl in $panel.Controls) { $id = "$($ctl.Tag)"; if ($script:TestBtn[$id] -and $script:TestCB[$id] -and $script:TestCB[$id].Enabled -and ($all -or $script:TestCB[$id].Checked)) { $id } })
  $ids = @($ids | Where-Object { Is-AutoTest $_ }) + @($ids | Where-Object { -not (Is-AutoTest $_) })   # may tu cham truoc, bai tho xem sau
  if (-not $ids.Count) { $status.Text = 'Chưa chọn bài test nào.'; return }
  $script:QRunning = $true; $script:QStop = $false; $i = 0; try { New-Item (Join-Path $Root 'logs\dang-ban.txt') -Force | Out-Null } catch {}
  foreach ($bb in $script:QBars) { $bb.go.Enabled = $false; $bb.sel.Enabled = $false; $bb.stop.Visible = $true }
  try {
    foreach ($id in $ids) {
      if ($script:QStop) { break }
      $i++; $nm = (T $id).name; foreach ($bb in $script:QBars) { $bb.prog.Text = "Đang test $i/$($ids.Count): $nm" }
      $row = $script:TestBtn[$id].Parent; try { $panel.ScrollControlIntoView($row) } catch {}
      [Windows.Forms.Application]::DoEvents(); $script:EscHit = $false
      try { $bt = $script:TestBtn[$id]; $bt.GetType().GetMethod('OnClick', [Reflection.BindingFlags]'NonPublic,Instance').Invoke($bt, @([EventArgs]::Empty)) } catch { Write-AppLog "queue $id : $($_.Exception.Message)" }
      [Windows.Forms.Application]::DoEvents()
    }
  } finally {
    $script:QRunning = $false; try { Remove-Item (Join-Path $Root 'logs\dang-ban.txt') -Force -ErrorAction SilentlyContinue } catch {}
    foreach ($bb in $script:QBars) { $bb.go.Enabled = $true; $bb.sel.Enabled = $true; $bb.stop.Visible = $false; $bb.prog.Text = $(if ($script:QStop) { "Đã dừng sau $i/$($ids.Count) bài" } else { "Xong $($ids.Count) bài" }) }
    Refresh-All
  }
}
function Add-QueueBar($panel) {
  $bar = New-Object Windows.Forms.FlowLayoutPanel; $bar.AutoSize = $true; $bar.WrapContents = $false; $bar.Margin = '0,0,0,8'; $bar.Tag = 'qbar'
  $go = New-Object Windows.Forms.Button; $go.Text = 'TEST TẤT CẢ'; $go.Font = $BOLD; $go.AutoSize = $true; $go.Padding = '14,4,14,4'; $go.FlatStyle = 'Flat'; $go.BackColor = $RED; $go.ForeColor = 'White'; $go.Tag = 'red'; $go.Margin = '0,0,10,0'
  $sel = New-Object Windows.Forms.Button; $sel.Text = 'Chạy mục đã chọn'; $sel.AutoSize = $true; $sel.Padding = '8,4,8,4'; $sel.FlatStyle = 'Flat'; $sel.Margin = '0,0,12,0'
  $ca = New-Object Windows.Forms.CheckBox; $ca.Text = 'Chọn tất cả'; $ca.AutoSize = $true; $ca.Margin = '0,9,14,0'; $ca.Checked = $true
  $stop = New-Object Windows.Forms.Button; $stop.Text = 'Dừng'; $stop.AutoSize = $true; $stop.Padding = '8,4,8,4'; $stop.FlatStyle = 'Flat'; $stop.Visible = $false; $stop.Margin = '0,0,12,0'
  $prog = New-Object Windows.Forms.Label; $prog.AutoSize = $true; $prog.Margin = '0,10,0,0'; $prog.Text = 'Máy tự chấm chạy trước, bài cần thợ xem mở lần lượt.'; $prog.Tag = 'mut'
  $go.Tag = $panel; $sel.Tag = $panel; $ca.Tag = $panel
  $go.Add_Click({ Run-TestQueue $this.Tag $true }); $sel.Add_Click({ Run-TestQueue $this.Tag $false })
  $ca.Add_CheckedChanged({ $script:QLoading = $true; foreach ($ctl in $this.Tag.Controls) { $cb = $script:TestCB["$($ctl.Tag)"]; if ($cb -and $cb.Enabled) { $cb.Checked = $this.Checked } }; $script:QLoading = $false; Save-QueueTicks })
  $stop.Add_Click({ $script:QStop = $true; $script:EscHit = $true })
  $bar.Controls.AddRange(@($go, $sel, $ca, $stop, $prog)); [void]$panel.Controls.Add($bar); $panel.Controls.SetChildIndex($bar, 0)
  $script:QBars += @{ go = $go; sel = $sel; stop = $stop; prog = $prog }
}
$script:QBars = @()
function Add-TestRow($t, [scriptblock]$run, $hint) {
  if ($script:InPE -and $script:PENA.ContainsKey($t.id)) { $run = $script:PEStub; $hint = 'USB boot: chỉ dò phần cứng, test thật cần vào Windows.' }
  $bh = [math]::Max(34, [Windows.Forms.TextRenderer]::MeasureText('Chạy test', $BOLD).Height + 14); $rh = $bh + 12
  $p = New-Object Windows.Forms.Panel; $p.Width = 960; $p.Height = $rh; $p.Margin = '0,0,0,4'; $p.BorderStyle = 'FixedSingle'
  $cb = New-Object Windows.Forms.CheckBox; $cb.AutoSize = $true; $cb.Tag = $t.id; $cb.Checked = ($script:QOff -notcontains $t.id); $cb.Location = New-Object Drawing.Point(10, [int](($rh - 2 - 16) / 2)); $cb.Add_CheckedChanged({ Save-QueueTicks }); $p.Controls.Add($cb); $script:TestCB[$t.id] = $cb
  $p.AccessibleName = "$($t.name)"; $p.Add_Paint({ param($s, $e) try { $in = Get-TmnIconName $s.AccessibleName; if ($in) { Draw-TmnIcon $e.Graphics $in 34 ([int](($s.ClientSize.Height - 18) / 2)) 18 $TH.cyan } } catch {} })   # bieu tuong linh kien truoc ten bai test (kieu A)
  $n = New-Object Windows.Forms.Label; $n.Text = $t.name; $n.Font = $BOLD; $n.AutoEllipsis = $true; $n.TextAlign = 'MiddleLeft'; $n.Location = '60,0'; $n.Size = New-Object Drawing.Size(250, ($rh - 2))
  $tip = (@("$($t.full)", "$hint") | Where-Object { $_ -and $_ -ne $t.name } | Select-Object -Unique) -join "`n"; if ($tip) { $script:TT.SetToolTip($n, $tip) }
  $p.Controls.Add($n); $x = 320; $by = [int](($rh - 2 - $bh) / 2)
  $bw = { param($s) [math]::Max(80, [Windows.Forms.TextRenderer]::MeasureText($s, $BOLD).Width + 26) }
  $btxt = 'Chạy test'; $isPEStub = ($run -eq $script:PEStub)
  if (-not $run -and -not (Is-AutoTest $t.id)) { $run = { Ask-Result "$($this.Tag)" }; $btxt = 'Đánh giá'; $isPEStub = $true }
  if ($run) { $b = New-Object Windows.Forms.Button; $b.Text = $btxt; $b.Font = $BOLD; $b.Location = "$x,$by"; $b.Size = New-Object Drawing.Size((& $bw $btxt), $bh); $b.FlatStyle = 'Flat'; $b.BackColor = $RED; $b.ForeColor = 'White'; $b.Tag = $t.id; $b.Add_Click($run); if (-not (Is-AutoTest $t.id) -and -not $isPEStub) { $b.Add_Click({ Ask-Result "$($this.Tag)" }) }; if (-not ($run -eq $script:PEStub)) { $script:TestBtn[$t.id] = $b }; if ($tip) { $script:TT.SetToolTip($b, $tip) }; $p.Controls.Add($b); $x += $b.Width + 10 } else { $x += (& $bw 'Chạy test') + 10 }
  $p.Tag = $t.id
  $st = New-Object Windows.Forms.Label; $st.Text = 'Chưa test'; $st.ForeColor = 'DimGray'; $st.TextAlign = 'MiddleLeft'; $st.AutoEllipsis = $true; $st.Location = "$($x+6),0"; $st.Size = New-Object Drawing.Size(420, ($rh - 2)); $st.Font = $BOLD; $st.Cursor = 'Hand'; $st.Tag = $t.id
  $st.Add_Click({ Ask-Result "$($this.Tag)" }); $script:TT.SetToolTip($st, 'Bấm để đổi kết quả'); $p.Controls.Add($st)
  $p.Width = $x + 440
  if ($st) { $script:TestLbl[$t.id] = $st }
  if (-not $script:TestBtn[$t.id]) { $cb.Checked = $false; $cb.Enabled = $false; $script:TT.SetToolTip($cb, $(if ($isPEStub) { 'Không chạy tự động được trong USB boot' } else { 'Bài này máy tự chấm khi QUÉT MÁY' })) }
  [void]$testPanel.Controls.Add($p)
}
$script:FitTest = { try { $w = $testPanel.ClientSize.Width - $testPanel.Padding.Horizontal - 8; foreach ($st in $script:TestLbl.Values) { $row = $st.Parent; if ($row -and $w -gt ($st.Left + 120)) { $row.Width = $w; $st.Width = $w - $st.Left - 6 } } } catch {} }
$testPanel.Add_SizeChanged($script:FitTest); $testPanel.Add_VisibleChanged($script:FitTest)
function T($id) { $TESTS | Where-Object { $_.id -eq $id } | Select-Object -First 1 }
function [TmnBox]::Show($t, $cap = $AppName, $btn = 'OK', $icon = $null) { if (Get-Command TT-Msg -ErrorAction Ignore) { TT-Msg $t $btn } else { "$([Windows.Forms.MessageBox]::Show($t, $cap, $btn))" } }   # hop thoai toi (TmnTools), du phong MessageBox
function Msg($t) { [void][TmnBox]::Show($t, $AppName) }

# --- ban phim (B15 phan 2, 18/11): bo cuc ANSI / ISO / JIS, co / khong phim so, ban phim laptop gon (Surface type cover...).
# Tu chon theo Windows + tu doi khi tho bam phim chi bo cuc do co (phim JIS, phim ISO, phim so). Phim "gon" (o) may khong co thi ghi "máy không có phím này", khong tinh loi.
# Moi phim: @(scan code, nhan, do rong, 'o' = co the khong co tren laptop gon). Nhan phim Nhat viet latinh (Windows khong co phong Nhat se hien o vuong).
function Get-KbRows([string]$kieu) {
  # 06/12 (sep 23:34): bo cuc lai giong laptop that. Hang F khong con Ins/Del; Ins/Del/Home/End/PgUp/PgDn ve cum rieng ben phai ($KBNAV), mui ten hinh chu T ngua ($KBMUI), Menu canh Ctrl phai.
  $r0 = @(@(0x01,'Esc'),@(0x3B,'F1'),@(0x3C,'F2'),@(0x3D,'F3'),@(0x3E,'F4'),@(0x3F,'F5'),@(0x40,'F6'),@(0x41,'F7'),@(0x42,'F8'),@(0x43,'F9'),@(0x44,'F10'),@(0x57,'F11'),@(0x58,'F12'))
  $num = @(@(0x02,'1'),@(0x03,'2'),@(0x04,'3'),@(0x05,'4'),@(0x06,'5'),@(0x07,'6'),@(0x08,'7'),@(0x09,'8'),@(0x0A,'9'),@(0x0B,'0'),@(0x0C,'-'))
  $qw = @(@(0x10,'Q'),@(0x11,'W'),@(0x12,'E'),@(0x13,'R'),@(0x14,'T'),@(0x15,'Y'),@(0x16,'U'),@(0x17,'I'),@(0x18,'O'),@(0x19,'P'))
  $as = @(@(0x1E,'A'),@(0x1F,'S'),@(0x20,'D'),@(0x21,'F'),@(0x22,'G'),@(0x23,'H'),@(0x24,'J'),@(0x25,'K'),@(0x26,'L'),@(0x27,';'))
  $zx = @(@(0x2C,'Z'),@(0x2D,'X'),@(0x2E,'C'),@(0x2F,'V'),@(0x30,'B'),@(0x31,'N'),@(0x32,'M'),@(0x33,','),@(0x34,'.'),@(0x35,'/'))
  $ph = @(@(0x138,'Alt',1.2),@(0x15D,'Menu',1,'o'),@(0x11D,'Ctrl',1.3,'o'))
  switch ($kieu) {
    'JIS' { @($r0,
        ((,@(0x29,'Hankaku',1.4)) + $num + @(@(0x0D,'^'),@(0x7D,'¥'),@(0x0E,'Backspace',1.4))),
        ((,@(0x0F,'Tab',1.5)) + $qw + @(@(0x1A,'@'),@(0x1B,'['),@(0x1C,'Enter',1.5))),
        ((,@(0x3A,'Caps',1.8)) + $as + @(@(0x28,':'),@(0x2B,']'))),
        ((,@(0x2A,'Shift',2.2)) + $zx + @(@(0x73,'ro'),@(0x36,'Shift',1.8))),
        (@(@(0x1D,'Ctrl',1.2),@(0x2FF,'Fn',1,'o'),@(0x15B,'Win',1),@(0x38,'Alt',1),@(0x7B,'Muhen',1.2),@(0x39,'Space',3),@(0x79,'Henkan',1.2),@(0x70,'Kana',1.2)) + $ph)) }
    'ISO' { @($r0,
        ((,@(0x29,'`')) + $num + @(@(0x0D,'='),@(0x0E,'Backspace',2))),
        ((,@(0x0F,'Tab',1.5)) + $qw + @(@(0x1A,'['),@(0x1B,']'),@(0x1C,'Enter',1.5))),
        ((,@(0x3A,'Caps',1.8)) + $as + @(@(0x28,"'"),@(0x2B,'#'))),
        (@(@(0x2A,'Shift',1.3),@(0x56,'\')) + $zx + (,@(0x36,'Shift',2.6))),
        (@(@(0x1D,'Ctrl',1.2),@(0x2FF,'Fn',1,'o'),@(0x15B,'Win',1),@(0x38,'Alt',1.1),@(0x39,'Space',5.2)) + $ph)) }
    default { @($r0,
        ((,@(0x29,'`')) + $num + @(@(0x0D,'='),@(0x0E,'Backspace',2))),
        ((,@(0x0F,'Tab',1.5)) + $qw + @(@(0x1A,'['),@(0x1B,']'),@(0x2B,'\',1.5))),
        ((,@(0x3A,'Caps',1.8)) + $as + @(@(0x28,"'"),@(0x1C,'Enter',2.2))),
        ((,@(0x2A,'Shift',2.4)) + $zx + (,@(0x36,'Shift',2.6))),
        (@(@(0x1D,'Ctrl',1.2),@(0x2FF,'Fn',1,'o'),@(0x15B,'Win',1),@(0x38,'Alt',1.1),@(0x39,'Space',5.2)) + $ph)) }
  }
}
# cum dieu huong ben phai hang so + hang Tab (nhu ban phim day du), mui ten chu T ngua: len o hang Shift, trai/xuong/phai o hang duoi cung
$KBNAV = @(@(@(0x152,'Ins',1,'o'),@(0x147,'Home',1,'o'),@(0x149,'PgUp',1,'o')), @(@(0x153,'Del'),@(0x14F,'End',1,'o'),@(0x151,'PgDn',1,'o')))
$KBMUI = @(@(0x148,'▲'), @(0x14B,'◀'), @(0x150,'▼'), @(0x14D,'▶'))
# Fn: ma gia 0x2FF (phan cung khong bao Fn len Windows); bam Fn + F1..F12 ra phim media (am luong, tat tieng, phat/dung, bai truoc/sau) thi tinh Fn tot
$KBFN = @(0x130, 0x12E, 0x120, 0x122, 0x124, 0x110, 0x119, 0x16C, 0x16D, 0x121, 0x16B)
# ky tu phu (giu Shift) ve goc tren trai nhu phim that (bo US)
$KBSH = @{ '`' = '~'; '1' = '!'; '2' = '@'; '3' = '#'; '4' = '$'; '5' = '%'; '6' = '^'; '7' = '&'; '8' = '*'; '9' = '('; '0' = ')'; '-' = '_'; '=' = '+'; '[' = '{'; ']' = '}'; '\' = '|'; ';' = ':'; "'" = '"'; ',' = '<'; '.' = '>'; '/' = '?' }
# phim so: 5 hang x 4 cot (o trong = $null)
$KBNUM = @(@(@(0x145,'Num'),@(0x135,'/'),@(0x37,'*'),@(0x4A,'-')), @(@(0x47,'7'),@(0x48,'8'),@(0x49,'9'),@(0x4E,'+')), @(@(0x4B,'4'),@(0x4C,'5'),@(0x4D,'6'),$null), @(@(0x4F,'1'),@(0x50,'2'),@(0x51,'3'),@(0x11C,'Enter')), @(@(0x52,'0',2),@(0x53,'.'),$null))
$KBTEN = @{ 0x1D = 'Ctrl trái'; 0x11D = 'Ctrl phải'; 0x38 = 'Alt trái'; 0x138 = 'Alt phải'; 0x2A = 'Shift trái'; 0x36 = 'Shift phải'; 0x11C = 'Enter phím số'; 0x52 = '0 phím số'; 0x53 = '. phím số' }
$KBJIS = @(0x7B, 0x79, 0x70, 0x7D, 0x73); $KBISO = @(0x56); $KBNP = @(0x145, 0x135, 0x37, 0x4A, 0x47, 0x48, 0x49, 0x4E, 0x4B, 0x4C, 0x4D, 0x4F, 0x50, 0x51, 0x11C, 0x52, 0x53)
# doan bo cuc tu Windows: ban phim Nhat (GetKeyboardType = 7 hoac kieu nhap tieng Nhat) -> JIS; tieng chau Au -> ISO; con lai ANSI. Phim so: man >= 15.5 inch hoac may ban. Gon: laptop / Surface.
function Get-KbAuto {
  $k = 'ANSI'; try { Add-Type -Namespace TmnKb -Name U -MemberDefinition '[DllImport("user32.dll")] public static extern int GetKeyboardType(int n);' -ErrorAction SilentlyContinue } catch {}
  $t = 0; try { $t = [TmnKb.U]::GetKeyboardType(0) } catch {}; $lang = ''; try { $lang = "$([Windows.Forms.InputLanguage]::CurrentInputLanguage.Culture.Name)" } catch {}
  # 26/11 (sep cho sua 20:03): GetKeyboardType=7 la gia tri mac dinh cua Microsoft (OverrideKeyboardType trong i8042prt) tren moi may -> khong tin. JIS chi khi ma san pham HP '#ABJ' (hang Nhat); con lai tu chuyen JIS khi bam phim chi ban phim Nhat co ($KBJIS)
  $sku = ''; try { $sku = "$((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).SystemSKUNumber)" } catch {}
  if ($sku -match '#ABJ\b') { $k = 'JIS' } elseif ($lang -match '^(en-GB|en-IE|de|fr|es|it|pt|nl|sv|da|nb|fi|pl|cs|hu|ro|el|tr|ru|uk)') { $k = 'ISO' }
  $d = $script:Data; $inch = 0; try { $inch = [double](@(@($d.panels) | Where-Object { $_.internal }) | Select-Object -First 1).inch } catch {}
  $isLap = $true; try { $ch = @((Get-CimInstance Win32_SystemEnclosure -ErrorAction Stop).ChassisTypes); $isLap = [bool](@($ch | Where-Object { $_ -in 8, 9, 10, 11, 12, 14, 18, 21, 30, 31, 32 }).Count) } catch {}
  [pscustomobject]@{ kieu = $k; so = ((-not $isLap) -or $inch -ge 15.5); gon = $isLap; nguon = "Windows bao kieu ban phim $t (khong dung), ma san pham $(if ($sku -match '#ABJ\b') { 'hang Nhat #ABJ' } else { 'khong phai #ABJ' }), ngon ngu nhap '$lang', man $inch inch, laptop $isLap" }
}
# ve ban phim ao vao $f; giu trang thai da nhan / may khong co theo scan code qua cac lan doi bo cuc
# 06/12 (sep 23:43-23:50): kieu SANG mau Laptopplus - phim bo goc co do day, ky tu phu goc tren, phim da nhan xanh #1f5fd0 + dau tich, phim vua bam do #e30613
$script:KbFont = New-Object Drawing.Font('Segoe UI Semibold', 10); $script:KbFontNho = New-Object Drawing.Font('Segoe UI', 8)
$script:KbDeck = [Drawing.Color]::FromArgb(226, 234, 247)
$script:KbVe = { param($s, $e)
  $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $g.Clear($script:KbDeck)
  $w = $s.Width - 1; $h = $s.Height - 1; $lip = 4
  $mk = { param($x, $y, $ww, $hh, $rr) $p = New-Object Drawing.Drawing2D.GraphicsPath; $d = 2 * $rr; $p.AddArc($x, $y, $d, $d, 180, 90); $p.AddArc($x + $ww - $d, $y, $d, $d, 270, 90); $p.AddArc($x + $ww - $d, $y + $hh - $d, $d, $d, 0, 90); $p.AddArc($x, $y + $hh - $d, $d, $d, 90, 90); $p.CloseFigure(); $p }
  $c = $s.BackColor; $f1 = { param($v, $m) [int][Math]::Max(0, [Math]::Min(255, $v * $m)) }
  $dk = [Drawing.Color]::FromArgb((& $f1 $c.R 0.72), (& $f1 $c.G 0.74), (& $f1 $c.B 0.78))
  $pb = & $mk 0 2 $w ($h - 2) 7; $bb = New-Object Drawing.SolidBrush($dk); $g.FillPath($bb, $pb)
  $pt = & $mk 1 0 ($w - 2) ($h - $lip) 7; $fb = New-Object Drawing.SolidBrush($c); $g.FillPath($fb, $pt)
  $tb = New-Object Drawing.SolidBrush($s.ForeColor); $t = $s.Text
  if ($script:KbSt.got.ContainsKey([int]$s.AccessibleName) -and $w -gt 30) { $pn = New-Object Drawing.Pen([Drawing.Color]::White, 2); $g.DrawLines($pn, [Drawing.Point[]]@((New-Object Drawing.Point(($w - 14), 8)), (New-Object Drawing.Point(($w - 11), 11)), (New-Object Drawing.Point(($w - 6), 5)))); $pn.Dispose() }
  if ($KBSH.ContainsKey($t) -and $script:KbSt.kieu -eq 'ANSI') {
    $sb = New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(150, $s.ForeColor)); $g.DrawString($KBSH[$t], $script:KbFontNho, $sb, 6, 3); $sb.Dispose(); $g.DrawString($t, $s.Font, $tb, 6, ($h - $lip - 22)) }
  elseif ('▲', '◀', '▼', '▶' -contains $t) { $cx = $w / 2; $cy = ($h - $lip) / 2; $a = 7; $pp = switch ($t) { '▲' { @(@($cx, ($cy - $a)), @(($cx - $a), ($cy + $a - 2)), @(($cx + $a), ($cy + $a - 2))) } '▼' { @(@($cx, ($cy + $a)), @(($cx - $a), ($cy - $a + 2)), @(($cx + $a), ($cy - $a + 2))) } '◀' { @(@(($cx - $a), $cy), @(($cx + $a - 2), ($cy - $a)), @(($cx + $a - 2), ($cy + $a))) } default { @(@(($cx + $a), $cy), @(($cx - $a + 2), ($cy - $a)), @(($cx - $a + 2), ($cy + $a))) } }
    $g.FillPolygon($tb, [Drawing.PointF[]]@($pp | ForEach-Object { New-Object Drawing.PointF([single]$_[0], [single]$_[1]) })) }   # ve tam giac, khong phu thuoc phong chu trong PE
  elseif ($t.Length -eq 1 -and $t -match '[A-Z0-9]') { $g.DrawString($t, $s.Font, $tb, 7, 5) }
  else { $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'; $g.DrawString($t, $s.Font, $tb, (New-Object Drawing.RectangleF(1, 0, ($w - 2), ($h - $lip))), $sf); $sf.Dispose() }
  foreach ($o in @($pb, $bb, $pt, $fb, $tb)) { $o.Dispose() } }
function Draw-Kb($f, $st) {
  foreach ($c in @($f.Controls | Where-Object { "$($_.Tag)" -like 'kb*' })) { $f.Controls.Remove($c); $c.Dispose() }
  $st.map = @{}; $y0 = 156; $x0 = 34; $u = 48; $gp = 5; $kh = 42; $rh = 47
  $add = { param($k, $x, $y, $w, $hh) $l = New-Object Windows.Forms.Label; $l.Text = $k[1]; $l.TextAlign = 'MiddleCenter'; $l.Location = "$x,$y"; $l.Size = "$w,$hh"; $l.Tag = 'kbk'; $l.Font = $script:KbFont; $l.Add_Paint($script:KbVe)
    $opt = (($k.Count -gt 3 -and $k[3] -eq 'o' -and $st.gon) -or [int]$k[0] -eq 0x2FF); $sc = [int]$k[0]; $l.AccessibleName = "$sc"; $l.AccessibleDescription = $(if ($opt) { 'o' } else { '' }); $l.Cursor = 'Hand'
    $l.Add_Click({ $s2 = [int]$this.AccessibleName; if ($script:KbSt.got.ContainsKey($s2)) { return }; if ($script:KbSt.none.ContainsKey($s2)) { $script:KbSt.none.Remove($s2) } else { $script:KbSt.none[$s2] = 1 }; Paint-Kb $script:KbSt })
    $f.Controls.Add($l); $st.map[$sc] = $l }
  $kw = { param($k) if ($k.Count -gt 2 -and $k[2]) { [int]($u * $k[2] + $gp * ($k[2] - 1)) } else { $u } }
  $rw = { param($row) $s = 0; foreach ($k in $row) { $s += (& $kw $k) + $gp }; $s - $gp }
  $rows = @(Get-KbRows $st.kieu); $tg = & $rw $rows[1]; $y = $y0
  # 06/12: moi hang cung mep phai voi hang so (phim cuoi gian ra, hang duoi gian phim Space); hang F chia nhom Esc | F1-F4 | F5-F8 | F9-F12
  $ew = 0; $lien = ($st.kieu -ne 'ANSI')
  for ($i = 0; $i -lt $rows.Count; $i++) { $row = @($rows[$i]); $x = $x0; $dd = $tg - (& $rw $row); if ($i -eq 3 -and $lien -and $ew) { $dd -= $ew + $gp }; $sj = $row.Count - 1; for ($q = 0; $q -lt $row.Count; $q++) { if ($row[$q][1] -eq 'Space') { $sj = $q } }
    for ($j = 0; $j -lt $row.Count; $j++) { $k = $row[$j]; $w = & $kw $k
      if ($i -eq 0) { if ($dd -gt 0 -and $j -in 1, 5, 9) { $x += [int]($dd / 3) } }
      elseif ($j -eq $sj) { $w = [Math]::Max($u, $w + $dd) }
      $hh = $kh; if ($lien -and $i -eq 2 -and [int]$k[0] -eq 0x1C) { $hh = $kh + $rh; $ew = $w }   # UK/JP: Enter cao 2 hang (chu L)
      & $add $k $x $y $w $hh; $x += $w + $gp }
    $y += $rh }
  $nx = $x0 + $tg + 16
  for ($i = 0; $i -lt $KBNAV.Count; $i++) { $x = $nx; foreach ($k in $KBNAV[$i]) { & $add $k $x ($y0 + ($i + 1) * $rh) $u $kh; $x += $u + $gp } }
  & $add $KBMUI[0] ($nx + $u + $gp) ($y0 + 4 * $rh) $u $kh
  for ($i = 1; $i -le 3; $i++) { & $add $KBMUI[$i] ($nx + ($i - 1) * ($u + $gp)) ($y0 + 5 * $rh) $u $kh }
  $maxX = $nx + 3 * ($u + $gp)
  if ($st.so) { $px = $maxX + 14; $ny = $y0 + $rh; foreach ($row in $KBNUM) { $x = $px; foreach ($k in $row) { if ($k) { $w = $u; if ($k.Count -gt 2) { $w = $u * 2 + $gp }; $hh = $(if ([int]$k[0] -in 0x4E, 0x11C) { $kh + $rh } else { $kh }); & $add $k $x $ny $w $hh; $x += $w + $gp } else { $x += $u + $gp } }; $ny += $rh }; $maxX = $px + 4 * ($u + $gp) }
  $W = [Math]::Max(900, $maxX + 34); $st.deck = New-Object Drawing.Rectangle(18, ($y0 - 16), ($W - 36), ($y - $y0 + 20))
  $f.ClientSize = New-Object Drawing.Size($W, ($y + 44)); $st.info.Location = "34,$($y + 14)"
  $st.hop.Location = "$($W - 250),14"; $st.bar.Width = $W - 320; $f.Invalidate(); Paint-Kb $st }
function Paint-Kb($st) {
  foreach ($e in $st.map.GetEnumerator()) { $l = $e.Value; if ($st.got.ContainsKey($e.Key)) { if ($e.Key -eq $st.cur) { $l.BackColor = [Drawing.Color]::FromArgb(227, 6, 19) } else { $l.BackColor = [Drawing.Color]::FromArgb(31, 95, 208) }; $l.ForeColor = 'White' } elseif ($st.none.ContainsKey($e.Key)) { $l.BackColor = [Drawing.Color]::FromArgb(214, 221, 232); $l.ForeColor = [Drawing.Color]::FromArgb(140, 152, 172) } elseif ($l.AccessibleDescription -eq 'o') { $l.BackColor = [Drawing.Color]::FromArgb(240, 244, 250); $l.ForeColor = [Drawing.Color]::FromArgb(110, 128, 160) } else { $l.BackColor = [Drawing.Color]::White; $l.ForeColor = [Drawing.Color]::FromArgb(11, 31, 58) }; $l.Invalidate() }
  $k = Kb-Ket $st; $st.dem.Text = "Đã nhận $($k.n)/$($k.can) phím$(if ($k.miss.Count) { '' } else { ' - đủ hết, bàn phím tốt' })"; $st.bar.Tag = $(if ($k.can) { [double]$k.n / $k.can } else { 0 }); $st.bar.Invalidate()
  $st.info.Text = 'Xanh dương = đã nhận    Đỏ = phím vừa bấm    Nhạt = máy có thể không có (bấm vào phím để đánh dấu)    Fn: bấm Fn + phím âm lượng'
  foreach ($b in $st.btn) { $b.BackColor = $(if ($b.AccessibleName -eq $st.kieu) { [Drawing.Color]::FromArgb(31, 95, 208) } else { $script:KbDeck }); $b.ForeColor = $(if ($b.AccessibleName -eq $st.kieu) { [Drawing.Color]::White } else { [Drawing.Color]::FromArgb(11, 31, 58) }) } }
function Kb-Ket($st) { $miss = @(); $vang = @(); $n = 0; $can = 0
  foreach ($e in $st.map.GetEnumerator()) { $sc = $e.Key; $l = $e.Value; $opt = ($l.AccessibleDescription -eq 'o')
    $tn = $(if ($KBTEN.ContainsKey($sc)) { $KBTEN[$sc] } else { $l.Text }); if ($st.got.ContainsKey($sc)) { $n++; $can++ } elseif ($st.none.ContainsKey($sc) -or $opt) { $vang += $tn } else { $miss += $tn; $can++ } }
  [pscustomobject]@{ n = $n; can = $can; miss = @($miss); vang = @($vang | Select-Object -Unique) } }
$runKb = {
  if ($script:HasTestUI) { Show-KbTest; return }
  $au = Get-KbAuto; Write-AppLog "ban phim: tu chon $($au.kieu)$(if ($au.so) { ' + phim so' })$(if ($au.gon) { ' (gon)' }) | $($au.nguon)"
  $f = New-Object LPKeyForm; $f.Text = 'Test bàn phím - bấm lần lượt từng phím (đóng cửa sổ khi xong)'; $f.StartPosition = 'CenterParent'; $f.BackColor = [Drawing.Color]::White; $f.Font = New-Object Drawing.Font('Segoe UI', 9)
  $st = [pscustomobject]@{ kieu = $au.kieu; so = $au.so; gon = $au.gon; got = @{}; none = @{}; map = @{}; la = @{}; info = $null; btn = @(); f = $f; cur = -1; deck = $null; dem = $null; bar = $null; hop = $null; vua = $null; ma = $null }; $script:KbSt = $st
  $st.info = New-Object Windows.Forms.Label; $st.info.AutoSize = $true; $st.info.ForeColor = [Drawing.Color]::FromArgb(110, 128, 160); $f.Controls.Add($st.info)
  # 06/12: phan dau - dai do/xanh, ten man, so phim, thanh tien do, o "Phim vua bam"; khung than may ve sau ban phim
  $f.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.FillRectangle((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(31, 95, 208))), 0, 0, $s.ClientSize.Width, 5); $g.FillRectangle((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(227, 6, 19))), 0, 0, [int]($s.ClientSize.Width * 0.18), 5)
    $r = $script:KbSt.deck; if ($r) { $p = New-Object Drawing.Drawing2D.GraphicsPath; $d = 32; $p.AddArc($r.X, $r.Y, $d, $d, 180, 90); $p.AddArc($r.Right - $d, $r.Y, $d, $d, 270, 90); $p.AddArc($r.Right - $d, $r.Bottom - $d, $d, $d, 0, 90); $p.AddArc($r.X, $r.Bottom - $d, $d, $d, 90, 90); $p.CloseFigure(); $g.FillPath((New-Object Drawing.SolidBrush($script:KbDeck)), $p); $p.Dispose() } })
  $l1 = New-Object Windows.Forms.Label; $l1.Text = 'TEST BÀN PHÍM'; $l1.Font = New-Object Drawing.Font('Segoe UI', 14, [Drawing.FontStyle]::Bold); $l1.ForeColor = [Drawing.Color]::FromArgb(11, 31, 58); $l1.AutoSize = $true; $l1.Location = '30,14'; $f.Controls.Add($l1)
  $l2 = New-Object Windows.Forms.Label; $l2.Text = 'laptopplus.vn'; $l2.ForeColor = [Drawing.Color]::FromArgb(227, 6, 19); $l2.AutoSize = $true; $l2.Location = '33,44'; $f.Controls.Add($l2)
  $st.dem = New-Object Windows.Forms.Label; $st.dem.Font = New-Object Drawing.Font('Segoe UI', 12, [Drawing.FontStyle]::Bold); $st.dem.ForeColor = [Drawing.Color]::FromArgb(11, 31, 58); $st.dem.AutoSize = $true; $st.dem.Location = '30,72'; $f.Controls.Add($st.dem)
  $st.bar = New-Object LPCanvas; $st.bar.Location = '34,108'; $st.bar.Size = '600,12'; $st.bar.Tag = 0.0; $f.Controls.Add($st.bar)
  $st.bar.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.Clear([Drawing.Color]::White); $w = $s.Width - 1; $v = [double]$s.Tag
    $g.FillRectangle((New-Object Drawing.SolidBrush($script:KbDeck)), 0, 2, $w, 8); $x = [int]($w * $v); if ($x -gt 0) { $g.FillRectangle((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(31, 95, 208))), 0, 2, $x, 8); $g.FillEllipse((New-Object Drawing.SolidBrush([Drawing.Color]::FromArgb(227, 6, 19))), ([Math]::Max(0, $x - 6)), 0, 12, 12) } })
  $st.hop = New-Object Windows.Forms.Panel; $st.hop.Size = '216,96'; $st.hop.BackColor = $script:KbDeck; $f.Controls.Add($st.hop)
  $lh = New-Object Windows.Forms.Label; $lh.Text = 'Phím vừa bấm'; $lh.ForeColor = [Drawing.Color]::FromArgb(110, 128, 160); $lh.AutoSize = $true; $lh.Location = '12,8'; $st.hop.Controls.Add($lh)
  $st.vua = New-Object Windows.Forms.Label; $st.vua.Text = '-'; $st.vua.Font = New-Object Drawing.Font('Segoe UI', 20, [Drawing.FontStyle]::Bold); $st.vua.ForeColor = [Drawing.Color]::FromArgb(11, 31, 58); $st.vua.AutoSize = $true; $st.vua.Location = '10,30'; $st.hop.Controls.Add($st.vua)
  $st.ma = New-Object Windows.Forms.Label; $st.ma.Text = ''; $st.ma.ForeColor = [Drawing.Color]::FromArgb(110, 128, 160); $st.ma.AutoSize = $true; $st.ma.Location = '12,72'; $st.hop.Controls.Add($st.ma)
  $x = 230; foreach ($kk in @(@('ANSI', 'US'), @('ISO', 'UK'), @('JIS', 'Nhật'))) { $b = New-Object Windows.Forms.Button; $b.Text = $kk[1]; $b.AccessibleName = $kk[0]; $b.FlatStyle = 'Flat'; $b.Location = "$x,16"; $b.Size = '84,30'; $b.TabStop = $false; $b.Add_Click({ $script:KbSt.kieu = $this.AccessibleName; Write-AppLog "ban phim: tho doi sang $($this.AccessibleName)"; Draw-Kb $script:KbSt.f $script:KbSt }); $f.Controls.Add($b); $st.btn += $b; $x += 78 }   # 26/11: ten nut de hieu
  $cS = New-Object Windows.Forms.CheckBox; $cS.Text = 'Có phím số'; $cS.AutoSize = $true; $cS.Location = "$($x + 10),22"; $cS.Checked = $st.so; $cS.TabStop = $false; $cS.Add_CheckedChanged({ $script:KbSt.so = $this.Checked; Draw-Kb $script:KbSt.f $script:KbSt }); $f.Controls.Add($cS); $st | Add-Member -NotePropertyName cS -NotePropertyValue $cS
  $cG = New-Object Windows.Forms.CheckBox; $cG.Text = 'Bàn phím laptop gọn (có thể thiếu Home, End, PgUp, PgDn, Ins, Ctrl phải)'; $cG.AutoSize = $true; $cG.Location = "$($x + 120),22"; $cG.Checked = $st.gon; $cG.TabStop = $false; $cG.Add_CheckedChanged({ $script:KbSt.gon = $this.Checked; Draw-Kb $script:KbSt.f $script:KbSt }); $f.Controls.Add($cG)
  Draw-Kb $f $st
  $f.add_ScanDown({ param($s, $sc) $st = $script:KbSt; $sc = [int]$sc
    if ($st.kieu -ne 'JIS' -and $KBJIS -contains $sc) { $st.kieu = 'JIS'; Write-AppLog 'ban phim: thay phim chi JIS co -> doi sang JIS'; Draw-Kb $st.f $st }
    elseif ($st.kieu -eq 'ANSI' -and $KBISO -contains $sc) { $st.kieu = 'ISO'; Write-AppLog 'ban phim: thay phim chi ISO co -> doi sang ISO'; Draw-Kb $st.f $st }
    if (-not $st.so -and $KBNP -contains $sc -and -not $st.map.ContainsKey($sc)) { $st.so = $true; $st.cS.Checked = $true; Write-AppLog 'ban phim: thay phim so -> bat phim so' }
    if ($KBFN -contains $sc -and $st.map.ContainsKey(0x2FF)) { $st.got[0x2FF] = 1; $st.none.Remove(0x2FF); $st.vua.Text = 'Fn'; $st.ma.Text = ("Fn + phím media, mã 0x{0:X}" -f $sc); $st.cur = 0x2FF; Paint-Kb $st; return }
    $st.vua.Text = $(if ($st.map.ContainsKey($sc)) { $(if ($KBTEN.ContainsKey($sc)) { $KBTEN[$sc] } else { $st.map[$sc].Text }) } else { '?' }); $st.ma.Text = ("mã 0x{0:X}" -f $sc); $st.cur = $sc
    if ($st.map.ContainsKey($sc)) { $st.got[$sc] = 1; $st.none.Remove($sc) } elseif (-not $st.la.ContainsKey($sc)) { $st.la[$sc] = 1; Write-AppLog ("ban phim: ma phim ngoai so do: 0x{0:X}" -f $sc) }; Paint-Kb $st })   # 26/11: ghi ma phim la de biet phim nao thieu
  if ($script:KbThu) { & $script:KbThu $f }   # chi de thu: bom ma phim
  [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form))
  $k = Kb-Ket $st; $ten = "$($st.kieu)$(if ($st.so) { ', có phím số' })"
  $script:Note['kb'] = $(if ($k.miss.Count) { "Chưa nhận: $($k.miss -join ' ')." } else { "Nhận đủ $($k.n) phím ($ten)." }) + $(if ($k.vang.Count) { " Máy không có phím này: $($k.vang -join ' ')." } else { '' })
  Write-AppLog "ban phim: $ten | nhan $($k.n)/$($k.can) | chua nhan: $($k.miss -join ' ') | may khong co: $($k.vang -join ' ')"
  if (-not $k.miss.Count) { Set-Test 'kb' 'ok' $script:Note['kb'] } else { Set-Test 'kb' 'warn' $script:Note['kb']; Ask-Result 'kb' }
}
Add-TestRow (T 'kb') $runKb 'Mở bàn phím ảo, bấm từng phím. Phím nhận sẽ chuyển xanh.'

# --- man hinh
$runScreen = {
  $f = New-Object Windows.Forms.Form; $f.FormBorderStyle = 'None'; $f.WindowState = 'Maximized'; $f.TopMost = $true; $f.KeyPreview = $true; $f.Cursor = [Windows.Forms.Cursors]::Hand
  $script:si = 0
  $script:TouchChecked = $null   # 03/12: reset de biet lan test nay co thuc su to o cam ung khong (xem Ask-Result)
  $f.Add_Paint({ param($s, $e) $g = $e.Graphics; $r = $s.ClientRectangle
    switch ($script:si) {
      0 { $g.Clear([Drawing.Color]::Red) } 1 { $g.Clear([Drawing.Color]::Lime) } 2 { $g.Clear([Drawing.Color]::Blue) } 3 { $g.Clear([Drawing.Color]::White) } 4 { $g.Clear([Drawing.Color]::Black) } 5 { $g.Clear([Drawing.Color]::Gray) }
      6 { $br = New-Object Drawing.Drawing2D.LinearGradientBrush($r, [Drawing.Color]::Black, [Drawing.Color]::White, 0.0); $g.FillRectangle($br, $r) }
      7 { $br = New-Object Drawing.Drawing2D.HatchBrush([Drawing.Drawing2D.HatchStyle]::SmallCheckerBoard, [Drawing.Color]::Black, [Drawing.Color]::White); $g.FillRectangle($br, $r) }
    }
    if ($script:si -eq 0) { $g.DrawString('Bấm chuột hoặc phím cách để đổi màu · Esc để thoát', (New-Object Drawing.Font('Segoe UI', 14)), [Drawing.Brushes]::White, 20, 20) } })
  $next = { $script:si++; if ($script:si -gt 7) { $f.Close() } else { $f.Invalidate() } }
  $f.Add_MouseClick($next); $f.Add_KeyDown({ param($s, $e) if ($e.KeyCode -eq 'Escape') { $f.Close() } else { & $next } })
  [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form))
  $cu = ''
  try {
    . (Join-Path $Root 'tools\TmnCamUng.ps1')
    $ti = Get-TmnCamUng
    $laSurface = "$((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Model)" -match 'Surface'
    if ($ti.Present -or $laSurface) {
      $r = Invoke-TmnCamUng -Owner $form -Present $ti.Present
      $script:TouchChecked = @{ filled = $r.Filled; total = $r.Total }   # 03/12: de Ask-Result biet 0 o thi khong tinh Dat
      $cu = "Cảm ứng: tô $($r.Filled)/$($r.Total) ô, nhiều nhất $($r.Contacts) ngón" + $(if ($r.Pen) { ', bút có nhận' } else { '' }) + $(if (-not $ti.Present) { ' (Windows không báo có màn cảm ứng)' } else { '' })
      Write-AppLog "cam ung: co=$($ti.Present) toida=$($ti.Max) o=$($r.Filled)/$($r.Total) ngon=$($r.Contacts) but=$($r.Pen)"
    }
  } catch { Write-AppLog "cam ung loi: $($_.Exception.Message)"; $cu = 'Không mở được phần thử cảm ứng' }
  $script:Note['screen'] = $cu
  $status.Text = 'Màn hình: có điểm chết, hở sáng, ám màu hay sọc không? ' + $(if ($cu) { "$cu. " } else { '' }) + 'Bấm Đạt hoặc Lỗi.'
}
Add-TestRow (T 'screen') $runScreen 'Phủ 8 màu toàn màn hình. Tìm chấm không đổi màu, hở sáng ở viền khi nền đen, sọc, ố vàng. Máy có cảm ứng: sau đó tô lưới bằng ngón tay.'

$script:HasTestUI = $false; $TuiF = Join-Path $Root 'tools\TmnTestUI.ps1'; if (Test-Path $TuiF) { try { . $TuiF; $script:HasTestUI = $true } catch { Write-AppLog "TESTUI: $($_.Exception.Message)" } }
# --- loa
$runSpk = {
  if ($script:HasTestUI) { Show-SpkTest; return }
  $status.Text = 'Đang phát loa TRÁI...'; $form.Refresh(); [LPAudio]::Tone(-1, 440, 440, 1.5); Start-Sleep -Milliseconds 1800
  $status.Text = 'Đang phát loa PHẢI...'; $form.Refresh(); [LPAudio]::Tone(1, 660, 660, 1.5); Start-Sleep -Milliseconds 1800
  $status.Text = 'Đang quét tần số từ trầm lên cao (loa rè sẽ lộ ở đoạn trầm)...'; $form.Refresh(); [LPAudio]::Tone(0, 60, 12000, 6); Start-Sleep -Milliseconds 6200
  $status.Text = 'Loa: trái nghe tiếng trầm hơn, phải tiếng cao hơn. Đúng bên, không rè thì bấm Đạt.'
  try { Write-AppLog ("loa: da phat thu | so thiet bi phat (waveOut): {0}" -f [LPAudio]::waveOutGetNumDevs()) } catch {}
}
Add-TestRow (T 'spk') $runSpk 'Phát tiếng ở loa trái, loa phải, rồi quét tần số. Rút tai nghe, âm lượng ~70%.'

# --- micro
$runMic = {
  if ($script:HasTestUI) { Show-MicTest; return }
  $wav = Join-Path $env:TEMP 'lp-mic.wav'; Remove-Item $wav -ErrorAction Ignore
  # 22/11: thu bang waveIn truoc (chay ca tren USB boot moi khong co mciwave), loi thi moi dung MCI nhu cu
  $wi = [LPAudio]::RecStart(4.5); $mci = $false
  if ($wi -ne 0) { [void][LPAudio]::Mci('close lprec'); $rc = [LPAudio]::Mci('open new type waveaudio alias lprec'); $mci = ($rc -eq 0)
    if (-not $mci) { $script:Note['mic'] = $(if ($script:InPE -and [LPAudio]::waveInGetNumDevs() -eq 0) { 'Không thấy micro (USB boot chưa có driver âm thanh cho máy này)' } else { 'Không mở được micro' }); Write-AppLog "mic: waveIn ma $wi, MCI ma $rc"; Set-Test 'mic' 'bad' $script:Note['mic']; return }
    [void][LPAudio]::Mci('set lprec bitspersample 16 channels 1 samplespersec 44100'); [void][LPAudio]::Mci('record lprec') }
  $t0 = Get-Date; while (((Get-Date) - $t0).TotalSeconds -lt 4) { $status.Text = "Đang ghi âm, hãy nói vài câu... $([int](4 - ((Get-Date) - $t0).TotalSeconds))s"; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
  if ($mci) { [void][LPAudio]::Mci('stop lprec'); [void][LPAudio]::Mci("save lprec `"$wav`""); [void][LPAudio]::Mci('close lprec') } else { [void][LPAudio]::RecSave($wav) }
  if (-not (Test-Path $wav)) { $script:Note['mic'] = 'Không ghi được âm'; Set-Test 'mic' 'bad' $script:Note['mic']; return }
  $pk = [math]::Round([LPAudio]::PeakPercent($wav))
  $script:Note['mic'] = "Mức thu lớn nhất $pk%"
  $status.Text = "Đang phát lại đoạn vừa ghi (mức thu $pk%)..."; [LPAudio]::PlayFile($wav)
  if ($pk -lt 3) { $status.Text = "Micro gần như không thu được tiếng (mức $pk%). Kiểm tra micro có bị tắt không."; }
  else { $status.Text = "Micro thu được tiếng (mức $pk%). Nghe lại rõ thì bấm Đạt." }
  Ask-Result 'mic'
}
Add-TestRow (T 'mic') $runMic 'Ghi âm 4 giây rồi phát lại. Nghe rõ giọng là micro và loa đều tốt.'

# --- webcam
# 02/12 sep: mo Camera khong hoi "Let Camera access your microphone?" moi lan test (ho so moi chua co quyet dinh nao)
function Tmn-ChoPhepCameraKhongHoi {
  try {
    foreach ($loai in 'webcam', 'microphone') {
      $k = "HKCU:\Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\$loai"
      if (-not (Test-Path $k)) { New-Item $k -Force | Out-Null }
      Set-ItemProperty $k -Name Value -Value 'Allow' -Type String -Force
      $kp = Join-Path $k 'Microsoft.WindowsCamera_8wekyb3d8bbwe'; if (-not (Test-Path $kp)) { New-Item $kp -Force | Out-Null }
      Set-ItemProperty $kp -Name Value -Value 'Allow' -Type String -Force
    }
  } catch {}
}
$runCam = {
  $cams = (A $script:Data.cam) -join ', '
  Tmn-ChoPhepCameraKhongHoi
  try { Start-Process 'microsoft.windows.camera:' ; $status.Text = "Đã mở ứng dụng Camera. $(if ($cams) { "Máy có: $cams. " })Hình rõ, không sọc, không tối thì bấm Đạt." }
  catch { Msg 'Không mở được ứng dụng Camera của Windows. Hãy mở Zalo hoặc Meet để thử webcam.' }
}
Add-TestRow (T 'cam') $runCam 'Mở ứng dụng Camera của Windows. Một số máy có công tắc hoặc nắp che webcam.'

# --- touchpad
$runTouch = {
  $f = New-Object Windows.Forms.Form; $f.Text = 'Test touchpad - vẽ khắp khung, thử nhấp trái, nhấp phải, cuộn 2 ngón'; $f.Size = '900,600'; $f.StartPosition = 'CenterParent'
  $c = New-Object LPCanvas; $c.Dock = 'Fill'; $c.BackColor = [Drawing.Color]::FromArgb(238,240,244); $f.Controls.Add($c)
  $lb = New-Object Windows.Forms.Label; $lb.Dock = 'Bottom'; $lb.Height = 30; $lb.Text = 'Nhấp trái: chưa · Nhấp phải: chưa · Cuộn: chưa'; $f.Controls.Add($lb)
  $script:tc = @{ l = $false; r = $false; w = $false; last = $null }; $bmp = New-Object Drawing.Bitmap(1920, 1200); $gg = [Drawing.Graphics]::FromImage($bmp); $gg.SmoothingMode = 'AntiAlias'; $pen = New-Object Drawing.Pen($RED, 3)
  $upd = { $lb.Text = "Nhấp trái: $(if ($script:tc.l) { '✓' } else { 'chưa' }) · Nhấp phải: $(if ($script:tc.r) { '✓' } else { 'chưa' }) · Cuộn: $(if ($script:tc.w) { '✓' } else { 'chưa' })" }
  $c.Add_Paint({ param($s, $e) $e.Graphics.DrawImage($bmp, 0, 0) })
  $c.Add_MouseMove({ param($s, $e) if ($script:tc.last) { $gg.DrawLine($pen, $script:tc.last, $e.Location); $c.Invalidate() }; $script:tc.last = $e.Location })
  $c.Add_MouseLeave({ $script:tc.last = $null })
  $c.Add_MouseDown({ param($s, $e) if ($e.Button -eq 'Left') { $script:tc.l = $true }; if ($e.Button -eq 'Right') { $script:tc.r = $true }; & $upd })
  $c.Add_MouseWheel({ $script:tc.w = $true; & $upd })
  $f.Add_Shown({ $c.Focus() })
  [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form))
  $script:Note['touch'] = "Nhấp trái $(if ($script:tc.l) { 'OK' } else { 'chưa' }), phải $(if ($script:tc.r) { 'OK' } else { 'chưa' }), cuộn $(if ($script:tc.w) { 'OK' } else { 'chưa' })"
  $status.Text = "Touchpad: $($script:Note['touch']). Nét vẽ liền, không giật thì bấm Đạt."
}
Add-TestRow (T 'touch') $runTouch 'Vẽ khắp khung. Nét liền không giật, nhấp trái phải và cuộn 2 ngón đều nhận.'

# --- USB
$runUsb = {
  $f = New-Object Windows.Forms.Form; $f.Text = 'Test cổng USB - cắm lần lượt USB/chuột vào TỪNG cổng'; $f.Size = '700,420'; $f.StartPosition = 'CenterParent'
  $lst = New-Object Windows.Forms.ListBox; $lst.Dock = 'Fill'; $f.Controls.Add($lst)
  $lb = New-Object Windows.Forms.Label; $lb.Dock = 'Top'; $lb.Height = 46; $lb.Text = 'Cắm thiết bị vào từng cổng USB (cả USB-C). Mỗi lần cắm, thiết bị mới sẽ hiện bên dưới. Cổng nào cắm mà không hiện là cổng lỗi.'; $f.Controls.Add($lb)
  $getIds = { @(Get-CimInstance Win32_PnPEntity -Filter "PNPDeviceID LIKE 'USB%' OR PNPDeviceID LIKE 'USBSTOR%' OR PNPDeviceID LIKE 'HID%'" | ForEach-Object { "$($_.PNPDeviceID)|$($_.Name)" }) }
  $script:usbBase = & $getIds; $script:usbCount = 0
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 1500
  $tm.Add_Tick({ $now = & $getIds; $new = @($now | Where-Object { $script:usbBase -notcontains $_ }); foreach ($x in $new) { $nm = ($x -split '\|', 2)[1]; if ($nm) { $script:usbCount++; $lst.Items.Insert(0, "$(Get-Date -Format HH:mm:ss)  Đã nhận: $nm") } }; $script:usbBase = $now })
  $tm.Start(); [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)); $tm.Stop()
  $script:Note['usb'] = "Nhận $($script:usbCount) thiết bị khi cắm thử"
  $status.Text = "USB: $($script:Note['usb']). Cổng nào cũng nhận thì bấm Đạt."
}
Add-TestRow (T 'usb') $runUsb 'Cắm USB hoặc chuột vào từng cổng, app báo ngay khi máy nhận.'

# --- wifi
$runWifi = {
  $wpk = Join-Path $Root 'desktop\tmn-wifi.ps1'   # 22/11 USB boot: chua noi Wi-Fi thi mo man chon mang truoc
  if ($script:InPE -and (Test-Path $wpk) -and -not ((netsh wlan show interfaces | Out-String) -match '(?m)^\s+State\s*:\s*connected')) { $status.Text = 'Chọn mạng Wi‑Fi để thử...'; try { $wp = Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$wpk`"" -WindowStyle Hidden -PassThru; $null = $wp.Handle; while (-not $wp.HasExited) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 } } catch {} }
  $status.Text = 'Đang kiểm tra Wi‑Fi và Internet...'; $form.Refresh()
  try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {}   # 25/11: ten wifi co dau
  $info = (netsh wlan show interfaces) | Where-Object { $_ -match '^\s+(State|SSID|Signal|Radio type|Receive rate|Trạng thái|Tín hiệu|Loại radio)\s*:' } | ForEach-Object { $_.Trim() -replace '^State\s*:\s*connected', 'Trạng thái: đã nối' -replace '^State\s*:\s*disconnected', 'Trạng thái: chưa nối' -replace '^State\s*:', 'Trạng thái:' -replace '^SSID\s*:', 'Tên mạng:' -replace '^Radio type\s*:\s*802\.11ax', 'Chuẩn: Wi-Fi 6 (802.11ax)' -replace '^Radio type\s*:\s*802\.11ac', 'Chuẩn: Wi-Fi 5 (802.11ac)' -replace '^Radio type\s*:\s*802\.11n', 'Chuẩn: Wi-Fi 4 (802.11n)' -replace '^Radio type\s*:\s*802\.11be', 'Chuẩn: Wi-Fi 7 (802.11be)' -replace '^Radio type\s*:', 'Chuẩn:' -replace '^Signal\s*:', 'Sóng:' -replace '^Receive rate \(Mbps\)\s*:', 'Tốc độ nhận (Mbps):' -replace '\s+:\s*', ': ' }
  $ping = Test-Connection 8.8.8.8 -Count 3 -ErrorAction SilentlyContinue
  $ms = if ($ping) { [math]::Round(($ping | Measure-Object ResponseTime -Average).Average) } else { $null }
  $txt = ($info -join "`n") + "`n`nInternet: " + $(if ($ms -ne $null) { "có, ping $ms ms" } else { 'KHÔNG kết nối được' })
  $script:Note['wifi'] = (($info | Where-Object { $_ -match 'Sóng|Tín hiệu' }) -join ' ') + $(if ($ms -ne $null) { " · ping $ms ms" } else { ' · không có Internet' })
  Msg $txt
  $wst = if ($ms -ne $null) { 'ok' } elseif (($info -join ' ') -match 'đã nối|kết nối') { 'warn' } else { 'bad' }; Set-Test 'wifi' $wst $script:Note['wifi']
  $status.Text = 'Wi‑Fi: đã chấm theo kết nối Internet. Sóng trên 60% khi ngồi gần cục phát là tốt.'
}
Add-TestRow (T 'wifi') $runWifi 'Đọc trạng thái Wi‑Fi, cường độ sóng, chuẩn Wi‑Fi và thử kết nối Internet.'

# --- bluetooth
$runBt = { try { Start-Process 'ms-settings:bluetooth' } catch {}; $status.Text = "Bluetooth: $(((A $script:Data.bt) -join ', '))  Bật và kết nối thử tai nghe/điện thoại, rồi bấm Đạt hoặc Lỗi." }
Add-TestRow (T 'bt') $runBt 'Mở cài đặt Bluetooth để kết nối thử tai nghe hoặc điện thoại.'

# --- sac, hao pin
$runCharge = {
  $b = Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction SilentlyContinue | Select-Object -First 1
  $full = $null
  # 05/12: Surface Pro 7+ trong boot khong co root\wmi BatteryStatus (pin chi doc duoc qua driver pin, LHM) -> lay so tu LHM
  if (-not $b) { $lbv = @{}; foreach ($s in @(Get-Sensors | Where-Object { $_.hwType -eq 'Battery' })) { if (-not $lbv.ContainsKey($s.name)) { $lbv[$s.name] = [double]$s.value } }
    if ($lbv.Count) { $cr = [double]$lbv['Charge Rate']; $dr = [double]$lbv['Discharge Rate']; $wb = Get-CimInstance Win32_Battery -ErrorAction SilentlyContinue | Select-Object -First 1
      $on = $(if ($cr -gt 0) { $true } elseif ($dr -gt 0) { $false } elseif ($wb) { $wb.BatteryStatus -eq 2 -or $wb.BatteryStatus -ge 6 } else { $true })
      $b = [pscustomobject]@{ PowerOnline = $on; Charging = ($cr -gt 0); Discharging = ($dr -gt 0); RemainingCapacity = [int]$lbv['Remaining Capacity']; DischargeRate = [int]($dr * 1000); ChargeRate = [int]($cr * 1000); Voltage = [int]([double]$lbv['Voltage'] * 1000) }
      $full = [int]$(if ($lbv['Fully-Charged Capacity']) { $lbv['Fully-Charged Capacity'] } else { $lbv['Full Charged Capacity'] }) } }
  # 06/12: WMI + LHM deu trong (Surface SP7+ trong boot) -> doc trang thai thang driver pin (lib\TmnPin.cs, cung nguon voi o Pin da dat)
  if (-not $b) { try { $chCs = Join-Path $LibDir 'TmnPin.cs'; if (-not ('TmnPin' -as [type]) -and (Test-Path $chCs)) { Add-Type -Path $chCs -ErrorAction Stop }
      $chP = @([TmnPin]::Read(2000) | Where-Object { $_.HasStatus -and $_.Remaining -gt 0 -and $_.Remaining -lt 1000000 }) | Select-Object -First 1
      if ($chP) { $chR = $(if ($chP.Rate -eq [int]::MinValue) { 0 } else { [int]$chP.Rate })
        $b = [pscustomobject]@{ PowerOnline = [bool]($chP.PowerState -band 1); Charging = [bool]($chP.PowerState -band 4); Discharging = [bool]($chP.PowerState -band 2); RemainingCapacity = [int]$chP.Remaining; DischargeRate = $(if ($chR -lt 0) { -$chR } else { 0 }); ChargeRate = $(if ($chR -gt 0) { $chR } else { 0 }); Voltage = $(if ($chP.Voltage -lt 100000) { [int]$chP.Voltage } else { 0 }) }
        if ($chP.Full -gt 0 -and $chP.Full -lt 1000000) { $full = [int]$chP.Full }
        Write-AppLog ("sac pin ioctl: trang thai {0} con {1} toc do {2} mW dien ap {3}" -f $chP.PowerState, $chP.Remaining, $chR, $chP.Voltage) } } catch { Write-AppLog "sac pin ioctl loi: $($_.Exception.Message)" } }
  if (-not $b) { Msg 'Không đọc được trạng thái pin.'; return }
  if (-not $full) { $full = (Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction SilentlyContinue | Select-Object -First 1).FullChargedCapacity }
  $t = "Cắm sạc: $(if ($b.PowerOnline) { 'CÓ' } else { 'không' })`nĐang sạc: $(if ($b.Charging) { 'có' } else { 'không' })`nDung lượng còn: $($b.RemainingCapacity) mWh / $full mWh`nĐiện áp: $([math]::Round($b.Voltage/1000,2)) V"
  if ($b.Discharging -and $b.DischargeRate -gt 0) { $h = [math]::Round($b.RemainingCapacity / $b.DischargeRate, 1); $hf = [math]::Round($full / $b.DischargeRate, 1); $t += "`nĐang tiêu thụ: $([math]::Round($b.DischargeRate/1000,1)) W`nƯớc tính còn dùng: $h giờ (pin đầy: ~$hf giờ với tải hiện tại)"; $script:Note['charge'] = "Tiêu thụ $([math]::Round($b.DischargeRate/1000,1)) W, pin đầy ~$hf giờ"
    if (-not ($script:BatMeas -and $script:BatMeas.src -eq 'batlog')) { $script:BatMeas = @{ w = $b.DischargeRate / 1000; min = 0.1; rem = $b.RemainingCapacity; src = 'charge' }; Refresh-Battery } }
  if ($b.Charging -and $b.ChargeRate -gt 0) { $t += "`nCông suất sạc vào: $([math]::Round($b.ChargeRate/1000,1)) W"; $script:Note['charge'] = "Sạc vào $([math]::Round($b.ChargeRate/1000,1)) W" }
  $t += "`n`nCách test: rút sạc rồi bấm lại để xem thời gian dùng; cắm sạc rồi bấm lại để xem có sạc vào không. Lắc nhẹ jack sạc, nếu chập chờn là chân sạc lỏng."
  $cst = if ($b.PowerOnline -and ($b.Charging -or $b.RemainingCapacity -ge $full * 0.97)) { 'ok' } elseif (-not $b.PowerOnline -and $b.Discharging) { 'ok' } else { 'warn' }
  $cn = if ($b.Charging -and $b.ChargeRate -gt 0) { "sạc vào $([math]::Round($b.ChargeRate/1000,1)) W" } elseif ($b.PowerOnline) { 'cắm sạc, pin gần đầy' } elseif ($b.Discharging) { if ($b.DischargeRate -gt 0 -and $b.DischargeRate -lt 500000) { "đang chạy pin $([math]::Round($b.DischargeRate/1000,1)) W" } else { 'đang chạy pin' } } else { 'cắm sạc nhưng không thấy sạc vào' }
  Set-Test 'charge' $cst $cn
  Msg $t
}
Add-TestRow (T 'charge') $runCharge 'Đọc công suất tiêu thụ, ước tính thời gian dùng pin, kiểm tra sạc có vào không.'

# --- test nong CPU
# 05/12 vong 14: trang test GPU mo bang ho so rieng (Edge --user-data-dir, Firefox -profile -no-remote) de tat dung trinh duyet app mo, khong dung trinh duyet nguoi dung;
# Firefox: tat hop 'Welcome to Firefox'/dieu khoan lan dau bang user.js. Tat: giet theo duong dan ho so trong dong lenh (Firefox doi tien trinh nen pid ban dau khong du)
function Start-TmnGpuPage($exe, $file, [switch]$Full) {
  if (-not $exe) { return $null }
  if ($exe -match 'msedge') { $fs = $(if ($Full) { ' --start-fullscreen' } else { '' }); return (Start-Process $exe -ArgumentList "--user-data-dir=`"$env:TEMP\tmn-gpu-edge`" --no-first-run --no-default-browser-check --new-window$fs --ignore-gpu-blocklist `"$file`"" -PassThru) }
  $ffDir = Join-Path $env:TEMP 'tmn-gpu-ff'; New-Item -ItemType Directory -Force $ffDir | Out-Null
  $ffPrefs = @('browser.aboutwelcome.enabled|false', 'browser.preonboarding.enabled|false', 'trailhead.firstrun.didSeeAboutWelcome|true', 'browser.startup.homepage_override.mstone|"ignore"', 'startup.homepage_welcome_url|""', 'startup.homepage_welcome_url.additional|""', 'browser.shell.checkDefaultBrowser|false', 'datareporting.policy.dataSubmissionEnabled|false', 'datareporting.policy.dataSubmissionPolicyBypassNotification|true', 'datareporting.policy.firstRunURL|""', 'toolkit.telemetry.reportingpolicy.firstRun|false', 'termsofuse.bypassNotification|true', 'browser.rights.3.shown|true', 'browser.tabs.warnOnClose|false', 'browser.sessionstore.resume_from_crash|false', 'webgl.disabled|false', 'webgl.force-enabled|true', 'app.update.enabled|false')
  $ujs = ($ffPrefs | ForEach-Object { $kv = $_ -split '\|', 2; "user_pref(`"$($kv[0])`", $($kv[1]));" }) -join "`r`n"
  [IO.File]::WriteAllText((Join-Path $ffDir 'user.js'), $ujs, (New-Object Text.UTF8Encoding($false)))
  $ka = ''   # khong dung -kiosk: tho can dong duoc cua so bang chuot
  return (Start-Process $exe -ArgumentList "-no-remote -profile `"$ffDir`"$ka -new-window `"$file`"" -PassThru)
}
function Stop-TmnGpuPage($proc) {
  if ($proc -and -not $proc.HasExited) { try { & taskkill.exe /PID $proc.Id /T /F 2>$null | Out-Null } catch {} }
  try { Get-CimInstance Win32_Process -Filter "Name='firefox.exe' OR Name='msedge.exe'" -ErrorAction Stop | Where-Object { "$($_.CommandLine)" -match 'tmn-gpu-ff|tmn-gpu-edge' } | ForEach-Object { try { Stop-Process -Id $_.ProcessId -Force -ErrorAction Stop } catch {} } } catch { Write-AppLog "tat trang GPU: $($_.Exception.Message)" }
}
$runStress = {
  if (-not (Open-LHM)) { Msg 'Không đọc được cảm biến nhiệt độ (thiếu thư viện hoặc chưa chạy quyền quản trị).'; return }
  $dur = 120; $script:EscHit = $false   # 2 phut, khong hoi; Esc de dung
  # 05/12 B7: nut 'Test nong CPU+GPU' dat $script:StressGpu: chay kem trang test GPU (WebGL, Firefox trong boot / Edge trong Windows) 90 giay, ghi nhiet GPU
  $cgOn = ([bool]$script:StressGpu -or [bool]$env:TMN_TEST_CPUGPU); $script:StressGpu = $false; $gProc = $null; $gTemps = @()
  if ($cgOn) { $dur = 90; try { $gf = Join-Path $env:TEMP 'lpcheck-gpu.html'; [IO.File]::WriteAllText($gf, $GPUHTML, (New-Object Text.UTF8Encoding($true)))
      $ge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe", 'X:\Program Files\Firefox\firefox.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1
      $gProc = Start-TmnGpuPage $ge $gf
      Write-AppLog "test nong CPU+GPU: trang GPU $(if ($gProc) { "pid $($gProc.Id)" } else { 'khong mo duoc' })" } catch { Write-AppLog "test nong CPU+GPU loi mo GPU: $($_.Exception.Message)" } }
  $n = [Environment]::ProcessorCount
  $p95 = Tool3-Exe 'prime95'; $p95Dir = $null; $p95Proc = $null
  if ($p95) { $p95Dir = Join-Path $env:TEMP 'tmn-prime95'; Remove-Item $p95Dir -Recurse -Force -ErrorAction SilentlyContinue; New-Item -ItemType Directory -Force $p95Dir | Out-Null
    Set-Content (Join-Path $p95Dir 'prime.txt') "StressTester=1`r`nUsePrimenet=0`r`nV24OptionsConverted=1`r`nV30OptionsConverted=1" -Encoding ASCII
    try { $p95Proc = Start-Process $p95 -ArgumentList '-t', "-W$p95Dir" -WorkingDirectory (Split-Path $p95) -WindowStyle Minimized -PassThru } catch { $p95Proc = $null } }
  $pool = [runspacefactory]::CreateRunspacePool(1, $n); $pool.Open(); $jobs = @()
  for ($i = 0; $i -lt $(if ($p95Proc) { 0 } else { $n }); $i++) { $ps = [powershell]::Create(); $ps.RunspacePool = $pool; [void]$ps.AddScript({ $x = 1.0; while ($true) { for ($k = 0; $k -lt 100000; $k++) { $x = [math]::Sqrt($x * $k + 1) } } }); $jobs += [pscustomobject]@{ ps = $ps; h = $ps.BeginInvoke() } }
  $temps = @(); $clks = @(); $pows = @(); $fans = @(); $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt $dur -and -not $script:EscHit) {
    $sn = Get-Sensors
    $t = $sn | Where-Object { $_.hwType -eq 'Cpu' -and $_.type -eq 'Temperature' } | Sort-Object value -Descending | Select-Object -First 1
    $c = @($sn | Where-Object { $_.hwType -eq 'Cpu' -and $_.type -eq 'Clock' -and $_.name -match 'Core' } | ForEach-Object { $_.value })
    if ($t) { $temps += $t.value }; if ($c.Count) { $clks += (($c | Measure-Object -Average).Average) }
    if ($cgOn) { $gt = $sn | Where-Object { $_.hwType -match 'Gpu' -and $_.type -eq 'Temperature' -and $_.name -notmatch '(?i)hot ?spot|junction|memory|vram' } | Sort-Object value -Descending | Select-Object -First 1; if ($gt) { $gTemps += [double]$gt.value } }
    $pw = $sn | Where-Object { $_.hwType -eq 'Cpu' -and $_.type -eq 'Power' -and $_.name -match 'Package' } | Select-Object -First 1; if ($pw) { $pows += [double]$pw.value }
    $fn = @($sn | Where-Object { $_.type -eq 'Fan' -and $_.value -gt 0 } | ForEach-Object { [double]$_.value }); if ($fn.Count) { $fans += ($fn | Measure-Object -Maximum).Maximum }
    $status.Text = "Test nóng {0}/{3} giây · CPU {1} · xung {2} · Esc để dừng" -f [int]((Get-Date) - $t0).TotalSeconds, $(if ($t -and $t.value -gt 0) { "$([math]::Round([double]$t.value))°C" } else { "nhiệt chưa đo được" }), $(if ($clks.Count -and $clks[-1] -gt 0) { "$([math]::Round([double]$clks[-1])) MHz" } else { "chưa đo được" }), $dur
    if ($temps.Count -gt 1 -and $temps.Count % 3 -eq 0) { Chart "Test nóng CPU: nhiệt độ °C (đỏ), xung MHz (xanh)" $temps '°C' $clks 'MHz' }
    for ($w = 0; $w -lt 10; $w++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
  }
  foreach ($j in $jobs) { $j.ps.Stop(); $j.ps.Dispose() }; $pool.Close()
  if ($cgOn) { Stop-TmnGpuPage $gProc }
  $p95Err = $null; $p95Txt = ''
  if ($p95Proc) { try { $p95Proc.Kill() } catch {}; Start-Sleep -Milliseconds 600
    $rf = Join-Path $p95Dir 'results.txt'; $rl = @(Get-Content $rf -ErrorAction SilentlyContinue)
    $p95Err = @($rl | Where-Object { $_ -match 'FATAL ERROR|Rounding was|ILLEGAL SUMOUT|SUM\(INPUTS\)|Hardware failure|Possible hardware' }).Count
    $pass = @($rl | Where-Object { $_ -match 'Self-test .* passed' }).Count
    $p95Txt = $(if (-not $rl.Count) { "Prime95 $(Tool3-Ver $p95): đã chạy tải, chưa có kết quả tự kiểm" } else { "Prime95 $(Tool3-Ver $p95): $(if ($p95Err) { "$p95Err lỗi tính toán" } else { 'không lỗi tính toán' })$(if ($pass) { " ($pass bài tự kiểm đạt)" })" })
    $script:TSrc['stress'] = "TMN (nhiệt, xung) + Prime95 $(Tool3-Ver $p95) (tải, lỗi tính toán)" } else { $script:TSrc['stress'] = 'TMN' }
  $k = [math]::Max(1, [int]($clks.Count / 6))
  $c0 = [math]::Round(($clks | Select-Object -First $k | Measure-Object -Average).Average); $c1 = [math]::Round(($clks | Select-Object -Last $k | Measure-Object -Average).Average)
  $keep = if ($c0) { [math]::Round($c1 * 100 / $c0) } else { 0 }; $maxT = [math]::Round(($temps | Measure-Object -Maximum).Maximum)
  $haveT = ($maxT -gt 0); $haveC = ($c0 -gt 0)   # 14/11 (may that AMD trong boot: 0°C / 0 MHz bi cham Loi): khong co so do that thi khong cham
  $s = 'ok'; $txt = 'Tản nhiệt tốt.'
  if (-not $haveT -and -not $haveC) { $s = 'info'; $txt = $(if ($script:InPE) { 'Chưa đo được nhiệt và xung trong USB boot (thiếu cảm biến). Test lại trong Windows.' } else { 'Chưa đo được nhiệt và xung (máy không cho đọc cảm biến). Mở app bằng quyền quản trị rồi test lại.' }) }
  elseif (-not $haveT) { if ($keep -lt 70) { $s = 'bad'; $txt = 'Tụt xung mạnh: cần vệ sinh, tra keo, kiểm tra quạt. Nhiệt chưa đo được.' } elseif ($keep -lt 85) { $s = 'warn'; $txt = 'Tụt xung nhẹ, nên vệ sinh máy. Nhiệt chưa đo được.' } else { $txt = 'Giữ xung tốt. Nhiệt chưa đo được.' } }
  elseif (-not $haveC) { if ($maxT -ge 95) { $s = 'bad'; $txt = 'Quá nóng: cần vệ sinh, tra keo, kiểm tra quạt. Xung chưa đo được.' } elseif ($maxT -ge 88) { $s = 'warn'; $txt = 'Hơi nóng, nên vệ sinh máy. Xung chưa đo được.' } else { $txt = 'Nhiệt ổn. Xung chưa đo được.' } }
  elseif ($maxT -ge 95 -or $keep -lt 70) { $s = 'bad'; $txt = 'Quá nóng hoặc tụt xung mạnh: cần vệ sinh, tra keo, kiểm tra quạt.' } elseif ($maxT -ge 88 -or $keep -lt 85) { $s = 'warn'; $txt = 'Hơi nóng, tụt xung nhẹ, nên vệ sinh máy.' }
  $gMax = $(if ($gTemps.Count) { [math]::Round(($gTemps | Measure-Object -Maximum).Maximum) } else { 0 }); if ($cgOn -and $gMax -ge 95) { $s = 'bad'; $txt = "GPU quá nóng ($gMax°C) khi chạy kèm CPU: cần vệ sinh, tra keo. $txt" } elseif ($cgOn -and $gMax -ge 88 -and $s -eq 'ok') { $s = 'warn'; $txt = "GPU hơi nóng ($gMax°C) khi chạy kèm CPU. $txt" }
  if ($p95Err) { $s = 'bad'; $txt = "Prime95 báo lỗi tính toán khi chạy nặng: CPU hoặc RAM không ổn định (có thể do nóng, RAM lỗi, hoặc ép xung). $txt" }
  $extra = @(); if ($cgOn) { $extra += $(if ($gMax) { "chạy kèm GPU, GPU nóng nhất $gMax°C" } else { 'chạy kèm GPU (không đọc được nhiệt GPU)' }) }; if ($p95Txt) { $extra += $p95Txt }; $pwLast = [math]::Round(($pows | Select-Object -Last $k | Measure-Object -Average).Average); if ($pows.Count -and $pwLast -gt 0) { $extra += "công suất CPU cuối $pwLast W" }; if ($fans.Count) { $extra += "quạt tối đa $([math]::Round(($fans | Measure-Object -Maximum).Maximum)) vòng/phút" } elseif ($maxT -ge 85) { $extra += 'không đọc được quạt, nghe xem quạt có quay mạnh không' }
  $note = "$([int]((Get-Date) - $t0).TotalSeconds) giây$(if ($haveT) { " · nóng nhất $maxT°C" })$(if ($haveC) { " · xung đầu $c0 MHz, cuối $c1 MHz (giữ $keep%)" })$(if ($extra.Count) { ' · ' + ($extra -join ' · ') }). $txt"
  $script:Note['stress'] = $note
  Set-Test 'stress' $s $note
  $status.Text = $note
}

Add-TestRow (T 'hdmi')  $null 'Cắm HDMI ra màn hình hoặc TV: có hình, có tiếng. Thử cả USB-C xuất hình nếu có.'
Add-TestRow (T 'jack')  $null 'Cắm tai nghe, bấm "Chạy test" ở mục Loa để nghe thử.'
Add-TestRow (T 'lan')   $null 'Cắm dây mạng, kiểm tra có Internet.'
Add-TestRow (T 'hinge') $null 'Bản lề chắc, vỏ không nứt móp, ốc đủ không toét (ốc toét là máy đã mở nhiều lần).'
Add-TestRow (T 'swell') $null 'Touchpad không bị cộm, vỏ đáy không phồng, máy đặt phẳng không cập kênh.'
Add-TestRow (T 'biosPw') $null 'Khởi động lại, vào BIOS (F2/Del/F10) không bị hỏi mật khẩu.'


# ---------------------------------------------------------------- tab cai driver
$dTop = New-Object Windows.Forms.FlowLayoutPanel; $dTop.Dock = 'Top'; $dTop.Height = 136; $dTop.Padding = '10,8,10,0'
$dInfo = New-Object Windows.Forms.Label; $dInfo.Width = 980; $dInfo.Height = 40; $dInfo.Text = 'Driver chính chủ từ Windows Update. Card đồ hoạ, firmware: thợ tự chọn.'
$bFind = Btn 'Tìm driver còn thiếu' 190; $bFind.BackColor = $RED; $bFind.ForeColor = 'White'
$bInst = Btn 'Cài driver đã chọn' 170; $bVendor = Btn 'Trang driver của hãng' 190; $bTool = Btn 'Công cụ cập nhật của hãng' 210; $bOpt = Btn 'Windows Update tuỳ chọn' 200
$bBak = Btn 'Sao lưu driver máy này' 200; $bRes = Btn 'Nạp driver từ USB/thư mục (offline)' 270
function Invoke-Click($b) { try { $b.GetType().GetMethod('OnClick', [Reflection.BindingFlags]'NonPublic,Instance').Invoke($b, @([EventArgs]::Empty)) } catch { Write-AppLog "Invoke-Click: $($_.Exception.Message)" } }   # nut da dua vao menu Them (khong nam tren form) van bam duoc
$bFindAll = Btn 'Tìm và cài driver' 190; $bFindAll.BackColor = $RED; $bFindAll.ForeColor = 'White'; $bFind.BackColor = [Drawing.Color]::Empty; $bFind.ForeColor = [Drawing.Color]::Empty
$cbAllD = New-Object Windows.Forms.CheckBox; $cbAllD.Text = 'Chọn tất cả'; $cbAllD.AutoSize = $true; $cbAllD.Margin = '10,10,6,0'; $cbAllD.Checked = $true
$dTop.Controls.AddRange(@($dInfo, $bFindAll, $bFind, $bInst, $cbAllD, $bVendor, $bTool, $bOpt, $bBak, $bRes, $bReWU))
$bReWU = Btn 'Bật lại cập nhật Windows' 230   # tra lai cai dat cap nhat ma buoc sau-cai-Win (after-install) da doi
$bReWU.Add_Click({
  if (-not (Is-Admin)) { Msg 'Cần mở app bằng quyền quản trị (chuột phải > Run as administrator) để bật lại cập nhật.'; return }
  try { $au = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU'; $wu = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate'
    foreach ($n in 'AUOptions', 'NoAutoUpdate', 'NoAutoRebootWithLoggedOnUsers') { Remove-ItemProperty $au -Name $n -ErrorAction SilentlyContinue }
    Remove-ItemProperty $wu -Name ExcludeWUDriversInQualityUpdate -ErrorAction SilentlyContinue
    Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' -Name SearchOrderConfig -Value 1 -Type DWord -ErrorAction SilentlyContinue
    try { Add-Content 'C:\TMN-thay-doi.txt' "`r`nDa bat lai cap nhat Windows luc $(Get-Date -Format 'dd/MM/yyyy HH:mm') (nut trong app Test May Nhanh)." -Encoding UTF8 } catch {}
    Msg 'Đã bật lại cập nhật Windows như mặc định (tự tải, tự cài, cập nhật cả driver).' } catch { Msg "Chưa bật lại được: $($_.Exception.Message)" }
})
$bBak.Add_Click({
  $dst = Pick-Folder 'Chọn USB hoặc thư mục để lưu driver (nên lưu ra USB trước khi cài lại Win)'; if (-not $dst) { return }
  $out = Join-Path $dst ("Driver-{0}-{1}" -f (("$((Get-CimInstance Win32_ComputerSystem).Model)") -replace '[^\w]', ''), (Get-Date -Format 'yyyyMMdd'))
  New-Item $out -ItemType Directory -Force | Out-Null; $form.Cursor = 'WaitCursor'; $status.Text = 'Đang sao lưu driver (1–3 phút)...'; $form.Refresh()
  Start-Process dism.exe -ArgumentList "/online /export-driver /destination:`"$out`"" -Wait -WindowStyle Hidden
  $form.Cursor = 'Default'; $n = @(Get-ChildItem $out -Recurse -Filter *.inf).Count
  $status.Text = "Đã sao lưu $n driver vào $out. Cài Win xong bấm 'Nạp driver từ USB/thư mục' và chọn thư mục này."; Start-Process $out
})
$bRes.Add_Click({
  $src = Pick-Folder 'Chọn thư mục driver (bản sao lưu, hoặc gói driver mạng trên USB TMN Boot)'; if (-not $src) { return }
  $form.Cursor = 'WaitCursor'; $status.Text = 'Đang nạp driver, không cần mạng...'; $form.Refresh()
  $log = Join-Path $env:TEMP 'lpcheck-pnputil.txt'
  Start-Process pnputil.exe -ArgumentList "/add-driver `"$src\*.inf`" /subdirs /install" -Wait -WindowStyle Hidden -RedirectStandardOutput $log
  $form.Cursor = 'Default'; $ok = (Select-String -Path $log -Pattern 'Added|added|thêm' -ErrorAction SilentlyContinue).Count
  $status.Text = "Đã nạp xong ($ok gói). Nếu Wi-Fi đã chạy, bấm 'Tìm driver còn thiếu' để tải nốt."; if ($script:Data) { }
})
$lvD = NewLV @(@('Thiết bị / driver', 470), @('Loại', 140), @('Trạng thái', 160), @('Ghi chú', 220)); $lvD.CheckBoxes = $true
$tp4.Controls.Add($lvD); $tp4.Controls.Add($dTop)
$script:Upd = @()
$bFind.Add_Click({ if ($script:DrvBusy) { $script:DrvSkip++; $status.Text = 'Đang chạy tìm / cài driver, chờ xong lần này.'; return }; $script:DrvBusy = $true; Set-DrvBtns $false; try {   # 14/11 (Surface): khong cho Tim/Cai chay long nhau (truoc day danh sach bi trung, so tick 82 != 28)
  $form.Cursor = 'WaitCursor'; $lvD.Items.Clear(); $lvD.Groups.Clear()
  $g1 = New-Object Windows.Forms.ListViewGroup('err', 'Thiết bị đang lỗi hoặc thiếu driver'); $g2 = New-Object Windows.Forms.ListViewGroup('wu', 'Driver chính chủ có thể cài (Windows Update)'); [void]$lvD.Groups.Add($g1); [void]$lvD.Groups.Add($g2)
  $errs = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 45 })
  foreach ($e in $errs) { $hw = "$($e.HardwareID | Select-Object -First 1)"; $nm = "$($e.Name)".Trim(); if (-not $nm) { $vn = $(if ($hw -match 'VEN_(\w{4})') { @{ '8086' = 'Intel'; '10DE' = 'NVIDIA'; '1002' = 'AMD'; '10EC' = 'Realtek'; '168C' = 'Qualcomm Atheros'; '14E4' = 'Broadcom'; '1217' = 'O2Micro' }[$Matches[1]] } elseif ($hw -match '^ACPI\\(INT|INTC)') { 'Intel' } elseif ($hw -match '^ACPI\\(DELL|DLL)') { 'Dell' } else { '' }); $code = $(if ($hw -match '^(ACPI|PCI|USB|HID)\\(.+?)(\\|$)') { "$($Matches[1]) $($Matches[2] -replace '&SUBSYS.*$|&REV.*$', '')" } else { $hw }); $kn = $(switch -Regex ($hw) { '^ACPI\\(VEN_INT&DEV_|INT)340[023]' { 'Cảm biến nhiệt Intel' } '^ACPI\\(VEN_INT&DEV_|INT)33D5' { 'Nút bấm Intel (HID)' } '^USB\\VID_8087&PID_(0A2B|0AAA|0025|0026|0029|0032|0033)' { 'Bluetooth Intel' } default { '' } }); $nm = $(if ($kn) { "$kn ($code)" } else { "Thiết bị $(if ($vn) { "$vn " })chưa rõ tên ($code)" }) }
    $it = New-Object Windows.Forms.ListViewItem($nm, $g1); [void]$it.SubItems.Add($(if ("$($e.PNPClass)") { "$($e.PNPClass)" } else { 'Khác' })); [void]$it.SubItems.Add("$(if ($ERRCODE[[int]$e.ConfigManagerErrorCode]) { $ERRCODE[[int]$e.ConfigManagerErrorCode] } else { 'báo lỗi mã ' + [int]$e.ConfigManagerErrorCode })"); [void]$it.SubItems.Add(("$($e.HardwareID | Select-Object -First 1)")); $it.ForeColor = $COL.bad; [void]$lvD.Items.Add($it) }
  $title.Text = "Driver: còn $($errs.Count) thiết bị thiếu"; $sub.Text = 'Đang tìm driver chính chủ trên Windows Update...'
  $ps = [powershell]::Create(); [void]$ps.AddScript({ param($an, $q) $ses = New-Object -ComObject Microsoft.Update.Session; $ses.ClientApplicationID = $an; $sr = $ses.CreateUpdateSearcher(); $sr.ServerSelection = 2; $res = $sr.Search($(if ($q) { $q } else { "IsInstalled=0 and Type='Driver' and IsHidden=0" })); $o = @(); for ($i = 0; $i -lt $res.Updates.Count; $i++) { $o += $res.Updates.Item($i) }; , $o }).AddArgument($AppName).AddArgument($script:TestWUQ)
  $h = $ps.BeginInvoke(); $t0 = Get-Date; $to = $false
  while (-not $h.IsCompleted) { $el = [int]((Get-Date) - $t0).TotalSeconds; $status.Text = "Có $($errs.Count) thiết bị thiếu driver. Đang tìm trên Windows Update... $el giây"; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200; if ($el -ge 300) { $to = $true; break } }
  try {
    if ($to) { try { $ps.Stop() } catch {}; throw 'quá 5 phút chưa có kết quả' }
    $found = @($ps.EndInvoke($h) | ForEach-Object { $_ }); if ($ps.Streams.Error.Count) { throw "$($ps.Streams.Error[0])" }
    $can = Get-DrvCanCai $found (@($errs) + @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.PNPClass -eq 'Display' -and $_.Service -eq 'BasicDisplay' })); $script:Upd = @(); $script:UpdId = @(); $script:UpdById = @{}; $script:FwIds = @{}; $script:FwOk = @{}; $nTick = 0; for ($i = 0; $i -lt $found.Count; $i++) { $u = $found[$i]; $script:Upd += $u; $script:UpdId += "$($u.Identity.UpdateID)"
      $skip = ("$($u.DriverClass)" -match 'Firmware' -or "$($u.Title)" -match 'BIOS|Firmware'); $it = New-Object Windows.Forms.ListViewItem($(if ($skip -and "$($u.Title)" -notmatch 'BIOS') { "BIOS / firmware $("$($u.DriverManufacturer)".Trim()) · $($u.Title)" } else { "$($u.Title)" }), $g2); $it.Checked = (-not $skip -and $cbAllD.Checked -and $can.ContainsKey("$($u.Identity.UpdateID)")); if ($it.Checked) { $nTick++ }; $it.Tag = "$($u.Identity.UpdateID)"; if ($skip) { $script:FwIds["$($u.Identity.UpdateID)"] = $true }; $script:UpdById["$($u.Identity.UpdateID)"] = $u
      [void]$it.SubItems.Add($(if ("$($u.DriverClass)") { "$($u.DriverClass)" } else { 'Khác' })); [void]$it.SubItems.Add($(if ($skip) { 'Chưa cài (tự chọn)' } else { 'Chưa cài' })); [void]$it.SubItems.Add("$($u.DriverManufacturer) $(try { $u.DriverVerDate.ToString('yyyy-MM-dd') } catch { '' })"); [void]$lvD.Items.Add($it) }
    $sub.Text = "Tìm thấy $($script:Upd.Count) driver, đã tick $nTick."
    $status.Text = "Có $($errs.Count) thiết bị thiếu, tìm thấy $($script:Upd.Count) driver chính chủ ($nTick đã tick, firmware để thợ tự chọn). " + $(if ($errs.Count -and -not $script:Upd.Count) { 'Thiết bị thiếu chưa có driver trên kho Microsoft: bấm "Trang driver của hãng".' } else { 'Bấm "Cài driver đã chọn".' })
  } catch { $sub.Text = 'Chưa tìm được driver'; $status.Text = "Không tìm được trên Windows Update (mã lỗi $('0x{0:X8}' -f $_.Exception.HResult)). Kiểm tra Internet rồi bấm lại, hoặc bấm 'Trang driver của hãng'." }
  if ($script:SurfInfo -and $script:SurfInfo.surface -and -not $script:SurfInfo.touch) { $title.Text = "Driver: Cảm ứng chưa chạy · còn $($errs.Count) thiết bị thiếu"; $status.Text = "Máy $($script:SurfInfo.model) chưa nhận màn cảm ứng (kho Windows Update thường không đủ bộ driver Surface). Bấm 'Cài bộ driver Surface chính chủ' để cài driver + firmware của Microsoft. " + $status.Text }
  elseif ($script:SurfInfo -and $script:SurfInfo.surface) { $status.Text = "Máy Surface: nếu chạm màn hình không ăn, bấm 'Cài bộ driver Surface chính chủ' (cửa sổ đó cũng cho xem tình trạng cảm ứng và driver). " + $status.Text }
  try { $ps.Dispose() } catch {}
  Flatten-Groups $lvD
  $form.Cursor = 'Default'
} finally { $script:DrvBusy = $false; Set-DrvBtns $true } })
$bInst.Add_Click({ if ($script:DrvBusy) { $script:DrvSkip++; $status.Text = 'Đang chạy tìm / cài driver, chờ xong lần này.'; return }; $script:DrvBusy = $true; Set-DrvBtns $false; try {
  $sel = @($lvD.Items | Where-Object { $_.Checked -and $_.Tag -ne $null -and "$($_.Tag)" -ne '__grp' })
  $byId = @{}; foreach ($it in $sel) { $id = "$($it.Tag)"; if ($id -and $script:UpdById.ContainsKey($id) -and -not $byId.ContainsKey($id)) { $byId[$id] = $it } }
  foreach ($fid in @($byId.Keys)) { if ($script:FwIds[$fid]) { if ($script:FwOk[$fid]) { Write-AppLog "firmware vao danh sach cai: $($script:UpdById[$fid].Title) (tho tu tick + bam Co)" } else { Write-AppLog "firmware bi bo khoi danh sach cai (chua xac nhan): $($script:UpdById[$fid].Title)"; [void]$byId.Remove($fid) } } }
  if (-not $byId.Count) { $status.Text = 'Chưa chọn driver nào. Bấm "Tìm driver còn thiếu" trước.'; return }
  if (-not $script:TestWUQ -and $env:TMN_OPEN -ne 'driver' -and [TmnBox]::Show("Cài $($byId.Count) driver đã chọn? Nên cắm sạc. Có thể phải khởi động lại máy sau khi cài.", $AppName, 'YesNo') -ne 'Yes') { return }
  # cai trong tien trinh rieng quyen admin (13/11, loi may that: doi tuong COM tu luong tim kiem da dong -> moi dong "Exception..."). Loi goc ghi nhat ky, man hinh chi ghi cau ngan.
  $form.Cursor = 'WaitCursor'; $ok = 0; $reboot = $false; $wd = Join-Path $env:TEMP ('tmn-drv-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); New-Item -ItemType Directory -Force $wd | Out-Null
  foreach ($it in $byId.Values) { $it.SubItems[2].Text = 'Đang tải...' }; Write-AppLog "cai driver gui $($byId.Count) muc: $((@($byId.Keys) | ForEach-Object { "$_ $($script:UpdById[$_].Title)" }) -join ' ; ')"
  Set-Content (Join-Path $wd 'ids.txt') @($byId.Keys) -Encoding ASCII; $stF = Join-Path $wd 'tien-do.txt'; $hs = Join-Path $LibDir 'cai-driver-wu.ps1'
  $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$hs`" -Ids `"$(Join-Path $wd 'ids.txt')`" -Out `"$stF`""
  $env:TMN_WUQ = $script:TestWUQ; $started = $false; try { if (Is-Admin) { Start-Process powershell.exe -ArgumentList $arg -WindowStyle Hidden -ErrorAction Stop | Out-Null } else { Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $arg -ErrorAction Stop | Out-Null }; $started = $true } catch { Write-AppLog "cai driver: khong mo duoc tien trinh cai ($($_.Exception.Message))" }
  if (-not $started) { foreach ($it in $byId.Values) { $it.SubItems[2].Text = 'Lỗi (mã 1223)'; $it.SubItems[3].Text = 'Chưa cấp quyền quản trị'; $it.ForeColor = $COL.bad } }
  else { $t0 = Get-Date; $seen = 0; $fin = $false
    while (-not $fin -and ((Get-Date) - $t0).TotalMinutes -lt 60) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 400
      $lines = @(if (Test-Path $stF) { Get-Content $stF -ErrorAction SilentlyContinue }); for ($k = $seen; $k -lt $lines.Count; $k++) { $ln = "$($lines[$k])"; if ($ln -eq 'DONE') { $fin = $true; continue }
        $pp = $ln -split '\|'; $it = $byId[$pp[0]]; if (-not $it) { continue }; $u = $script:UpdById[$pp[0]]
        switch ($pp[1]) { 'dl' { $it.SubItems[2].Text = 'Đang tải...'; $status.Text = "Đang cài: $($u.Title)" } 'in' { $it.SubItems[2].Text = 'Đang cài...' }
          'ok' { $it.SubItems[2].Text = 'Đã cài ✓'; $it.ForeColor = $COL.ok; $ok++; if ($pp[2] -eq '1') { $reboot = $true } }
          'cosan' { $it.SubItems[2].Text = 'Đã có sẵn ✓'; $it.SubItems[3].Text = 'Windows đã tự cài'; $it.ForeColor = $COL.ok; $ok++ }
          'err' { $code = "$($pp[2])"; $it.SubItems[2].Text = $(if ($code -eq 'notfound') { 'Không còn trên kho' } else { 'Chưa cài được' }); $it.SubItems[3].Text = $(if ($code -eq 'notfound') { 'Windows Update đã gỡ hoặc thay bản này' } else { $(if ($code -eq 'rc4' -or $code -eq 'rc5') { 'Khởi động lại máy rồi tìm lần nữa' } else { 'Thử lại sau (mã ' + ($code -replace '^rc', '') + ')' }) }); $it.ForeColor = $(if ($code -eq 'notfound') { $COL.warn } else { $COL.bad }); Write-AppLog "cai driver loi ${code}: $($u.Title)" } } }
      $seen = $lines.Count }
    if (Test-Path (Join-Path $wd 'cai-driver-log.txt')) { foreach ($l2 in @(Get-Content (Join-Path $wd 'cai-driver-log.txt') -Encoding UTF8 -Tail 30)) { Write-AppLog "cai driver: $l2" } } }
  foreach ($it in $byId.Values) { if ("$($it.SubItems[2].Text)" -in 'Đang tải...', 'Đang cài...') { $it.SubItems[2].Text = 'Chưa cài được'; $it.SubItems[3].Text = 'Không có kết quả, tìm lại sau'; $it.ForeColor = $COL.warn } }   # 14/11 (Surface): khong de dong ket 'Dang tai...' sau khi xong dot
  $nFail = @($byId.Values | Where-Object { "$($_.SubItems[2].Text)" -like 'Chưa cài được*' }).Count
  try { $eNow = @(Get-CimInstance Win32_PnPEntity | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 45 }); $nErr = $eNow.Count; $title.Text = "Driver: còn $nErr thiết bị thiếu"; $hwNow = @($eNow | ForEach-Object { "$($_.HardwareID | Select-Object -First 1)" }); foreach ($r0 in @($lvD.Items | Where-Object { $_.Tag -eq $null -and $_.SubItems.Count -ge 4 })) { if ($hwNow -notcontains "$($r0.SubItems[3].Text)") { $lvD.Items.Remove($r0) } } } catch {}   # ve lai danh sach thiet bi thieu sau khi cai (14/11)   # dem lai sau khi cai
  $form.Cursor = 'Default'
  $status.Text = "Đã cài $ok/$($byId.Count) driver." + $(if ($nFail) { " Còn $nFail gói chưa cài được: khởi động lại máy rồi bấm Tìm và cài driver lần nữa." } elseif ($reboot) { ' Cần khởi động lại máy để hoàn tất.' } else { '' })
} finally { $script:DrvBusy = $false; Set-DrvBtns $true } })
$bFindAll.Add_Click({ if ($script:DrvBusy -or $script:DrvAll) { $script:DrvSkip++; $status.Text = 'Đang chạy tìm / cài driver, chờ xong lần này.'; return }; $script:DrvAll = $true; try { Invoke-Click $bFind; if (@($lvD.Items | Where-Object { $_.Checked -and $_.Tag -ne $null -and "$($_.Tag)" -ne '__grp' }).Count) { Invoke-Click $bInst; if ($env:TMN_DRVDONE) { Invoke-Click $bFind; if (@($lvD.Items | Where-Object { $_.Checked -and $_.Tag -ne $null -and "$($_.Tag)" -ne '__grp' }).Count) { Invoke-Click $bInst } } }
  } finally { $script:DrvAll = $false; Set-DrvBtns $true }
  if ($env:TMN_DRVDONE) { try { Set-Content $env:TMN_DRVDONE @((Get-Date).ToString('HH:mm:ss'), "$($title.Text)", "$($status.Text)") -Encoding UTF8 } catch {}; $env:TMN_DRVDONE = $null } })   # bang sau cai cho file nay roi di tiep (14/11)
# B14.10 (16/11): "Chon tat ca" KHONG tick dong firmware/BIOS; dong firmware chi duoc tick khi tho tu tick VA bam Co o hop xac nhan (mac dinh Khong). Moi lan tick/chan/dua vao danh sach cai deu ghi nhat ky.
# sep 01/12: chi tu tick driver cho thiet bi CHUA co driver (ke ca man hinh dang chay driver co ban cua Windows); moi thiet bi + loai chi lay ban moi nhat. Con lai de tho tu tick.
function Get-DrvCanCai($ups, $thieu) {
  $ids = @{}; foreach ($d in @($thieu)) { foreach ($h in @($d.HardwareID) + @($d.CompatibleID)) { if ($h) { $ids["$h".ToUpper()] = $true } } }
  $best = @{}
  foreach ($u in @($ups)) {
    $h = "$($u.DriverHardwareID)".ToUpper(); if (-not $h -or -not $ids.ContainsKey($h)) { continue }
    if ("$($u.DriverClass)" -match 'Firmware' -or "$($u.Title)" -match 'BIOS|Firmware') { continue }
    $k = "$h|$($u.DriverClass)"; $ng = $(try { [datetime]$u.DriverVerDate } catch { [datetime]::MinValue })
    if (-not $best.ContainsKey($k) -or $ng -gt $best[$k].ng) { $best[$k] = [pscustomobject]@{ id = "$($u.Identity.UpdateID)"; ng = $ng } }
  }
  $r = @{}; foreach ($v in $best.Values) { $r[$v.id] = $true }; $r
}
$script:FwIds = @{}; $script:FwOk = @{}; $script:FwAuto = $false
$cbAllD.Add_CheckedChanged({ $script:FwAuto = $true; try { foreach ($it in $lvD.Items) { if ($it.Tag -ne $null -and "$($it.Tag)" -ne '__grp') { if ($cbAllD.Checked -and $script:FwIds["$($it.Tag)"]) { continue }; $it.Checked = $cbAllD.Checked } } } finally { $script:FwAuto = $false } })
$lvD.Add_ItemCheck({ param($s, $e) try { $it = $lvD.Items[$e.Index]; $id = "$($it.Tag)"
    if (-not $script:FwIds[$id] -or "$($e.NewValue)" -ne 'Checked' -or $script:FwOk[$id]) { return }
    if ($script:FwAuto) { $e.NewValue = 'Unchecked'; Write-AppLog "firmware: chan tick tu dong (Chon tat ca) - $($it.Text)"; return }
    $r = [Windows.Forms.MessageBox]::Show("Dòng này là FIRMWARE / BIOS:`n$($it.Text)`n`n- Cắm sạc, pin trên 40%.`n- Không tắt máy, không rút sạc trong lúc nạp.`n- Firmware nạp xong KHÔNG quay lại bản cũ được.`n`nChọn dòng này để cài?", $AppName, 'YesNo', 'Warning', 'Button2')
    if ("$r" -eq 'Yes') { $script:FwOk[$id] = $true; Write-AppLog "firmware: tho tu tick va bam Co - $($it.Text)" } else { $e.NewValue = 'Unchecked'; Write-AppLog "firmware: tho tick nhung chon Khong - $($it.Text)" }
  } catch { $e.NewValue = 'Unchecked'; Write-AppLog "firmware: loi hop xac nhan, khong tick - $($_.Exception.Message)" } })
function Get-Maker { $m = "$((Get-CimInstance Win32_ComputerSystem).Manufacturer)"; $sn = "$((Get-CimInstance Win32_BIOS).SerialNumber)".Trim(); return @($m, $sn) }
$bVendor.Add_Click({
  $m, $sn = Get-Maker
  $url = Get-OemDriverUrl $m $sn
  Start-Process $url; $status.Text = "Đã mở trang driver chính chủ của $m (serial $sn). Trang HP, Asus, Acer: nhập serial $sn vào ô tìm."
  try { [Windows.Forms.Clipboard]::SetText($sn) } catch {}
})
function Get-OemDriverUrl($m, $sn) {
  switch -Regex ($m) {
    'Dell'   { "https://www.dell.com/support/home/vi-vn/product-support/servicetag/$sn/drivers" }
    'HP|Hewlett' { "https://support.hp.com/vn-vi/drivers" }
    'LENOVO' { "https://pcsupport.lenovo.com/vn/vi/search?query=$sn" }
    'ASUS'   { 'https://www.asus.com/vn/support/download-center/' }
    'Acer'   { 'https://www.acer.com/vn-vi/support/drivers-and-manuals' }
    'MSI|Micro-Star' { 'https://www.msi.com/support/download' }
    'Microsoft' { 'https://support.microsoft.com/surface' }
    'Apple'  { 'https://support.apple.com/boot-camp' }
    default  { "https://www.google.com/search?q=$([uri]::EscapeDataString("$m $((Get-CimInstance Win32_ComputerSystem).Model) driver"))" }
  }
}
$WINGET = @{ 'Dell' = @('Dell.CommandUpdate.Universal','Dell.CommandUpdate'); 'HP|Hewlett' = @('HP.SupportAssistant'); 'LENOVO' = @('Lenovo.SystemUpdate'); 'ASUS' = @('9N7R5S6B0ZZH'); 'Acer' = @('9P8BB54NQNQ4'); 'MSI|Micro-Star' = @('9NVMNJCR03XV') }
$bTool.Add_Click({
  $m, $sn = Get-Maker
  $ids = $null; foreach ($k in $WINGET.Keys) { if ($m -match $k) { $ids = $WINGET[$k] } }
  $wg = Get-Command winget -ErrorAction Ignore
  if ($ids -and $wg) {
    if ([TmnBox]::Show("Tải và cài công cụ cập nhật driver chính hãng của $m (bản mới nhất từ kho chính chủ)?", $AppName, 'YesNo') -eq 'Yes') {
      $cmd = ($ids | ForEach-Object { "winget install --id $_ -e --accept-package-agreements --accept-source-agreements" }) -join ' || '
      Start-Process cmd.exe -ArgumentList "/c $cmd & echo. & echo Xong. Mo cong cu vua cai tu menu Start de cap nhat driver. & pause"
      $status.Text = "Đang tải công cụ của $m trong cửa sổ đen. Cài xong, mở công cụ từ menu Start để cập nhật driver."
    }
    return
  }
  $url = switch -Regex ($m) {
    'Dell'   { 'https://www.dell.com/support/kbdoc/vi-vn/000177325/dell-command-update' }
    'HP|Hewlett' { 'https://support.hp.com/vn-vi/help/hp-support-assistant' }
    'LENOVO' { 'https://support.lenovo.com/solutions/ht003029' }
    'ASUS'   { 'https://www.asus.com/vn/content/myasus/' }
    'Acer'   { 'https://www.acer.com/vn-vi/care-center' }
    'MSI|Micro-Star' { 'https://www.msi.com/Landing/MSI-Center' }
    default  { 'ms-settings:windowsupdate' }
  }
  Start-Process $url; $status.Text = "Đã mở trang tải công cụ cập nhật driver chính hãng của $m."
})
$bOpt.Add_Click({ Start-Process 'ms-settings:windowsupdate-optionalupdates' })

# ---------------------------------------------------------------- cai tu dong may in va thiet bi ngoai vi
# Nguon driver: chi chinh chu. 1) Microsoft IPP Class Driver co san trong Windows (may in mang co IPP/Mopria, khong can driver hang)
# 2) Windows Update (driver hang da duoc Microsoft ky) 3) goi driver offline cua shop (lib\drivers hoac USB \Drivers) 4) trang hang.
$PR_VENDOR = [ordered]@{ 'HP|Hewlett' = 'hp.com'; 'Canon' = 'canon'; 'Epson|Seiko Epson' = 'epson'; 'Brother' = 'brother'; 'Samsung' = 'hp.com Samsung'; 'Xerox' = 'xerox.com'; 'Kyocera' = 'kyoceradocumentsolutions'; 'Ricoh' = 'ricoh'; 'Lexmark' = 'lexmark.com'; 'OKI' = 'oki'; 'Zebra' = 'zebra.com'; 'TSC' = 'tscprinters.com'; 'Godex' = 'godexprinters'; 'Xprinter' = 'xprintertech'; '4BARCODE|4Barcode' = '4barcode'; 'Gprinter' = 'gprinter'; 'Pantum' = 'pantum.com'; 'Fuji' = 'fujifilm.com' }
$USB_VID = @{ '03F0' = 'HP'; '04A9' = 'Canon'; '04B8' = 'Epson'; '04F9' = 'Brother'; '04E8' = 'Samsung'; '0924' = 'Xerox'; '0482' = 'Kyocera'; '05CA' = 'Ricoh'; '043D' = 'Lexmark'; '06BC' = 'OKI'; '0550' = 'Fuji Xerox'; '0A5F' = 'Zebra'; '1203' = 'TSC'; '195F' = 'Godex'; '232B' = 'Pantum'; '046D' = 'Logitech'; '045E' = 'Microsoft'; '06CB' = 'Synaptics'; '138A' = 'Synaptics (vân tay)'; '27C6' = 'Goodix (vân tay)'; '0BDA' = 'Realtek'; '8087' = 'Intel'; '0A12' = 'Bluetooth CSR' }
function Get-VendorLink($text) {
  $text = (("$text" -replace '\s+', ' ').Trim() -replace '^(\S+) \1\b', '$1')
  foreach ($k in $PR_VENDOR.Keys) { if ("$text" -match $k) { return "https://www.google.com/search?q=$([uri]::EscapeDataString("$text driver site:$($PR_VENDOR[$k].Split(' ')[0])"))" } }
  return "https://www.google.com/search?q=$([uri]::EscapeDataString("$text driver"))"
}
function Is-Admin { ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }
# dai IP noi bo (chi quet mang LAN rieng, toi da /24 quanh may nay)
function Get-LanPrefixes {
  $out = @()
  foreach ($n in @(Get-CimInstance Win32_NetworkAdapterConfiguration -Filter 'IPEnabled=TRUE' -ErrorAction SilentlyContinue | Where-Object { $_.DefaultIPGateway })) {
    foreach ($ip in @($n.IPAddress | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' })) {
      if ($ip -match '^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[01])\.)') { $out += ($ip -replace '\.\d+$', '') }
    }
  }
  return @($out | Select-Object -Unique)
}
function Probe-Ports($ips, $ports, $waitMs) {
  $jobs = New-Object Collections.ArrayList
  foreach ($ip in $ips) { foreach ($p in $ports) { $c = New-Object Net.Sockets.TcpClient; try { $t = $c.ConnectAsync($ip, $p); [void]$jobs.Add(@($ip, $p, $c, $t)) } catch { $c.Close() } } }
  Start-Sleep -Milliseconds $waitMs; [Windows.Forms.Application]::DoEvents()
  $open = @{}
  foreach ($j in $jobs) { if ("$($j[3].Status)" -eq 'RanToCompletion' -and $j[2].Connected) { if (-not $open[$j[0]]) { $open[$j[0]] = @() }; $open[$j[0]] += $j[1] }; try { $j[2].Close() } catch {} }
  return $open
}
# hoi may in qua IPP (Get-Printer-Attributes) de lay ten hang + model. Chi doc, khong in gi.
function Get-IppModel($ip, $path, $tls = $false, $port = 631) {
  try {
    $b = New-Object Collections.Generic.List[byte]
    $a16 = { param($v) $b.Add([byte](($v -shr 8) -band 255)); $b.Add([byte]($v -band 255)) }
    $at = { param($tag, $name, $val) $b.Add([byte]$tag); $nb = [Text.Encoding]::ASCII.GetBytes($name); & $a16 $nb.Length; $b.AddRange($nb); $vb = [Text.Encoding]::UTF8.GetBytes($val); & $a16 $vb.Length; $b.AddRange($vb) }
    $b.AddRange([byte[]](1, 1, 0, 0x0B, 0, 0, 0, 1, 1))
    & $at 0x47 'attributes-charset' 'utf-8'; & $at 0x48 'attributes-natural-language' 'en'
    & $at 0x45 'printer-uri' "$(if ($tls) { 'ipps' } else { 'ipp' })://$($ip):$port$path"; & $at 0x42 'requesting-user-name' 'laptopplus'; & $at 0x44 'requested-attributes' 'printer-make-and-model'
    $b.Add(3); $arr = $b.ToArray()
    $req = [Net.HttpWebRequest]::Create("$(if ($tls) { 'https' } else { 'http' })://$($ip):$port$path"); if ($tls) { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 -bor [Net.SecurityProtocolType]::Tls11 -bor [Net.SecurityProtocolType]::Tls; $req.ServerCertificateValidationCallback = { $true } }; $req.Method = 'POST'; $req.ContentType = 'application/ipp'; $req.Proxy = $null; $req.ServicePoint.Expect100Continue = $false; $req.Timeout = 3000; $req.ReadWriteTimeout = 3000
    $req.ContentLength = $arr.Length; $st = $req.GetRequestStream(); $st.Write($arr, 0, $arr.Length); $st.Close()
    $resp = $req.GetResponse(); $ms = New-Object IO.MemoryStream; $resp.GetResponseStream().CopyTo($ms); $resp.Close(); $r = $ms.ToArray()
    if ($r.Length -lt 9 -or $r[2] -ge 4) { $script:IppDbg += "$path : ipp status $(if ($r.Length -ge 4) { '{0:X2}{1:X2}' -f $r[2], $r[3] } else { 'ngan' })"; return $null }
    $t = [Text.Encoding]::GetEncoding(28591).GetString($r)
    $script:IppDbg += "$path : ok $($r.Length) byte"
    foreach ($an in 'printer-make-and-model', 'printer-info', 'printer-name') { $k = $t.IndexOf($an); if ($k -ge 0) { $o = $k + $an.Length; $len = [int]$r[$o] * 256 + [int]$r[$o + 1]; if ($len -gt 0 -and $o + 2 + $len -le $r.Length) { return [Text.Encoding]::UTF8.GetString($r, $o + 2, $len).Trim() } } }
    return ''
  } catch { $script:IppDbg += "$(if ($tls) { 'https' } else { 'http' }):$port$path : $($_.Exception.Message -replace '\s+', ' ')"; return $null }
}
$script:IppDbg = @()
function Get-SnmpName($ip) {
  try {
    $pkt = [byte[]](0x30,0x29,0x02,0x01,0x00,0x04,0x06,0x70,0x75,0x62,0x6C,0x69,0x63,0xA0,0x1C,0x02,0x01,0x01,0x02,0x01,0x00,0x02,0x01,0x00,0x30,0x11,0x30,0x0F,0x06,0x0B,0x2B,0x06,0x01,0x02,0x01,0x19,0x03,0x02,0x01,0x03,0x01,0x05,0x00)
    $u = New-Object Net.Sockets.UdpClient; $u.Client.ReceiveTimeout = 1500; [void]$u.Send($pkt, $pkt.Length, $ip, 161)
    $ep = New-Object Net.IPEndPoint([Net.IPAddress]::Any, 0); $r = $u.Receive([ref]$ep); $u.Close()
    $oid = [byte[]](0x2B,0x06,0x01,0x02,0x01,0x19,0x03,0x02,0x01,0x03,0x01)
    for ($i = 0; $i -lt $r.Length - $oid.Length; $i++) { $hit = $true; for ($j = 0; $j -lt $oid.Length; $j++) { if ($r[$i + $j] -ne $oid[$j]) { $hit = $false; break } }
      if ($hit) { $o = $i + $oid.Length; if ($r[$o] -eq 4) { $len = [int]$r[$o + 1]; if ($len -lt 128 -and $o + 2 + $len -le $r.Length) { return [Text.Encoding]::UTF8.GetString($r, $o + 2, $len).Trim([char]0, ' ') } } } }
  } catch { $script:IppDbg += "snmp : $($_.Exception.Message -replace '\s+', ' ')" }
  return ''
}
function Get-HttpTitle($ip) {
  try { $w = Invoke-WebRequest "http://$ip/" -UseBasicParsing -TimeoutSec 4 -MaximumRedirection 3 -ErrorAction Stop; if ($w.Content -match '<title>\s*([^<]{2,80})') { return $matches[1].Trim() }; $script:IppDbg += "web : khong co title ($($w.Content.Length) byte)" } catch { $script:IppDbg += "web : $($_.Exception.Message -replace '\s+', ' ')" }
  return ''
}
function Find-LanPrinters {
  $res = @(); $pre = Get-LanPrefixes; if (-not $pre.Count) { return $res }
  $ips = @(foreach ($p in $pre) { 1..254 | ForEach-Object { "$p.$_" } })
  $open = Probe-Ports $ips @(631, 9100, 515) 1500
  foreach ($ip in $open.Keys) {
    $ports = $open[$ip]; $model = $null; $path = $null
    $tls = $false; $iport = 631; $to = 0
    if ($ports -contains 631) {
      foreach ($try in @(@($true, 631, '/ipp/print'), @($true, 443, '/ipp/print'), @($false, 631, '/ipp/print'), @($false, 631, '/ipp'), @($true, 631, '/ipp'))) {
        $sw = [Diagnostics.Stopwatch]::StartNew()
        $m = Get-IppModel $ip $try[2] $try[0] $try[1]; if ($m -ne $null) { $model = $m; $path = $try[2]; $tls = $try[0]; $iport = $try[1]; break }
        # may in nhan ket noi nhung khong tra loi: 2 lan het gio thi thoi, khoi doi them
        if ($sw.ElapsedMilliseconds -ge 2800) { $to++; if ($to -ge 2) { $script:IppDbg += 'bo qua cac duong IPP con lai (may in khong tra loi)'; break } } } }
    if (-not $model) { $model = Get-SnmpName $ip }
    if (-not $model -and $to -lt 2) { $model = Get-HttpTitle $ip }
    $res += [pscustomobject]@{ ip = $ip; ports = ($ports -join ','); ipp = [bool]$path; path = $path; tls = $tls; iport = $iport; model = "$model"; dbg = ($script:IppDbg -join ' | ') }; $script:IppDbg = @()
  }
  return @($res | Sort-Object { [version]$_.ip })
}
function Get-InstalledPrinterInfo {
  $prs = @(Get-Printer -ErrorAction SilentlyContinue); $ports = @(Get-PrinterPort -ErrorAction SilentlyContinue)
  $ips = @(); foreach ($p in $ports) { if ($p.PrinterHostAddress) { $ips += "$($p.PrinterHostAddress)" }; if ("$($p.Name)" -match '(\d{1,3}(\.\d{1,3}){3})') { $ips += $matches[1] } }
  foreach ($p in $prs) { if ("$($p.PortName)" -match '(\d{1,3}(\.\d{1,3}){3})') { $ips += $matches[1] } }
  return @{ printers = $prs; ips = @($ips | Select-Object -Unique) }
}
function Install-NetPrinter($p) {
  $name = if ($p.model) { "$($p.model) ($($p.ip))" } else { "Máy in $($p.ip)" }
  $err = ''
  if ($p.ipp) {
    $url = if ($p.tls) { "ipps://$($p.ip):$($p.iport)$($p.path)" } else { "http://$($p.ip):631$($p.path)" }
    try { Add-Printer -Name $name -IppURL $url -ErrorAction Stop; return @('ok', "Cài bằng driver IPP có sẵn của Windows ($url).") } catch { $err = $_.Exception.Message }
    try { Add-Printer -IppURL $url -ErrorAction Stop; return @('ok', "Cài bằng driver IPP có sẵn của Windows ($url).") } catch { $err = $_.Exception.Message }
  }
  # Windows cu hoac may in khong co IPP: cong TCP/IP + driver hang da co san trong may
  $words = @("$($p.model)" -split '[\s_\-]+' | Where-Object { $_.Length -ge 3 -and $_ -notmatch '^(series|printer|laser|inkjet|the)$' })
  $drv = $null; if ($words.Count -ge 2) { $drv = Get-PrinterDriver -ErrorAction SilentlyContinue | Where-Object { $_.Name -match [regex]::Escape($words[1]) } | Select-Object -First 1 }
  if ($drv) {
    try { $pn = "IP_$($p.ip)"; if (-not (Get-PrinterPort -Name $pn -ErrorAction SilentlyContinue)) { Add-PrinterPort -Name $pn -PrinterHostAddress $p.ip -ErrorAction Stop }
      Add-Printer -Name $name -DriverName $drv.Name -PortName $pn -ErrorAction Stop; return @('ok', "Cài bằng driver $($drv.Name) đã có trong máy.") } catch { $err = $_.Exception.Message }
  }
  return @('need', $(if ($p.ipp) { "Windows không cài được qua IPP ($err). Cần driver hãng." } else { 'Máy in không hỗ trợ IPP, cần driver hãng.' }))
}
function Get-ErrDevices { @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -ne 45 }) }
$PCI_VEN = @{ '8086' = 'Intel'; '10DE' = 'NVIDIA'; '1002' = 'AMD'; '1022' = 'AMD'; '10EC' = 'Realtek'; '14E4' = 'Broadcom'; '168C' = 'Qualcomm Atheros'; '17CB' = 'Qualcomm'; '1217' = 'O2Micro'; '1180' = 'Ricoh'; '1969' = 'Qualcomm Atheros'; '144D' = 'Samsung'; '15B7' = 'WD/SanDisk'; '1179' = 'Toshiba'; '8087' = 'Intel' }
$PCI_OEM = @{ '103C' = 'HP'; '1028' = 'Dell'; '17AA' = 'LENOVO'; '1043' = 'ASUS'; '1025' = 'Acer'; '1462' = 'MSI'; '144D' = 'Samsung'; '1414' = 'Microsoft' }
# tra ve @(hang chip, hang may neu thiet bi do hang may dat lam rieng)
function Get-DevVendor($d) {
  $h = "$(@($d.HardwareID)[0])".ToUpper(); $chip = ''; $oem = ''
  if ($h -match 'VID_([0-9A-F]{4})') { $chip = $USB_VID[$matches[1]] }
  elseif ($h -match 'VEN_([0-9A-F]{4})') { $chip = $PCI_VEN[$matches[1]]; if ($h -match 'SUBSYS_[0-9A-F]{4}([0-9A-F]{4})') { $oem = $PCI_OEM[$matches[1]] } }
  if (-not $chip) { $chip = "$($d.Manufacturer)" -replace '^\(.*\)$', '' }
  return @("$chip".Trim(), "$oem")
}
function Run-AutoPeripheral([bool]$dry) {
  $rows = New-Object Collections.ArrayList
  $addRow = { param($g, $n, $t, $st, $note, $link, $s) [void]$rows.Add([pscustomobject]@{ g = $g; n = "$n"; t = "$t"; st = "$st"; note = "$note"; link = "$link"; s = $s }) }
  if (-not $dry -and -not (Is-Admin)) { Msg 'Cài driver cần quyền quản trị. Hãy đóng app và mở lại bằng file TestMayNhanh.bat (chọn Yes khi Windows hỏi).'; return $rows }
  $say = { param($t) $status.Text = $t; $form.Refresh(); [Windows.Forms.Application]::DoEvents() }
  if (-not $dry) { & $say 'Bước 1/5: cho Windows tìm lại thiết bị đang cắm...'; try { Start-Process pnputil.exe -ArgumentList '/scan-devices' -Wait -WindowStyle Hidden } catch {} }
  # 1. may in trong mang
  & $say 'Bước 2/5: dò máy in trong mạng LAN (khoảng 10–30 giây)...'
  $have = Get-InstalledPrinterInfo
  $lan = @(); try { $lan = @(Find-LanPrinters) } catch {}
  foreach ($p in $lan) {
    $inst = @($have.printers | Where-Object { "$($_.PortName)" -match [regex]::Escape($p.ip) } | Select-Object -First 1)
    $label = if ($p.model) { $p.model } elseif ($inst.Count) { "$($inst[0].Name)" } else { 'Máy in (chưa đọc được tên)' }
    $already = ($have.ips -contains $p.ip) -or ($p.model -and @($have.printers | Where-Object { $_.Name -like "*$((@($p.model -split ' ') + @('',''))[1])*" -and "$((@($p.model -split ' ') + @('',''))[1])".Length -ge 3 }).Count)
    if ($already) { & $addRow 'Máy in trong mạng' "$label · $($p.ip)" 'Máy in mạng' 'Đã có trong máy' "Cổng $($p.ports)$(if ($dry -and $p.dbg) { ' · ' + $p.dbg })" '' 'ok'; continue }
    if ($dry) { & $addRow 'Máy in trong mạng' "$label · $($p.ip)" 'Máy in mạng' $(if ($p.ipp) { 'Cài được không cần driver hãng' } else { 'Cần driver hãng' }) "Cổng $($p.ports)" $(if (-not $p.ipp) { Get-VendorLink $label }) $(if ($p.ipp) { 'ok' } else { 'warn' }); continue }
    & $say "Đang cài máy in $label ($($p.ip))..."
    $r = Install-NetPrinter $p
    if ($r[0] -eq 'ok') { & $addRow 'Máy in trong mạng' "$label · $($p.ip)" 'Máy in mạng' 'Đã cài ✓' $r[1] '' 'ok' } else { & $addRow 'Máy in trong mạng' "$label · $($p.ip)" 'Máy in mạng' 'Cần driver hãng' $r[1] (Get-VendorLink $label) 'bad' }
  }
  # may in mang da cai trong Windows nhung luc do khong tra loi (tat, ngu, doi IP)
  $lanIps = @($lan | ForEach-Object { $_.ip }); $silent = 0
  foreach ($pr in @($have.printers)) {
    if ("$($pr.PortName)" -notmatch '(\d{1,3}(\.\d{1,3}){3})') { continue }; $pip = $matches[1]
    if ($lanIps -contains $pip) { continue }
    $silent++; & $addRow 'Máy in trong mạng' "$($pr.Name) · $pip" 'Máy in mạng' 'Đã cài, không trả lời' 'Lúc dò máy in này không trả lời: có thể đang tắt, đang ngủ hoặc đã đổi IP. Bật máy in rồi dò lại.' '' 'warn' }
  if (-not @($lan).Count -and -not $silent) { & $addRow 'Máy in trong mạng' 'Không thấy máy in nào trong mạng LAN' '' '' 'Máy in phải bật và cùng mạng Wi-Fi/LAN với laptop. Máy in cắm USB xem nhóm dưới.' '' 'info' }
  # 2. Windows Update: driver hang cho thiet bi dang cam
  & $say 'Bước 3/5: tìm driver chính chủ trên Windows Update (1–3 phút)...'
  $errs = @(Get-ErrDevices); $errIds = @($errs | ForEach-Object { @($_.HardwareID) + @($_.CompatibleID) } | Where-Object { $_ } | ForEach-Object { "$_".ToUpper() })
  $auto = @(); $wuOk = $true
  try {
    $ses = New-Object -ComObject Microsoft.Update.Session; $ses.ClientApplicationID = $AppName
    $sr = $ses.CreateUpdateSearcher(); $sr.ServerSelection = 2; $res = $sr.Search("IsInstalled=0 and Type='Driver' and IsHidden=0")
    for ($i = 0; $i -lt $res.Updates.Count; $i++) { $u = $res.Updates.Item($i)
      $fix = ($errIds -contains "$($u.DriverHardwareID)".ToUpper()) -and -not ("$($u.DriverClass)" -match 'Firmware' -or "$($u.Title)" -match 'BIOS|Firmware')   # B14.10: firmware/BIOS khong bao gio tu cai
      $per = ("$($u.DriverClass)" -match '^(Printers?|PrintQueue|Image|Camera|Biometric|Bluetooth|USB|Net|HIDClass|Mouse|Keyboard|Ports|SmartCardReader|WPD|Modem)$') -and ("$($u.Title)" -notmatch 'System|SoftwareComponent|Software Component|Display|Video|Graphics|NVIDIA|Radeon|Firmware|Chipset|Extension|AudioProcessingObject|Management Engine')
      if ($fix -or $per) { $auto += $u } else { & $addRow 'Driver từ Windows Update' $u.Title $u.DriverClass 'Bỏ qua (không tự cài)' 'Không phải thiết bị ngoại vi (card màn hình, chipset, hệ thống, firmware...): tự cài dễ đè bản của hãng máy. Cài tay ở nút "Tìm driver còn thiếu" nếu cần.' '' 'info' }
    }
  } catch { $wuOk = $false; & $addRow 'Driver từ Windows Update' 'Không kết nối được Windows Update' '' '' "$($_.Exception.Message). Cần Internet; không có mạng thì dùng gói driver offline trên USB." '' 'warn' }
  foreach ($u in $auto) {
    if ($dry) { & $addRow 'Driver từ Windows Update' $u.Title $u.DriverClass 'Sẽ tự cài' "$($u.DriverManufacturer) $(try { $u.DriverVerDate.ToString('yyyy-MM-dd') } catch { '' })" '' 'ok'; continue }
    & $say "Đang cài: $($u.Title)"
    try { if (-not $u.EulaAccepted) { $u.AcceptEula() }
      $ucol = New-Object -ComObject Microsoft.Update.UpdateColl; [void]$ucol.Add($u)   # khong dat ten $col: trung $COL (bang mau) vi PowerShell khong phan biet hoa thuong -> loi ForeColor tren may that 13/11
      $dl = $ses.CreateUpdateDownloader(); $dl.Updates = $ucol; [void]$dl.Download()
      $ins = $ses.CreateUpdateInstaller(); $ins.Updates = $ucol; $r = $ins.Install()
      if ($r.ResultCode -eq 2 -or $r.ResultCode -eq 3) { & $addRow 'Driver từ Windows Update' $u.Title $u.DriverClass 'Đã cài ✓' $(if ($r.RebootRequired) { 'Cần khởi động lại' } else { '' }) '' 'ok' } else { & $addRow 'Driver từ Windows Update' $u.Title $u.DriverClass "Lỗi ($($r.ResultCode))" '' '' 'bad' }
    } catch { & $addRow 'Driver từ Windows Update' $u.Title $u.DriverClass 'Lỗi' $_.Exception.Message '' 'bad' }
  }
  if ($wuOk -and -not $auto.Count) { & $addRow 'Driver từ Windows Update' 'Không có driver thiết bị ngoại vi nào cần cài thêm' '' '' '' '' 'info' }
  # 3. goi driver offline cua shop (lib\drivers, hoac USB co thu muc Drivers / Laptopplus\Drivers)
  $errs = @(Get-ErrDevices)
  $packs = @((Join-Path $Root 'lib\drivers')); foreach ($dv in @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2' -ErrorAction SilentlyContinue)) { $packs += "$($dv.DeviceID)\Drivers"; $packs += "$($dv.DeviceID)\Laptopplus\Drivers" }
  $packs = @($packs | Where-Object { Test-Path $_ })
  if ($errs.Count -and $packs.Count) {
    & $say 'Bước 4/5: nạp gói driver offline (máy in tem, máy in bill, thiết bị đời cũ)...'
    foreach ($pk in $packs) { if ($dry) { & $addRow 'Gói driver offline' $pk '' 'Sẽ nạp cho thiết bị khớp' '' '' 'info' } else { try { Start-Process pnputil.exe -ArgumentList "/add-driver `"$pk\*.inf`" /subdirs /install" -Wait -WindowStyle Hidden; & $addRow 'Gói driver offline' $pk '' 'Đã nạp' 'Chỉ cài vào thiết bị có mã khớp.' '' 'ok' } catch {} } }
    $errs = @(Get-ErrDevices)
  }
  # 4. thiet bi van loi -> chi ro hang + trang tai chinh chu
  & $say 'Bước 5/5: kiểm tra lại...'
  $mk, $sn = Get-Maker
  foreach ($e in $errs) { $vv = Get-DevVendor $e; $nm = "$($e.Name)"; if (-not $nm) { $nm = 'Thiết bị không tên' }
    if ($vv[1] -and $mk -match $vv[1]) { $link = Get-OemDriverUrl $mk $sn; $who = "chip $($vv[0]), driver do $mk phát hành theo máy (trang hãng máy, serial $sn)" }
    else { $link = Get-VendorLink "$($vv[0]) $nm"; $who = $(if ($vv[0]) { "Hãng: $($vv[0])" } else { 'Chưa rõ hãng' }) }
    & $addRow 'Thiết bị còn thiếu driver' $nm "$($e.PNPClass)" "$(if ($ERRCODE[[int]$e.ConfigManagerErrorCode]) { $ERRCODE[[int]$e.ConfigManagerErrorCode] } else { 'báo lỗi mã ' + [int]$e.ConfigManagerErrorCode })" "$who · $(@($e.HardwareID)[0]) · bấm đúp để mở trang tải" $link 'bad' }
  # may in USB/da cai: trang thai
  foreach ($p in @(Get-Printer -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'PDF|XPS|OneNote|Fax|Send To' })) {
    & $addRow 'Máy in đang có trong máy' $p.Name "$($p.PortName)" "$($p.PrinterStatus)" "Driver: $($p.DriverName)" '' $(if ("$($p.PrinterStatus)" -match 'Normal|Idle') { 'ok' } else { 'warn' }) }
  return $rows
}
function Show-PeriphRows($rows) {
  $lvD.BeginUpdate(); $lvD.Items.Clear(); $lvD.Groups.Clear(); $gs = @{}
  foreach ($r in $rows) {
    if (-not $gs[$r.g]) { $gs[$r.g] = New-Object Windows.Forms.ListViewGroup($r.g, $r.g); [void]$lvD.Groups.Add($gs[$r.g]) }
    $it = New-Object Windows.Forms.ListViewItem($r.n, $gs[$r.g]); [void]$it.SubItems.Add($r.t); [void]$it.SubItems.Add($r.st); [void]$it.SubItems.Add($r.note)
    $it.Name = $r.link; if ($COL[$r.s]) { $it.ForeColor = $(if ($r.s -eq 'info') { $TH.fg } else { $COL[$r.s] }) }
    [void]$lvD.Items.Add($it)
  }
  $lvD.EndUpdate(); Flatten-Groups $lvD
}
$lvD.Add_DoubleClick({ $it = @($lvD.SelectedItems)[0]; if ($it -and "$($it.Name)" -like 'http*') { Start-Process $it.Name } })
$bAuto = Btn 'CÀI TỰ ĐỘNG máy in + thiết bị ngoại vi' 330; $bAuto.BackColor = $RED; $bAuto.ForeColor = 'White'; $bAuto.Tag = 'red'
$chkDry = New-Object Windows.Forms.CheckBox; $chkDry.Text = 'Chỉ dò, chưa cài'; $chkDry.Width = 150; $chkDry.Height = 34
$bPClean = Btn 'Gỡ driver máy in không dùng' 230
$dTop.Height = 56
$dInfo.Text = 'Nhanh nhất: bấm "CÀI TỰ ĐỘNG máy in + thiết bị ngoại vi". App tự dò máy in trong mạng và thiết bị đang cắm (USB, máy scan, webcam, vân tay, Bluetooth...), cài bằng driver chính chủ (IPP của Windows, Windows Update, gói offline trên USB). Thiết bị nào vẫn thiếu sẽ có trang tải của hãng (bấm đúp vào dòng).'
$dTop.Controls.Remove($dInfo); $chkDry.Text = 'Chỉ dò'; $chkDry.AutoSize = $true; $chkDry.Margin = '4,8,12,0'
if ($script:TT) { $script:TT.SetToolTip($bAuto, $dInfo.Text); $script:TT.SetToolTip($chkDry, 'Chỉ dò và liệt kê, chưa cài gì') }
# B14.6 (16/11, sep): may Surface cai Win moi mat cam ung -> nut cai bo driver + firmware chinh hang Microsoft (lib\cai-surface.ps1 tai tu microsoft.com, kiem chu ky)
# B14.7 (16/11): nhan Surface theo hang HOAC model HOAC SKU (tru may ao Hyper-V cung hang Microsoft); ghi nhat ky moi lan do, khong nuot loi, khong ghi serial
$script:SurfInfo = $null; if (-not $script:InPE) { try {
  $scs = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop; $sHang = "$($scs.Manufacturer)".Trim(); $sModel = "$($scs.Model)".Trim(); $sSku = "$($scs.SystemSKUNumber)".Trim()
  $tdev = @(Get-CimInstance Win32_PnPEntity -ErrorAction Stop | Where-Object { "$($_.Name)" -match 'touch ?screen|Precise Touch|Surface (Touch|Pen|Digitizer)|Management Engine|HECI|Pen and Touch|Digitizer' })
  $gia = "$env:TMN_GIA_SURFACE"; if ($gia) { $gp = $gia -split '\|'; $sHang = $gp[0]; $sModel = $gp[1]; $sSku = $gp[2]; if ($gp.Count -gt 4 -and $gp[4] -eq 'loi') { throw 'gia lap loi CIM' }; $tdev = @(if ($gp.Count -gt 3 -and $gp[3] -ne '') { [pscustomobject]@{ Name = 'HID-compliant touch screen'; ConfigManagerErrorCode = [int]$gp[3] } }) }
  $tok = [bool](@($tdev | Where-Object { "$($_.Name)" -match 'touch ?screen' -and $_.ConfigManagerErrorCode -eq 0 }).Count)
  $isS = ($sModel -match '^Surface' -or $sSku -match '^Surface' -or ($sHang -match 'Microsoft' -and $sModel -notmatch 'Virtual'))
  $script:SurfInfo = [pscustomobject]@{ surface = $isS; model = $(if ($sModel) { $sModel } else { $sSku }); touch = $tok }
  Write-AppLog ("surface-do: hang '$sHang' | model '$sModel' | sku '$sSku' | surface=$isS | touch=$tok | thiet bi: " + $(if ($tdev.Count) { ($tdev | ForEach-Object { "$($_.Name) [ma $($_.ConfigManagerErrorCode)]" }) -join '; ' } else { 'khong co' }) + $(if ($gia) { ' | GIA LAP' }))
} catch { Write-AppLog "surface-do loi: $($_.Exception.Message)" } }
$bSurf = Btn 'Cài bộ driver Surface chính chủ' 270
$bSurf.Add_Click({ $sc = Join-Path $LibDir 'cai-surface.ps1'; if (-not (Test-Path $sc)) { Msg 'Thiếu tệp lib\cai-surface.ps1. Cập nhật app rồi thử lại.'; return }
  # B14.10: Windows tu choi quyen quan tri (ma 1223 = nguoi dung bam Khong / dong hop hoi quyen) -> ghi ma vao nhat ky, hoi "Thu lai" (toi da 3 lan)
  for ($k = 1; $k -le 3; $k++) { try { Start-Process powershell -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$sc`"" -Verb RunAs -WindowStyle Hidden; Write-AppLog 'mo cai bo driver Surface'; $status.Text = 'Đã mở cửa sổ cài bộ driver Surface chính chủ (Windows sẽ hỏi quyền quản trị).'; return }
    catch { $ex = $_.Exception; $ec = $null; while ($ex -and -not $ec) { try { $ec = $ex.NativeErrorCode } catch {}; $ex = $ex.InnerException }; Write-AppLog "mo cai Surface lan $k : Windows chua cap quyen quan tri (ma $ec) - $($_.Exception.Message)"
      $status.Text = 'Chưa mở được: cần bấm "Có" ở hộp hỏi quyền quản trị của Windows để cài driver Surface.'
      if ($k -ge 3 -or [TmnBox]::Show("Windows chưa cấp quyền quản trị nên chưa mở được cửa sổ cài driver Surface (hộp hỏi quyền có thể đã bị bấm Không hoặc bị đóng).`n`nBấm Có để Windows hỏi lại, rồi chọn Yes ở hộp hỏi quyền (bàn di chuột hoặc Alt+Y).", $AppName, 'YesNo') -ne 'Yes') { return } } } })
$surfMenu = $null; $script:SurfShow = $false; if ($script:SurfInfo -and $script:SurfInfo.surface) { $script:SurfShow = $true; if (-not $script:SurfInfo.touch) { $bSurf.BackColor = $RED; $bSurf.ForeColor = 'White' }; $dTop.Controls.Add($bSurf) }
Write-AppLog ("surface-nut: " + $(if ($script:SurfShow) { "hien o dau trang Driver ($(if ($script:SurfInfo.touch) { 'mau thuong: thay man cam ung chay' } else { 'mau do: chua thay man cam ung chay' }))" } elseif (-not $script:SurfInfo) { 'an: khong doc duoc thong tin may (xem dong surface-do)' } else { 'an: khong phai may Surface' }))
$bMore = Btn 'Thêm ▾' 90; $cmMore = New-Object Windows.Forms.ContextMenuStrip
foreach ($mb in @($bVendor, $bTool, $bOpt, $bBak, $bRes, $bReWU, $bPClean, $surfMenu)) { if ($mb) { $dTop.Controls.Remove($mb); $mi = $cmMore.Items.Add($mb.Text); $mi.Tag = $mb; $mi.Add_Click({ Invoke-Click $this.Tag }) } }
$bMore.Add_Click({ $cmMore.Show($this, 0, $this.Height) })
$dTop.Controls.AddRange(@($bMore))
# trang Driver gon (sep duyet tich hop 13/11 09:33): chi hien "Tim va cai driver" + "Chon tat ca" + "Them"; cac nut khac vao menu Them
foreach ($mb in @($bFind, $bInst)) { $dTop.Controls.Remove($mb) }
$miA = New-Object Windows.Forms.ToolStripMenuItem('Máy in + thiết bị ngoại vi'); $miA.Add_Click({ $chkDry.Checked = $false; Invoke-Click $bAuto })
$miD = New-Object Windows.Forms.ToolStripMenuItem('Chỉ dò máy in + thiết bị'); $miD.Add_Click({ $chkDry.Checked = $true; Invoke-Click $bAuto })
$miF = New-Object Windows.Forms.ToolStripMenuItem($bFind.Text); $miF.Add_Click({ Invoke-Click $bFind }); $miI = New-Object Windows.Forms.ToolStripMenuItem($bInst.Text); $miI.Add_Click({ Invoke-Click $bInst })
$cmMore.Items.Insert(0, (New-Object Windows.Forms.ToolStripSeparator)); foreach ($mi in @($miD, $miA, $miI, $miF)) { $cmMore.Items.Insert(0, $mi) }
$dTop.Controls.SetChildIndex($bFindAll, 0); $dTop.Controls.SetChildIndex($cbAllD, 1); if ($script:SurfShow) { $dTop.Controls.SetChildIndex($bSurf, 0) }   # B14.7: nut Surface dat sau cung de khong bi day xuong
$dTop.AutoSize = $true; $dTop.AutoSizeMode = 'GrowAndShrink'; $dTop.MinimumSize = New-Object Drawing.Size(0, 50)
function Set-DrvBtns([bool]$on) { foreach ($b in @($bFind, $bInst, $bFindAll, $bAuto)) { if ($b) { try { $b.Enabled = $on } catch {} } }; if (-not $on) { [Windows.Forms.Application]::DoEvents() } }
$bAuto.Add_Click({ if ($script:DrvBusy -or $script:DrvAll) { $script:DrvSkip++; $status.Text = 'Đang chạy tìm / cài driver, chờ xong lần này.'; return }; $script:DrvBusy = $true; Set-DrvBtns $false; try {
  $dry = $chkDry.Checked
  if (-not $dry -and [TmnBox]::Show("App sẽ tự cài máy in trong mạng và driver cho thiết bị đang cắm, chỉ dùng nguồn chính chủ (Windows, Windows Update, gói driver của shop).`n`nNên: bật máy in, cắm thiết bị USB, nối Internet, cắm sạc.`n`nBắt đầu?", $AppName, 'YesNo') -ne 'Yes') { return }
  $form.Cursor = 'WaitCursor'; $before = @(Get-Printer -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
  $rows = Run-AutoPeripheral $dry; Show-PeriphRows $rows; $form.Cursor = 'Default'
  $ok = @($rows | Where-Object { $_.st -like 'Đã cài*' }).Count; $bad = @($rows | Where-Object { $_.s -eq 'bad' }).Count
  $status.Text = $(if ($dry) { "Đã dò xong: $(@($rows).Count) mục. Bỏ tick 'Chỉ dò' rồi bấm lại để cài." } else { "Đã cài $ok mục. $(if ($bad) { "$bad thiết bị còn thiếu driver: bấm đúp vào dòng đỏ để mở trang tải của hãng." } else { 'Không còn thiết bị thiếu driver.' })" })
  if (-not $dry) {
    $new = @(Get-Printer -ErrorAction SilentlyContinue | Where-Object { $before -notcontains $_.Name -and $_.Name -notmatch 'PDF|XPS|OneNote|Fax' })
    if ($new.Count -and [TmnBox]::Show("Đã thêm $($new.Count) máy in:`n- " + (($new | ForEach-Object { $_.Name }) -join "`n- ") + "`n`nIn một trang thử để kiểm tra?", $AppName, 'YesNo') -eq 'Yes') {
      foreach ($p in $new) { try { $wp = Get-CimInstance Win32_Printer | Where-Object { $_.Name -eq $p.Name } | Select-Object -First 1; if ($wp) { Invoke-CimMethod -InputObject $wp -MethodName PrintTestPage | Out-Null } } catch {} }
    }
  }
} finally { $script:DrvBusy = $false; Set-DrvBtns $true } })
$bPClean.Add_Click({
  if (-not (Is-Admin)) { Msg 'Cần mở app bằng TestMayNhanh.bat (quyền quản trị) để gỡ driver.'; return }
  $used = @(Get-Printer -ErrorAction SilentlyContinue | ForEach-Object { $_.DriverName })
  $left = @(Get-PrinterDriver -ErrorAction SilentlyContinue | Where-Object { $used -notcontains $_.Name -and $_.Name -notmatch 'Microsoft|Remote Desktop|OneNote|Generic|PDF|XPS|Fax|Send To|Universal Print|IPP' })
  if (-not $left.Count) { Msg 'Không có driver máy in nào bị sót.'; return }
  if ([TmnBox]::Show("Các driver máy in này không còn máy in nào dùng:`n- " + (($left | ForEach-Object { $_.Name }) -join "`n- ") + "`n`nGỡ đi cho gọn? (Cắm lại máy in đó thì phải cài lại driver.)", $AppName, 'YesNo', 'Question') -ne 'Yes') { return }
  $ok = 0; $fail = @(); foreach ($d in $left) { try { Remove-PrinterDriver -Name $d.Name -ErrorAction Stop; $ok++ } catch { $fail += $d.Name } }
  Msg ("Đã gỡ $ok driver." + $(if ($fail.Count) { "`nChưa gỡ được: " + ($fail -join ', ') + ' (đang bị dùng hoặc cần khởi động lại).' } else { '' }))
})

# ---------------------------------------------------------------- luu phieu, sao chep
function Get-Code { $o = [ordered]@{}; if ($script:Data) { foreach ($k in $script:Data.Keys) { if ($k -ne 'sensors') { $o[$k] = $script:Data[$k] } } }; $o.tests = $script:TRes; $o.keys = @($script:KeyLog); $json = $o | ConvertTo-Json -Depth 6 -Compress; return 'LPCHECK1:' + [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($json)) }
$bCopy.Add_Click({
  if (-not $script:Data) { Msg 'Bấm QUÉT MÁY trước.'; return }
  if ([TmnBox]::Show("App sẽ sao chép mã kết quả kiểm tra (cấu hình, tình trạng, KHÔNG có file hay mật khẩu cá nhân) và mở Zalo shop.`nBạn dán mã vào tin nhắn để được định giá thu mua.`n`nĐồng ý?", $AppName, 'YesNo') -ne 'Yes') { return }
  [Windows.Forms.Clipboard]::SetText((Get-Code)); Start-Process $ShopZalo
  $status.Text = 'Đã sao chép mã. Dán (Ctrl+V) vào Zalo shop để được định giá.' })
$bSave.Add_Click({
  if (-not $script:Data) { $status.Text = 'Hãy bấm QUÉT MÁY trước.'; return }
  $e = { param($s) [Net.WebUtility]::HtmlEncode("$s") }
  $rowsHtml = ($script:Rows | ForEach-Object { "<tr><td>$(& $e $_.g)</td><td>$(& $e $_.l)</td><td>$(& $e $_.v)<div class=n>$(& $e $_.n)</div></td><td class=$($_.s)>$($LBL[$_.s])</td><td class=src>$(& $e $_.src)</td></tr>" }) -join "`n"
  $detHtml = (Get-Detail $script:Data | ForEach-Object { "<tr><td>$(& $e $_.g)</td><td>$(& $e $_.l)</td><td colspan=3>$(& $e $_.v)</td></tr>" }) -join "`n"
  $d = $script:Data
  $lk = Utm-Url $DownloadPage 'phieu'; $foot = if ($Edition -eq 'shop') { "Kiểm tra bằng $AppName · <a href=""$lk"">Định giá thu mua, tư vấn</a>" } else { "Kiểm tra bằng phần mềm miễn phí $AppName · <a href=""$lk"">Tải miễn phí</a>" }
  $html = @"
<!doctype html><html lang=vi><head><meta charset=utf-8><title>Phiếu kiểm tra laptop - $AppName</title>
<style>body{font-family:Segoe UI,Arial,sans-serif;max-width:960px;margin:24px auto;color:#1d2330;padding:0 16px}h1{color:#d71920;margin:0}h2{margin-top:28px}table{width:100%;border-collapse:collapse}td{border-bottom:1px solid #e2e5eb;padding:6px 5px;vertical-align:top;font-size:14px}.n{color:#5d6678;font-size:12px}.ok{color:#17834a;font-weight:700}.warn{color:#b26a00;font-weight:700}.bad{color:#c62828;font-weight:700}.f{margin-top:20px;color:#5d6678;font-size:13px}.src{color:#5d6678;font-size:12px;white-space:nowrap}th{text-align:left;font-size:12px;color:#5d6678;font-weight:600;padding:4px 5px;border-bottom:2px solid #c9ced8}</style></head><body>
<h1>PHIẾU KIỂM TRA LAPTOP</h1><p><b>$(& $e "$($d.maker) $($d.model)")</b> · S/N $(& $e $d.serial) · Ngày $($d.t) · $AppName $Version</p>
<h2>Đánh giá</h2><table><tr><th>Nhóm</th><th>Mục</th><th>Kết quả</th><th>Đánh giá</th><th>Nguồn</th></tr>$rowsHtml</table>
<h2>Cấu hình chi tiết</h2><table>$detHtml</table>
<h2>Ghi chú của thợ</h2><div style="height:90px;border:1px solid #bbb;border-radius:4px"></div>
<p class=f>$foot</p><p class=f>$(& $e $Disclaimer)</p></body></html>
"@
  $out = Join-Path ([Environment]::GetFolderPath('Desktop')) ("Phieu-kiem-tra-laptop-{0}.html" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
  [IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding($true)))
  Start-Process $out
  $status.Text = "Đã lưu phiếu ra Desktop. Mở bằng trình duyệt, bấm Ctrl+P để in hoặc lưu PDF."
})

# ---------------------------------------------------------------- tab test chuyen sau (tu viet, thay cho HD Tune, MemTest Windows, BatteryMon, FurMark)
Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.Threading; using System.Diagnostics;
using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public class LPDisk {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern SafeFileHandle CreateFileW(string n, uint a, uint s, IntPtr sa, uint d, uint f, IntPtr t);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool ReadFile(SafeFileHandle h, IntPtr buf, uint n, out uint read, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool SetFilePointerEx(SafeFileHandle h, long dist, out long np, uint m);
  [DllImport("kernel32.dll")] static extern IntPtr VirtualAlloc(IntPtr a, UIntPtr size, uint type, uint prot);
  [DllImport("kernel32.dll")] static extern bool VirtualFree(IntPtr a, UIntPtr size, uint type);
  public volatile int Progress; public volatile bool Done; public volatile bool Cancel;
  public string Error = ""; public int Slow; public int Bad; public long Size; public double SlowMs = 300;
  public List<double> Speeds = new List<double>();
  public void Start(int disk, long size, bool full){ Size = size - size % (4L << 20); var t = new Thread(() => Run(disk, full)); t.IsBackground = true; t.Start(); }
  void Run(int disk, bool full){
    const uint BLK = 4u << 20; IntPtr buf = IntPtr.Zero;
    try {
      // chi mo de DOC (GENERIC_READ), khong bao gio ghi
      var h = CreateFileW(@"\\.\PhysicalDrive" + disk, 0x80000000, 3, IntPtr.Zero, 3, 0x20000000, IntPtr.Zero);
      if (h.IsInvalid) { Error = "Không mở được ổ (mã " + Marshal.GetLastWin32Error() + ")"; return; }
      buf = VirtualAlloc(IntPtr.Zero, (UIntPtr)BLK, 0x3000, 0x04);
      long blocks = Size / BLK; int points = 300;
      var sw = new Stopwatch();
      if (!full) {
        for (int i = 0; i < points && !Cancel; i++) {
          long pos = (blocks - 4) * i / (points - 1) * BLK; long np; double ms = 0; long got = 0;
          for (int k = 0; k < 4; k++) {
            SetFilePointerEx(h, pos + k * (long)BLK, out np, 0); uint r; sw.Restart();
            bool ok = ReadFile(h, buf, BLK, out r, IntPtr.Zero); sw.Stop();
            if (!ok) { Bad++; continue; } ms += sw.Elapsed.TotalMilliseconds; got += r;
            if (sw.Elapsed.TotalMilliseconds > SlowMs) Slow++;
          }
          lock (Speeds) Speeds.Add(ms > 0 ? got / 1048576.0 / (ms / 1000) : 0);
          Progress = (i + 1) * 100 / points;
        }
      } else {
        long per = Math.Max(1, blocks / points); double accMs = 0; long accB = 0; long np2;
        for (long b = 0; b < blocks && !Cancel; b++) {
          uint r; sw.Restart(); bool ok = ReadFile(h, buf, BLK, out r, IntPtr.Zero); sw.Stop();
          if (!ok) { Bad++; SetFilePointerEx(h, (b + 1) * (long)BLK, out np2, 0); }
          else { accMs += sw.Elapsed.TotalMilliseconds; accB += r; if (sw.Elapsed.TotalMilliseconds > SlowMs) Slow++; }
          if ((b + 1) % per == 0) { lock (Speeds) Speeds.Add(accMs > 0 ? accB / 1048576.0 / (accMs / 1000) : 0); accMs = 0; accB = 0; }
          Progress = (int)((b + 1) * 100 / blocks);
        }
      }
      h.Close();
    } catch (Exception e) { Error = e.Message; }
    finally { if (buf != IntPtr.Zero) VirtualFree(buf, UIntPtr.Zero, 0x8000); Done = true; }
  }
}
public class LPRam {
  public volatile int Progress; public volatile bool Done; public volatile bool Cancel;
  public long Errors; public long TestedMB; public double WriteMBs; public double ReadMBs; public string Error = "";
  public void Start(long mb, int passes){ var t = new Thread(() => Run(mb, passes)); t.IsBackground = true; t.Start(); }
  void Run(long mb, int passes){
    var blocks = new List<ulong[]>(); const int CH = 8 << 20; // 64 MB moi khoi
    try {
      try { for (long i = 0; i < mb / 64 && !Cancel; i++) blocks.Add(new ulong[CH]); } catch (OutOfMemoryException) { }
      TestedMB = blocks.Count * 64L;
      ulong[] pats = { 0UL, ~0UL, 0xAAAAAAAAAAAAAAAAUL, 0x5555555555555555UL, 0UL };
      int steps = passes * pats.Length * 2, step = 0; var sw = new Stopwatch(); double wB = 0, wS = 0, rB = 0, rS = 0;
      for (int p = 0; p < passes && !Cancel; p++)
        for (int q = 0; q < pats.Length && !Cancel; q++) {
          bool addr = q == pats.Length - 1; ulong pat = pats[q];
          sw.Restart();
          for (int b = 0; b < blocks.Count && !Cancel; b++) { var a = blocks[b]; ulong bs = (ulong)b << 32; for (int i = 0; i < a.Length; i++) a[i] = addr ? (bs | (uint)i) ^ 0x9E3779B97F4A7C15UL : pat; }
          sw.Stop(); wB += TestedMB; wS += sw.Elapsed.TotalSeconds; Progress = ++step * 100 / steps;
          sw.Restart();
          for (int b = 0; b < blocks.Count && !Cancel; b++) { var a = blocks[b]; ulong bs = (ulong)b << 32; for (int i = 0; i < a.Length; i++) { ulong e = addr ? (bs | (uint)i) ^ 0x9E3779B97F4A7C15UL : pat; if (a[i] != e) Errors++; } }
          sw.Stop(); rB += TestedMB; rS += sw.Elapsed.TotalSeconds; Progress = ++step * 100 / steps;
        }
      WriteMBs = wS > 0 ? wB / wS : 0; ReadMBs = rS > 0 ? rB / rS : 0;
    } catch (Exception e) { Error = e.Message; }
    finally { blocks.Clear(); GC.Collect(); Done = true; }
  }
}
'@

$deepPanel = New-Object Windows.Forms.FlowLayoutPanel; $deepPanel.Dock = 'Fill'; $deepPanel.FlowDirection = 'TopDown'; $deepPanel.WrapContents = $false; $deepPanel.AutoScroll = $true; $deepPanel.Padding = '10,10,10,0'
$chart = New-Object LPCanvas; $chart.Dock = 'Bottom'; $chart.Height = 210; $chart.BackColor = 'White'
$chartTitle = New-Object Windows.Forms.Label; $chartTitle.Dock = 'Bottom'; $chartTitle.Height = 24; $chartTitle.Padding = '12,4,0,0'; $chartTitle.Font = $BOLD; $chartTitle.Text = ''; $chartTitle.Visible = $false; $chartTitle.Height = [Windows.Forms.TextRenderer]::MeasureText('Ág', $BOLD).Height + 10
$tp6.Controls.Add($deepPanel); $tp6.Controls.Add($chartTitle); $tp6.Controls.Add($chart); $chart.Visible = $false
$script:ChartVals = @(); $script:ChartVals2 = @(); $script:ChartUnit = ''; $script:ChartUnit2 = ''
$chart.Add_Paint({
  param($s, $e)
  $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $w = $s.Width - 70; $h = $s.Height - 40
  $pen0 = New-Object Drawing.Pen([Drawing.Color]::FromArgb(226,229,235)); $f = New-Object Drawing.Font('Segoe UI', 8)
  $vnC = [Globalization.CultureInfo]::GetCultureInfo('vi-VN')
  foreach ($pair in @(@($script:ChartVals, $RED, $script:ChartUnit, 2), @($script:ChartVals2, [Drawing.Color]::FromArgb(30,100,200), $script:ChartUnit2, 16))) {
    $v = @($pair[0]); if ($v.Count -lt 2) { continue }
    $max = [double](($v | Measure-Object -Maximum).Maximum); if ($max -le 0) { $max = 1 }; $max = $max * 1.15
    $pen = New-Object Drawing.Pen($pair[1], 2)
    $pts = for ($i = 0; $i -lt $v.Count; $i++) { New-Object Drawing.PointF((50 + $w * $i / ($v.Count - 1)), (10 + $h - $h * [double]$v[$i] / $max)) }
    $g.DrawLines($pen, [Drawing.PointF[]]$pts)
    $g.DrawString(("max {0} {1}" -f $max.ToString('N0', $vnC), $pair[2]), $f, (New-Object Drawing.SolidBrush($pair[1])), ($s.Width - 170), $pair[3])
  }
  $g.DrawLine($pen0, 50, 10 + $h, 50 + $w, 10 + $h)
})
function Chart($title, $vals, $unit, $vals2, $unit2) { $chartTitle.Text = $title; $chartTitle.Visible = $true; $chart.Visible = $true; $script:ChartVals = @($vals); $script:ChartUnit = $unit; $script:ChartVals2 = @($vals2); $script:ChartUnit2 = $unit2; $chart.Invalidate() }
function Wait-Job2($job, $label) {
  while (-not $job.Done) { $status.Text = "$label $($job.Progress)% · bấm Esc để dừng"; if ($script:EscHit) { $job.Cancel = $true }; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 150
    if ($job -is [LPDisk]) { $sp = $null; [Threading.Monitor]::Enter($job.Speeds); try { $sp = $job.Speeds.ToArray() } finally { [Threading.Monitor]::Exit($job.Speeds) }; if ($sp.Count -gt 1 -and ($sp.Count % 5 -eq 0)) { Chart $chartTitle.Text $sp 'MB/s' $null '' } } }
}
$script:EscHit = $false
$form.KeyPreview = $true; $form.Add_KeyDown({ if ($_.KeyCode -eq 'Escape') { $script:EscHit = $true } })

$savedPanel = $testPanel; $testPanel = $deepPanel
# 06/12 sep: Test nong CPU nam o tab Test sau (truoc o dong 1945, tab Test chuc nang)
Add-TestRow (T 'stress') $runStress 'CPU chạy hết công suất 60 giây hoặc 5 phút, vẽ nhiệt độ và xung, đọc quạt, báo tụt xung vì nóng. Nên cắm sạc.'

# --- o cung: toc do + be mat (chi doc)
$runDisk = {
  $disks = @(Get-CimInstance Win32_DiskDrive | Where-Object { "$($_.Model)" -notmatch 'Arsenal|RAM ?disk' } | Sort-Object Index)
  if (-not $disks.Count) { Msg 'Không thấy ổ cứng.'; return }
  $dk = $disks[0]
  if ($disks.Count -gt 1) {
    $list = ($disks | ForEach-Object { "$($_.Index): $($_.Model) ($([math]::Round($_.Size/1e9)) GB)" }) -join "`n"
    $ans = [Microsoft.VisualBasic.Interaction]::InputBox("Chọn số ổ cần quét:`n$list", $AppName, "$($disks[0].Index)")
    $dk = $disks | Where-Object { "$($_.Index)" -eq $ans } | Select-Object -First 1; if (-not $dk) { return }
  }
  $full = 'No'   # quet nhanh 300 diem, chi doc, khong hoi
  if ($full -eq 'Cancel') { return }
  $j = New-Object LPDisk; $script:EscHit = $false
  Chart "Tốc độ đọc theo vị trí trên ổ: $($dk.Model)" @() 'MB/s' $null ''
  $j.Start([int]$dk.Index, [long]$dk.Size, ($full -eq 'Yes'))
  Wait-Job2 $j 'Đang quét ổ'
  if ($j.Error) { Msg "Lỗi: $($j.Error)"; return }
  $sp = $j.Speeds.ToArray(); $avg = [math]::Round(($sp | Measure-Object -Average).Average); $min = [math]::Round(($sp | Measure-Object -Minimum).Minimum); $mx = [math]::Round(($sp | Measure-Object -Maximum).Maximum)
  Chart "Tốc độ đọc: $($dk.Model) · TB $avg MB/s · thấp nhất $min · cao nhất $mx" $sp 'MB/s' $null ''
  $s = 'ok'; $txt = 'Ổ đọc đều, không có vùng lỗi.'
  if ($j.Bad -gt 0) { $s = 'bad'; $txt = "$($j.Bad) khối KHÔNG ĐỌC ĐƯỢC: ổ có bad, nên thay." }
  elseif ($j.Slow -gt 20) { $s = 'bad'; $txt = "$($j.Slow) khối đọc rất chậm (trên 300 ms): ổ sắp hỏng." }
  elseif ($j.Slow -gt 0 -or ($avg -gt 0 -and $min -lt $avg * 0.3)) { $s = 'warn'; $txt = "Có $($j.Slow) khối chậm hoặc vùng tụt tốc độ, theo dõi thêm." }
  $kind = if ($full -eq 'Yes') { 'Toàn bộ' } else { 'Nhanh 300 điểm' }; if ($j.Cancel) { $kind += ' (dừng giữa chừng)' }
  $note = "$kind · $($dk.Model) · đọc TB $avg MB/s (thấp $min, cao $mx). $txt"
  $script:Note['disk'] = $note; Set-Test 'disk' $(if ($s -eq 'bad') { 'bad' } else { 'ok' }) $note; $status.Text = $note
}
Add-Type -AssemblyName Microsoft.VisualBasic
Add-TestRow (T 'disk') $runDisk 'Giống HD Tune: đo tốc độ đọc dọc theo ổ, tìm khối chậm hoặc không đọc được. Chỉ đọc, an toàn dữ liệu.'

# --- RAM
$runRam = {
  $freeMB = [math]::Floor((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
  $mb = [math]::Max(256, [math]::Floor(($freeMB - 700) * 0.8))
  $status.Text = "Test RAM khoảng $mb MB (2–6 phút) · Esc để dừng"   # khong hoi
  $j = New-Object LPRam; $script:EscHit = $false; $j.Start([long]$mb, 2)
  Wait-Job2 $j 'Đang test RAM'
  if ($j.Error) { Msg "Lỗi: $($j.Error)"; return }
  $s = if ($j.Errors -gt 0) { 'bad' } else { 'ok' }
  $txt = if ($j.Errors -gt 0) { "$($j.Errors) LỖI: RAM hỏng hoặc không ổn định, cần thay hoặc test MemTest86." } else { 'Không có lỗi.' }
  $note = "Đã test $($j.TestedMB) MB · ghi $([math]::Round($j.WriteMBs)) MB/s · đọc $([math]::Round($j.ReadMBs)) MB/s. $txt"; if ($j.Cancel) { $note = "(dừng giữa chừng) $note" }
  Chart 'Test RAM: tốc độ ghi (đỏ) và đọc (xanh), MB/s' @(0, $j.WriteMBs, $j.WriteMBs) 'MB/s ghi' @(0, $j.ReadMBs, $j.ReadMBs) 'MB/s đọc'
  $script:Note['ram'] = $note; Set-Test 'ram' $s $note; $status.Text = $note
}
Add-TestRow (T 'ram') $runRam 'Ghi rồi đọc lại phần RAM trống với nhiều kiểu dữ liệu, đếm lỗi, đo tốc độ.'

# --- GPU: trang WebGL toan man hinh + ghi nhiet GPU
$GPUHTML = @'
<!doctype html><html><head><meta charset=utf-8><title>Test card đồ hoạ</title><style>html,body{margin:0;height:100%;background:#0b1526;overflow:hidden;font-family:Segoe UI,sans-serif}canvas{width:100vw;height:100vh;display:block}#i{position:fixed;left:12px;top:10px;color:#fff;font-size:18px;text-shadow:0 0 4px #000}#m{position:fixed;left:0;bottom:0;width:48vw;height:12vh;display:flex}#m b{flex:1}</style></head><body><canvas id=c></canvas><div id=i>Đang chạy...</div><div id=m><b style=background:#fff></b><b style=background:#ff0></b><b style=background:#0ff></b><b style=background:#0f0></b><b style=background:#f0f></b><b style=background:#f00></b><b style=background:#00f></b><b style=background:#000></b></div><script>
const c=document.getElementById('c'),g=c.getContext('webgl2')||c.getContext('webgl');function rs(){c.width=innerWidth*devicePixelRatio;c.height=innerHeight*devicePixelRatio}rs();onresize=rs;
if(!g){document.getElementById('i').textContent='Máy không chạy được WebGL: card đồ hoạ hoặc driver có vấn đề.'}else{
// canh diu mat: 10 qua bong mau dac, nen xanh than; tai card bang do tia (ray march) + bong do mem, khong soc, khong chop
const vs='attribute vec2 p;void main(){gl_Position=vec4(p,0,1);}',fs=`precision highp float;uniform float t;uniform vec2 r;
vec3 pos(float k){return vec3(sin(t*.31+k*2.4)*2.6,sin(t*.43+k*1.7)*1.3,cos(t*.27+k*3.1)*1.4);}
float map(vec3 p){float d=p.y+2.1;for(int i=0;i<10;i++){float k=float(i);d=min(d,length(p-pos(k))-(.34+.03*k));}return d;}
vec3 tint(vec3 p){vec3 col=vec3(.09,.14,.24);float best=p.y+2.1;for(int i=0;i<10;i++){float k=float(i);float d=length(p-pos(k))-(.34+.03*k);if(d<best){best=d;col=.45+.35*cos(k*.9+vec3(0,2.1,4.2));}}return col;}
void main(){vec2 u=(gl_FragCoord.xy*2.-r)/r.y;vec3 ro=vec3(0,0,7),rd=normalize(vec3(u*.55,-1.)),bg=mix(vec3(.04,.08,.15),vec3(.07,.13,.23),u.y*.5+.5);float s=0.,h=1.;for(int i=0;i<90;i++){h=map(ro+rd*s);if(h<.002||s>20.)break;s+=h;}
vec3 col=bg;if(s<20.){vec3 p=ro+rd*s;vec2 e=vec2(.003,0);vec3 n=normalize(vec3(map(p+e.xyy)-map(p-e.xyy),map(p+e.yxy)-map(p-e.yxy),map(p+e.yyx)-map(p-e.yyx)));vec3 l=normalize(vec3(.5,.8,.6));float sh=1.,q=.05;for(int i=0;i<48;i++){float d=map(p+n*.01+l*q);sh=min(sh,8.*d/q);q+=clamp(d,.04,.3);if(sh<.01||q>8.)break;}sh=clamp(sh,0.,1.);float ao=0.;for(int i=1;i<=6;i++){float z=.08*float(i);ao+=(z-map(p+n*z))/float(i);}ao=clamp(1.-ao,0.,1.);
col=tint(p)*(.3*ao+.8*max(dot(n,l),0.)*sh)+vec3(.25)*pow(max(dot(reflect(-l,n),-rd),0.),24.)*sh;col=mix(col,bg,smoothstep(8.,20.,s));}gl_FragColor=vec4(col,1);}`;
function sh(t,s){const x=g.createShader(t);g.shaderSource(x,s);g.compileShader(x);return x}const pr=g.createProgram();g.attachShader(pr,sh(g.VERTEX_SHADER,vs));g.attachShader(pr,sh(g.FRAGMENT_SHADER,fs));g.linkProgram(pr);if(!g.getProgramParameter(pr,g.LINK_STATUS))console.error(g.getProgramInfoLog(pr));g.useProgram(pr);
const b=g.createBuffer();g.bindBuffer(g.ARRAY_BUFFER,b);g.bufferData(g.ARRAY_BUFFER,new Float32Array([-1,-1,3,-1,-1,3]),g.STATIC_DRAW);const l=g.getAttribLocation(pr,'p');g.enableVertexAttribArray(l);g.vertexAttribPointer(l,2,g.FLOAT,false,0,0);
const ut=g.getUniformLocation(pr,'t'),ur=g.getUniformLocation(pr,'r');let t0=performance.now(),last=t0,fr=0,fps=[],sec=t0;
function f(n){g.viewport(0,0,c.width,c.height);g.uniform1f(ut,(n-t0)/1000);g.uniform2f(ur,c.width,c.height);g.drawArrays(g.TRIANGLES,0,3);fr++;if(n-sec>=1000){fps.push(fr);fr=0;sec=n}const el=(n-t0)/1000;
if(el<90){document.getElementById('i').textContent='Test card đồ hoạ '+Math.floor(el)+'/90 giây · '+(fps.at(-1)||0)+' FPS · nhìn xem có sọc, chớp, đứng hình không';requestAnimationFrame(f)}else{const a=fps.slice(3),avg=a.reduce((x,y)=>x+y,0)/a.length,mn=Math.min(...a);fetch('http://127.0.0.1:47811/',{method:'POST',mode:'no-cors',body:JSON.stringify({fps:a,avg:Math.round(avg),min:mn,first:Math.round((a.slice(0,10).reduce((x,y)=>x+y,0))/Math.min(10,a.length)),last:Math.round((a.slice(-10).reduce((x,y)=>x+y,0))/Math.min(10,a.length))})}).catch(()=>{});document.getElementById('i').innerHTML='Xong. FPS trung bình '+avg.toFixed(0)+', thấp nhất '+mn+'.<br>FPS tụt mạnh về cuối, có sọc, chớp, treo máy là card có vấn đề. Kết quả đã gửi về app, có thể đóng trang.'}}requestAnimationFrame(f)}
</script></body></html>
'@
$runGpu = {
  # 05/12: co FurMark 2 tren USB (khong co trong Windows may khach) va dang trong Windows -> chay FurMark that + thanh LAPTOP PLUS TEST + trang ket qua shop; khong co thi test tu viet nhu cu
  $fmExe = $null; $fmSec = $null; $ov = $null; $fmDir = $null
  if (-not $script:InPE) { try { $fmF = Join-Path $Root 'tools\tmn-furmark.ps1'; if (Test-Path $fmF) { . $fmF; $fmExe = Find-TmnFurMark $Root } } catch { Write-AppLog "furmark tim: $($_.Exception.Message)" } }
  if ($fmExe) { $fmSec = Ask-TmnFurMarkTime; if (-not $fmSec) { $status.Text = 'Đã bỏ qua test card.'; return } }
  $limit = $(if ($fmExe) { $fmSec + 12 } else { 100 }); $hot = $(if ($fmExe) { 95 } else { 97 }); $durTxt = $(if ($fmExe) { $fmSec } else { 90 })
  $file = Join-Path $env:TEMP 'lpcheck-gpu.html'; [IO.File]::WriteAllText($file, $GPUHTML, (New-Object Text.UTF8Encoding($true)))
  # nhan ket qua FPS tu trang test qua cong noi bo (chi 127.0.0.1)
  $hl = $null; $res = $null
  if (-not $fmExe) { $hl = New-Object Net.HttpListener; $hl.Prefixes.Add('http://127.0.0.1:47811/'); try { $hl.Start(); $ar = $hl.BeginGetContext($null, $null) } catch { $hl = $null } }
  $edge = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
  $ff = 'X:\Program Files\Firefox\firefox.exe'; if (-not (Test-Path $ff)) { $ff = $null }   # 01/12: USB boot chua co Edge, dung Firefox trong boot de chay trang test GPU
  $tStart = Get-Date
  # 04/12: mo Edge bang ho so rieng de $proc la dung trinh duyet do app mo (khong dung chung Edge cua nguoi dung)
  $proc = $null
  if ($fmExe) {
    $fmDir = Join-Path $env:TEMP ('tmn-furmark-' + (Get-Date -Format 'HHmmss')); New-Item -ItemType Directory -Force $fmDir | Out-Null
    $scr = [Windows.Forms.Screen]::PrimaryScreen.Bounds
    $fmArgs = "--demo furmark-gl --width $($scr.Width) --height $($scr.Height) --max-time $fmSec --log-gpu-data --log-gpu-data-filename `"$fmDir\gpu.csv`" --export-dir `"$fmDir`" --hw-polling-interval 1000"
    $proc = Start-Process $fmExe -ArgumentList $fmArgs -WorkingDirectory (Split-Path -Parent $fmExe) -PassThru
    Write-AppLog "FurMark: $fmExe $fmArgs pid $($proc.Id)"; Start-Sleep -Milliseconds 800; $ov = New-TmnOverlay
  }
  elseif ($edge) { $proc = Start-TmnGpuPage $edge $file -Full }
  elseif ($ff) { $proc = Start-TmnGpuPage $ff $file -Full }
  else { Start-Process $file }
  $temps = @(); $hsp = @(); $clk = @(); $load = @(); $has = [bool](Open-LHM); $stopHot = $false
  while (((Get-Date) - $tStart).TotalSeconds -lt $limit) {
    $t = $null
    if ($has) { $sn = Get-Sensors | Where-Object { $_.hwType -match 'Gpu' }
      $tAll = @($sn | Where-Object { $_.type -eq 'Temperature' }); $t = $tAll | Where-Object { $_.name -notmatch '(?i)hot ?spot|junction|memory|vram' } | Sort-Object value -Descending | Select-Object -First 1; if (-not $t) { $t = $tAll | Sort-Object value -Descending | Select-Object -First 1 }; if ($t) { $temps += [math]::Round($t.value) }
      $tHotspot = $tAll | Where-Object { $_.name -match '(?i)hot ?spot|junction' } | Sort-Object value -Descending | Select-Object -First 1; if ($tHotspot) { $hsp += [math]::Round($tHotspot.value) }
      $c = $sn | Where-Object { $_.type -eq 'Clock' -and $_.name -match 'Core' } | Sort-Object value -Descending | Select-Object -First 1; if ($c) { $clk += [math]::Round($c.value) }
      $l = $sn | Where-Object { $_.type -eq 'Load' -and $_.name -match 'Core|D3D 3D' } | Sort-Object value -Descending | Select-Object -First 1; if ($l) { $load += [math]::Round($l.value) } }
    if ($fmExe -and -not $t) { $ft = Get-TmnFurMarkTemp $fmDir (Split-Path -Parent $fmExe); if ($null -ne $ft) { $temps += $ft } }
    if ($temps.Count -and $temps[-1] -ge $hot) { $stopHot = $true; if ($fmExe) { if ($proc -and -not $proc.HasExited) { & taskkill.exe /PID $proc.Id /T /F | Out-Null } } else { Stop-TmnGpuPage $proc }; break }
    $status.Text = "Test card đồ hoạ {0}/{2} giây{1}" -f [int]((Get-Date) - $tStart).TotalSeconds, $(if ($temps.Count) { " · GPU $($temps[-1])°C" } else { '' }), $durTxt
    if ($ov -and -not $ov.IsDisposed) { try { $ov.Tag.Text = "LAPTOP PLUS TEST   ·   Test card đồ hoạ   ·   còn $([math]::Max(0, $fmSec - [int]((Get-Date) - $tStart).TotalSeconds)) giây$(if ($temps.Count) { "   ·   GPU $($temps[-1])°C" } else { '' })" } catch {} }
    if ($fmExe -and $proc -and $proc.HasExited -and ((Get-Date) - $tStart).TotalSeconds -gt 5) { break }
    if ($temps.Count -gt 1) { Chart 'Nhiệt độ card đồ hoạ khi test (°C, đỏ) và xung nhân GPU (MHz, xanh)' $temps '°C' $clk 'MHz' }
    if ($hl -and $ar.IsCompleted) { try { $ctx = $hl.EndGetContext($ar); $body = (New-Object IO.StreamReader($ctx.Request.InputStream)).ReadToEnd(); $ctx.Response.StatusCode = 204; $ctx.Response.Close(); $res = $body | ConvertFrom-Json } catch {}; break }
    for ($w = 0; $w -lt 10; $w++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
  }
  if ($hl) { try { $hl.Stop(); $hl.Close() } catch {} }
  if ($fmExe -and $proc -and -not $proc.HasExited) { try { [void]$proc.WaitForExit(4000) } catch {}; if (-not $proc.HasExited) { & taskkill.exe /PID $proc.Id /T /F | Out-Null } }
  if ($ov) { try { $ov.Close(); $ov.Dispose() } catch {} }
  # loi driver/phan cung trong luc test: TDR (4101), WHEA, card bao loi trong Device Manager
  $tdr = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; StartTime = $tStart } -ErrorAction SilentlyContinue | Where-Object { $_.Id -eq 4101 -or $_.ProviderName -match 'WHEA|nvlddmkm|amdkmdag|igfx|Display' -and $_.Level -le 2 })
  $tdrOld = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 4101; StartTime = (Get-Date).AddDays(-30) } -ErrorAction SilentlyContinue).Count
  $gerr = @(Get-CimInstance Win32_VideoController | Where-Object { $_.ConfigManagerErrorCode -ne 0 })
  $s = 'ok'; $n = @()
  if ($script:InPE) { $n += 'USB boot: driver card tạm, số liệu GPU chỉ để tham khảo, nên test lại trong Windows.' }
  if ($res -and $res.fps) { $n += "FPS trung bình $($res.avg), thấp nhất $($res.min), đầu $($res.first) → cuối $($res.last)."
    if ($res.first -gt 0) { $drop = 100 - [math]::Round($res.last * 100 / $res.first); if ($drop -ge 30) { $s = 'bad'; $n += "FPS tụt $drop% về cuối: card nóng tụt xung hoặc lỗi." } elseif ($drop -ge 15) { $s = 'warn'; $n += "FPS tụt $drop%." } } }
  elseif (-not $stopHot -and -not $fmExe) { $s = 'warn'; $n += 'Không nhận được kết quả FPS (trang test bị đóng sớm, treo hoặc máy chặn).' }
  if ($stopHot) { $s = 'bad'; $n += "Đã dừng sớm vì GPU chạm $hot°C."; if (-not $proc -or $ff) { $n += 'Nếu cửa sổ test còn mở, đóng tay.' } }
  if ($temps.Count) { $mx = ($temps | Measure-Object -Maximum).Maximum; $n += "Nhiệt GPU cao nhất $mx°C."; if ($hsp.Count) { $n += "Điểm nóng nhất trên chip $(($hsp | Measure-Object -Maximum).Maximum)°C (chỉ tham khảo, không dùng để chấm)." }; if ($mx -ge 92) { $s = 'bad' } elseif ($mx -ge 85 -and $s -eq 'ok') { $s = 'warn' } }
  if ($clk.Count -gt 6) { $k = [int]($clk.Count / 4); $c0 = ($clk | Select-Object -First $k | Measure-Object -Average).Average; $c1 = ($clk | Select-Object -Last $k | Measure-Object -Average).Average; if ($c0 -gt 0) { $keep = [math]::Round($c1 * 100 / $c0); $n += "Giữ xung $keep%."; if ($keep -lt 75 -and $s -eq 'ok') { $s = 'warn' } } }
  if ($tdr.Count) { $s = 'bad'; $n += "Driver/card báo lỗi $($tdr.Count) lần trong lúc test (treo driver hoặc lỗi phần cứng)." }
  if ($tdrOld -gt 0) { $n += "30 ngày qua Windows ghi $tdrOld lần driver đồ hoạ bị treo."; if ($tdrOld -ge 3 -and $s -eq 'ok') { $s = 'warn' } }
  if ($gerr.Count) { $s = 'bad'; $n += "Card báo lỗi trong Device Manager: $(($gerr | ForEach-Object { $_.Name }) -join ', ')." }
  if (-not $temps.Count) { $n += 'Card không báo nhiệt độ (thường gặp với card onboard).' }
  $v = switch ($s) { 'ok' { 'Card khoẻ' } 'warn' { 'Cần lưu ý' } default { 'Có dấu hiệu lỗi' } }
  # 04/12: khong doc duoc nhiet thi khong cham khoe (loi ro rang 'bad' van giu)
  $chuaDo = (-not $temps.Count -and $s -ne 'bad'); if ($chuaDo) { $v = 'Chưa đo được nhiệt, chưa kết luận card' }
  $note = "$v. $($n -join ' ') Vẫn nên nhìn màn hình: có sọc, chấm lạ, chớp là lỗi VRAM."
  $script:Note['gpu'] = $note; Set-Test 'gpu' $(if ($s -eq 'bad') { 'bad' } elseif ($chuaDo) { 'info' } else { 'ok' }) $note; $status.Text = $note
  if ($s -eq 'warn' -and -not $chuaDo) { $script:TRes['gpu'].s = 'ok' }
  if ($fmExe) { try { Show-TmnFurMarkResult @{ Verdict = $(if ($chuaDo) { 'ChuaDo' } elseif ($s -eq 'bad') { 'Loi' } elseif ($s -eq 'warn') { 'Luu y' } else { 'Dat' }); Lines = @("$v.") + $n + @("Đã chạy FurMark $([int]((Get-Date) - $tStart).TotalSeconds) giây (dự định $fmSec giây).") } } catch { Write-AppLog "ket qua furmark: $($_.Exception.Message)" } }
}
Add-TestRow (T 'gpu') $runGpu 'Chạy nặng, tự chấm sức khoẻ card theo nhiệt, xung, lỗi driver. Trong Windows có USB TMN: chạy FurMark 2 thật (chọn 1/3/5 phút, dừng ở 95°C); không có thì test tự viết 90 giây, dừng ở 97°C.'

# --- pin: ghi bieu do xa/sac
$script:BatLog = $null
$runBat = {
  if ($script:BatLog) { $script:BatLog.Stop(); $script:BatLog = $null; Refresh-Battery; $bm = $script:BatMeas; $b0 = @($script:Data.bat) | Select-Object -First 1; if ($bm -and $bm.w -gt 0.5 -and $b0 -and $b0.full) { Set-Test 'batlog' 'ok' ("xả $([math]::Round($bm.w,1)) W · ước ~$([math]::Round($b0.full / ($bm.w * 1000), 1)) giờ khi sạc đầy") } else { Set-Test 'batlog' 'na' 'đo quá ngắn hoặc đang cắm sạc' }; $status.Text = 'Đã dừng đo pin.'; return }
  $full = (Get-CimInstance -Namespace root\wmi BatteryFullChargedCapacity -ErrorAction SilentlyContinue | Select-Object -First 1).FullChargedCapacity
  if (-not (Get-CimInstance -Namespace root\wmi BatteryStatus -ErrorAction SilentlyContinue)) { Msg 'Không đọc được pin.'; return }
  Msg "Rút sạc để đo pin xả thật (cắm sạc để đo sạc). App ghi mỗi 5 giây. Bấm 'Chạy test' lần nữa để dừng.`nNên mở video hoặc web như dùng bình thường, đo ít nhất 10 phút."
  $script:BatPct = @(); $script:BatW = @(); $script:BatT0 = Get-Date; $script:BatDisW = $null
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 5000
  $tm.Add_Tick({
    $b = Get-CimInstance -Namespace root\wmi BatteryStatus | Select-Object -First 1
    $fullc = (Get-CimInstance -Namespace root\wmi BatteryFullChargedCapacity | Select-Object -First 1).FullChargedCapacity
    $pct = if ($fullc) { [math]::Round($b.RemainingCapacity * 100 / $fullc, 1) } else { 0 }
    $wv = if ($b.PowerOnline) { $b.ChargeRate / 1000 } else { $b.DischargeRate / 1000 }
    $script:BatPct += $pct; $script:BatW += [math]::Round($wv, 1)
    $min = [math]::Round(((Get-Date) - $script:BatT0).TotalMinutes, 1)
    $est = if (-not $b.PowerOnline -and $b.DischargeRate -gt 0) { $hrs = $b.RemainingCapacity / $b.DischargeRate; " · ước còn {0} giờ {1} phút" -f [math]::Floor($hrs), [math]::Round(($hrs % 1) * 60) } else { '' }
    $mode = if ($b.PowerOnline) { 'đang sạc' } else { 'đang xả' }
    Chart "Pin $pct% (đỏ) · công suất $([math]::Round($wv,1)) W $mode (xanh) · $min phút$est" $script:BatPct '%' $script:BatW 'W'
    $script:Note['batlog'] = "Đo $min phút: pin $($script:BatPct[0])% → $pct%, công suất $([math]::Round($wv,1)) W ($mode)$est."
    if (-not $b.PowerOnline -and $b.DischargeRate -gt 0) {
      if (-not $script:BatDisW) { $script:BatDisW = New-Object Collections.ArrayList; $script:BatDisT0 = Get-Date }
      [void]$script:BatDisW.Add($b.DischargeRate / 1000)
      if ($script:BatDisW.Count -ge 3) {
        $avg = ($script:BatDisW | Measure-Object -Average).Average
        $script:BatMeas = @{ w = $avg; min = ((Get-Date) - $script:BatDisT0).TotalMinutes; rem = $b.RemainingCapacity; src = 'batlog' }
        if ($script:BatDisW.Count % 12 -eq 0) { Refresh-Battery } } }
  })
  $tm.Start(); $script:BatLog = $tm; $status.Text = 'Đang đo pin, bấm Chạy test lần nữa để dừng.'
}
Add-TestRow (T 'batlog') $runBat 'Giống BatteryMon: biểu đồ % pin và công suất xả/sạc theo thời gian, ước thời lượng thật. Chạy lại để dừng.'

# ---------------------------------------------------------------- bai test chuyen sau them (2.3.0)
Add-Type -TypeDefinition @'
using System; using System.Collections.Generic; using System.Threading; using System.Diagnostics;
using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public class LPDiskW {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern SafeFileHandle CreateFileW(string n, uint a, uint s, IntPtr sa, uint d, uint f, IntPtr t);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool WriteFile(SafeFileHandle h, IntPtr buf, uint n, out uint w, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool ReadFile(SafeFileHandle h, IntPtr buf, uint n, out uint r, IntPtr ov);
  [DllImport("kernel32.dll", SetLastError=true)] static extern bool SetFilePointerEx(SafeFileHandle h, long dist, out long np, uint m);
  [DllImport("kernel32.dll")] static extern IntPtr VirtualAlloc(IntPtr a, UIntPtr size, uint type, uint prot);
  [DllImport("kernel32.dll")] static extern bool VirtualFree(IntPtr a, UIntPtr size, uint type);
  public volatile int Progress; public volatile bool Done; public volatile bool Cancel; public string Error = "";
  public double WriteMBs, ReadMBs, Rand4kMBs, Rand4kIops; public string Path; public long Size;
  public List<double> WSp = new List<double>(); public List<double> RSp = new List<double>();
  public void Start(string path, long size) { Path = path; Size = size - size % (4L << 20); var t = new Thread(Run); t.IsBackground = true; t.Start(); }
  void Run() {
    const uint BLK = 4u << 20; IntPtr buf = IntPtr.Zero; long blocks = Size / BLK; long np;
    try {
      buf = VirtualAlloc(IntPtr.Zero, (UIntPtr)BLK, 0x3000, 0x04);
      byte[] tmp = new byte[BLK]; new Random(7).NextBytes(tmp); Marshal.Copy(tmp, 0, buf, (int)BLK);
      // ghi: file tam moi, khong qua bo dem Windows (NO_BUFFERING | WRITE_THROUGH)
      using (var h = CreateFileW(Path, 0x40000000, 0, IntPtr.Zero, 2, 0x20000000u | 0x80000000u, IntPtr.Zero)) {
        if (h.IsInvalid) { Error = "Không tạo được file tạm (mã " + Marshal.GetLastWin32Error() + ")"; return; }
        var sw = Stopwatch.StartNew();
        for (long i = 0; i < blocks && !Cancel; i++) {
          double t0 = sw.Elapsed.TotalSeconds; uint w;
          if (!WriteFile(h, buf, BLK, out w, IntPtr.Zero)) { Error = "Lỗi ghi (mã " + Marshal.GetLastWin32Error() + ")"; return; }
          double dt = sw.Elapsed.TotalSeconds - t0; lock (WSp) WSp.Add(dt > 0 ? 4.0 / dt : 0); Progress = (int)(i * 45 / blocks);
        }
        WriteMBs = WSp.Count * 4.0 / Math.Max(0.001, sw.Elapsed.TotalSeconds);
      }
      if (Cancel) return;
      using (var h = CreateFileW(Path, 0x80000000, 1, IntPtr.Zero, 3, 0x20000000u, IntPtr.Zero)) {
        if (h.IsInvalid) { Error = "Không mở lại được file tạm (mã " + Marshal.GetLastWin32Error() + ")"; return; }
        var sw = Stopwatch.StartNew();
        for (long i = 0; i < blocks && !Cancel; i++) {
          double t0 = sw.Elapsed.TotalSeconds; uint r;
          if (!ReadFile(h, buf, BLK, out r, IntPtr.Zero)) { Error = "Lỗi đọc (mã " + Marshal.GetLastWin32Error() + ")"; return; }
          double dt = sw.Elapsed.TotalSeconds - t0; lock (RSp) RSp.Add(dt > 0 ? 4.0 / dt : 0); Progress = 45 + (int)(i * 40 / blocks);
        }
        ReadMBs = RSp.Count * 4.0 / Math.Max(0.001, sw.Elapsed.TotalSeconds);
        // doc ngau nhien 4K trong 5 giay
        var rnd = new Random(11); long pages = Size / 4096; long n = 0; var s2 = Stopwatch.StartNew();
        while (s2.ElapsedMilliseconds < 5000 && !Cancel) {
          long off = ((long)(rnd.NextDouble() * (pages - 1))) * 4096; uint r;
          if (!SetFilePointerEx(h, off, out np, 0) || !ReadFile(h, buf, 4096, out r, IntPtr.Zero)) { Error = "Lỗi đọc ngẫu nhiên (mã " + Marshal.GetLastWin32Error() + ")"; return; }
          n++; Progress = 85 + (int)(s2.ElapsedMilliseconds * 15 / 5000);
        }
        Rand4kIops = n / Math.Max(0.001, s2.Elapsed.TotalSeconds); Rand4kMBs = Rand4kIops * 4096 / 1048576.0;
      }
    } catch (Exception e) { Error = e.Message; }
    finally { if (buf != IntPtr.Zero) VirtualFree(buf, UIntPtr.Zero, 0x8000); try { System.IO.File.Delete(Path); } catch { } Progress = 100; Done = true; }
  }
}
public class LPBench {
  public volatile int Progress; public volatile bool Done; public volatile bool Cancel; public double Single, Multi; public static ulong Sink;
  static long Work(int ms, int seed) {
    ulong x = 88172645463325252UL + (ulong)seed; long n = 0; var sw = Stopwatch.StartNew();
    while (sw.ElapsedMilliseconds < ms) { for (int k = 0; k < 200000; k++) { x ^= x << 13; x ^= x >> 7; x ^= x << 17; x *= 0x2545F4914F6CDD1DUL; } n++; }
    Sink += x; return n;
  }
  public void Start(int threads, int ms) {
    var t = new Thread(() => {
      try {
        Single = Work(ms, 1) * 1000.0 / ms; Progress = 40;
        long[] c = new long[threads]; var ts = new Thread[threads];
        for (int i = 0; i < threads; i++) { int k = i; ts[i] = new Thread(() => { c[k] = Work(ms, k + 3); }); ts[i].IsBackground = true; ts[i].Start(); }
        foreach (var th in ts) th.Join();
        long sum = 0; foreach (var v in c) sum += v; Multi = sum * 1000.0 / ms; Progress = 100;
      } finally { Done = true; }
    });
    t.IsBackground = true; t.Start();
  }
}
'@

function Ask-Ok($txt) { if ($script:Batch) { return $true }; return ([TmnBox]::Show($txt, $AppName, 'OKCancel', 'Information') -eq 'OK') }
function Msg2($txt) { if (-not $script:Batch) { Msg $txt } }
$script:VN = [Globalization.CultureInfo]::GetCultureInfo('vi-VN')

# --- lich su loi may (doc nhat ky Windows, chi doc)
$runEvents = {
  $status.Text = 'Đang đọc nhật ký Windows 90 ngày gần nhất...'; $form.Refresh()
  $since = (Get-Date).AddDays(-90)
  $q = { param($h) try { @(Get-WinEvent -FilterHashtable $h -ErrorAction Stop) } catch { @() } }
  $bsod = & $q @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WER-SystemErrorReporting'; Id = 1001; StartTime = $since }
  $kp = & $q @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-Kernel-Power'; Id = 41; StartTime = $since }
  $whea = & $q @{ LogName = 'System'; ProviderName = 'Microsoft-Windows-WHEA-Logger'; StartTime = $since }
  # chi dem canh bao/loi that (Level 1-3), bo thong bao "o khoe"; bo o USB, the nho, o roi da rut
  $intDisks = @(); try { $intDisks = @(Get-Disk -ErrorAction Stop | Where-Object { "$($_.BusType)" -notin 'USB', 'SD', 'MMC' } | ForEach-Object { [int]$_.Number }) } catch {}
  $remLetters = @(); try { $remLetters = @(Get-Volume -ErrorAction Stop | Where-Object { $_.DriveLetter -and "$($_.DriveType)" -eq 'Removable' } | ForEach-Object { "$($_.DriveLetter)" }) } catch {}
  $dsk = @(& $q @{ LogName = 'System'; ProviderName = 'disk'; Id = @(7, 51, 153); Level = @(1, 2, 3); StartTime = $since } | Where-Object { if ($_.Message -match 'Harddisk(\d+)') { $intDisks -contains [int]$matches[1] } else { $true } })
  $ntfs = @(& $q @{ LogName = 'System'; ProviderName = @('Microsoft-Windows-Ntfs', 'Ntfs'); Id = @(55, 98); Level = @(1, 2, 3); StartTime = $since } | Where-Object { $_.Message -notmatch 'is healthy|khỏe|khoẻ' -and -not ($_.Message -match '\b([A-Z]):' -and $remLetters -contains $matches[1]) })
  $stor = & $q @{ LogName = 'System'; ProviderName = @('stornvme', 'storahci', 'iaStorAC', 'iaStorA', 'iaStorVD'); Id = @(129, 11); StartTime = $since }
  $bb = @($dsk | Where-Object { $_.Id -eq 7 }).Count
  $tdr = & $q @{ LogName = 'System'; ProviderName = 'Display'; Id = 4101; StartTime = $since }
  $wFatal = @($whea | Where-Object { $_.Id -in 1, 18, 20, 46 }).Count; $wCorr = $whea.Count - $wFatal
  $codes = @($bsod | ForEach-Object { if ($_.Message -match '0x[0-9a-fA-F]{8}') { $matches[0].ToLower() } } | Group-Object | Sort-Object Count -Descending | ForEach-Object { "$($_.Name) ×$($_.Count)" })
  $dumps = 0; try { $dumps = @([IO.Directory]::GetFiles("$env:SystemRoot\Minidump", '*.dmp')).Count } catch { $dumps = $null }
  $bsvN = $null; $bsvTxt = ''; $bsvExe = Tool3-Exe 'bsv'
  if ($bsvExe) { $md = "$env:SystemRoot\Minidump"; if ($script:InPE) { $md = @(Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Name -ne 'X' -and (Test-Path "$($_.Root)Windows\Minidump") } | ForEach-Object { "$($_.Root)Windows\Minidump" }) | Select-Object -First 1 }
    if ($md -and (Test-Path $md)) { $o = Join-Path $env:TEMP 'tmn-bsv.txt'; Remove-Item $o -ErrorAction SilentlyContinue
      $pr = Start-Process $bsvExe -ArgumentList "/MiniDumpFolder `"$md`" /stab `"$o`"" -WindowStyle Hidden -PassThru; if (-not $pr.WaitForExit(60000)) { try { $pr.Kill() } catch {} }
      if (Test-Path $o) { $bl = @(Get-Content $o | Where-Object { $_.Trim() } | ForEach-Object { , ($_ -split "`t") }); $bsvN = $bl.Count
        $top = @($bl | ForEach-Object { "$($_[2])$(if ($_[8]) { ' / ' + $_[8] })" } | Group-Object | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name) ×$($_.Count)" })
        $last = @($bl | ForEach-Object { $_[1] } | Sort-Object -Descending) | Select-Object -First 1
        $bsvTxt = "BlueScreenView $(Tool3-Ver $bsvExe): $bsvN file màn xanh$(if ($bsvN) { ' · gần nhất ' + $last + ' · ' + ($top -join ', ') })" } } }
  $osDays = $null; try { $osDays = [int]((Get-Date) - (Get-CimInstance Win32_OperatingSystem).InstallDate).TotalDays } catch {}
  $oldest = $null; try { $oldest = (Get-WinEvent -LogName System -MaxEvents 1 -Oldest -ErrorAction Stop).TimeCreated } catch {}
  $histDays = if ($oldest) { [int]((Get-Date) - $oldest).TotalDays } else { $null }
  $diskErr = $dsk.Count + $ntfs.Count + $stor.Count
  $s = 'ok'; $why = @()
  if ($wFatal -gt 0) { $s = 'bad'; $why += "$wFatal lỗi phần cứng nghiêm trọng (WHEA)" }
  if ($bsod.Count -ge 3) { $s = 'bad'; $why += "$($bsod.Count) lần màn xanh" } elseif ($bsod.Count) { if ($s -eq 'ok') { $s = 'warn' }; $why += "$($bsod.Count) lần màn xanh" }
  if ($bb -ge 3 -or $diskErr -ge 30) { $s = 'bad'; $why += "$diskErr lỗi ổ cứng" } elseif ($diskErr) { if ($s -eq 'ok') { $s = 'warn' }; $why += "$diskErr lỗi ổ cứng" }
  if ($kp.Count -ge 3) { if ($s -eq 'ok') { $s = 'warn' }; $why += "$($kp.Count) lần sập nguồn đột ngột" }
  if ($wCorr -ge 10) { if ($s -eq 'ok') { $s = 'warn' }; $why += "$wCorr lỗi phần cứng tự sửa được (WHEA)" }
  if ($tdr.Count -ge 3) { if ($s -eq 'ok') { $s = 'warn' }; $why += "card đồ hoạ treo $($tdr.Count) lần" }
  $short = ($histDays -ne $null -and $histDays -lt 30) -or ($osDays -ne $null -and $osDays -lt 30)
  if ($bsvN -gt 0) { if ($bsvN -ge 3) { $s = 'bad' } elseif ($s -eq 'ok') { $s = 'warn' }; $why += "$bsvN file màn xanh (BlueScreenView)" }
  $script:TSrc['events'] = $(if ($null -ne $bsvN) { "TMN (nhật ký Windows) + $(($bsvTxt -split ':')[0])" } else { 'TMN (nhật ký Windows)' })
  $verdict = if ($s -eq 'bad') { 'Máy có bệnh ngầm, kiểm tra kỹ trước khi mua/bán.' } elseif ($s -eq 'warn') { 'Có vài lỗi, nên test nặng thêm để xem có lặp lại không.' } else { 'Không thấy lỗi đáng ngại.' }
  if ($short) { $verdict += " Lưu ý: nhật ký chỉ có $([math]::Min([int]$(if ($histDays -ne $null) { $histDays } else { 999 }), [int]$(if ($osDays -ne $null) { $osDays } else { 999 }))) ngày (Win mới cài hoặc đã xoá nhật ký), nên kết quả ít giá trị." }
  $note = "90 ngày: màn xanh $($bsod.Count) · sập nguồn $($kp.Count) · WHEA $wFatal nặng/$wCorr nhẹ · lỗi ổ $diskErr · card treo $($tdr.Count).$(if ($bsvTxt) { ' ' + $bsvTxt + '.' }) $verdict"
  $det = "LỊCH SỬ LỖI MÁY (90 ngày gần nhất)`n`nMàn xanh (BSOD): $($bsod.Count)$(if ($codes.Count) { '  · mã: ' + ($codes -join ', ') })`nFile dump màn xanh còn lưu: $(if ($null -eq $dumps) { 'cần quyền quản trị để đếm' } else { $dumps })`nSập nguồn đột ngột (Kernel-Power 41): $($kp.Count)  (gồm cả lần giữ nút nguồn tắt máy)`nLỗi phần cứng WHEA: $wFatal nghiêm trọng, $wCorr tự sửa được`nLỗi ổ cứng trong máy (disk, NTFS, reset bộ điều khiển): $diskErr$(if ($bb) { ' · có ' + $bb + ' lần báo khối hỏng (bad block)' })  (đã bỏ USB, thẻ nhớ và thông báo ổ khoẻ)`nCard đồ hoạ treo rồi tự khởi động lại (TDR): $($tdr.Count)$(if ($bsvTxt) { "`n$bsvTxt" })`n`nNhật ký có từ: $(if ($oldest) { $oldest.ToString('dd/MM/yyyy') } else { 'không rõ' })$(if ($osDays -ne $null) { ' · Windows cài cách đây ' + $osDays + ' ngày' })`n`n$verdict"
  $script:Note['events'] = $note; Set-Test 'events' $s $note; $status.Text = $note
  Msg2 $det
}
Add-TestRow (T 'events') $runEvents 'Đọc nhật ký Windows 90 ngày: màn xanh, sập nguồn, lỗi phần cứng WHEA, lỗi ổ, card treo. Chỉ đọc, chạy vài giây.'

# --- toc do ghi + doc that (file tam, xoa ngay)
$runDiskW = {
  $drv = "$env:SystemDrive".TrimEnd(':'); $pedir = $null
  if ($script:InPE) { # USB boot: o X: la o RAM -> do tren phan vung NTFS lon nhat cua o trong may (ghi file tam roi xoa ngay)
    $pv = Get-Volume | Where-Object { $_.DriveLetter -and $_.DriveLetter -ne 'X' -and $_.DriveType -eq 'Fixed' -and $_.FileSystem -eq 'NTFS' } | Sort-Object SizeRemaining -Descending | Select-Object -First 1
    if (-not $pv) { Msg2 'USB boot: không thấy phân vùng NTFS nào trên ổ trong máy để đo.'; Set-Test 'diskw' 'na' 'USB boot: không có phân vùng NTFS.'; return }
    $drv = "$($pv.DriveLetter)"; $pedir = "$($drv):\" }
  $free = (Get-PSDrive $drv).Free
  $gb = if ($free -gt 30GB) { 2 } elseif ($free -gt 8GB) { 1 } else { 0 }
  if (-not $gb) { Msg2 "Ổ $($drv): còn dưới 8 GB trống, không đủ chỗ cho file tạm."; Set-Test 'diskw' 'na' 'Ổ hệ thống gần đầy, bỏ qua.'; return }
  $status.Text = "Đo tốc độ ổ $($drv): ghi file tạm $gb GB rồi xoá ngay · Esc để dừng"   # khong hoi: khong dung du lieu khach
  $tdir = $env:TEMP; if ($pedir) { $tdir = $pedir } elseif (-not $tdir -or -not (Test-Path $tdir)) { $tdir = $script:LogDir }
  $f = Join-Path $tdir ("tmn-test-{0}.tmp" -f (Get-Random))
  $script:EscHit = $false
  $dsExe = $null; if ($script:HasTT) { $dt = TT-Get 'diskspd'; if ($dt -and (TT-State $dt) -eq 'ok') { $dsExe = Join-Path $script:TTTmn $dt.exe } }
  if ($dsExe) {
    $j = [pscustomobject]@{ WriteMBs = 0; ReadMBs = 0; Rand4kMBs = 0; Rand4kIops = 0; WSp = (New-Object Collections.ArrayList); Error = $null; Cancel = $false }
    Chart "Tốc độ ổ $($drv) theo DiskSpd: ghi, đọc tuần tự 1M Q8T1, đọc ngẫu nhiên 4K Q32T1" @() 'MB/s' @() 'MB/s'
    $runs = @(@('ghi tuần tự', "-c$($gb)G -b1M -d8 -o8 -t1 -W1 -Sh -w100 -Zr"), @('đọc tuần tự', '-b1M -d8 -o8 -t1 -W1 -Sh -w0'), @('đọc ngẫu nhiên 4K', '-b4K -d8 -o32 -t1 -r -W1 -Sh -w0')); $res = @()
    foreach ($ru in $runs) { if ($script:EscHit) { $j.Cancel = $true; break }
      $o = Join-Path $env:TEMP 'tmn-diskspd.txt'; Remove-Item $o -ErrorAction SilentlyContinue
      $pr = Start-Process $dsExe -ArgumentList "$($ru[1]) `"$f`"" -RedirectStandardOutput $o -WindowStyle Hidden -PassThru
      while (-not $pr.HasExited) { $status.Text = "DiskSpd: đang đo $($ru[0]) · Esc để dừng"; if ($script:EscHit) { try { $pr.Kill() } catch {}; $j.Cancel = $true }; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 }
      $tl = @(Get-Content $o -ErrorAction SilentlyContinue | Where-Object { $_ -match '^\s*total:' }) | Select-Object -First 1
      if (-not $tl) { if (-not $j.Cancel) { $j.Error = "DiskSpd không trả kết quả ($($ru[0]))" }; break }
      $cols = $tl.Split('|'); $res += ,@(([double]$cols[2].Trim() * 1.048576), [double]$cols[3].Trim()) }
    if ($j.Cancel -and $res.Count -lt 3) { $j.Error = 'đã dừng giữa chừng' }
    if (-not $j.Error -and $res.Count -eq 3) { $j.WriteMBs = $res[0][0]; $j.ReadMBs = $res[1][0]; $j.Rand4kMBs = $res[2][0]; $j.Rand4kIops = $res[2][1]; $script:TSrc['diskw'] = "DiskSpd $($dt.ver) (Microsoft)"
      Chart "Tốc độ ổ $($drv) theo DiskSpd $($dt.ver) (Microsoft): ghi (đỏ), đọc (xanh), MB/s" @(0, $j.WriteMBs, $j.WriteMBs) 'MB/s ghi' @(0, $j.ReadMBs, $j.ReadMBs) 'MB/s đọc' }
  } else {
  $j = New-Object LPDiskW; $j.Start($f, [long]$gb * 1GB); $script:TSrc['diskw'] = 'TMN'
  Chart "Tốc độ ổ $($drv): ghi (đỏ), đọc (xanh), MB/s" @() 'MB/s' @() 'MB/s'
  while (-not $j.Done) { $status.Text = "Đang đo tốc độ ổ $($j.Progress)% · Esc để dừng"; if ($script:EscHit) { $j.Cancel = $true }; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200
    $w = $null; $r = $null; [Threading.Monitor]::Enter($j.WSp); try { $w = $j.WSp.ToArray() } finally { [Threading.Monitor]::Exit($j.WSp) }; [Threading.Monitor]::Enter($j.RSp); try { $r = $j.RSp.ToArray() } finally { [Threading.Monitor]::Exit($j.RSp) }
    if ($w.Count -gt 1) { Chart $chartTitle.Text $w 'MB/s ghi' $r 'MB/s đọc' } }
  }
  if (Test-Path $f) { Remove-Item $f -Force -ErrorAction SilentlyContinue }
  if ($j.Error) { Msg2 "Không đo được: $($j.Error)"; Set-Test 'diskw' 'na' "Không đo được: $($j.Error)"; return }
  # chuan theo loai o
  $pd = $null; try { $num = (Get-Partition -DriveLetter $drv -ErrorAction Stop).DiskNumber; $pd = Get-PhysicalDisk | Where-Object { "$($_.DeviceId)" -eq "$num" } | Select-Object -First 1 } catch {}
  $bus = "$($pd.BusType)"; $media = "$($pd.MediaType)"
  $kind = if ($bus -eq 'NVMe') { 'NVMe' } elseif ($media -eq 'HDD') { 'HDD' } else { 'SSD SATA' }
  $exp = @{ 'NVMe' = @(1000, 400, 25); 'SSD SATA' = @(350, 200, 15); 'HDD' = @(60, 50, 0.3) }[$kind]
  $wr = [math]::Round($j.WriteMBs); $rd = [math]::Round($j.ReadMBs); $r4 = [math]::Round($j.Rand4kMBs, 1); $io = [math]::Round($j.Rand4kIops)
  $s = 'ok'; $txt = "Đúng tầm ổ $kind."
  if ($rd -lt $exp[0] * 0.5 -or $wr -lt $exp[1] * 0.4) { $s = 'warn'; $txt = "Chậm hơn chuẩn ổ $kind (đọc ≥$($exp[0]), ghi ≥$($exp[1]) MB/s): ổ yếu, ổ quá đầy, cắm sai khe/chuẩn, hoặc đang chạy chế độ tiết kiệm pin." }
  if ($kind -ne 'HDD' -and $r4 -lt $exp[2] * 0.3) { $s = 'warn'; $txt += ' Đọc ngẫu nhiên 4K rất chậm, máy sẽ ì khi mở ứng dụng.' }
  $wSpd = @($j.WSp | ForEach-Object { $_ }); $minW = if ($wSpd.Count) { [math]::Round(($wSpd | Measure-Object -Minimum).Minimum) } else { 0 }
  if ($kind -ne 'HDD' -and $wr -gt 0 -and $minW -lt $wr * 0.25) { $txt += " Tốc độ ghi có lúc tụt còn $(([double]$minW).ToString('N0', $script:VN)) MB/s (hết bộ đệm, thường gặp ở ổ QLC giá rẻ)." }
  $wrT = ([double]$wr).ToString('N0', $script:VN); $rdT = ([double]$rd).ToString('N0', $script:VN); $ioT = ([double]$io).ToString('N0', $script:VN)
  $note = "$(if ($script:TSrc['diskw'] -and $script:TSrc['diskw'] -ne 'TMN') { "Theo $($script:TSrc['diskw']): " })Ổ $($drv): $kind · ghi $wrT MB/s · đọc $rdT MB/s · 4K ngẫu nhiên $($r4.ToString($script:VN)) MB/s ($ioT IOPS). $txt"; if ($j.Cancel) { $note = "(dừng giữa chừng) $note" }
  $script:Note['diskw'] = $note; Set-Test 'diskw' $s $note; $status.Text = "Ổ $($drv): ghi $wrT · đọc $rdT MB/s · $(if ($s -eq 'ok') { 'Đạt' } else { 'Lưu ý' }) (chi tiết ở dòng của bài)"
}
Add-TestRow (T 'diskw') $runDiskW 'Ghi file tạm 1–2 GB rồi đọc lại, đo MB/s và đọc ngẫu nhiên 4K, so với chuẩn NVMe / SSD / HDD. Xoá file ngay sau khi đo.'

# --- o tu kiem SMART (short self-test)
$runSmartSt = {
  if (-not (Test-Path $Smart)) { Msg2 'Thiếu smartctl.exe trong thư mục lib.'; return }
  if (-not (Is-Admin)) { Msg2 'Bài này cần quyền quản trị: đóng app, mở lại bằng TestMayNhanh.bat.'; return }
  $devs = @(); try { $devs = @((& $Smart --scan-open -j 2>$null | Out-String | ConvertFrom-Json).devices) } catch {}
  if (-not $devs.Count) { Msg2 'Không thấy ổ nào hỗ trợ SMART.'; Set-Test 'smartst' 'na' 'Không thấy ổ hỗ trợ SMART.'; return }
  $status.Text = 'Ổ đang tự kiểm (short self-test), 1–3 phút, không ghi dữ liệu.'
  $st = @{}
  foreach ($d in $devs) { $o = (& $Smart -t short $d.name 2>&1 | Out-String); $st[$d.name] = if ($o -match 'not supported|Not supported|failed|FAILED|Error') { 'skip' } else { 'run' } }
  $t0 = Get-Date
  while (((Get-Date) - $t0).TotalSeconds -lt 360) {
    $left = 0
    foreach ($d in $devs) { if ($st[$d.name] -ne 'run') { continue }
      $j = $null; try { $j = & $Smart -c -j $d.name 2>$null | Out-String | ConvertFrom-Json } catch {}
      $busy = $false
      if ($j.nvme_self_test_log) { $busy = [int]$j.nvme_self_test_log.current_self_test_operation.value -ne 0 }
      elseif ($j.ata_smart_data) { $busy = ([int]$j.ata_smart_data.self_test.status.value -band 0xF0) -eq 0xF0 }
      if (-not $busy -and ((Get-Date) - $t0).TotalSeconds -gt 8) { $st[$d.name] = 'done' } else { $left++ } }
    if (-not $left) { break }
    $status.Text = "Ổ đang tự kiểm... $([int]((Get-Date) - $t0).TotalSeconds) giây"
    for ($w = 0; $w -lt 20; $w++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
  }
  $res = @(); $bad = 0
  foreach ($d in $devs) {
    $j = $null; try { $j = & $Smart -a -j $d.name 2>$null | Out-String | ConvertFrom-Json } catch {}
    $nm = "$($j.model_name)".Trim(); if (-not $nm) { $nm = $d.name }
    if ($st[$d.name] -eq 'skip') { $res += "$($nm): ổ hoặc driver không cho tự kiểm"; continue }
    $r = $null; $ok = $null
    if ($j.nvme_self_test_log.table) { $e = @($j.nvme_self_test_log.table)[0]; $ok = ([int]$e.self_test_result.value -eq 0); $r = "$($e.self_test_result.string)" }
    elseif ($j.ata_smart_self_test_log.standard.table) { $e = @($j.ata_smart_self_test_log.standard.table)[0]; $ok = [bool]$e.status.passed; $r = "$($e.status.string)" }
    if ($ok -eq $false) { $bad++; $res += "$($nm): HỎNG ($r)" } elseif ($ok) { $res += "$($nm): đạt" } elseif ($st[$d.name] -eq 'run') { $res += "$($nm): chưa xong sau 6 phút" } else { $res += "$($nm): không đọc được kết quả" }
  }
  $note = ($res -join ' · ') + $(if ($bad) { '. Ổ tự kiểm báo lỗi: nên thay ổ.' } else { '' })
  $script:Note['smartst'] = $note; Set-Test 'smartst' $(if ($bad) { 'bad' } else { 'ok' }) $note; $status.Text = $note
}
Add-TestRow (T 'smartst') $runSmartSt 'Ra lệnh cho ổ tự kiểm tra bên trong (SMART short self-test, 1–3 phút), đọc kết quả. Cần quyền quản trị.'

# --- diem hieu nang CPU
$runBench = {
  $n = [Environment]::ProcessorCount; $cores = $n; try { $cores = [int](@(Get-CimInstance Win32_Processor) | Measure-Object NumberOfCores -Sum).Sum } catch {}
  $status.Text = "Đo điểm CPU: 6 giây 1 nhân, rồi 6 giây $n luồng."
  $ac = $null; try { $ac = [bool](Get-CimInstance -Namespace root\wmi -ClassName BatteryStatus -ErrorAction Stop | Select-Object -First 1).PowerOnline } catch {}
  $b = New-Object LPBench; $b.Start($n, 6000); $t0 = Get-Date
  while (-not $b.Done) { $status.Text = "Đang đo điểm CPU... $([int]((Get-Date) - $t0).TotalSeconds)/12 giây"; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 }
  $s1 = [math]::Round($b.Single); $sm = [math]::Round($b.Multi); $x = if ($s1) { [math]::Round($sm / $s1, 1) } else { 0 }
  $s = 'ok'; $txt = 'Đa nhân chạy đủ sức.'
  if ($cores -gt 1 -and $x -lt $cores * 0.6) { $s = 'warn'; $txt = "Đa nhân chỉ gấp $($x.ToString($script:VN)) lần đơn nhân trong khi máy có $cores nhân: có thể tụt xung vì nóng, sạc yếu hoặc đang để chế độ tiết kiệm pin." }
  if ($ac -eq $false) { $txt += ' Đang chạy pin nên điểm có thể thấp hơn khi cắm sạc.' }
  $note = "Điểm đơn nhân $($s1.ToString('N0', $script:VN)) · đa nhân $($sm.ToString('N0', $script:VN)) (gấp $($x.ToString($script:VN)) lần, $cores nhân/$n luồng). $txt Dùng để so giữa các máy cùng chạy app này."
  Chart 'Điểm CPU: đơn nhân (đỏ), đa nhân (xanh)' @(0, $s1, $s1) 'điểm' @(0, $sm, $sm) 'điểm'
  $script:Note['cpubench'] = $note; Set-Test 'cpubench' $s $note; $status.Text = "Điểm CPU: đơn $($s1.ToString('N0', $script:VN)) · đa $($sm.ToString('N0', $script:VN)) · $(if ($s -eq 'ok') { 'Đạt' } else { 'Lưu ý' })"
}
Add-TestRow (T 'cpubench') $runBench 'Đo điểm CPU đơn nhân và đa nhân (12 giây), báo nếu đa nhân yếu bất thường (nóng, sạc yếu, tiết kiệm pin).'

# --- chay tat ca bai an toan
$pAll = New-Object Windows.Forms.Panel; $pAll.Width = 960; $pAll.Height = 48; $pAll.Margin = '0,0,0,6'
$bAll = New-Object Windows.Forms.Button; $bAll.Text = 'CHẠY TẤT CẢ (3–6 phút)'; $bAll.Location = '0,4'; $bAll.AutoSize = $true; $bAll.AutoSizeMode = 'GrowAndShrink'; $bAll.Padding = '10,4,10,4'; $bAll.MinimumSize = New-Object Drawing.Size(200, 38); $bAll.FlatStyle = 'Flat'; $bAll.BackColor = $RED; $bAll.ForeColor = 'White'; $bAll.Font = $BOLD
$lAll = New-Object Windows.Forms.Label; $lAll.Text = 'Lịch sử lỗi, điểm CPU, tốc độ ổ (file tạm), ổ tự kiểm SMART. Không bài nào chạy nóng hay ghi đè dữ liệu.'; $lAll.Location = '430,8'; $lAll.Size = '520,36'; $lAll.ForeColor = 'DimGray'; $lAll.Font = New-Object Drawing.Font('Segoe UI', 8.5)
$bAll.Add_Click({
  $status.Text = 'Chạy tất cả: lịch sử lỗi, điểm CPU, tốc độ ổ, SMART (3–6 phút)'   # khong hoi
  $script:Batch = $true
  try { & $runEvents; & $runBench; & $runDiskW; if (Is-Admin) { & $runSmartSt } }
  catch { Write-AppLog "Batch: $($_.Exception.Message)" } finally { $script:Batch = $false }
  $done = @('events', 'cpubench', 'diskw', 'smartst' | Where-Object { $script:TRes[$_] }); $badN = @($done | Where-Object { $script:TRes[$_].s -eq 'bad' }).Count
  Msg ("Xong {0} bài an toàn, {1} bài báo lỗi. Kết quả từng bài ở dòng của bài đó và trong phiếu kết quả." -f $done.Count, $badN)
})
$script:TT.SetToolTip($bAll, $lAll.Text); $pAll.Height = [math]::Max(48, $bAll.PreferredSize.Height + 10); $pAll.Controls.Add($bAll); [void]$testPanel.Controls.Add($pAll); $testPanel.Controls.SetChildIndex($pAll, 0)

$testPanel = $savedPanel
$form.Add_FormClosed({ if ($script:BatLog) { $script:BatLog.Stop() } })

# ---------------------------------------------------------------- tab cuu du lieu (co cam ket dong y cua khach)
[void]$tabs.Handle   # TabPages.Insert chi chay khi TabControl da co handle
$tp7 = New-Object Windows.Forms.TabPage('Cứu dữ liệu'); $tabs.TabPages.Insert(4, $tp7)
$rp = New-Object Windows.Forms.FlowLayoutPanel; $rp.Dock = 'Fill'; $rp.FlowDirection = 'TopDown'; $rp.WrapContents = $false; $rp.AutoScroll = $true; $rp.Padding = '14,12,14,12'; $tp7.Controls.Add($rp)
$warn = New-Object Windows.Forms.Label; $warn.Width = 960; $warn.Height = 190; $warn.ForeColor = [Drawing.Color]::FromArgb(150,20,20)
$warn.Text = @"
CẢNH BÁO TRƯỚC KHI CỨU DỮ LIỆU
1. Cứu dữ liệu KHÔNG đảm bảo lấy lại được 100%. File đã bị ghi đè thì không phần mềm nào lấy lại được.
2. Thao tác sai (lưu file vào chính ổ đang cứu, cài phần mềm lên ổ đó, chia lại ổ, ghi đè bảng phân vùng) có thể làm MẤT HẲN dữ liệu.
3. Ổ hỏng vật lý (kêu lạch cạch, lúc nhận lúc không, rất chậm) đọc nhiều có thể hỏng nặng thêm. Trường hợp này nên dừng lại, mang ra dịch vụ chuyên nghiệp.
4. Luôn lưu file cứu được sang Ổ KHÁC (USB, ổ ngoài), không lưu vào ổ đang cứu.
5. Phần mềm và người hỗ trợ không chịu trách nhiệm nếu dữ liệu bị mất thêm.
"@
$chk = New-Object Windows.Forms.CheckBox; $chk.Width = 960; $chk.Height = 44; $chk.Font = $BOLD
$chk.Text = 'Tôi (chủ máy) đã đọc, hiểu rủi ro có thể mất dữ liệu và ĐỒNG Ý tiếp tục cứu dữ liệu.'
$who = New-Object Windows.Forms.TextBox; $who.Width = 420; $whoL = New-Object Windows.Forms.Label; $whoL.Text = 'Tên chủ máy (không bắt buộc, ghi vào biên bản):'; $whoL.Width = 420
$rp.Controls.AddRange(@($warn, $chk, $whoL, $who))
$script:Consent = $null
$rbtns = @()
function RBtn($t, $hint, [scriptblock]$run) {
  $p = New-Object Windows.Forms.Panel; $p.Width = 960; $p.Height = 58; $p.Margin = '0,8,0,0'; $p.BorderStyle = 'FixedSingle'
  $b = New-Object Windows.Forms.Button; $b.Text = $t; $b.Location = '8,10'; $b.Size = '300,36'; $b.FlatStyle = 'Flat'; $b.Enabled = $false; $b.Add_Click($run)
  $h = New-Object Windows.Forms.Label; $h.Text = $hint; $h.Location = '320,8'; $h.Size = '620,44'; $h.ForeColor = 'DimGray'
  $p.Controls.AddRange(@($b, $h)); $rp.Controls.Add($p); $script:rbtns += $b
}
$chk.Add_CheckedChanged({
  foreach ($b in $script:rbtns) { $b.Enabled = $chk.Checked }
  if ($chk.Checked) {
    $script:Consent = @{ t = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); who = $who.Text; pc = $env:COMPUTERNAME }
    $log = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Bien-ban-dong-y-cuu-du-lieu.txt'
    "BIÊN BẢN ĐỒNG Ý CỨU DỮ LIỆU`r`nThời gian: $($script:Consent.t)`r`nChủ máy: $($who.Text)`r`nMáy: $env:COMPUTERNAME`r`n`r`n$($warn.Text)`r`n`r`nĐã đánh dấu: $($chk.Text)`r`n$AppName $Version" | Set-Content $log -Encoding UTF8
    $status.Text = "Đã ghi biên bản đồng ý ra Desktop ($($script:Consent.t))."
  }
})
function Pick-Folder($desc) { $d = New-Object Windows.Forms.FolderBrowserDialog; $d.Description = $desc; if ($d.ShowDialog() -eq 'OK') { return $d.SelectedPath }; return $null }
function Get-Tool($exeName, $zipUrl, $page) {
  $p = Get-ChildItem $LibDir -Recurse -Filter $exeName -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($p) { return $p.FullName }
  try {
    $status.Text = "Đang tải $exeName từ trang chính chủ..."; $form.Refresh()
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $z = Join-Path $env:TEMP ([IO.Path]::GetFileName($zipUrl)); Invoke-WebRequest $zipUrl -OutFile $z -UseBasicParsing
    $dst = Join-Path $LibDir 'rescue'; Expand-Archive $z -DestinationPath $dst -Force
    $p = Get-ChildItem $dst -Recurse -Filter $exeName | Select-Object -First 1; if ($p) { return $p.FullName }
  } catch {}
  Msg "Không tải được tự động. Mở trang tải chính chủ: $page"; Start-Process $page; return $null
}
$TESTDISK_ZIP = 'https://www.cgsecurity.org/testdisk-7.2.win64.zip'   # GPL, kiem tra lai link khi dong goi
$TESTDISK_PAGE = 'https://www.cgsecurity.org/wiki/TestDisk_Download'

RBtn '1. Sao lưu dữ liệu ra ổ khác' 'Làm TRƯỚC khi sửa máy hoặc cài Win: tích chọn Desktop, tài liệu, ảnh, Zalo, dấu trang, thư mục khác; chép sang ổ D / ổ ngoài / USB, đối chiếu đủ tệp, trả lại sau khi cài. Chỉ đọc ổ nguồn.' {
  $sl = Join-Path $PSScriptRoot 'tools\TmnSaoLuu.ps1'
  if (Test-Path -LiteralPath $sl) { Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$sl`""; return }
  $src = Pick-Folder 'Chọn THƯ MỤC hoặc Ổ cần lấy dữ liệu (ví dụ C:\Users\Ten, D:\)'; if (-not $src) { return }
  $dst = Pick-Folder 'Chọn nơi LƯU (phải là USB hoặc ổ KHÁC)'; if (-not $dst) { return }
  if ([IO.Path]::GetPathRoot($src) -eq [IO.Path]::GetPathRoot($dst)) { Msg 'Nơi lưu đang cùng ổ với nguồn. Hãy chọn USB hoặc ổ khác.'; return }
  $out = Join-Path $dst ("Du-lieu-cuu-{0}" -f (Get-Date -Format 'yyyyMMdd-HHmm'))
  Start-Process robocopy.exe -ArgumentList "`"$src`" `"$out`" /E /COPY:DT /R:1 /W:1 /XJ /XD `"System Volume Information`" `$RECYCLE.BIN AppData /TEE /LOG+:`"$out-nhat-ky.txt`"" -Wait
  $status.Text = "Đã chép xong vào $out (nhật ký: $out-nhat-ky.txt)"; Start-Process $dst
}
RBtn '2. Tìm file đã xoá, ổ bị format (PhotoRec)' 'Quét sâu tìm ảnh, tài liệu, video đã xoá hoặc sau khi format. Mã nguồn mở GPL. Bắt buộc chọn nơi lưu ở ổ khác.' {
  $exe = Get-Tool 'qphotorec_win.exe' $TESTDISK_ZIP $TESTDISK_PAGE; if ($exe) { Msg 'Trong PhotoRec: chọn ổ cần cứu, chọn loại phân vùng, rồi ở mục lưu file hãy chọn USB hoặc ổ KHÁC.'; Start-Process $exe }
}
RBtn '3. Lấy lại phân vùng bị mất (TestDisk)' 'Dùng khi ổ D/E biến mất, ổ báo RAW, bảng phân vùng hỏng. Chỉ bấm Write khi đã chắc chắn, vì bước này ghi lên ổ.' {
  if ([TmnBox]::Show("TestDisk có bước GHI lại bảng phân vùng. Nên sao chép dữ liệu ra ổ khác (mục 1) hoặc dùng PhotoRec trước.`n`nVẫn mở TestDisk?", $AppName, 'YesNo', 'Warning') -ne 'Yes') { return }
  $exe = Get-Tool 'testdisk_win.exe' $TESTDISK_ZIP $TESTDISK_PAGE; if ($exe) { Start-Process $exe }
}
RBtn '4. DMDE bản miễn phí (cứu theo cây thư mục)' 'Xem lại cây thư mục của ổ lỗi, ổ RAW và lấy file ra ổ khác (bản Free giới hạn số file mỗi lần). Mở trang tải chính chủ.' { Start-Process 'https://dmde.com/download.html' }
RBtn '5. Mở khoá BitLocker để lấy dữ liệu' 'Cần khoá khôi phục 48 số (xem tại account.microsoft.com/devices/recoverykey bằng tài khoản Microsoft của chủ máy).' {
  $v = (Get-BitLockerVolume | Where-Object { $_.LockStatus -eq 'Locked' } | Select-Object -First 1)
  if (-not $v) { Msg 'Không có ổ nào đang bị khoá BitLocker.'; return }
  $k = [Microsoft.VisualBasic.Interaction]::InputBox("Nhập khoá khôi phục cho ổ $($v.MountPoint):", $AppName, '')
  if ($k) { try { Unlock-BitLocker -MountPoint $v.MountPoint -RecoveryPassword $k -ErrorAction Stop | Out-Null; Msg "Đã mở khoá $($v.MountPoint)." } catch { Msg 'Khoá không đúng.' } }
}

# --- cuu du lieu chuyen sau: chan doan tinh huong + tao anh o loi (bo qua vung bad, kieu ddrescue)
Add-Type -TypeDefinition @'
using System; using System.IO; using System.Threading; using System.Collections.Generic;
using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public class LPImager {
  [DllImport("kernel32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern SafeFileHandle CreateFileW(string n, uint a, uint s, IntPtr sa, uint d, uint f, IntPtr t);
  public volatile int Progress; public volatile bool Done; public volatile bool Cancel; public volatile int Pass = 1;
  public long Size; public long ReadOK; public long BadBytes; public string Error = ""; public string MapFile;
  public void Start(int disk, long size, string outFile){ Size = size - size % 4096; MapFile = outFile + ".map.txt"; var t = new Thread(() => Run(disk, outFile)); t.IsBackground = true; t.Start(); }
  void Run(int disk, string outFile){
    try {
      // nguon: CHI DOC. Dich: file anh tren o khac.
      var h = CreateFileW(@"\\.\PhysicalDrive" + disk, 0x80000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
      if (h.IsInvalid) { Error = "Không mở được ổ nguồn (mã " + Marshal.GetLastWin32Error() + ")"; return; }
      var src = new FileStream(h, FileAccess.Read, 4096, false);
      var dst = new FileStream(outFile, FileMode.Create, FileAccess.Write, FileShare.Read, 1 << 20);
      dst.SetLength(Size);
      const int BIG = 1 << 20; const long SKIP = 32L << 20; var buf = new byte[BIG]; var zero = new byte[BIG];
      var bad = new List<long[]>(); long pos = 0;
      // Luot 1: doc nhanh khoi 1 MB, gap loi thi nhay qua 32 MB (khong co doc vung hong lam o chet nhanh hon)
      while (pos < Size && !Cancel) {
        int n = (int)Math.Min(BIG, Size - pos); bool ok = true;
        try { src.Position = pos; int r = src.Read(buf, 0, n); if (r != n) ok = false; } catch { ok = false; }
        if (ok) { dst.Position = pos; dst.Write(buf, 0, n); ReadOK += n; pos += n; }
        else { long e = Math.Min(Size, pos + SKIP); bad.Add(new long[]{ pos, e }); pos = e; }
        Progress = (int)(pos * 100 / Size);
      }
      // Luot 2: quay lai vung loi, doc tung 4 KB de vot them du lieu
      Pass = 2; long total = 0; foreach (var b in bad) total += b[1] - b[0]; long done = 0;
      var buf4 = new byte[4096]; var still = new List<long[]>();
      foreach (var b in bad) {
        for (long p = b[0]; p < b[1] && !Cancel; p += 4096) {
          bool ok = true; try { src.Position = p; if (src.Read(buf4, 0, 4096) != 4096) ok = false; } catch { ok = false; }
          if (ok) { dst.Position = p; dst.Write(buf4, 0, 4096); ReadOK += 4096; } else { BadBytes += 4096; still.Add(new long[]{ p, p + 4096 }); }
          done += 4096; Progress = total > 0 ? (int)(done * 100 / total) : 100;
        }
      }
      dst.Flush(); dst.Close(); src.Close();
      using (var w = new StreamWriter(MapFile)) { w.WriteLine("# vung khong doc duoc (byte bat dau, byte ket thuc)"); foreach (var s in still) w.WriteLine(s[0] + "\t" + s[1]); }
    } catch (Exception e) { Error = e.Message; }
    finally { Done = true; }
  }
}
'@

RBtn '6. Chẩn đoán: ổ của tôi còn cứu được không?' 'Trả lời vài câu, app cho biết khả năng cứu và cách làm đúng cho từng trường hợp: xoá nhầm, format, cài Win đè, ổ bad, ổ chết cơ, SSD.' {
  $f = New-Object Windows.Forms.Form; $f.Text = 'Chẩn đoán cứu dữ liệu'; $f.Size = '820,600'; $f.StartPosition = 'CenterParent'; $f.Font = $form.Font
  $q = New-Object Windows.Forms.ListBox; $q.Dock = 'Top'; $q.Height = 200
  $CASES = [ordered]@{
    'Xoá nhầm file (đã xoá khỏi Thùng rác)' = @('hdd','Ổ HDD: cao (70–95%) nếu chưa ghi thêm gì. Dùng PhotoRec hoặc DMDE, lưu ra ổ khác.','SSD: rất thấp. SSD có TRIM tự xoá vùng trống vài giây đến vài phút sau khi xoá. Vẫn thử ngay, tắt máy càng sớm càng tốt.')
    'Format nhanh (Quick format) ổ hoặc USB' = @('hdd','HDD/USB/thẻ nhớ: cao. Dùng DMDE (giữ được cây thư mục) hoặc PhotoRec.','SSD: thấp. Format trên SSD gửi lệnh TRIM toàn ổ, dữ liệu thường bị xoá thật.')
    'Format đầy đủ (Full format, Windows 7 trở lên)' = @('none','Rất thấp. Full format từ Windows Vista trở đi ghi số 0 lên toàn bộ ổ. Không phần mềm nào lấy lại được.','')
    'Cài Windows đè lên ổ C, một hoặc nhiều lần' = @('part','Phần đã bị Windows mới ghi đè thì mất hẳn. Phần chưa bị ghi đè (thường là file lớn, ảnh, tài liệu nằm rải rác) vẫn có thể vớt được bằng PhotoRec, nhưng không còn tên file và thư mục. Cài đè càng nhiều lần, khả năng càng thấp. Ổ D, E không bị chia lại thì gần như còn nguyên.','SSD: rất thấp vì TRIM.')
    'Mất phân vùng, ổ D/E biến mất, ổ báo RAW' = @('hdd','Cao. Thử DMDE hoặc TestDisk tìm lại phân vùng. Chưa chắc chắn thì KHÔNG bấm Write, chép dữ liệu ra ngoài trước.','SSD: thường vẫn cao nếu chưa format lại.')
    'Dữ liệu bị ghi đè (lưu đè file, copy đè)' = @('none','Phần bị ghi đè không phần mềm nào lấy lại được, kể cả phòng lab. Có thể thử: bản cũ trong Thuộc tính > Previous Versions, OneDrive/Google Drive, file tạm của Word/Excel.','')
    'Ổ chạy chậm, treo, báo lỗi đọc, có bad sector' = @('bad','Còn cứu được nhưng phải làm đúng: KHÔNG chạy CheckDisk, KHÔNG quét bad, KHÔNG cứu trực tiếp. Dùng mục 7 "Tạo ảnh ổ lỗi" chép toàn bộ ổ sang ổ tốt (bỏ qua vùng bad), rồi cứu dữ liệu từ file ảnh. Tốt nhất làm từ USB boot (ddrescue trong menu Linux).','')
    'Ổ kêu lạch cạch, rè rè, không quay, không nhận' = @('dead','DỪNG LẠI, tắt máy ngay. Đây là hỏng cơ (đầu đọc, động cơ). Phần mềm không cứu được, cấp điện thêm có thể cào nát mặt đĩa. Cần phòng sạch thay đầu đọc (chi phí vài triệu đến vài chục triệu).','')
    'SSD không nhận, nhận sai dung lượng, tên lạ' = @('dead','Lỗi bộ điều khiển hoặc firmware SSD. Phần mềm thường không cứu được. Cần thiết bị chuyên dụng (PC-3000 SSD) và không phải loại nào cũng cứu được, nhất là SSD có mã hoá phần cứng.','')
    'Ổ bị BitLocker, quên mật khẩu' = @('bit','Chỉ mở được bằng khoá khôi phục 48 số (account.microsoft.com/devices/recoverykey). Không có khoá thì không ai mở được.','')
  }
  foreach ($k in $CASES.Keys) { [void]$q.Items.Add($k) }
  $a = New-Object Windows.Forms.TextBox; $a.Multiline = $true; $a.ReadOnly = $true; $a.Dock = 'Fill'; $a.ScrollBars = 'Vertical'; $a.Font = New-Object Drawing.Font('Segoe UI', 11)
  $q.Add_SelectedIndexChanged({
    $c = $CASES[$q.SelectedItem]
    $ssd = @(Get-PhysicalDisk | Where-Object { $_.MediaType -eq 'SSD' }).Count -gt 0
    $trim = "$(fsutil behavior query DisableDeleteNotify 2>$null)" -match 'NTFS DisableDeleteNotify = 0'
    $t = "KHẢ NĂNG VÀ CÁCH LÀM`r`n`r`n$($c[1])"
    if ($c[2]) { $t += "`r`n`r`n$($c[2])" }
    $t += "`r`n`r`nMáy này: " + $(if ($ssd) { 'có ổ SSD' } else { 'không thấy SSD' }) + $(if ($ssd -and $trim) { ', TRIM đang BẬT (dữ liệu đã xoá trên SSD bị dọn rất nhanh).' } else { '.' })
    $t += "`r`n`r`nNGUYÊN TẮC CHUNG`r`n- Ngừng dùng ổ đó ngay. Không cài phần mềm, không lưu file vào ổ cần cứu.`r`n- Nếu ổ cần cứu là ổ C: nên khởi động bằng USB TMN Boot rồi cứu từ đó.`r`n- Luôn lưu file cứu được sang ổ khác.`r`n- Dữ liệu quan trọng, ổ hỏng cơ: mang đến dịch vụ cứu dữ liệu chuyên nghiệp."
    $a.Text = $t
  })
  $f.Controls.Add($a); $f.Controls.Add($q); [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form))
}

RBtn '7. Tạo ảnh ổ lỗi (ổ bad, ổ yếu)' 'Chép toàn bộ ổ nguồn sang một file ảnh trên ổ tốt, nhảy qua vùng bad rồi quay lại vớt từng 4 KB. Chỉ đọc ổ nguồn. Sau đó mở file ảnh bằng DMDE/PhotoRec để cứu.' {
  $disks = @(Get-CimInstance Win32_DiskDrive | Where-Object { "$($_.Model)" -notmatch 'Arsenal|RAM ?disk' } | Sort-Object Index)
  $list = ($disks | ForEach-Object { "$($_.Index): $($_.Model) ($([math]::Round($_.Size/1e9)) GB)" }) -join "`n"
  $ans = [Microsoft.VisualBasic.Interaction]::InputBox("Chọn SỐ của ổ bị lỗi cần sao chép:`n$list", $AppName, '')
  $dk = $disks | Where-Object { "$($_.Index)" -eq $ans } | Select-Object -First 1; if (-not $dk) { return }
  $dst = Pick-Folder "Chọn nơi lưu file ảnh (ổ KHÁC, còn trống ít nhất $([math]::Round($dk.Size/1e9)) GB)"; if (-not $dst) { return }
  $drv = New-Object IO.DriveInfo([IO.Path]::GetPathRoot($dst))
  if ($drv.AvailableFreeSpace -lt $dk.Size) { Msg "Nơi lưu chỉ còn $([math]::Round($drv.AvailableFreeSpace/1e9)) GB, cần $([math]::Round($dk.Size/1e9)) GB."; return }
  $srcLetters = @(Get-Partition -DiskNumber $dk.Index -ErrorAction SilentlyContinue | ForEach-Object { "$($_.DriveLetter):\" })
  if ($srcLetters -contains [IO.Path]::GetPathRoot($dst).ToUpper()) { Msg 'Nơi lưu nằm trên chính ổ bị lỗi. Chọn ổ khác.'; return }
  if ([TmnBox]::Show("Sao chép $($dk.Model) sang file ảnh trong $dst.`nỔ lỗi nặng có thể mất nhiều giờ. Ổ kêu lạch cạch thì KHÔNG nên chạy.`n`nBắt đầu?", $AppName, 'YesNo', 'Warning') -ne 'Yes') { return }
  $out = Join-Path $dst ("Anh-o-{0}-{1}.img" -f ($dk.Model -replace '[^\w]', ''), (Get-Date -Format 'yyyyMMdd-HHmm'))
  $j = New-Object LPImager; $script:EscHit = $false; $j.Start([int]$dk.Index, [long]$dk.Size, $out)
  while (-not $j.Done) { $status.Text = "Tạo ảnh ổ: lượt $($j.Pass)/2 · $($j.Progress)% · đọc được $([math]::Round($j.ReadOK/1e9,1)) GB · bấm Esc để dừng"; if ($script:EscHit) { $j.Cancel = $true }; [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 200 }
  if ($j.Error) { Msg "Lỗi: $($j.Error)"; return }
  $pct = [math]::Round($j.ReadOK * 100 / $j.Size, 2)
  Msg "Xong$(if ($j.Cancel) { ' (dừng giữa chừng)' }). Lấy được $pct% dữ liệu của ổ, $([math]::Round($j.BadBytes/1e6,1)) MB không đọc được.`nFile ảnh: $out`n`nBước tiếp: mở DMDE (Ổ đĩa > Mở file ảnh) hoặc PhotoRec trỏ vào file .img này để lấy file, lưu ra ổ khác."
  Start-Process $dst
}

# ---------------------------------------------------------------- tu cap nhat online
$UpdateUrl = "https://$Site/tai/test-may-nhanh/version.json"; $DownloadPage = "https://$Site/tai/test-may-nhanh/"
$UpdF = Join-Path $Root 'update.json'; if (Test-Path $UpdF) { try { $uj = Get-Content $UpdF -Raw -Encoding UTF8 | ConvertFrom-Json; if ($uj.check) { $UpdateUrl = $uj.check }; if ($uj.page) { $DownloadPage = $uj.page } } catch {} }
function Utm-Url([string]$u, [string]$medium) { $sep = $(if ($u -match '\?') { '&' } else { '?' }); "$u$($sep)utm_source=app&utm_medium=$medium&utm_campaign=tmn" }
# Bao hanh hang (sep 11/11): chi mo trang tra cua chinh hang (khong dung khoa API, khong vuot captcha); serial chi gui toi trang hang
function Get-WarrantyUrl([string]$maker, [string]$sn) {
  $e = [uri]::EscapeDataString($sn)
  switch -Regex ($maker) {
    'Dell' { return @{ url = "https://www.dell.com/support/home/vi-vn/product-support/servicetag/$e/overview"; pre = $true } }
    'HP|Hewlett' { return @{ url = "https://support.hp.com/vn-en/checkwarranty?wFormSerialNumber=$e"; pre = $true } }
    'LENOVO' { return @{ url = 'https://pcsupport.lenovo.com/vn/vi/warranty-lookup'; pre = $false; lenovo = $true } }
    'ASUS' { return @{ url = 'https://www.asus.com/vn/support/warranty-status-inquiry/'; pre = $false } }
    'Acer' { return @{ url = 'https://www.acer.com/sg-en/support/warranty/warranty-review'; pre = $false } }
    'Micro-Star|MSI' { return @{ url = 'https://www.msi.com/support/technical_details/product-warranty-related'; pre = $false } }
    'Apple' { return @{ url = 'https://checkcoverage.apple.com/'; pre = $false } }
    'Microsoft' { return @{ url = 'https://mybusinessservice.surface.com/en-US/CheckWarranty/CheckWarranty'; pre = $false } }
    'GIGABYTE|AORUS' { return @{ url = 'https://www.gigabyte.com/Support/Consumer/Warranty/Laptop'; pre = $false } }
    'Samsung' { return @{ url = 'https://www.samsung.com/vn/support/'; pre = $false } }
  }
  $null
}
function Open-Warranty {
  $d = $script:Data; if (-not $d) { return }; $sn = "$($d.serial)".Trim(); $w = Get-WarrantyUrl "$($d.maker)" $sn; if (-not $w) { return }
  try { [Windows.Forms.Clipboard]::SetText($sn) } catch {}
  $url = $w.url
  if ($w.lenovo -and [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable()) {   # Lenovo: 1 buoc lay duong dan san pham theo serial, loi thi giu trang tra
    try { $r = Invoke-RestMethod "https://pcsupport.lenovo.com/vn/vi/api/v4/mse/getproducts?productId=$([uri]::EscapeDataString($sn))" -TimeoutSec 6 -UseBasicParsing; $id = @($r)[0].Id; if ($id) { $url = "https://pcsupport.lenovo.com/vn/vi/products/$("$id".ToLower())/warranty" } } catch {}
  }
  Open-Link $url "Tra bảo hành $($d.maker) · serial $sn"
}
function Open-Link([string]$url, [string]$caption = 'Quét để tải') { if ($script:HasTT) { TT-OpenUrl $url $caption } elseif ($script:InPE) { Msg $url } else { Start-Process $url } }
# hop "Co ban moi": 1 cau + nut Tai xuong (khong hien ten mien / URL)
function Show-NewVersion($ver, $page) {
  $f = New-Object Windows.Forms.Form; $f.Text = $AppName; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.ClientSize = New-Object Drawing.Size(380, 120); $f.Font = $form.Font
  $l = New-Object Windows.Forms.Label; $l.Text = "Có bản mới $ver"; $l.Font = New-Object Drawing.Font('Segoe UI', 11, [Drawing.FontStyle]::Bold); $l.AutoSize = $true; $l.Location = '20,20'; $l.Tag = 'fg'
  $go = New-Object Windows.Forms.Button; $go.Text = 'Tải xuống'; $go.Bounds = New-Object Drawing.Rectangle(20, 66, 150, 34); $go.Tag = 'red'; $go.BackColor = $RED; $go.ForeColor = 'White'; $go.FlatStyle = 'Flat'
  $later = New-Object Windows.Forms.Button; $later.Text = 'Để sau'; $later.Bounds = New-Object Drawing.Rectangle(180, 66, 100, 34); $later.DialogResult = 'Cancel'; $later.FlatStyle = 'Flat'
  $go.Tag = $page; $go.Add_Click({ $pg = $this.Tag; $this.FindForm().Close(); Open-Link (Utm-Url $pg 'update') })   # khong dung GetNewClosure (mat pham vi $script:)
  $f.Controls.AddRange(@($l, $go, $later)); $f.CancelButton = $later; Tag-Labels $f; Set-Theme $f; $go.BackColor = $TH.red; $go.ForeColor = 'White'; [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)); $f.Dispose()
}   # file nay dat tren web: {"version":"1.3.0","url":"https://.../TestMayNhanh.zip","notes":"..."}
# B15 (18/11): KIEM BAN MOI O NEN + DAI BAO "Co ban moi" + NUT "Cap nhat" - dung chung bo cap nhat capnhat\updater.ps1 cho USB va app da cai (Program Files).
# Kiem bang tien trinh an (khong lam cham luc mo app). Khong co mang: im lang (chi ghi nhat ky). Loi: noi ro tieng Viet, app cu van chay, bam Thu lai.
$script:UpdF = Join-Path $(if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { $env:TEMP }) 'TestMayNhanh\cap-nhat-kq.txt'; $script:AppCai = Test-Path (Join-Path $Root 'go-cai-dat.ps1'); $script:UpdExe = Join-Path $Root 'capnhat\updater.ps1'
function Upd-Bar([string]$txt, [string]$btn, [scriptblock]$act, [bool]$sau = $true) {
  if (-not $script:UpdBar) { $k = $(if ($script:UiK) { $script:UiK } else { 1.0 })
    $p = New-Object Windows.Forms.Panel; $p.Dock = 'Top'; $p.Height = [int](42 * $k); $p.BackColor = [Drawing.Color]::FromArgb(255, 243, 205); $p.Padding = New-Object Windows.Forms.Padding([int](6 * $k))
    $l = New-Object Windows.Forms.Label; $l.Dock = 'Fill'; $l.TextAlign = 'MiddleLeft'; $l.Padding = New-Object Windows.Forms.Padding([int](8 * $k), 0, 0, 0); $l.ForeColor = [Drawing.Color]::FromArgb(92, 64, 0); $l.Font = New-Object Drawing.Font('Segoe UI', 10)
    $b = New-Object Windows.Forms.Button; $b.Dock = 'Right'; $b.Width = [int](130 * $k); $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0; $b.BackColor = [Drawing.Color]::FromArgb(31, 95, 208); $b.ForeColor = [Drawing.Color]::White; $b.Font = New-Object Drawing.Font('Segoe UI', 10, [Drawing.FontStyle]::Bold)
    $x = New-Object Windows.Forms.Button; $x.Dock = 'Right'; $x.Width = [int](90 * $k); $x.FlatStyle = 'Flat'; $x.FlatAppearance.BorderSize = 0; $x.BackColor = $p.BackColor; $x.ForeColor = $l.ForeColor; $x.Text = 'Để sau'; $x.Font = $l.Font
    $x.Add_Click({ $script:UpdBar.Visible = $false; Write-AppLog 'dai ban moi: tho bam De sau' }); $b.Add_Click({ if ($script:UpdAct) { & $script:UpdAct } })
    $p.Controls.AddRange(@($l, $b, $x)); $form.Controls.Add($p); $p.SendToBack(); $script:UpdBar = $p; $script:UpdLbl = $l; $script:UpdBtn = $b; $script:UpdX = $x }
  $script:UpdLbl.Text = $txt; $script:UpdBtn.Text = $btn; $script:UpdBtn.Visible = [bool]$btn; if ($btn) { $script:UpdBtn.Width = [Math]::Max([int](130 * $(if ($script:UiK) { $script:UiK } else { 1.0 })), [Windows.Forms.TextRenderer]::MeasureText($btn, $script:UpdBtn.Font).Width + 36) }; $script:UpdX.Visible = $sau; $script:UpdAct = $act; $script:UpdBar.Visible = $true; [Windows.Forms.Application]::DoEvents()
  Write-AppLog "dai ban moi: $txt$(if ($btn) { " [nut $btn]" })"
  # CHI DE THU tren may ao (bien moi truong TMN_THU_DAI / TMN_THU_BAM): ve cua so ra anh moi lan dai doi; tu bam nut 1 lan. May that khong co bien nay.
  if ($env:TMN_THU_DAI) { try { $script:ThuN = 1 + [int]$script:ThuN; $bm = New-Object Drawing.Bitmap($form.Width, $form.Height); $form.DrawToBitmap($bm, (New-Object Drawing.Rectangle(0, 0, $form.Width, $form.Height))); $bm.Save((Join-Path $env:TMN_THU_DAI ("dai-{0:D2}.png" -f $script:ThuN))); $bm.Dispose() } catch { Write-AppLog "thu: chup loi $($_.Exception.Message)" }
    if ($btn -and $env:TMN_THU_BAM -eq '1' -and -not $script:ThuBam) { $script:ThuBam = $true; $script:ThuT = New-Object Windows.Forms.Timer; $script:ThuT.Interval = 3000; $script:ThuT.Add_Tick({ $script:ThuT.Stop(); Write-AppLog 'thu: tu bam nut tren dai'; & $script:UpdAct }); $script:ThuT.Start() } } }
function Upd-Kq { if (Test-Path $script:UpdF) { "$(Get-Content $script:UpdF -TotalCount 1 -Encoding UTF8 -ErrorAction SilentlyContinue)".Trim() } else { '' } }
function Upd-MoLai { Write-AppLog 'cap nhat xong: mo lai app ban moi'; $vb = @((Join-Path $Root 'an.vbs'), (Join-Path $Root 'desktop\an.vbs')) | Where-Object { Test-Path $_ } | Select-Object -First 1
  try { if ($vb) { Start-Process "$env:SystemRoot\System32\wscript.exe" -ArgumentList "//B `"$vb`" `"$(Join-Path $Root 'TestMayNhanh.ps1')`"" } else { Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $Root 'TestMayNhanh.ps1')`"" -WindowStyle Hidden } } catch { Write-AppLog "mo lai app loi: $($_.Exception.Message)" }
  $script:CloseT2 = New-Object Windows.Forms.Timer; $script:CloseT2.Interval = 1500; $script:CloseT2.Add_Tick({ $script:CloseT2.Stop(); $form.Close() }); $script:CloseT2.Start() }
# chay bo cap nhat (an), app da cai thi xin quyen quan tri 1 lan; theo doi tep ket qua, bao tren dai
function Upd-Chay([string]$b) {
  try { Remove-Item $script:UpdF -Force -ErrorAction SilentlyContinue } catch {}
  $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script:UpdExe`" -Auto -Root `"$Root`" -KqFile `"$script:UpdF`""
  Upd-Bar "Đang cập nhật lên bản $b (khoảng 1-2 phút), cứ dùng app bình thường$(if ($script:AppCai) { '. Windows hỏi quyền quản trị thì chọn Yes' })." '' $null $false
  try { if ($script:AppCai) { $script:UpdP = Start-Process powershell -ArgumentList $arg -Verb RunAs -WindowStyle Hidden -PassThru } else { $script:UpdP = Start-Process powershell -ArgumentList $arg -WindowStyle Hidden -PassThru }; $null = $script:UpdP.Handle; Write-AppLog "cap nhat: bat dau len $b" }
  catch { $ex = $_.Exception; $ec = $null; while ($ex -and -not $ec) { try { $ec = $ex.NativeErrorCode } catch {}; $ex = $ex.InnerException }; Write-AppLog "cap nhat: Windows chua cap quyen quan tri (ma $ec) - $($_.Exception.Message)"
    Upd-Bar "Chưa cập nhật: Windows chưa cấp quyền quản trị (hộp hỏi quyền bị bấm Không hoặc bị đóng). App vẫn chạy bản cũ." 'Thử lại' ([scriptblock]::Create("Upd-Chay '$b'")); return }
  $script:UpdB = $b; $script:UpdN2 = 0; $script:UpdT2 = New-Object Windows.Forms.Timer; $script:UpdT2.Interval = 1500
  $script:UpdT2.Add_Tick({ $script:UpdN2++; if (-not $script:UpdP.HasExited -and $script:UpdN2 -lt 600) { return }; $script:UpdT2.Stop(); $k = Upd-Kq; $code = $(try { $script:UpdP.ExitCode } catch { '' }); Write-AppLog "cap nhat: ket qua '$k' ma $code"
    if ($k -match '^xong\|(.+)') { Upd-Bar "Đã cập nhật lên bản $($Matches[1]). Đang mở lại app..." '' $null $false; Upd-MoLai }
    elseif ($k -match '^khong') { Upd-Bar 'Đang dùng bản mới nhất.' '' $null }
    elseif ($k -eq 'mang') { Upd-Bar 'Cập nhật chưa xong vì mất mạng, vẫn giữ bản cũ. Nối mạng rồi bấm Thử lại.' 'Thử lại' ([scriptblock]::Create("Upd-Chay '$($script:UpdB)'")) }
    elseif ("$code" -eq '3') { Upd-Bar 'Máy đang cài Win hoặc đang chạy bài test, để lúc khác cập nhật.' 'Thử lại' ([scriptblock]::Create("Upd-Chay '$($script:UpdB)'")) }
    else { Upd-Bar "Cập nhật chưa xong, vẫn giữ bản cũ. Kiểm tra mạng rồi bấm Thử lại." 'Thử lại' ([scriptblock]::Create("Upd-Chay '$($script:UpdB)'")) } })
  $script:UpdT2.Start() }
function Upd-CoBanMoi([string]$b) {
  if ($script:AppCai) { Upd-Bar "Có bản mới $b." 'Cập nhật' ([scriptblock]::Create("Upd-Chay '$b'")) }
  elseif ((Get-IniVal 'auto_update') -ne '0') { Upd-Bar "USB đang dùng bản cũ, có bản mới $($b): đang tự cập nhật ở nền, đừng rút USB." '' $null; Upd-Chay $b }
  else { Upd-Bar "USB đang dùng bản cũ, có bản mới $b." 'Cập nhật' ([scriptblock]::Create("Upd-Chay '$b'")) } }
# B15: chay tu USB (ban USB moi) ma app da cai trong Windows o ban cu -> dai bao + nut "Cập nhật app trong máy" (chay CAI-APP-VAO-WINDOWS.cmd, xin quyen quan tri 1 lan)
function Upd-AppTrongMay { try { if ($script:AppCai -or $script:InPE) { return }; $ib = Join-Path $env:ProgramFiles 'Test May Nhanh\build.txt'; $cmd = Join-Path $Root 'CAI-APP-VAO-WINDOWS.cmd'; if (-not (Test-Path $ib) -or -not (Test-Path $cmd)) { return }
  $mi = @(Get-Content $ib); $me = @(Get-Content (Join-Path $Root 'build.txt')); $si = [int64]("0" + "$($mi[1])".Trim()); $sm = [int64]("0" + "$($me[1])".Trim()); if ($si -ge $sm) { return }
  Write-AppLog "app trong may o ban cu $($mi[0]) (USB $($me[0]))"
  Upd-Bar "App đã cài trong máy đang ở bản cũ $($mi[0]) (USB là $($me[0]))." 'Cập nhật app trong máy' { try { Start-Process cmd.exe -ArgumentList "/c `"`"$(Join-Path $Root 'CAI-APP-VAO-WINDOWS.cmd')`"`"" -Verb RunAs; Write-AppLog 'chay CAI-APP-VAO-WINDOWS tu dai bao'; Upd-Bar 'Đang chép app mới vào máy (cửa sổ đen sẽ báo xong).' '' $null } catch { Upd-Bar 'Chưa cập nhật: cần chọn Yes ở hộp hỏi quyền quản trị.' 'Thử lại' { Upd-AppTrongMay } } } } catch { Write-AppLog "kiem app trong may loi: $($_.Exception.Message)" } }
function Start-UpdKiem {
  if ($script:InPE -or -not (Test-Path $script:UpdExe)) { return }
  try { New-Item -ItemType Directory -Force (Split-Path $script:UpdF) | Out-Null; Remove-Item $script:UpdF -Force -ErrorAction SilentlyContinue } catch {}
  try { $script:UpdK = Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$script:UpdExe`"", '-Check', '-Auto', '-Root', "`"$Root`"", '-KqFile', "`"$script:UpdF`"" -WindowStyle Hidden -PassThru } catch { Write-AppLog "kiem ban moi: khong chay duoc bo cap nhat - $($_.Exception.Message)"; return }
  $script:UpdN = 0; $script:UpdT = New-Object Windows.Forms.Timer; $script:UpdT.Interval = 1500
  $script:UpdT.Add_Tick({ $script:UpdN++; $k = Upd-Kq; if (-not $k -and $script:UpdN -lt 60) { return }; $script:UpdT.Stop(); Write-AppLog "kiem ban moi: $(if ($k) { $k } else { 'chua co ket qua sau 90 giay' })"
    if ($k -match '^moi\|([^|]+)') { Upd-CoBanMoi $Matches[1] } else { Upd-AppTrongMay } })
  $script:UpdT.Start() }
function Check-Update([bool]$silent) {
  $upd = Join-Path $Root 'capnhat\updater.ps1'; if (Test-Path $upd) { if ($silent) { return }; if ($script:AppCai) { try { Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$upd`" -Root `"$Root`"" -Verb RunAs } catch { $status.Text = 'Chưa kiểm tra được: cần chọn Yes ở hộp hỏi quyền quản trị của Windows.'; return } } else { Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$upd`"" -WindowStyle Hidden }; $status.Text = 'Đang kiểm tra bản mới…'; return }   # luc mo app: bo tu cap nhat -Auto (o Shown) da lo, khong hien hop thoai   # USB TMN: bo tu cap nhat
  try {
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $j = Invoke-RestMethod -Uri $UpdateUrl -TimeoutSec 8 -UseBasicParsing; $script:UpdCfg = $j
    if (-not $j.version -or ([version]$j.version -le [version]$Version)) { if (-not $silent) { Msg 'Đang dùng bản mới nhất.' }; return }
    Show-NewVersion $j.version $(if ($j.page) { $j.page } else { $DownloadPage }); return
  } catch { if (-not $silent) { Msg 'Chưa kiểm tra được bản mới (cần mạng).' } }
}
$bUpd = Btn 'Kiểm tra bản mới' 150; $bar.Controls.Add($bUpd); $bUpd.Add_Click({ Check-Update $false })
# MacBook Intel: chuan bi driver Boot Camp (tai thang tu Apple ve USB) truoc khi cai Windows tu menu USB
$bMac = Btn 'Cài Win cho Mac' 150   # gop vao nut Cai Win (sep 13/11 23:34): khong hien nut rieng, may Mac tu chuan bi Boot Camp khi Cai Win
# "Tao USB cuu ho" (B14): chi hien khi app chay tu bo TMN day du (file tai ve / USB), vi USB moi can ca thu muc TMN. TAT trong ban phat hanh cho toi khi thu du ca an toan USB that (13/11): chi bat khi co lib\cuuho-bat.txt
if (-not $script:InPE -and (Test-Path (Join-Path $LibDir 'cuuho-bat.txt')) -and (Test-Path (Join-Path $Root 'tools\tao-usb.ps1')) -and (Test-Path (Join-Path $Root 'desktop\TmnDesktop.ps1')) -and (Test-Path (Join-Path $LibDir 'cuuho-tao.ps1'))) { $bCuuHo = Btn 'Tạo USB cứu hộ' 150; $bar.Controls.Add($bCuuHo)
  $bCuuHo.Add_Click({ try {
      . (Join-Path $Root 'tools\tao-usb-cuu-ho-ui.ps1'); $dark = ($TH.bg.GetBrightness() -lt 0.5)
      $self = $(try { (Get-Partition -DriveLetter $Root.Substring(0, 1) -ErrorAction Stop).DiskNumber } catch { -1 })
      $usbs = @(Get-Disk | Where-Object { "$($_.BusType)" -eq 'USB' -and $_.Number -ne $self -and -not $_.IsBoot -and -not $_.IsSystem -and $_.Size -ge 8GB }); if ($env:TMN_CUUHO_DISK) { $usbs = @(Get-Disk -Number ([int]$env:TMN_CUUHO_DISK)) }   # TMN_CUUHO_DISK: chi de thu (o ao)
      if (-not $usbs.Count) { [void][TmnBox]::Show('Cắm USB từ 8 GB trở lên rồi bấm lại. USB sẽ bị xoá để tạo boot.', 'Tạo USB cứu hộ'); return }
      $ud = $usbs[0]; $uname = "$($ud.FriendlyName)".Trim(); $ugb = [math]::Round($ud.Size / 1GB)
      $pe0 = @(Get-PSDrive -PSProvider FileSystem | ForEach-Object { Get-ChildItem "$($_.Root)TMN-PE*.iso" -ErrorAction SilentlyContinue }) | Select-Object -First 1
      $ch = New-CuuHoChoose $dark $(if ($pe0) { $pe0.FullName } else { '' }); $rad = @($ch.Controls | Where-Object { $_ -is [Windows.Forms.RadioButton] }); $us = @($ch.Controls | Where-Object { $_ -is [Windows.Forms.Label] }) | Select-Object -First 1; if ($us) { $us.Text = "USB: $uname · $ugb GB" }
      if (-not $pe0) { $rad[1].Checked = $true }; $okB = @($ch.Controls | Where-Object { $_ -is [Windows.Forms.FlowLayoutPanel] })[0].Controls | Where-Object { $_.Text -eq 'OK' } | Select-Object -First 1; $okB.DialogResult = 'OK'; $ch.AcceptButton = $okB
      if (-not $env:TMN_CUUHO_DISK -and $ch.ShowDialog($form) -ne 'OK') { return }; $mode = $(if ($rad[0].Checked -and $pe0) { 'file' } else { 'tai' })
      if (-not $env:TMN_CUUHO_DISK -and [TmnBox]::Show("Sẽ XOÁ TOÀN BỘ USB $uname ($ugb GB) để tạo boot.`nỔ cứng trong máy không bị đụng tới.", 'Xác nhận xoá USB', 'YesNo') -ne 'Yes') { return }
      $work = Join-Path $(if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { $env:TEMP }) 'TMN-cuuho'; New-Item -ItemType Directory -Force $work | Out-Null; foreach ($cf in 'huy', 'tamdung', 'trang-thai.txt') { Remove-Item (Join-Path $work $cf) -Force -ErrorAction SilentlyContinue }
      $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $LibDir 'cuuho-tao.ps1')`" -Mode $mode -Disk $($ud.Number) -Work `"$work`"" + $(if ($mode -eq 'file') { " -PeSrc `"$(if ($pe0) { $pe0.FullName })`"" } else { '' }) + $(if ($env:TMN_CUUHO_DISK) { ' -AllowVhd' } else { '' })
      try { if (Is-Admin) { Start-Process powershell.exe -ArgumentList $arg -WindowStyle Hidden | Out-Null } else { Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $arg | Out-Null } } catch { [void][TmnBox]::Show('Chưa cấp quyền quản trị, chưa tạo được USB.', 'Tạo USB cứu hộ'); return }
      $script:CuU = New-CuuHoForm $dark; $script:CuWork = $work; $script:CuArg = $arg
      $script:CuAct = { param($a) switch ($a) { 'tamdung' { New-Item -ItemType File -Force (Join-Path $script:CuWork 'tamdung') | Out-Null } 'tieptuc' { Remove-Item (Join-Path $script:CuWork 'tamdung') -Force -ErrorAction SilentlyContinue } 'huy' { New-Item -ItemType File -Force (Join-Path $script:CuWork 'huy') | Out-Null; Remove-Item (Join-Path $script:CuWork 'tamdung') -Force -ErrorAction SilentlyContinue } 'boqua' { New-Item -ItemType File -Force (Join-Path $script:CuWork 'tamdung') | Out-Null; $script:CuU.form.Close() } 'dong' { $script:CuU.form.Close() } 'thulai' { Remove-Item (Join-Path $script:CuWork 'trang-thai.txt') -Force -ErrorAction SilentlyContinue; try { Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $script:CuArg | Out-Null } catch {} } } }
      $script:CuT = New-Object Windows.Forms.Timer; $script:CuT.Interval = 800; $script:CuT.Add_Tick({ try { $ln = "$(Get-Content (Join-Path $script:CuWork 'trang-thai.txt') -Encoding UTF8 -ErrorAction SilentlyContinue)".Trim(); if ($ln) { Update-CuuHo $script:CuU $ln $script:CuAct } } catch {} })
      $script:CuU.form.Add_Shown({ Update-CuuHo $script:CuU 'tai|0|0|Đang chuẩn bị' $script:CuAct; $script:CuT.Start() }); $script:CuU.form.Add_FormClosed({ $script:CuT.Stop(); Write-AppLog "tao usb cuu ho: dong bang ($((Get-Content (Join-Path $script:CuWork 'trang-thai.txt') -ErrorAction SilentlyContinue)))" })
      [void]$script:CuU.form.ShowDialog($form)
    } catch { Write-AppLog "tao usb cuu ho loi: $($_.Exception.Message)" } }) }
if (-not $script:InPE -and (Test-Path (Join-Path $Root 'tools\sua-loi-co-ban.ps1'))) { $slF = Join-Path $Root 'tools\sua-loi-co-ban.ps1'; $bSua = Btn 'Sửa lỗi ▾' 110; $cmS = New-Object Windows.Forms.ContextMenuStrip
  foreach ($p in @(@('Sửa Windows Update', 'Sua-WindowsUpdate'), @('Sửa mạng', 'Sua-Mang'), @('Sửa máy in', 'Sua-MayIn'), @('Sửa âm thanh', 'Sua-AmThanh'))) { $mi = $cmS.Items.Add($p[0]); $mi.Tag = $p; $mi.Add_Click({ $t = $this.Tag; if ([TmnBox]::Show("$($t[0])? Máy sẽ dừng rồi bật lại dịch vụ liên quan.", $AppName, 'YesNo', 'Question') -ne 'Yes') { return }; try { . $slF; $kq = & $t[1]; [void][TmnBox]::Show("$kq", $AppName, 'OK', 'Information') } catch { Write-AppLog "sua loi: $($_.Exception.Message)" } }.GetNewClosure()) }
  $bSua.Add_Click({ $cmS.Show($this, 0, $this.Height) }.GetNewClosure()); $bar.Controls.Add($bSua) }
  if (Test-Path (Join-Path $Root 'tools\tra-bao-hanh.ps1')) { $tiF = Join-Path $Root 'tools'; $bTi = Btn 'Tiện ích ▾' 110; $cmT = New-Object Windows.Forms.ContextMenuStrip
    $miB = $cmT.Items.Add('Tra bảo hành hãng'); $miB.Add_Click({ try { . (Join-Path $tiF 'tra-bao-hanh.ps1'); [void][TmnBox]::Show((Mo-TraBaoHanh $null), $AppName, 'OK', 'Information') } catch { Write-AppLog "bao hanh: $($_.Exception.Message)" } }.GetNewClosure())
  if (Test-Path (Join-Path $tiF 'ho-tro-tu-xa.ps1')) { $miR = $cmT.Items.Add('Hỗ trợ từ xa (RustDesk, khách đồng ý)'); $miR.Add_Click({ try { . (Join-Path $tiF 'ho-tro-tu-xa.ps1'); $k = Show-HoTroTuXa; Write-AppLog "ho tro tu xa: $k" } catch { Write-AppLog "ho tro tu xa: $($_.Exception.Message)" } }.GetNewClosure()) }
  if (-not $script:InPE -and (Test-Path (Join-Path $tiF 'cai-tieng-viet.ps1'))) { $miV = $cmT.Items.Add('Cài tiếng Việt (gói Microsoft)'); $miV.Add_Click({ try { . (Join-Path $tiF 'cai-tieng-viet.ps1'); $k = Show-CaiTiengViet; Write-AppLog "tieng viet: $k" } catch { Write-AppLog "tieng viet: $($_.Exception.Message)" } }.GetNewClosure()) }
    $bTi.Add_Click({ $cmT.Show($this, 0, $this.Height) }.GetNewClosure()); $bar.Controls.Add($bTi) }
if (-not $script:InPE -and (Test-Path (Join-Path $Root 'tools\game-shop.ps1'))) { try { . (Join-Path $Root 'tools\game-shop.ps1'); $cmG = Tao-MenuGame $Root; $bGa = Btn 'Game ▾' 90; $bGa.Add_Click({ $cmG.Show($this, 0, $this.Height) }.GetNewClosure()); $bar.Controls.Add($bGa) } catch { Write-AppLog "game: $($_.Exception.Message)" } }   # game shop: choi khi rut USB, cai ve may, cap nhat game moi (anh Tien 03/12)
# "Cai lai Windows" tu tren Windows (B14, muc 1: can USB TMN dang cam): dat khoi dong 1 lan vao USB roi mo thang man Cai Win
if (-not $script:InPE) { $bReWin = Btn 'Cài lại Windows' 150; $bar.Controls.Add($bReWin)
  $bReWin.Add_Click({ try {
      . (Join-Path $LibDir 'cai-lai-win.ps1')
      if ((Get-CBitLocker) -and -not $script:TestCLW) { [TmnBox]::Labels = @('Tiếp tục', 'Huỷ'); if ([TmnBox]::Show("Máy đang bật mã hoá ổ. Nếu huỷ giữa chừng, Windows có thể hỏi mã khôi phục. Chuẩn bị sẵn mã rồi hãy tiếp tục.", 'Cài lại Windows', 'OKCancel') -ne 'OK') { return } }
      $u = Find-TmnUsb -AnyBus:([bool]$script:TestCLW)
      if ((Get-TmnFirmware) -ne 'UEFI') { [void][TmnBox]::Show('Máy chạy kiểu Legacy: khởi động lại, bấm phím chọn boot (Dell F12, HP F9, Lenovo F12) rồi chọn USB.', 'Cài lại Windows'); return }
      if (-not $u) { [void][TmnBox]::Show('Cắm USB TMN rồi bấm lại.', 'Cài lại Windows'); return }
      if (-not $script:TestCLW -and [TmnBox]::Show("Máy sẽ khởi động lại vào USB TMN ($($u.name), $($u.gb) GB) rồi mở màn Cài Win.`nChưa xoá gì cho tới khi chọn ổ và bấm xác nhận.", 'Cài lại Windows', 'YesNo') -ne 'Yes') { return }
      $wd = Join-Path $env:TEMP ('tmn-clw-' + [guid]::NewGuid().ToString('N').Substring(0, 8)); New-Item -ItemType Directory -Force $wd | Out-Null; $rf = Join-Path $wd 'kq.txt'
      $arg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $LibDir 'cai-lai-win-chay.ps1')`" -Out `"$rf`"" + $(if ($script:TestCLW) { ' -AnyBus' } else { '' })
      try { if (Is-Admin) { $p = Start-Process powershell.exe -ArgumentList $arg -WindowStyle Hidden -PassThru } else { $p = Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList $arg -PassThru }; [void]$p.WaitForExit(60000) } catch { [void][TmnBox]::Show('Chưa cấp quyền quản trị, chưa đặt được khởi động vào USB.', 'Cài lại Windows'); return }
      $kq = "$(Get-Content $rf -ErrorAction SilentlyContinue)".Trim(); Write-AppLog "cai lai windows: $kq"; if (Test-Path (Join-Path $wd 'cai-lai-win-log.txt')) { Write-AppLog "cai lai windows log: $((Get-Content (Join-Path $wd 'cai-lai-win-log.txt')) -join ' | ')" }
      if ($kq -eq 'ok') { $status.Text = 'Đang khởi động lại vào USB TMN...'; Start-Process shutdown.exe -ArgumentList '/r', '/t', '3' -WindowStyle Hidden }
      else { [void][TmnBox]::Show("Chưa đặt được khởi động vào USB ($(if ($kq) { $kq } else { 'hết thời gian chờ' })). Khởi động lại, bấm phím chọn boot rồi chọn USB.", 'Cài lại Windows') }
    } catch { Write-AppLog "cai lai windows loi: $($_.Exception.Message)" } }) }
$bMac.Add_Click({ $sc = Join-Path $Root 'mac\bootcamp-install.ps1'; if (-not (Test-Path $sc)) { Msg 'Thiếu thư mục TMN\mac trên USB.'; return }; Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$sc`"", '-Mode', 'Prepare' })
$bPanel = Btn 'Tra mã màn' 120; $bar.Controls.Add($bPanel)
# ---------------------------------------------------------------- bao loi / gop y: chi gui khi khach tu bam Gui va da xem noi dung
function Flush-PSErrors {
  try {
    $seen = @{}; $cnt = 0
    foreach ($er in @($global:Error)) {
      if ($cnt -ge 30) { break }
      $ln = $er.InvocationInfo.ScriptLineNumber; $m = "$($er.Exception.Message)" -replace '\s+', ' '
      if ($m -match 'Invalid namespace|Invalid class|^Not supported|timed out|thời gian chờ|Unable to connect|không thể kết nối|remote server returned|máy chủ từ xa|No such host|Not found|không tìm thấy|actively refused|từ chối|did not properly respond|Access denied|Access is denied|Truy cập bị từ chối|CIM resource was not available|registry access is not allowed|Unable to set proper privileges|quyền|No events were found|There is not an event provider|Minidump') { continue }
      $k = "$ln|$m"; if ($seen[$k]) { continue }; $seen[$k] = 1; $cnt++
      Write-AppLog ("loi phu dong {0}: {1}" -f $ln, $(if ($m.Length -gt 220) { $m.Substring(0, 220) } else { $m }))
    }
    $global:Error.Clear()
  } catch {}
}
function Get-ReportInfo {
  $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue; $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
  $log = @(); try { if (Test-Path $script:LogF) { $log = @(Get-Content $script:LogF -Encoding UTF8 -Tail 15) } } catch {}
  return [ordered]@{ version = "$Version $Edition"; os = "$($os.Caption) $($os.Version)"; model = "$($cs.Manufacturer) $($cs.Model)".Trim(); errors = ($log -join "`r`n") }
}
function Show-Report($pre) {
  Flush-PSErrors; $info = Get-ReportInfo
  $f = New-Object Windows.Forms.Form; $f.Text = 'Báo lỗi / góp ý tính năng'; $f.Size = '680,560'; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.Font = $form.Font
  $l1 = New-Object Windows.Forms.Label; $l1.Text = 'Bạn gặp lỗi gì, hoặc muốn app có thêm tính năng gì?'; $l1.Location = '16,14'; $l1.Size = '630,22'; $l1.Tag = 'fg'
  $msg = New-Object Windows.Forms.TextBox; $msg.Multiline = $true; $msg.Location = '16,38'; $msg.Size = '630,110'; $msg.ScrollBars = 'Vertical'; $msg.Text = "$pre"
  $l2 = New-Object Windows.Forms.Label; $l2.Text = 'SĐT/Zalo để shop báo lại khi sửa xong (không bắt buộc):'; $l2.Location = '16,156'; $l2.Size = '630,22'; $l2.Tag = 'fg'
  $ct = New-Object Windows.Forms.TextBox; $ct.Location = '16,180'; $ct.Size = '300,26'
  $l3 = New-Object Windows.Forms.Label; $l3.Text = 'Nội dung gửi kèm (không có file, mật khẩu, key hay serial máy):'; $l3.Location = '16,216'; $l3.Size = '630,22'; $l3.Tag = 'mut'
  $pv = New-Object Windows.Forms.TextBox; $pv.Multiline = $true; $pv.ReadOnly = $true; $pv.ScrollBars = 'Vertical'; $pv.Location = '16,240'; $pv.Size = '630,180'
  $pv.Text = "Phiên bản app: $($info.version)`r`nWindows: $($info.os)`r`nDòng máy: $($info.model)`r`n--- Nhật ký lỗi gần nhất ---`r`n$(if ($info.errors) { $info.errors } else { '(không có)' })"
  $go = New-Object Windows.Forms.Button; $go.Text = 'Gửi cho shop'; $go.Location = '16,436'; $go.Size = '170,38'; $go.Tag = 'red'
  $cn = New-Object Windows.Forms.Button; $cn.Text = 'Huỷ'; $cn.Location = '196,436'; $cn.Size = '100,38'; $cn.Add_Click({ $f.Close() })
  $nt = New-Object Windows.Forms.Label; $nt.Text = 'Góp ý chỉ gửi khi bạn bấm "Gửi cho shop". Lỗi của app (không có kết quả kiểm tra máy) được app tự gửi để shop sửa.'; $nt.Location = '16,484'; $nt.Size = '630,30'; $nt.Tag = 'mut'
  $go.Add_Click({
    if (-not $msg.Text.Trim() -and -not $info.errors) { Msg 'Bạn ghi vài chữ mô tả lỗi hoặc tính năng muốn thêm nhé.'; return }
    $all = "BÁO LỖI / GÓP Ý $AppName`r`n$($msg.Text.Trim())`r`nLiên hệ: $($ct.Text.Trim())`r`n$($pv.Text)"
    $sent = $false; $cfg = $script:UpdCfg
    if ($cfg -and $cfg.report -and $cfg.report.url) {
      try { $fl = $cfg.report.fields; $body = @{}
        $body["$($fl.message)"] = $msg.Text.Trim(); $body["$($fl.contact)"] = $ct.Text.Trim(); $body["$($fl.version)"] = $info.version; $body["$($fl.os)"] = $info.os; $body["$($fl.model)"] = $info.model; $body["$($fl.errors)"] = $info.errors
        [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $cfg.report.url -Method Post -Body $body -UseBasicParsing -TimeoutSec 15 | Out-Null; $sent = $true } catch {}
    }
    if ($sent) { Write-AppLog 'da gui bao loi/gop y'; Msg 'Đã gửi. Cảm ơn bạn! Shop sẽ sửa trong bản cập nhật tới (app tự báo khi có bản mới).'; $f.Close(); return }
    try { [Windows.Forms.Clipboard]::SetText($all) } catch {}
    $fn = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Laptopplus-Check-bao-loi.txt'; try { $all | Set-Content $fn -Encoding UTF8 } catch {}
    Start-Process $ShopZalo
    Msg "Chưa gửi tự động được (cần Internet). App đã chép nội dung và mở Zalo shop: bạn bấm Ctrl+V để dán rồi gửi.`nBản lưu: $fn"
    $f.Close()
  })
  $f.Controls.AddRange(@($l1, $msg, $l2, $ct, $l3, $pv, $go, $cn, $nt))
  Tag-Labels $f; Set-Theme $f; $f.BackColor = $TH.bg; $go.BackColor = $TH.red; $go.ForeColor = 'White'
  [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form))
}
# tu gui loi cua APP (ca 2 ban). Chi gui: phien ban app, Windows, dong may, cac dong loi cua app. KHONG gui ket qua kiem tra may.
$script:SentF = Join-Path $script:LogDir 'da-gui.txt'
function Send-AutoReport {
  # Nhat ky loi cua APP (sep duyet 12/11 11:18: Sheet nhan nhat ky, e="log"). Luc dong app chi XEP HANG (khong can mang); luc mo app gui nen. Bo tick = khong xep, khong gui.
  # Chi gui: ban app, may (hang + model + ma model, KHONG serial), cho loi, toi da 15 dong da loc (Clean-Log), ten tho/cua hang neu tho ghi.
  if ($env:LPCHECK_TEST -or (Get-IniVal 'share_logs') -ne '1') { return }
  try {
    if (-not (Test-Path $script:LogF)) { return }
    $lines = @(Get-Content $script:LogF -Encoding UTF8); $from = 0; try { $from = [int](Get-Content $script:SentF -Raw) } catch {}
    if ($from -gt $lines.Count) { $from = 0 }
    $new = @($lines | Select-Object -Skip $from | Where-Object { $_ -match 'LOI GIAO DIEN|loi phu|LOI |surface-do|surface-nut|mo cai Surface|firmware|cap nhat: (ket qua .loi|Windows chua)|kiem ban moi: chua co' }); Set-Content $script:SentF "$($lines.Count)" -Encoding ASCII
    if (-not $new.Count) { return }
    $cl = @($new | Select-Object -Last 15 | ForEach-Object { $x = (Clean-Log "$_").Trim(); if ($x.Length -gt 300) { $x.Substring(0, 300) } else { $x } })
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $idf = Join-Path $script:LogDir 'id.txt'; if (-not (Test-Path $idf)) { [guid]::NewGuid().ToString('N') | Set-Content $idf -Encoding ASCII }
    $where = $(if ("$($cl[-1])" -match '(dong \d+|LOI GIAO DIEN[^:]*)') { $Matches[1] } else { '' })
    $msg = [ordered]@{ e = 'log'; id = "$((Get-Content $idf -Raw))".Trim(); d = (Get-Date -Format 'yyyy-MM-dd'); v = "$Version $Build"; m = $(if ($script:InPE) { 'usb' } else { 'win' }); model = "$($cs.Manufacturer) $($cs.Model)".Trim(); mcode = "$($cs.SystemSKUNumber)".Trim(); where = $where; lines = $cl }
    while (($msg | ConvertTo-Json -Compress).Length -ge 4000 -and $msg.lines.Count -gt 1) { $msg.lines = @($msg.lines | Select-Object -Skip 1) }
    $q = Join-Path $script:LogDir 'log-hang-cho.txt'; $old = @(); if (Test-Path $q) { $old = @(Get-Content $q -Encoding UTF8 | Select-Object -Last 49) }
    [IO.File]::WriteAllLines($q, @($old + ($msg | ConvertTo-Json -Compress)), (New-Object Text.UTF8Encoding $false)); Write-AppLog "gui nhat ky: da xep hang $($cl.Count) dong (gui o nen khi mo app lan sau)"
  } catch { Write-AppLog "gui nhat ky: xep hang khong duoc - $($_.Exception.Message)" }
}
# gui hang cho nen (luc mo app). Toi da 20 tin log / may / ngay; loi mang thi giu lai gui sau; im lang. Chua bat noi nhan ($LogShareEnabled) thi khong gui.
function Flush-LogQueue {
  try {
    if (-not $LogShareEnabled -or (Get-IniVal 'share_logs') -ne '1' -or (Test-Path (Join-Path $Root 'noping.txt'))) { return }
    $pf = Join-Path $Root 'ping.txt'; if (-not (Test-Path $pf)) { return }; $url = "$((Get-Content $pf -Raw))".Trim(); if ($url -notmatch '^https://') { return }
    $q = Join-Path $script:LogDir 'log-hang-cho.txt'; if (-not (Test-Path $q)) { return }
    $ps = [powershell]::Create(); [void]$ps.AddScript({ param($u, $qf, $dir)
      try { [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; $day = Get-Date -Format 'yyyy-MM-dd'; $cf = Join-Path $dir "log-da-gui-$day.txt"; $n = 0; try { $n = [int](Get-Content $cf -Raw) } catch {}
        $left = @(); foreach ($m in @(Get-Content $qf -Encoding UTF8)) { if (-not "$m".Trim()) { continue }; if ($n -ge 20) { $left += $m; continue }
          try { $res = Invoke-RestMethod $u -Method Post -Body ([Text.Encoding]::UTF8.GetBytes($m)) -ContentType 'text/plain; charset=utf-8' -MaximumRedirection 5 -TimeoutSec 8; $rp = "$(if ($null -ne $res.r) { $res.r } elseif ($null -ne $res.ok) { if ($res.ok) { 'ok' } else { "$($res.err)" } } else { $res })".Trim()
            if ($rp -in 'ok', 'dup') { $n++ } elseif ($rp -in 'too big', 'bad id', 'bad m') { Add-Content (Join-Path $dir 'log-bo.txt') ("{0:yyyy-MM-dd HH:mm} bo tin log (noi nhan tra: {1})" -f (Get-Date), $rp) -Encoding UTF8 } else { $left += $m } } catch { $left += $m } }
        Set-Content $cf "$n" -Encoding ASCII; [IO.File]::WriteAllLines($qf, $left, (New-Object Text.UTF8Encoding $false)); Add-Content (Join-Path $dir 'log-gui.txt') ("{0:yyyy-MM-dd HH:mm} gui nhat ky: da gui hom nay {1}, con cho {2}" -f (Get-Date), $n, $left.Count) -Encoding UTF8 } catch { Add-Content (Join-Path $dir 'log-gui.txt') ("{0:yyyy-MM-dd HH:mm} gui nhat ky loi: {1}" -f (Get-Date), $_.Exception.Message) -Encoding UTF8 } }).AddArgument($url).AddArgument($q).AddArgument($script:LogDir)
    [void]$ps.BeginInvoke()
  } catch {}
}$bReport = Btn 'Báo lỗi / góp ý' 140; $bar.Controls.Add($bReport); $bReport.Add_Click({ Show-Report '' })
# hang nut Tong quan khong rot dong o 1366x768 (13/11): cac nut it dung vao menu "Thêm"
try { $mvT = @('Kiểm tra bản mới', 'Cài Win cho Mac', 'Tra mã màn', 'Báo lỗi / góp ý'); $mvB = @($bar.Controls | Where-Object { $_ -is [Windows.Forms.Button] -and $mvT -contains $_.Text })
  if ($mvB.Count -ge 2) { $bMoreT = Btn 'Thêm ▾' 90; $cmT = New-Object Windows.Forms.ContextMenuStrip
    foreach ($mb in $mvB) { $bar.Controls.Remove($mb); $mi = $cmT.Items.Add($mb.Text); $mi.Tag = $mb; $mi.Add_Click({ Invoke-Click $this.Tag }) }
    $bMoreT.Add_Click({ $cmT.Show($this, 0, $this.Height) }.GetNewClosure()); $bar.Controls.Add($bMoreT) } } catch { Write-AppLog "menu Them tong quan: $($_.Exception.Message)" }
if ($script:InPE) { try { Start-Process powershell.exe -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-WindowStyle', 'Hidden', '-File', "`"$(Join-Path $Root 'tools\bieu-tuong-boot.ps1')`"", '-Goc', "`"$(Join-Path $Root 'tools')`"" -WindowStyle Hidden } catch { Write-AppLog "bieu tuong cong cu: $($_.Exception.Message)" } }
if ($script:InPE) {
  if ($script:HasTT) { $bWin = Btn 'Cài Windows' 140; $bWin.Tag = 'red'; $bWin.BackColor = $RED; $bWin.ForeColor = 'White'; $bar.Controls.Add($bWin); $bWin.Add_Click({ try { TT-WinSetup } catch { Write-AppLog "nut cai win: $($_.Exception.Message)"; Msg 'Chưa mở được màn cài Windows. Mở Công cụ > Cài Windows.' } }) }
  $bReboot = Btn 'Khởi động lại' 130; $bar.Controls.Add($bReboot); $bReboot.Add_Click({ if ([TmnBox]::Show('Khởi động lại máy bây giờ?', $AppName, 'YesNo', 'Question') -eq 'Yes') { Tmn-Power 'reboot' } })
  $bPowerOff = Btn 'Tắt máy' 100; $bar.Controls.Add($bPowerOff); $bPowerOff.Add_Click({ if ([TmnBox]::Show('Tắt máy bây giờ?', $AppName, 'YesNo', 'Question') -eq 'Yes') { Tmn-Power 'shutdown' } })
  $kpF = Join-Path $PSScriptRoot 'tools\khoi-phuc-goc.ps1'
  if (Test-Path $kpF) { $bKp = Btn 'Khôi phục gốc' 130; $bar.Controls.Add($bKp); $bKp.Add_Click({ try { . $kpF; $k = Lay-KhoiPhucGoc; [void][TmnBox]::Show("Hãng: $($k.Hang) $($k.Model)`nPhím: $($k.Phim)`nCách làm: $($k.CachLam)`n$($k.GhiChu)`n`nKhôi phục gốc xoá hết dữ liệu khách, phải hỏi khách trước.", $AppName, 'OK', 'Information') } catch { Write-AppLog "khoi phuc goc: $($_.Exception.Message)" } }.GetNewClosure()) }
}
$form.Add_FormClosing({ Flush-PSErrors; Send-AutoReport
  # sep 12/11 10:42 "bang app khong tat duoc": khi dang quet / chay bai test (vong lap long trong 1 su kien), WinForms hoan viec dong cua so den khi su kien xong.
  # Bam X la phai dong: dung viec dang chay (Esc), cho 1,5 giay, neu cua so van con thi ghi nhat ky va thoat han tien trinh app.
  if (-not $env:LPCHECK_TEST) { $script:EscHit = $true; $script:CloseT = New-Object Windows.Forms.Timer; $script:CloseT.Interval = 1500
    $script:CloseT.Add_Tick({ $script:CloseT.Stop(); try { if (-not $form.IsDisposed -and $form.Visible) { Write-AppLog 'dong cua so bi hoan (dang chay quet/bai test): thoat han app'; if ($script:BatLog) { try { $script:BatLog.Stop() } catch {} }; if ($script:LHM) { try { $script:LHM.Close() } catch {} }; [Environment]::Exit(0) } } catch { [Environment]::Exit(0) } }); $script:CloseT.Start() } })
$bPanel.Add_Click({
  if (-not $script:Data) { Msg 'Bấm QUÉT MÁY trước.'; return }
  $p = @(@($script:Data.panels) | Where-Object { $_.internal }) | Select-Object -First 1; if (-not $p) { $p = @($script:Data.panels) | Select-Object -First 1 }
  if (-not $p) { Msg 'Không đọc được mã màn.'; return }
  $code = if ($p.part) { ($p.part -split ' / ')[-1] } else { "$($p.maker)$($p.code)" }
  $sn = $script:Data.serial; $mk = "$($script:Data.maker)"
  $msg = "Mã tấm nền: $code ($($p.maker)$($p.code), sản xuất $($p.week)/$($p.year))`n`nApp sẽ mở:`n1. Thông số tấm nền này (độ phân giải, IPS/TN, độ sáng, dải màu)`n2. Danh sách linh kiện zin của hãng theo serial máy để đối chiếu mã màn"
  if ([TmnBox]::Show($msg, $AppName, 'OKCancel') -ne 'OK') { return }
  [Windows.Forms.Clipboard]::SetText($code)
  Start-Process ("https://www.panelook.com/modelsearch.php?keyword=" + [uri]::EscapeDataString($code))
  $u = switch -Regex ($mk) { 'LENOVO' { "https://pcsupport.lenovo.com/products/$sn/parts" } 'HP|Hewlett' { "https://partsurfer.hp.com/?searchtext=$sn" } 'Dell' { "https://www.dell.com/support/home/product-support/servicetag/$sn/overview" } default { "https://www.google.com/search?q=" + [uri]::EscapeDataString("$mk $($script:Data.model) LCD panel $code") } }
  Start-Process $u
  $status.Text = "Đã sao chép mã màn $code. So với mã màn trong danh sách linh kiện của hãng: khác mã/khác hãng tấm nền là màn đã thay."
})
# ---------------------------------------------------------------- dem luot mo app moi ngay (an danh: chi ma ngau nhien + ngay + phien ban + Windows/USB boot)
# Dia chi nhan dat trong file ping.txt canh app (bo trong = khong gui). Tat han: tao file noping.txt canh app.
function Send-DailyPing {
  try {
    if (Test-Path (Join-Path $Root 'noping.txt')) { return }
    $pf = Join-Path $Root 'ping.txt'; if (-not (Test-Path $pf)) { return }
    $url = "$((Get-Content $pf -Raw))".Trim(); if ($url -notmatch '^https://') { return }
    $idf = Join-Path $script:LogDir 'id.txt'; $first = -not (Test-Path $idf)
    if ($first) { [guid]::NewGuid().ToString('N') | Set-Content $idf -Encoding ASCII }
    $id = "$((Get-Content $idf -Raw))".Trim(); $day = Get-Date -Format 'yyyy-MM-dd'
    $sent = Join-Path $script:LogDir 'ping-day.txt'; if ((Test-Path $sent) -and ("$((Get-Content $sent -Raw))".Trim() -eq $day)) { return }   # moi may toi da 1 lan/ngay
    $body = @{ e = $(if ($first) { 'install' } else { 'open' }); id = $id; d = $day; v = $Version; m = $(if ($script:InPE) { 'usb' } else { 'win' }) } | ConvertTo-Json -Compress
    $ps = [powershell]::Create(); [void]$ps.AddScript({ param($u, $b, $s, $dd) try { [Net.ServicePointManager]::SecurityProtocol = 'Tls12'; Invoke-RestMethod $u -Method Post -Body $b -ContentType 'text/plain; charset=utf-8' -MaximumRedirection 5 -TimeoutSec 8 | Out-Null; Set-Content $s $dd -Encoding ASCII } catch {} }).AddArgument($url).AddArgument($body).AddArgument($sent).AddArgument($day)
    [void]$ps.BeginInvoke()   # chay nen, khong lam cham app
  } catch {}
}try { Add-Type -Namespace TmnW -Name Show -MemberDefinition '[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int c);' -ErrorAction Stop } catch {}   # mo qua loi tat (an.vbs, an console) thi cua so app cung bi an: hien lai
$form.Add_Shown({ Boot-Log 'da hien cua so app'; try { if ($form.WindowState -eq 'Minimized') { $form.WindowState = 'Normal' }; [void][TmnW.Show]::ShowWindow($form.Handle, 9); $form.TopMost = $true; $form.Activate(); $form.BringToFront(); $form.TopMost = $false; Boot-Log 'da dua cua so app len truoc' } catch {}; try { Apply-Theme } catch {}
  # Chi de thu tren may ao: ProgramData\TMN\tools-autotest.txt -> tu "Tai san" tat ca cong cu chua co, ghi ket qua tung muc vao tools-autotest-kq.txt (may that khong co file nay)
  $tat = Join-Path $env:ProgramData 'TMN\tools-autotest.txt'; if (-not $script:InPE -and (Test-Path $tat) -and (Get-Command TT-FetchAll -ErrorAction Ignore)) { $script:TatT = New-Object Windows.Forms.Timer; $script:TatT.Interval = 4000
    $script:TatT.Add_Tick({ $script:TatT.Stop(); try { Rename-Item (Join-Path $env:ProgramData 'TMN\tools-autotest.txt') 'tools-autotest.da-chay' -ErrorAction SilentlyContinue; $script:TatItems = @(); $pairs = @(foreach ($t in @(TT-Load | Where-Object { (TT-State $_) -eq 'dl' })) { $it = New-Object Windows.Forms.ListViewItem("$($t.name)"); [void]$it.SubItems.Add(''); [void]$it.SubItems.Add(''); [void]$it.SubItems.Add('Chưa tải'); $it.Tag = $t; $script:TatItems += $it; @{ t = $t; ctl = $it } })
        $script:TatT0 = Get-Date; Write-AppLog "thu tu dong tai san: $($pairs.Count) muc"
        TT-FetchAll $pairs { $k = Join-Path $env:ProgramData 'TMN\tools-autotest-kq.txt'; $lines = @("xong sau $([int]((Get-Date) - $script:TatT0).TotalSeconds) giay, dat $($script:TTOk)/$(@($script:TatItems).Count), loi $(@($script:TTFailed).Count)") + @($script:TatItems | ForEach-Object { "$($_.Text) | $($_.SubItems[3].Text)" }); Set-Content $k $lines -Encoding UTF8 } } catch { Write-AppLog "thu tu dong tai san loi: $($_.Exception.Message)" } }); $script:TatT.Start() }  # Chi de thu tren may ao: ProgramData\TMN\drvlong-autotest.txt -> bam "Tim" 3 lan lien tiep trong luc dang tim, roi ghi so lieu danh sach vao drvlong-autotest-kq.txt (khong cai gi)
  $dlt = Join-Path $env:ProgramData 'TMN\drvlong-autotest.txt'; if (-not $script:InPE -and (Test-Path $dlt)) { $dq = "$(Get-Content $dlt -Raw)".Trim(); if ($dq -and $dq -ne 'thu') { $script:TestWUQ = $dq }; Rename-Item $dlt 'drvlong-autotest.da-chay' -ErrorAction SilentlyContinue; $script:DlN = 0; $script:DlT = New-Object Windows.Forms.Timer; $script:DlT.Interval = 1500
    $script:DlT.Add_Tick({ $script:DlN++
      if ($script:DlN -le 3) { if ($script:DlN -eq 1) { $tabs.SelectedTab = $tp4 }; Write-AppLog "thu tim long: bam Tim lan $($script:DlN)"; Invoke-Click $bFind; return }
      if ($script:DrvBusy) { return }; $script:DlT.Stop()
      $rows = @($lvD.Items | Where-Object { $_.Tag -ne $null -and "$($_.Tag)" -ne '__grp' }); $ck = @($rows | Where-Object Checked); $ids = @($ck | ForEach-Object { "$($_.Tag)" } | Select-Object -Unique)
      $fw = @($ck | Where-Object { $u = $script:UpdById["$($_.Tag)"]; $u -and ("$($u.DriverClass)" -match 'Firmware' -or "$($u.Title)" -match 'BIOS|Firmware') })
      Set-Content (Join-Path $env:ProgramData 'TMN\drvlong-autotest-kq.txt') @("lan bam Tim bi bo qua: $([int]$script:DrvSkip)", "dong driver: $($rows.Count) | ma khong trung: $(@($rows | ForEach-Object { "$($_.Tag)" } | Select-Object -Unique).Count)", "dong tick: $($ck.Count) | ma tick khong trung (so se hoi cai): $($ids.Count)", "dau trang: $($sub.Text)", "firmware dang tick: $($fw.Count)") -Encoding UTF8 }); $script:DlT.Start() }  # Chi de thu tren may ao: TMN\stress-autotest.txt tren USB thu -> trong boot tu chay "Test nong CPU", ghi ket qua vao nhat ky app (may that khong co file nay)
  if ($script:InPE -and (Test-Path (Join-Path $Root 'stress-autotest.txt')) -and $script:TestBtn['stress']) { $script:StT = New-Object Windows.Forms.Timer; $script:StT.Interval = 15000; $script:StN = 0
    $script:StT.Add_Tick({ $script:StN++; if ($script:StN -eq 1) { Write-AppLog 'thu test nong CPU: bat dau'; Invoke-Click $script:TestBtn['stress']; $script:StT.Interval = 5000; return }
      if ($script:Note['stress']) { $script:StT.Stop(); Write-AppLog "thu test nong CPU ket qua: $($script:Note['stress'])" } elseif ($script:StN -gt 60) { $script:StT.Stop(); Write-AppLog 'thu test nong CPU: khong co ket qua sau 5 phut' } }); $script:StT.Start() }  if ($env:TMN_OPEN -eq 'driver') { try { $tabs.SelectedTab = $tp4; Apply-Theme; $title.Text = 'Driver'; $sub.Text = 'Tìm driver còn thiếu'; if ([Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable()) { $script:OpenT = New-Object Windows.Forms.Timer; $script:OpenT.Interval = 800; $script:OpenT.Add_Tick({ $script:OpenT.Stop(); $bFindAll.PerformClick() }); $script:OpenT.Start() } } catch {} }
# Chi de thu tren may ao: co file ProgramData\TMN\sw-autotest.txt (ma winget moi dong) thi mo tab Phan mem, chi chon dung cac muc do va bam Cai, roi xoa file. May that khong co file nay.
# Chi de thu tren may ao: ProgramData\TMN\drv-autotest.txt (dieu kien tim Windows Update) -> mo trang Driver, tim + cai khong hoi lai (thu duong cai rieng quyen admin)
$drvAT = Join-Path $env:ProgramData 'TMN\drv-autotest.txt'; if (-not $script:InPE -and (Test-Path $drvAT)) { try { $script:TestWUQ = "$(Get-Content $drvAT -Raw)".Trim(); Write-AppLog "thu tu dong cai driver: $($script:TestWUQ)"; $tabs.SelectedTab = $tp4; $script:DrvAT = New-Object Windows.Forms.Timer; $script:DrvAT.Interval = 1500; $script:DrvAT.Add_Tick({ $script:DrvAT.Stop(); try { Rename-Item $drvAT 'drv-autotest.da-chay' -ErrorAction SilentlyContinue } catch {}; $bFindAll.PerformClick() }); $script:DrvAT.Start() } catch { Write-AppLog "thu tu dong cai driver loi: $($_.Exception.Message)" } }
# Chi de thu tren may ao: ProgramData\TMN\clw-autotest.txt -> bam "Cai lai Windows" khong hoi lai (may that khong co file nay)
$clwAT = Join-Path $env:ProgramData 'TMN\clw-autotest.txt'; if (-not $script:InPE -and (Test-Path $clwAT) -and $bReWin) { $script:TestCLW = $true; Write-AppLog 'thu tu dong cai lai windows'; try { Rename-Item $clwAT 'clw-autotest.da-chay' -ErrorAction SilentlyContinue } catch {}; $script:ClwT = New-Object Windows.Forms.Timer; $script:ClwT.Interval = 2500; $script:ClwT.Add_Tick({ $script:ClwT.Stop(); Invoke-Click $bReWin }); $script:ClwT.Start() }
$swAT = Join-Path $env:ProgramData 'TMN\sw-autotest.txt'; if (-not $script:InPE -and (Test-Path $swAT)) { try { $ids = @(Get-Content $swAT | Where-Object { $_.Trim() } | ForEach-Object { $_.Trim() }); Remove-Item $swAT -Force; Write-AppLog "thu tu dong cai phan mem: $($ids -join ', ')"; $tabs.SelectedTab = $tp5; foreach ($tl in $script:SwTiles) { $script:SwD[$tl.Name].on = ($ids -contains "$($script:SwD[$tl.Name].m.id)"); $tl.Invalidate() }; foreach ($it in $swV.Items) { $it.Checked = ($ids -contains "$($it.Tag.id)") }; $script:SwAT = New-Object Windows.Forms.Timer; $script:SwAT.Interval = 1500; $script:SwAT.Add_Tick({ $script:SwAT.Stop(); $bSwInst.PerformClick() }); $script:SwAT.Start() } catch { Write-AppLog "thu tu dong cai phan mem loi: $($_.Exception.Message)" } }
  # Windows do TMN cai (co C:\TMN-thay-doi.txt): mat khau tai khoan khong het han (sep 12/11 14:58 Precision 5510 bi bat doi mat khau do dong ho nhay). Im lang, co nhat ky.
  if (-not $script:InPE -and -not $env:LPCHECK_TEST -and (Test-Path (Join-Path $env:SystemDrive 'TMN-thay-doi.txt')) -and (Is-Admin)) { try { $lu = Get-LocalUser -Name $env:USERNAME -ErrorAction Stop; if ($null -ne $lu.PasswordExpires) { & net accounts /maxpwage:unlimited | Out-Null; Set-LocalUser -Name $env:USERNAME -PasswordNeverExpires $true; Write-AppLog 'da dat mat khau tai khoan khong het han' } } catch {} }
  if (-not $env:LPCHECK_TEST) { Send-DailyPing; Flush-LogQueue
    Start-UpdKiem   # B15: kiem ban moi o nen -> dai bao + nut Cap nhat (USB tu cap nhat nhu cu neu auto_update khac 0)
    try { Ask-LogConsent } catch {}
    $dn = Join-Path $Root 'capnhat\da-cap-nhat.txt'; if (Test-Path $dn) { try { $st = @(Get-Content $dn -Encoding UTF8); Move-Item -LiteralPath $dn (Join-Path (Split-Path $dn) 'da-bao.txt') -Force -ErrorAction Ignore; $status.Text = "Đã cập nhật lên bản $($st[0]). Bấm Kiểm tra bản mới > Quay lại nếu cần." } catch {} } }
  if ($script:InPE) {
    if (-not $env:LPCHECK_TEST) {
      # cho driver (pin, o cung, cam bien) nap xong roi moi quet; thieu du lieu thi quet lai 1 lan de diem lan dau da chuan
      $status.Text = 'Đang chờ máy nạp driver, sẽ tự quét...'
      $script:AutoT = New-Object Windows.Forms.Timer; $script:AutoT.Interval = 4000
      $script:AutoT.Add_Tick({ $script:AutoT.Stop()
        # 04/12: hop thoai dang mo (vd. Cai Windows) co bien $title rieng, bam luc nay se loi 'property Text' -> hen lai 4 giay
        if (-not (Test-AutoScan)) { $script:AutoT.Start(); return }
        $bScan.PerformClick()
        $d = $script:Data
        # 05/12 21:55: thieu pin/o cung thi CHO boot nap driver xong (X:\tmn-nap-xong.txt, toi da 2 phut) roi moi quet lai.
        # Truoc quet lai sau 3 giay: Surface pin co driver luc 21:40:25 nhung app quet lai luc 21:40:18 -> 'Chua doc duoc'. Ap moi may.
        if ($d -and (-not @(@($d.bat) | Where-Object { $_.design }).Count -or -not @($d.smart).Count)) {
          $script:QuetLaiN = 0; $script:QuetLaiT = New-Object Windows.Forms.Timer; $script:QuetLaiT.Interval = 3000
          $script:QuetLaiT.Add_Tick({ $script:QuetLaiN++
            $xong = Test-Path 'X:\tmn-nap-xong.txt'
            if (-not $xong -and $script:QuetLaiN -lt 40) { return }
            if (-not (Test-AutoScan)) { if ($script:QuetLaiN -lt 80) { return } else { $script:QuetLaiT.Stop(); return } }
            $script:QuetLaiT.Stop(); Start-Sleep -Seconds 2; $script:BatDiagDone = $false
            Write-AppLog ("quet lai sau khi nap driver: cho {0} giay, dau xong: {1}" -f ($script:QuetLaiN * 3), $xong)
            $bScan.PerformClick() }); $script:QuetLaiT.Start() } }); $script:AutoT.Start()
    }
  } else { Check-Update $true } })

Refresh-All
$form.Add_FormClosed({ if ($script:LHM) { try { $script:LHM.Close() } catch {} } })
# ---------------------------------------------------------------- giao dien toi kieu cong nghe (menu doc, o tom tat, diem may)
# ---------------------------------------------------------------- giao dien: Toi / Sang / Theo he thong
$script:SettF = Join-Path $Root 'app-settings.txt'
$script:ThemeMode = 'system'; if (Test-Path $script:SettF) { $tv = (Get-Content $script:SettF -Raw) -replace '\s',''; if ($tv -in 'dark','light','system') { $script:ThemeMode = $tv } }
function Get-SysDark { try { return ((Get-ItemProperty 'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name AppsUseLightTheme -ErrorAction Stop).AppsUseLightTheme -eq 0) } catch { return $true } }
try {
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public class LPDark {
  [DllImport("uxtheme.dll", CharSet = CharSet.Unicode)] static extern int SetWindowTheme(IntPtr h, string a, string b);
  [DllImport("uxtheme.dll", EntryPoint = "#135", SetLastError = true)] static extern int SetPreferredAppMode(int m);
  [DllImport("uxtheme.dll", EntryPoint = "#133", SetLastError = true)] static extern bool AllowDarkModeForWindow(IntPtr h, bool a);
  public static void Mode(bool dark) { try { SetPreferredAppMode(dark ? 2 : 3); } catch { } }
  public static void Apply(IntPtr h, bool dark) {
    try { AllowDarkModeForWindow(h, dark); } catch { }
    try { SetWindowTheme(h, dark ? "DarkMode_ItemsView" : null, null); } catch { }
  }
  [DllImport("user32.dll")] static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l);
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct LVITEM { public int mask, iItem, iSubItem, state, stateMask; public IntPtr pszText; public int cchTextMax, iImage; public IntPtr lParam; public int iIndent, iGroupId, cColumns; public IntPtr puColumns, piColFmt; public int iGroup; }
  [DllImport("user32.dll", EntryPoint = "SendMessageW")] static extern IntPtr SendItem(IntPtr h, int m, IntPtr w, ref LVITEM l);
  public static void HideCheck(IntPtr h, int idx) { try { LVITEM it = new LVITEM(); it.mask = 8; it.stateMask = 0xF000; it.state = 0; SendItem(h, 0x102B, (IntPtr)idx, ref it); } catch { } }
  public static void HideFocus(IntPtr h) { try { SendMessage(h, 0x127, (IntPtr)0x10001, IntPtr.Zero); } catch { } }
}
'@ -ErrorAction Stop
} catch {}
function Pal($dark) {
  if ($script:STP) { $P = $script:STP; return @{ bg = $P.bg; side = $P.side; card = $P.card; line = $P.line; fg = $P.fg; mut = $P.mut; cyan = $P.acc; red = $P.red; navText = $(if ($P.navText) { $P.navText } else { $P.mut }); navActive = $(if ($P.navActive) { $P.navActive } else { $P.acc2 }); navActiveText = $(if ($P.navActiveText) { $P.navActiveText } else { [Drawing.Color]::White }); ringTrack = $P.line; tileVal = $(if ($P.tileVal) { $P.tileVal } else { $P.fg }); btn = $P.card; btnText = $P.fg; titleText = $(if ($P.titleText) { $P.titleText } else { $P.fg }) } }
  # Kieu A (sep chon 13/11 07:59): do #E30613, navy #0B1F3A, xanh logo #4E8AE5, chu #172033
  if ($dark) { @{ bg=[Drawing.Color]::FromArgb(14,22,38); side=[Drawing.Color]::FromArgb(8,17,31); card=[Drawing.Color]::FromArgb(22,33,58); line=[Drawing.Color]::FromArgb(38,50,75)
    fg=[Drawing.Color]::FromArgb(232,237,246); mut=[Drawing.Color]::FromArgb(154,167,189); cyan=[Drawing.Color]::FromArgb(78,138,229); red=[Drawing.Color]::FromArgb(227,6,19)
    navText=[Drawing.Color]::FromArgb(201,212,230); navActive=[Drawing.Color]::FromArgb(23,46,84); navActiveText=[Drawing.Color]::White
    ringTrack=[Drawing.Color]::FromArgb(38,50,75); tileVal=[Drawing.Color]::White; btn=[Drawing.Color]::FromArgb(22,33,58); btnText=[Drawing.Color]::FromArgb(207,224,250); titleText=[Drawing.Color]::White } }
  else { @{ bg=[Drawing.Color]::FromArgb(244,246,250); side=[Drawing.Color]::FromArgb(11,31,58); card=[Drawing.Color]::White; line=[Drawing.Color]::FromArgb(223,228,236)
    fg=[Drawing.Color]::FromArgb(23,32,51); mut=[Drawing.Color]::FromArgb(93,103,121); cyan=[Drawing.Color]::FromArgb(78,138,229); red=[Drawing.Color]::FromArgb(227,6,19)
    navText=[Drawing.Color]::FromArgb(201,212,230); navActive=[Drawing.Color]::FromArgb(26,52,88); navActiveText=[Drawing.Color]::White
    ringTrack=[Drawing.Color]::FromArgb(227,232,240); tileVal=[Drawing.Color]::FromArgb(23,32,51); btn=[Drawing.Color]::White; btnText=[Drawing.Color]::FromArgb(11,31,58); titleText=[Drawing.Color]::FromArgb(23,32,51) } }
}
$TH = @{}; foreach ($k in (Pal $true).Keys) { $TH[$k] = (Pal $true)[$k] }
$COL.ok = [Drawing.Color]::FromArgb(23,160,96); $COL.warn = [Drawing.Color]::FromArgb(200,130,0); $COL.bad = [Drawing.Color]::FromArgb(214,55,65); $COL.info = $TH.mut; $COL.na = $TH.mut
# ghi nho nhan nao la chu mo (mut), nhan nao mau trang/mau trang thai, de doi theme nhieu lan
function Tag-Labels($c) {
  if ($c -is [Windows.Forms.Label] -and -not $c.Tag) {
    $f = $c.ForeColor.ToArgb()
    if ($f -eq [Drawing.Color]::White.ToArgb()) { $c.Tag = 'white' }
    elseif ($f -eq [Drawing.Color]::DimGray.ToArgb() -or $f -eq [Drawing.Color]::Gray.ToArgb() -or $f -eq [Drawing.Color]::FromArgb(142,163,189).ToArgb()) { $c.Tag = 'mut' }
    elseif ($f -eq [Drawing.Color]::FromArgb(150,20,20).ToArgb()) { $c.Tag = 'red' }
    else { $c.Tag = 'fg' }
  }
  foreach ($k in $c.Controls) { Tag-Labels $k }
}
function Set-Theme($c) {
  switch ($c.GetType().Name) {
    'Button' { if ($c.BackColor.ToArgb() -eq $RED.ToArgb() -or $c.ForeColor.ToArgb() -eq [Drawing.Color]::White.ToArgb() -and $c.BackColor.ToArgb() -eq $RED.ToArgb()) { $c.BackColor = $TH.red; $c.ForeColor = 'White' } elseif ($c.Tag -eq 'red') { } else { $c.BackColor = $TH.btn; $c.ForeColor = $TH.btnText }; $c.FlatStyle = 'Flat'; $c.FlatAppearance.BorderColor = $TH.line; $c.Cursor = 'Hand' }
    'ListView' { $c.BackColor = $TH.card; $c.ForeColor = $TH.fg; $c.BorderStyle = 'None' }
    'TextBox' { $c.BackColor = $TH.card; $c.ForeColor = $TH.fg; $c.BorderStyle = 'FixedSingle' }
    'ListBox' { $c.BackColor = $TH.card; $c.ForeColor = $TH.fg }
    'ComboBox' { $c.BackColor = $TH.card; $c.ForeColor = $TH.fg; $c.FlatStyle = 'Flat' }
    'CheckBox' { $c.ForeColor = $TH.fg }
    'Label' { switch ($c.Tag) { 'white' { } 'mut' { $c.ForeColor = $TH.mut } 'red' { $c.ForeColor = $COL.bad } 'fg' { $c.ForeColor = $TH.fg } default { } } }
    'TabPage' { $c.UseVisualStyleBackColor = $false; $c.BackColor = $TH.bg }
    'LPCanvas' { $c.BackColor = $TH.card }
    default { $c.BackColor = $TH.bg; $c.ForeColor = $TH.fg }
  }
  foreach ($k in $c.Controls) { Set-Theme $k }
}
function Fix-DisabledBtn($b) { $b.Add_Paint({ param($s, $e) if (-not $s.Enabled) { $g = $e.Graphics; $g.Clear($s.BackColor); $g.DrawRectangle((New-Object Drawing.Pen([Drawing.Color]::FromArgb(120, 135, 160))), 0, 0, $s.Width - 1, $s.Height - 1); [Windows.Forms.TextRenderer]::DrawText($g, $s.Text, $s.Font, $s.ClientRectangle, [Drawing.Color]::FromArgb(160, 172, 194), [Windows.Forms.TextFormatFlags]'HorizontalCenter, VerticalCenter, SingleLine') } }) }   # nut dang tat van doc duoc chu (may that 5510, 13/11: nut Dung bi chim)
function Fix-DisabledAll($c) { foreach ($k in $c.Controls) { if ($k -is [Windows.Forms.Button]) { Fix-DisabledBtn $k }; if ($k.Controls.Count) { Fix-DisabledAll $k } } }
# giu nut do QUET MAY luon do
$bScan.Tag = 'red'
# menu doc ben trai thay cho hang the
$tabs.Appearance = 'FlatButtons'; $tabs.ItemSize = New-Object Drawing.Size(0, 1); $tabs.SizeMode = 'Fixed'
$side = New-Object Windows.Forms.Panel; $side.Dock = 'Left'; $side.Width = 262; $side.BackColor = $TH.side
$logo = New-Object Windows.Forms.Label; $logo.Text = "TEST MÁY`nNHANH"; $logo.Font = New-Object Drawing.Font('Segoe UI', 13, [Drawing.FontStyle]::Bold); $logo.ForeColor = 'White'; $logo.Tag = 'white'; $logo.Location = '18,12'; $logo.AutoSize = $true; $logo.MaximumSize = New-Object Drawing.Size(240, 0)
$logo2 = New-Object Windows.Forms.Label; $logo2.Text = "v$Version · $Build$(if ($Edition -eq 'shop') { ' · định giá' })`nPhát triển bởi laptopplus.vn"; $logo2.ForeColor = [Drawing.Color]::FromArgb(142,163,189); $logo2.Tag = 'navmut'; $logo2.AutoSize = $true; $logo2.MaximumSize = New-Object Drawing.Size(240, 0); $logo2.Location = New-Object Drawing.Point(20, ($logo.Top + $logo.PreferredHeight + 2)); $logo2.Font = New-Object Drawing.Font('Segoe UI', 8)
$side.Controls.AddRange(@($logo, $logo2))
# nut doi giao dien o cuoi menu
$themeBtn = New-Object Windows.Forms.Label; $themeBtn.Size = '262,32'; $themeBtn.AutoEllipsis = $true; $themeBtn.Dock = 'Bottom'; $themeBtn.TextAlign = 'MiddleLeft'; $themeBtn.Padding = '18,0,0,0'; $themeBtn.ForeColor = [Drawing.Color]::FromArgb(142,163,189); $themeBtn.Cursor = 'Hand'; $themeBtn.Tag = 'navmut'
$side.Controls.Add($themeBtn)
$pingNote = New-Object Windows.Forms.Label; $pingNote.Dock = 'Bottom'; $pingNote.Height = 58; $pingNote.Padding = '18,0,6,0'; $pingNote.Text = "Ứng dụng ghi nhận số lượt sử dụng ẩn danh nhằm cải thiện chất lượng và cập nhật phiên bản.`n$Disclaimer"; $pingNote.Font = New-Object Drawing.Font('Segoe UI', 7.5); $pingNote.ForeColor = [Drawing.Color]::FromArgb(160,176,198); $pingNote.Tag = 'navmut'; $side.Controls.Add($pingNote)
if ($script:HasTT) {
  $ttList = @(TT-Load | Where-Object { $_.id -ne 'tmn' -and $_.grp -ne 'Nguồn' })
  $ttN = @($ttList | Where-Object { (TT-State $_) -eq 'dl' }).Count   # dau nho so phan mem chua tai, khong bat bang thong bao
  $tp8 = New-Object Windows.Forms.TabPage($(if ($ttN) { "Công cụ ($ttN chưa tải)" } else { 'Công cụ' })); $tabs.TabPages.Insert(4, $tp8)
  $ttBoard = TT-Board $ttList @{ bg = $TH.bg; card = $TH.card; hot = $TH.navActive; fg = $TH.fg; head = $TH.cyan } $null; $ttBoard.Dock = 'Fill'
  $ttTop = New-Object Windows.Forms.FlowLayoutPanel; $ttTop.Dock = 'Top'; $ttTop.Height = 52; $ttTop.Padding = '12,8,12,0'
  $ttAll = Btn 'Tải sẵn phần mềm' 170; $ttAll.Tag = 'red'; $ttAll.BackColor = $TH.navActive; $ttAll.ForeColor = 'White'
  $ttHint = New-Object Windows.Forms.Label; $ttHint.AutoSize = $true; $ttHint.Margin = '8,9,0,0'; $ttHint.ForeColor = [Drawing.Color]::DimGray; $ttHint.Text = 'Mũi tên xanh: bấm là tự tải bản chính thức rồi mở · chữ i: chỉ có link'
  if ($script:TT) { $script:TT.SetToolTip($ttAll, 'Tải sẵn các phần mềm có mũi tên xanh (từ trang chính thức) để dùng khi không có mạng') }
  $ttAll.Add_Click({ TT-ChooseDownload { $status.Text = $(if (@($script:TTFailed).Count) { "Tải được $($script:TTOk) phần mềm, $(@($script:TTFailed).Count) mục lỗi. Xem cột Trạng thái rồi bấm Tải lại sau." } else { 'Đã tải xong, dùng được khi không có mạng. Mở lại tab để cập nhật dấu.' }) } })   # 14/11: khong bao xong khi co loi
  $ttTop.Controls.AddRange(@($ttAll, $ttHint)); $tp8.Controls.Add($ttBoard); $tp8.Controls.Add($ttTop)
}
$script:NavBtns = @(); $y = $logo2.Top + $logo2.PreferredHeight + 10
foreach ($tp in $tabs.TabPages) {
  if ($script:InPE -and ($tp -eq $tp4 -or $tp -eq $tp5)) { continue }
  $nb = New-Object Windows.Forms.Label; $nb.Text = $tp.Text; $nb.Location = "0,$y"; $nb.Size = '262,34'; $nb.AutoEllipsis = $true; $nb.Padding = '46,0,0,0'; $nb.TextAlign = 'MiddleLeft'; $nb.ForeColor = $TH.navText; $nb.Cursor = 'Hand'; $nb.Tag = $tp; $nb.Font = New-Object Drawing.Font('Segoe UI', 9.5)
  $nb.Add_Click({ $tabs.SelectedTab = $this.Tag; foreach ($o in $script:NavBtns) { $on = ($o -eq $this); $o.BackColor = $(if ($on) { $TH.navActive } else { $TH.side }); $o.ForeColor = $(if ($on) { $TH.navActiveText } else { $TH.navText }); $o.Text = $o.Tag.Text; $o.Invalidate() } })
  $nb.Add_Paint({ param($s, $e) try { $g = $e.Graphics; if ($s.BackColor.ToArgb() -eq $TH.navActive.ToArgb()) { $g.FillRectangle((New-Object Drawing.SolidBrush($TH.red)), 0, 0, 3, $s.Height) }; $t0 = "$($s.Tag.Text)"; $in = $(switch -Regex ($t0) { '^Tổng quan' { 'score' } '^Cấu hình' { 'cpu' } '^Test chức' { 'keyboard' } '^Test sâu' { 'temp' } '^Công cụ' { 'bios' } '^Cứu dữ' { 'disk' } '^Phần mềm' { 'windows' } '^Driver' { 'port' } default { 'info' } }); Draw-TmnIcon $g $in 18 ([int](($s.Height - 16) / 2)) 16 $s.ForeColor } catch {} })
  $side.Controls.Add($nb); $script:NavBtns += $nb; $y += 34
}
# do chu that (font trong USB boot rong hon) -> noi cot trai, cau thong bao du dong
try {
  $need = 0; foreach ($o in $script:NavBtns) { $wq = [Windows.Forms.TextRenderer]::MeasureText($o.Tag.Text, $o.Font).Width + 62; if ($wq -gt $need) { $need = $wq } }
  $wq = [Windows.Forms.TextRenderer]::MeasureText($themeBtn.Text + '   Giao diện: Theo hệ thống', $themeBtn.Font).Width; if ($wq -gt $need) { $need = $wq }
  if ($need -gt $side.Width) { $side.Width = [math]::Min(340, $need); foreach ($o in $script:NavBtns) { $o.Width = $side.Width }; $themeBtn.Width = $side.Width
    $logo.MaximumSize = New-Object Drawing.Size(($side.Width - 22), 0); $logo2.MaximumSize = New-Object Drawing.Size(($side.Width - 22), 0) }
  $pingNote.Height = [Windows.Forms.TextRenderer]::MeasureText($pingNote.Text, $pingNote.Font, (New-Object Drawing.Size(($side.Width - 26), 0)), [Windows.Forms.TextFormatFlags]::WordBreak).Height + 12
} catch {}
$title.Text = 'Chưa quét máy'; $title.Font = New-Object Drawing.Font('Segoe UI', 12, [Drawing.FontStyle]::Bold); $title.Location = '16,8'; $title.Tag = 'white'; $title.AutoSize = $true
$sub.Text = 'Bấm QUÉT MÁY để bắt đầu'; $sub.Tag = 'white'; $sub.AutoSize = $true; $sub.Location = New-Object Drawing.Point(18, ($title.Top + $title.PreferredHeight)); $top.Height = $sub.Top + $sub.PreferredHeight + 8
# o tom tat
$dash = New-Object Windows.Forms.TableLayoutPanel; $dash.Dock = 'Top'; $dash.Height = [int](12 + 14 + [Windows.Forms.TextRenderer]::MeasureText('ÁÔg', (New-Object Drawing.Font('Segoe UI', 8, [Drawing.FontStyle]::Bold))).Height + [Windows.Forms.TextRenderer]::MeasureText('94%', (New-Object Drawing.Font('Segoe UI', 14, [Drawing.FontStyle]::Bold))).Height + 2 * [Windows.Forms.TextRenderer]::MeasureText('ÁÔg', (New-Object Drawing.Font('Segoe UI', 8.5))).Height + 44); $dash.ColumnCount = 5; $dash.RowCount = 1; $dash.Padding = '8,8,8,4'
for ($i = 0; $i -lt 5; $i++) { [void]$dash.ColumnStyles.Add((New-Object Windows.Forms.ColumnStyle('Percent', 20))) }
$script:Tiles = @(@{ k = 'ĐIỂM MÁY'; v = '--'; s = ''; p = 0; c = $TH.cyan; ring = $true }, @{ k = 'Ổ CỨNG'; v = '--'; s = ''; p = 0; c = $COL.ok }, @{ k = 'PIN'; v = '--'; s = ''; p = 0; c = $COL.ok }, @{ k = 'RAM'; v = '--'; s = ''; p = 0; c = $TH.cyan }, @{ k = 'NHIỆT CPU'; v = '--'; s = ''; p = 0; c = $COL.ok })
$script:TileCtl = @()
for ($i = 0; $i -lt 5; $i++) {
  $t = New-Object LPCanvas; $t.Dock = 'Fill'; $t.Margin = '4,4,4,4'; $t.BackColor = $TH.card; $t.Tag = "tile$i"
  $t.Add_Paint({ param($s, $e)
    $idx = [int]("$($s.Tag)" -replace 'tile', ''); $d = $script:Tiles[$idx]; $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $w = $s.Width; $h = $s.Height
    if ($script:STP) { $P = $script:STP; $g.Clear($TH.bg); $cr = ST-RF 4 3 ($w - 9) ($h - 10); ST-Card $g $cr $P.card $P.card2 $P.rad $P.shadow $P.shA $P.edge
      $g.DrawString($d.k, (New-Object Drawing.Font('Segoe UI', 8, [Drawing.FontStyle]::Bold)), (New-Object Drawing.SolidBrush($P.mut)), 16, 14)
      $rd = [math]::Max(40, [math]::Min(56, [math]::Min(($h - 40), [int]($w * 0.28)))); $vw = $(if ($d.ring) { $w - $rd - 34 } else { $w - 28 }); $fsz = 14; $fv = New-Object Drawing.Font('Segoe UI', $fsz, [Drawing.FontStyle]::Bold); while ($fsz -gt 9 -and $g.MeasureString("$($d.v)", $fv).Width -gt $vw) { $fsz -= 1; $fv = New-Object Drawing.Font('Segoe UI', $fsz, [Drawing.FontStyle]::Bold) }
      $vc = $(if ($d.p -gt 0 -and -not $d.ring) { $d.c } else { $P.fg }); $g.DrawString("$($d.v)", $fv, (New-Object Drawing.SolidBrush($vc)), 13, 30); $ys = 32 + [int]$fv.GetHeight($g)
      $sf = New-Object Drawing.StringFormat; $sf.Trimming = 'EllipsisCharacter'; $g.DrawString("$($d.s)", (New-Object Drawing.Font('Segoe UI', 8.5)), (New-Object Drawing.SolidBrush($P.mut)), (ST-RF 16 $ys $vw ([math]::Max(14, $h - $ys - 22))), $sf)
      if ($d.ring) { ST-Ring $g (ST-RF ($w - $rd - 20) 18 $rd $rd) ([double]$d.p) $d.c 7; $g.DrawString("$([math]::Round([double]$d.p))", (New-Object Drawing.Font('Segoe UI', 11, [Drawing.FontStyle]::Bold)), (New-Object Drawing.SolidBrush($P.fg)), (ST-RF ($w - $rd - 20) (18 + $rd / 2 - 10) $rd 22), (& { $q = New-Object Drawing.StringFormat; $q.Alignment = 'Center'; $q })) }
      else { ST-Bar $g 16 ($h - 22) ($w - 33) 6 ([double]"$(@($d.p)[0])") $d.c }
      return }
    $g.FillRectangle((New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.Point(0,0)), (New-Object Drawing.Point($w,0)), $TH.cyan, $TH.card)), 0, 0, $w, 2)
    $g.DrawRectangle((New-Object Drawing.Pen($TH.line)), 0, 0, $w - 1, $h - 1)
    $tin = @{ 'ĐIỂM MÁY' = 'score'; 'Ổ CỨNG' = 'disk'; 'PIN' = 'battery'; 'RAM' = 'ram'; 'NHIỆT CPU' = 'temp'; 'VGA' = 'gpu'; 'CPU' = 'cpu' }["$($d.k)"]; $kx = 10; if ($tin -and (Get-Command Draw-TmnIcon -ErrorAction Ignore)) { Draw-TmnIcon $g $tin 9 8 16 $TH.cyan; $kx = 29 }
    $g.DrawString($d.k, (New-Object Drawing.Font('Segoe UI', 8)), (New-Object Drawing.SolidBrush($TH.mut)), $kx, 10)
    $rd = [math]::Max(36, [math]::Min(64, [math]::Min(($h - 36), [int]($w * 0.30)))); $fsz = if ($d.ring -and ($w - $rd) -lt 150) { 13 } else { 17 }; $fsz = [math]::Min($fsz, 14); $fv = New-Object Drawing.Font('Segoe UI Semibold', $fsz); $vw = $(if ($d.ring) { $w - $rd - 22 } else { $w - 16 }); if ("$($d.v)" -match '[^\d\s%,.\/°CGBTMHz-]{3,}') { $fsz = [math]::Min($fsz, 12); $fv = New-Object Drawing.Font('Segoe UI Semibold', $fsz) }; while ($fsz -gt 9 -and $g.MeasureString("$($d.v)", $fv).Width -gt $vw) { $fsz -= 1; $fv = New-Object Drawing.Font('Segoe UI Semibold', $fsz) }; $g.DrawString("$($d.v)", $fv, (New-Object Drawing.SolidBrush($TH.tileVal)), 8, 26); $ys = 26 + [int]$fv.GetHeight($g) + 2
    $sw = if ($d.ring) { $w - $rd - 26 } else { $w - 16 }
    $sh = if ($d.ring) { 34 } else { 18 }
    $sf = New-Object Drawing.StringFormat; $sf.Trimming = 'EllipsisCharacter'
    $g.DrawString("$($d.s)", (New-Object Drawing.Font('Segoe UI', 8.5)), (New-Object Drawing.SolidBrush($TH.mut)), (New-Object Drawing.RectangleF(10, $ys, $sw, ([math]::Max(14, [math]::Min($sh, ($h - 14 - $ys)))))), $sf)
    if ($d.ring) { $r = New-Object Drawing.Rectangle(($w - $rd - 12), 18, $rd, $rd); $g.DrawArc((New-Object Drawing.Pen($TH.ringTrack, 8)), $r, 0, 360); if ($d.p -gt 0) { $g.DrawArc((New-Object Drawing.Pen($d.c, 8)), $r, -90, [float](3.6 * $d.p)) } }
    else { $g.FillRectangle((New-Object Drawing.SolidBrush($TH.ringTrack)), 10, $h - 10, $w - 20, 4); if ($d.p -gt 0) { $g.FillRectangle((New-Object Drawing.SolidBrush($d.c)), 10, $h - 10, [int](($w - 20) * [math]::Min(100.0, [double]"$(@($d.p)[0])") / 100), 5) } }
  })
  $t.Cursor = 'Hand'; $t.Add_Click({ Show-CompPanel ([int]("$($this.Tag)" -replace 'tile', '')) })
  $dash.Controls.Add($t, $i, 0); $script:TileCtl += $t
}
# ---------------------------------------------------------------- man test linh kien (bam vao o tong quan), kieu CrystalDiskInfo / BatteryInfoView / CPU-Z / HWMonitor
$PX = @{ bg = [Drawing.Color]::FromArgb(46,54,68); card = [Drawing.Color]::FromArgb(58,68,85); line = [Drawing.Color]::FromArgb(82,96,116); fg = [Drawing.Color]::FromArgb(240,244,250)
  mut = [Drawing.Color]::FromArgb(182,196,214); cyan = [Drawing.Color]::FromArgb(0,200,255); ok = [Drawing.Color]::FromArgb(30,200,120); warn = [Drawing.Color]::FromArgb(255,170,0); bad = [Drawing.Color]::FromArgb(255,70,80) }
if ($script:STP) { $PX.bg = $script:STP.bg; $PX.card = $script:STP.card2; $PX.line = $script:STP.line; $PX.fg = $script:STP.fg; $PX.mut = $script:STP.mut; $PX.cyan = $script:STP.acc }   # man chi tiet cung tong
function PxFont([string[]]$names, [single]$size, $style = 'Regular') {
  $have = @([Drawing.FontFamily]::Families | ForEach-Object { $_.Name })
  foreach ($n in $names) { if ($have -contains $n) { return New-Object Drawing.Font($n, $size, [Drawing.FontStyle]$style) } }
  return New-Object Drawing.Font('Segoe UI', $size, [Drawing.FontStyle]$style)
}
$PXF = @{ mono = (PxFont @('Cascadia Mono','Consolas','Lucida Console','Courier New') 10); monoB = (PxFont @('Cascadia Mono','Consolas','Lucida Console','Courier New') 10 'Bold')
  big = (PxFont @('Segoe UI Semibold','Segoe UI') 26 'Bold'); h = (PxFont @('Segoe UI Semibold','Segoe UI') 13); s = (PxFont @('Segoe UI') 9); lab = (PxFont @('Segoe UI') 8.5) }
$PXvn = [Globalization.CultureInfo]::GetCultureInfo('vi-VN')
function PxStateColor($p) { if ($p -ge 80) { $PX.ok } elseif ($p -ge 50) { $PX.warn } else { $PX.bad } }
# ve icon don gian bang GDI (WinPE khong co font icon)
function Draw-PxIcon($g, [string]$kind, [int]$x, [int]$y, [int]$s, $c) {
  $pen = New-Object Drawing.Pen($c, 2); $br = New-Object Drawing.SolidBrush($c)
  switch ($kind) {
    'disk' { $g.DrawRectangle($pen, $x, $y + $s*0.15, $s, $s*0.7); $g.DrawEllipse($pen, $x + $s*0.55, $y + $s*0.3, $s*0.3, $s*0.3); $g.FillRectangle($br, $x + $s*0.12, $y + $s*0.62, $s*0.3, 3) }
    'bat'  { $g.DrawRectangle($pen, $x, $y + $s*0.25, $s*0.85, $s*0.5); $g.FillRectangle($br, $x + $s*0.85, $y + $s*0.4, $s*0.12, $s*0.2); $g.FillRectangle($br, $x + 4, $y + $s*0.25 + 4, $s*0.5, $s*0.5 - 7) }
    'ram'  { $g.DrawRectangle($pen, $x, $y + $s*0.25, $s, $s*0.4); for ($i = 0; $i -lt 6; $i++) { $g.FillRectangle($br, $x + 3 + $i * ($s/6.3), $y + $s*0.68, $s/12, $s*0.14) }; for ($i = 0; $i -lt 3; $i++) { $g.FillRectangle($br, $x + 5 + $i * ($s/3.2), $y + $s*0.33, $s/5, $s*0.22) } }
    'cpu'  { $g.DrawRectangle($pen, $x + $s*0.2, $y + $s*0.2, $s*0.6, $s*0.6); $g.FillRectangle($br, $x + $s*0.38, $y + $s*0.38, $s*0.24, $s*0.24); for ($i = 0; $i -lt 3; $i++) { $o = $s*0.3 + $i*$s*0.2; $g.DrawLine($pen, $x + $o, $y, $x + $o, $y + $s*0.2); $g.DrawLine($pen, $x + $o, $y + $s*0.8, $x + $o, $y + $s); $g.DrawLine($pen, $x, $y + $o, $x + $s*0.2, $y + $o); $g.DrawLine($pen, $x + $s*0.8, $y + $o, $x + $s, $y + $o) } }
    default { $g.DrawEllipse($pen, $x, $y, $s, $s); $g.DrawArc((New-Object Drawing.Pen($c, 4)), $x + 5, $y + 5, $s - 10, $s - 10, -90, 270) }
  }
}
# khung chung: header (icon + tieu de), vung noi dung, thanh nut test
function New-PxForm([string]$title, [string]$sub, [string]$icon) {
  $f = New-Object Windows.Forms.Form; $f.Text = "$AppName · $title"; $f.Size = '1100,660'; $f.MinimumSize = '900,560'; $f.StartPosition = 'CenterParent'; $f.BackColor = $PX.bg; $f.ForeColor = $PX.fg; $f.KeyPreview = $true
  $f.Add_KeyDown({ if ($_.KeyCode -eq 'Escape') { $this.Close() } })
  $hd = New-Object LPCanvas; $hd.Dock = 'Top'; $hd.Height = 64; $hd.BackColor = $PX.bg; $hd.Tag = @($title, $sub, $icon)
  $hd.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $t = $s.Tag
    Draw-PxIcon $g $t[2] 18 14 36 $PX.cyan
    $g.DrawString($t[0], $PXF.h, (New-Object Drawing.SolidBrush($PX.fg)), 66, 12); $g.DrawString($t[1], $PXF.s, (New-Object Drawing.SolidBrush($PX.mut)), 67, 36)
    $g.FillRectangle((New-Object Drawing.Drawing2D.LinearGradientBrush((New-Object Drawing.Point(0,0)), (New-Object Drawing.Point($s.Width,0)), $PX.cyan, $PX.bg)), 0, $s.Height - 2, $s.Width, 2) })
  $bar = New-Object Windows.Forms.FlowLayoutPanel; $bar.Dock = 'Bottom'; $bar.Height = 56; $bar.Padding = '14,10,14,8'; $bar.BackColor = $PX.card
  $body = New-Object Windows.Forms.Panel; $body.Dock = 'Fill'; $body.Padding = '14,12,14,10'; $body.BackColor = $PX.bg
  $f.Controls.Add($body); $f.Controls.Add($bar); $f.Controls.Add($hd)
  return @{ form = $f; body = $body; bar = $bar }
}
function Add-PxBtn($bar, [string]$text, [scriptblock]$act, [string]$testId) {
  $b = New-Object Windows.Forms.Button; $b.Text = $text; $b.AutoSize = $false; $b.Size = '190,36'; $b.FlatStyle = 'Flat'; $b.BackColor = [Drawing.Color]::FromArgb(0,90,130); $b.ForeColor = 'White'
  $b.FlatAppearance.BorderColor = $PX.cyan; $b.Font = $PXF.s; $b.Margin = '0,0,10,0'; $b.Tag = @{ act = $act; id = $testId }
  $b.Add_Click({ $tg = $this.Tag; $frm = $this.FindForm(); try { & $tg.act } catch { Write-AppLog "PANEL TEST: $($_.Exception.Message)" }; if ($frm -and -not $frm.IsDisposed) { $frm.Invalidate($true) } })
  $bar.Controls.Add($b)
}
# luoi nhan / gia tri font may
function Add-PxGrid($parent, $pairs, [int]$x, [int]$y, [int]$w, [int]$labW = 170) {
  $cv = New-Object LPCanvas; $cv.Location = "$x,$y"; $cv.Size = "$w,$([math]::Max(30, 24 * @($pairs).Count + 8))"; $cv.BackColor = $PX.card; $cv.Tag = @{ p = @($pairs); lw = $labW }
  $cv.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.TextRenderingHint = 'ClearTypeGridFit'; $yy = 6; $lw = $s.Tag.lw
    foreach ($p in $s.Tag.p) { $c = if ($p.c) { $p.c } else { $PX.fg }
      $g.DrawString("$($p.l)", $PXF.lab, (New-Object Drawing.SolidBrush($PX.mut)), 10, $yy + 2)
      $sf = New-Object Drawing.StringFormat; $sf.Trimming = 'EllipsisCharacter'; $sf.FormatFlags = 'NoWrap'
      $g.DrawString("$($p.v)", $PXF.mono, (New-Object Drawing.SolidBrush($c)), (New-Object Drawing.RectangleF($lw, $yy, ($s.Width - $lw - 8), 22)), $sf)
      $g.DrawLine((New-Object Drawing.Pen($PX.line)), 10, $yy + 22, $s.Width - 10, $yy + 22); $yy += 24 } })
  $parent.Controls.Add($cv); return $cv
}
function PxP($l, $v, $c) { [pscustomobject]@{ l = $l; v = $v; c = $c } }
function Add-ToolBtns($bar, [string[]]$ids) {
  if (-not $script:HasTT) { return }
  foreach ($id in $ids) { $t = TT-Get $id; if (-not $t) { continue }; $st = TT-State $t; if (-not $st -or $st -eq 'link') { continue }
    $b = New-Object Windows.Forms.Button; $b.Text = ' ' + $(if ($t.label) { $t.label } else { $t.name -replace ' \(.*\)$', '' }); $b.Image = TT-Icon $t 20; $b.TextImageRelation = 'ImageBeforeText'; $b.ImageAlign = 'MiddleLeft'
    $b.AutoSize = $false; $b.Size = '180,36'; $b.FlatStyle = 'Flat'; $b.BackColor = $PX.card; $b.ForeColor = $PX.fg; $b.FlatAppearance.BorderColor = $PX.line; $b.Font = $PXF.s; $b.Margin = '0,0,10,0'; $b.Tag = $t
    if ($script:TT) { $script:TT.SetToolTip($b, (TT-Tip $t)) }; $b.Add_Click({ TT-Run $this.Tag $this }); $bar.Controls.Add($b) }
}
# tieu de cot ListView nen toi (mac dinh Windows ve trang)
function Set-PxListView($lv) {
  $lv.OwnerDraw = $true
  $lv.Add_DrawColumnHeader({ param($s, $e) $e.Graphics.FillRectangle((New-Object Drawing.SolidBrush($PX.bg)), $e.Bounds)
    $e.Graphics.DrawString($e.Header.Text, $PXF.lab, (New-Object Drawing.SolidBrush($PX.cyan)), ($e.Bounds.X + 4), ($e.Bounds.Y + 4))
    $e.Graphics.DrawLine((New-Object Drawing.Pen($PX.line)), $e.Bounds.Left, ($e.Bounds.Bottom - 1), $e.Bounds.Right, ($e.Bounds.Bottom - 1)) })
  $lv.Add_DrawItem({ param($s, $e) $e.DrawDefault = $true })
  $lv.Add_DrawSubItem({ param($s, $e) $e.DrawDefault = $true })
}
# o "hero": vong tron % + chu to
function Add-PxHero($parent, [int]$x, [int]$y, [string]$big, [string]$lab, [double]$pct, $col, [string]$foot) {
  $cv = New-Object LPCanvas; $cv.Location = "$x,$y"; $cv.Size = '250,250'; $cv.BackColor = $PX.card; $cv.Tag = @{ big = $big; lab = $lab; p = $pct; c = $col; foot = $foot }
  $cv.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'; $t = $s.Tag
    $r = New-Object Drawing.Rectangle(35, 22, 180, 180)
    if ($script:STP) { $g.Clear($PX.bg); ST-Card $g (ST-RF 3 3 ($s.Width - 7) ($s.Height - 8)) $script:STP.card $script:STP.card2 $script:STP.rad 4 80 $script:STP.edge; $tr = New-Object Drawing.Pen([Drawing.Color]::FromArgb(40, 255, 255, 255), 14); $g.DrawArc($tr, $r, 135, 270)
      if ($t.p -gt 0) { $sw = [float](2.7 * [math]::Min(100, $t.p)); for ($k = 3; $k -ge 1; $k--) { $pg = New-Object Drawing.Pen([Drawing.Color]::FromArgb(20 * (4 - $k), $t.c.R, $t.c.G, $t.c.B), (14 + $k * 6)); $pg.StartCap = 'Round'; $pg.EndCap = 'Round'; $g.DrawArc($pg, $r, 135, $sw) }; $pn = New-Object Drawing.Pen($t.c, 14); $pn.StartCap = 'Round'; $pn.EndCap = 'Round'; $g.DrawArc($pn, $r, 135, $sw) } }
    else { $g.DrawArc((New-Object Drawing.Pen($PX.line, 14)), $r, 135, 270)
    if ($t.p -gt 0) { $g.DrawArc((New-Object Drawing.Pen($t.c, 14)), $r, 135, [float](2.7 * [math]::Min(100, $t.p))) } }
    $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'
    $g.DrawString($t.big, $PXF.big, (New-Object Drawing.SolidBrush($t.c)), (New-Object Drawing.RectangleF(0, 82, 250, 50)), $sf)
    $g.DrawString($t.lab, $PXF.s, (New-Object Drawing.SolidBrush($PX.fg)), (New-Object Drawing.RectangleF(0, 128, 250, 20)), $sf)
    $g.DrawString($t.foot, $PXF.lab, (New-Object Drawing.SolidBrush($PX.mut)), (New-Object Drawing.RectangleF(8, 212, 234, 34)), $sf) })
  $parent.Controls.Add($cv); return $cv
}
function PxTestTxt([string[]]$ids) { (@(foreach ($id in $ids) { $x = $script:TRes[$id]; $n = (T $id).name; if ($x) { "${n}: $(switch ($x.s) { 'ok' { 'ĐẠT' } 'warn' { 'LƯU Ý' } 'bad' { 'LỖI' } default { '—' } })" } else { "${n}: chưa test" } }) -join '   |   ') }

function Show-DiskPanel {
  $d = $script:Data; $sm = @($d.smart)
  $u = New-PxForm 'Ổ CỨNG' 'Sức khoẻ, SMART, test tốc độ và bề mặt' 'disk'; $b = $u.body
  if (-not $sm.Count) { [void](Add-PxGrid $b @((A $d.disks) | ForEach-Object { PxP $_.name "$($_.gb) GB · $($_.media) $($_.bus) · $($_.health)" }) 0 0 900) }
  $y = 0
  foreach ($k in $sm) {
    $hp = if ($null -ne (Disk-Health $k)) { [double](Disk-Health $k) } else { 0 }; $st = if ($k.passed -eq $false -or $k.cdiStatus -eq 'Bad') { 'HỎNG' } elseif ($hp -ge 80) { 'TỐT' } elseif ($hp -ge 50) { 'CẨN THẬN' } else { 'XẤU' }
    $col = if ($k.passed -eq $false) { $PX.bad } else { PxStateColor $hp }
    [void](Add-PxHero $b 0 $y "$hp%" $st $hp $col "$(if ($k.temp) { "$($k.temp)°C · " })$($k.gb) GB`ntheo $(Disk-Src $k)")
    $pairs = @( (PxP 'Model' $k.name), (PxP 'Serial' $k.serial), (PxP 'Firmware' $k.fw), (PxP 'Chuẩn' "$($k.proto) $($k.iface) $($k.sata)".Trim()), (PxP 'Dung lượng' "$($k.gb) GB"),
      (PxP 'Giờ chạy' "$($k.hours) giờ"), (PxP 'Số lần bật' "$($k.cycles)"), (PxP 'Đã ghi' "$(if ($k.tbw) { "$($k.tbw) TB" } else { '—' })"),
      (PxP 'Tuổi thọ còn ~' "$(if ($k.leftTB) { "$($k.leftTB) TB ghi" } else { '—' })"), (PxP 'Nhiệt độ' "$(if ($k.temp) { "$($k.temp) °C" } else { '—' })" $(if ($k.temp -gt 60) { $PX.warn })) )
    if ($k.proto -match 'NVMe') { $pairs += @( (PxP 'Lỗi media' "$([int]$k.mediaErr)" $(if ($k.mediaErr -gt 0) { $PX.bad })), (PxP 'Dự phòng còn' "$($k.spare)%"), (PxP 'Tắt máy đột ngột' "$($k.unsafe)"), (PxP 'Cảnh báo nghiêm trọng' "$([int]$k.critical)" $(if ($k.critical -gt 0) { $PX.bad })) ) }
    else { $pairs += @( (PxP 'Sector hỏng (realloc)' "$([int]$k.realloc)" $(if ($k.realloc -gt 0) { $PX.warn })), (PxP 'Sector chờ (pending)' "$([int]$k.pending)" $(if ($k.pending -gt 0) { $PX.bad })), (PxP 'Không sửa được' "$([int]$k.uncorrect)" $(if ($k.uncorrect -gt 0) { $PX.bad })) ) }
    $gr = Add-PxGrid $b $pairs 264 $y 640 200
    $y += [math]::Max(262, $gr.Height + 12)
  }
  $tl = New-Object Windows.Forms.Label; $tl.Location = "0,$y"; $tl.AutoSize = $true; $tl.ForeColor = $PX.mut; $tl.Font = $PXF.s; $tl.Text = PxTestTxt @('disk','diskw','smartst'); $b.Controls.Add($tl); $b.AutoScroll = $true; $script:PxTl = $tl
  Add-PxBtn $u.bar 'Quét bề mặt (chỉ đọc)' $runDisk 'disk'; Add-PxBtn $u.bar 'Tốc độ đọc / ghi' $runDiskW 'diskw'; Add-PxBtn $u.bar 'SMART tự kiểm' $runSmartSt 'smartst'; Add-ToolBtns $u.bar @('cdi', 'cdm')
  $u.form.Add_Activated({ if ($script:PxTl -and -not $script:PxTl.IsDisposed) { $script:PxTl.Text = PxTestTxt @('disk','diskw','smartst') } })
  return $u.form
}

function Read-PxBattery {
  $o = @{}; $c = Open-LHM; if (-not $c) { return $o }
  foreach ($h in $c.Hardware) { if ("$($h.HardwareType)" -ne 'Battery') { continue }; $h.Update(); foreach ($s in $h.Sensors) { if ($null -ne $s.Value) { $o[$s.Name] = [double]$s.Value } }; break }
  return $o
}
function Show-BatteryPanel {
  $d = $script:Data; $bt = @(@($d.bat) | Where-Object { $_.design }) | Select-Object -First 1
  $u = New-PxForm 'PIN' 'Độ chai, dung lượng, sạc / xả trực tiếp' 'bat'; $b = $u.body
  if (-not $bt) { [void](Add-PxGrid $b @((PxP 'Pin' 'Không đọc được pin' $PX.warn), (PxP 'Gợi ý' 'Máy đã tháo pin, pin hỏng, hoặc BIOS không báo')) 0 0 900) }
  else {
    $hp = [math]::Round($bt.full * 100 / $bt.design)
    [void](Add-PxHero $b 0 0 "Chai $([math]::Max(0,100-$hp))%" $($lv3 = Bat-Level ([math]::Max(0,100-$hp)); if ($lv3) { $lv3 } else { 'Thực tế / thiết kế' }) $hp $(if ((100 - $hp) -ge $BatWarnWear) { $PX.warn } else { $PX.cyan }) "$(([double]$bt.full).ToString('N0', $PXvn)) / $(([double]$bt.design).ToString('N0', $PXvn)) mWh")
    $pairs = @( (PxP 'Hãng / mã pin' "$($bt.maker) $($bt.name)".Trim()), (PxP 'Loại' $(if ($bt.chem) { $bt.chem } else { '—' })), (PxP 'Serial' $(if ($bt.serial) { $bt.serial } else { '—' })),
      (PxP 'Dung lượng thiết kế' "$(([double]$bt.design).ToString('N0', $PXvn)) mWh"), (PxP 'Dung lượng thực tế' "$(([double]$bt.full).ToString('N0', $PXvn)) mWh"),
      (PxP 'Số lần sạc' $(if ($bt.cycles -gt 0) { "$($bt.cycles)" } else { 'máy không báo' })) )
    [void](Add-PxGrid $b $pairs 264 0 640 200)
    # bieu do song: % pin + cong suat sac/xa, cap nhat 1 giay
    $script:PxBat = @{ pct = New-Object System.Collections.ArrayList; w = New-Object System.Collections.ArrayList; now = @{} }
    $ch = New-Object LPCanvas; $script:PxBatCh = $ch; $ch.Location = '264,160'; $ch.Size = '640,200'; $ch.BackColor = $PX.card; $b.Controls.Add($ch)
    $ch.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $w = $s.Width; $h = $s.Height; $P = $script:PxBat
      for ($i = 1; $i -lt 4; $i++) { $g.DrawLine((New-Object Drawing.Pen($PX.line)), 40, 20 + ($h - 40) * $i / 4, $w - 10, 20 + ($h - 40) * $i / 4) }
      $n = $P.pct.Count
      if ($n -gt 1) { $pts = @(for ($i = 0; $i -lt $n; $i++) { New-Object Drawing.PointF((40 + ($w - 50) * $i / [math]::Max(59, $n - 1)), (20 + ($h - 40) * (1 - $P.pct[$i] / 100))) }); $g.DrawLines((New-Object Drawing.Pen($PX.ok, 2)), [Drawing.PointF[]]$pts)
        $mx = [math]::Max(5, ($P.w | Measure-Object -Maximum).Maximum); $pts2 = @(for ($i = 0; $i -lt $n; $i++) { New-Object Drawing.PointF((40 + ($w - 50) * $i / [math]::Max(59, $n - 1)), (20 + ($h - 40) * (1 - [math]::Abs($P.w[$i]) / ($mx * 1.2)))) }); $g.DrawLines((New-Object Drawing.Pen($PX.cyan, 2)), [Drawing.PointF[]]$pts2) }
      $nw = $P.now; $rate = [double]$nw['Charge/Discharge Rate']; $lvl = $nw['Charge Level']
      $rem = $nw['Remaining Capacity']; $txt = "PIN $(if ($null -ne $lvl) { [math]::Round($lvl) } else { '--' })%$(if ($rem) { ' · ' + ([double]$rem).ToString('N0', $PXvn) + ' mWh' })    $(if ($rate -gt 0.05) { 'SẠC' } elseif ($rate -lt -0.05) { 'XẢ' } else { 'NGHỈ' }) $([math]::Abs([math]::Round($rate, 1))) W    $([math]::Round([double]$nw['Voltage'], 2)) V"
      $g.DrawString($txt, $PXF.monoB, (New-Object Drawing.SolidBrush($PX.fg)), 44, 2)
      $g.DrawString('— % pin', $PXF.lab, (New-Object Drawing.SolidBrush($PX.ok)), $w - 150, $h - 18); $g.DrawString('— công suất', $PXF.lab, (New-Object Drawing.SolidBrush($PX.cyan)), $w - 85, $h - 18) })
    $tm = New-Object Windows.Forms.Timer; $tm.Interval = 1000
    $tm.Add_Tick({ $v = Read-PxBattery; $P = $script:PxBat; $P.now = $v
      if ($script:Data) { if ($v['Remaining Capacity']) { $script:Data.batRem = [int]$v['Remaining Capacity'] }; if ($null -ne $v['Charge Level']) { $script:Data.batNow = [int][math]::Round($v['Charge Level']) } }
      if ($null -ne $v['Charge Level']) { [void]$P.pct.Add([double]$v['Charge Level']); [void]$P.w.Add([double]$v['Charge/Discharge Rate']); if ($P.pct.Count -gt 60) { $P.pct.RemoveAt(0); $P.w.RemoveAt(0) } }
      if ($script:PxBatCh -and -not $script:PxBatCh.IsDisposed) { $script:PxBatCh.Invalidate() } })
    $script:PxBatTm = $tm; $u.form.Add_Shown({ $script:PxBatTm.Start() }); $u.form.Add_FormClosed({ $script:PxBatTm.Stop(); $script:PxBatTm.Dispose() })
    $tl = New-Object Windows.Forms.Label; $tl.Location = '264,370'; $tl.AutoSize = $true; $tl.ForeColor = $PX.mut; $tl.Font = $PXF.s; $tl.Text = 'Rút sạc để xem công suất xả thật · ' + (PxTestTxt @('charge','batlog')); $b.Controls.Add($tl)
  }
  Add-PxBtn $u.bar 'Đo pin thực tế' $runBat 'batlog'; Add-PxBtn $u.bar 'Kiểm tra sạc' $runCharge 'charge'; Add-ToolBtns $u.bar @('bativ')
  return $u.form
}

function Show-RamPanel {
  $d = $script:Data; $rams = @(foreach ($x in (A $d.ram)) { $x }); $slots = [math]::Max([int]@($d.ramSlots)[0], $rams.Count)
  $u = New-PxForm 'RAM' 'Từng khe RAM, bus, hãng, test lỗi RAM' 'ram'; $b = $u.body
  $use = if ($slots) { [math]::Round($rams.Count * 100 / $slots) } else { 100 }
  $run = @($rams | ForEach-Object { [int](@($_.mhz)[0]) } | Where-Object { $_ -gt 0 } | Sort-Object | Select-Object -First 1)
  [void](Add-PxHero $b 0 0 "$($d.ramGB) GB" "$($rams.Count)/$slots khe · $(@($rams)[0].type)" $use $PX.cyan "$(if ($run.Count) { "chạy $($run[0]) MHz" })")
  $slD = $null; try { $slD = Find-Slot $d } catch {}
  $x = 264; $i = 0
  for ($k = 0; $k -lt [math]::Max(1, $slots); $k++) {
    $m = if ($k -lt $rams.Count) { $rams[$k] } else { $null }
    $cv = New-Object LPCanvas; $cv.Location = "$($x + ($i % 2) * 322),$([math]::Floor($i / 2) * 132)"; $cv.Size = '312,122'; $cv.BackColor = $PX.card; $cv.Tag = $m; $cv.AccessibleName = "KHE $($k + 1)"
    $cv.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'ClearTypeGridFit'; $m = $s.Tag
      $c = if ($m) { $PX.cyan } else { $PX.line }; $g.FillRectangle((New-Object Drawing.SolidBrush($c)), 0, 0, 4, $s.Height)
      Draw-PxIcon $g 'ram' 14 10 30 $c
      $g.DrawString("$(if ($m -and $m.slot) { $m.slot } else { $s.AccessibleName })", $PXF.s, (New-Object Drawing.SolidBrush($PX.mut)), 52, 10)
      if ($m) { $g.DrawString("$($m.gb) GB $($m.type)", $PXF.h, (New-Object Drawing.SolidBrush($PX.fg)), 52, 28)
        $g.DrawString("$($m.mhz) MHz (tối đa $($m.maxMhz))", $PXF.mono, (New-Object Drawing.SolidBrush($PX.fg)), 14, 62)
        $g.DrawString("$($m.maker) $($m.part)".Trim(), $PXF.mono, (New-Object Drawing.SolidBrush($PX.mut)), (New-Object Drawing.RectangleF(14, 86, ($s.Width - 20), 22))) }
      else { $g.DrawString('TRỐNG', $PXF.h, (New-Object Drawing.SolidBrush($PX.mut)), 52, 28); $g.DrawString('có thể gắn thêm RAM', $PXF.s, (New-Object Drawing.SolidBrush($PX.mut)), 14, 66) } })
    $b.Controls.Add($cv); $i++
  }
  $mx = @(); if ($slD -and $slD.ramMax) { $mx += "$($slD.ramMax) (thông số hãng)" }; if ($d.ramMaxGB) { $mx += "$($d.ramMaxGB) GB (BIOS ghi)" }
  $yy = [math]::Ceiling([math]::Max(1, $slots) / 2) * 132 + 4
  [void](Add-PxGrid $b @((PxP 'Hỗ trợ tối đa' $(if ($mx.Count) { $mx -join ' · ' } else { '—' })), (PxP 'Test RAM' (PxTestTxt @('ram'))), (PxP 'Test RAM kỹ' 'Memtest86+: khởi động lại, chọn "Test RAM (Memtest86+)" trên menu USB')) 264 $yy 634 160)
  $b.AutoScroll = $true
  Add-PxBtn $u.bar 'Test RAM' $runRam 'ram'; Add-ToolBtns $u.bar @('memtest')
  return $u.form
}

function Show-SensorPanel {
  $u = New-PxForm 'NHIỆT ĐỘ VÀ CẢM BIẾN' 'Cập nhật mỗi giây · thấp nhất / cao nhất · test nóng' 'cpu'; $b = $u.body
  $script:PxSen = @{ min = @{}; max = @{}; cur = @(); cpu = $null }
  $hero = New-Object LPCanvas; $hero.Location = '0,0'; $hero.Size = '250,250'; $hero.BackColor = $PX.card; $b.Controls.Add($hero)
  $hero.Add_Paint({ param($s, $e) $g = $e.Graphics; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'; $t = $script:PxSen.cpu
    $p = if ($t) { [math]::Min(100, $t) } else { 0 }; $c = if (-not $t) { $PX.mut } elseif ($t -le 60) { $PX.ok } elseif ($t -le 85) { $PX.warn } else { $PX.bad }
    $r = New-Object Drawing.Rectangle(35, 22, 180, 180); $g.DrawArc((New-Object Drawing.Pen($PX.line, 14)), $r, 135, 270); if ($p) { $g.DrawArc((New-Object Drawing.Pen($c, 14)), $r, 135, [float](2.7 * $p)) }
    $sf = New-Object Drawing.StringFormat; $sf.Alignment = 'Center'
    $g.DrawString($(if ($t) { "$([math]::Round($t))°C" } else { '--' }), $PXF.big, (New-Object Drawing.SolidBrush($c)), (New-Object Drawing.RectangleF(0, 82, 250, 50)), $sf)
    $g.DrawString('Nhiệt CPU', $PXF.s, (New-Object Drawing.SolidBrush($PX.fg)), (New-Object Drawing.RectangleF(0, 128, 250, 20)), $sf)
    $g.DrawString($(if ($t) { 'dưới 60°C lúc nghỉ là tốt' } else { 'không đọc được cảm biến CPU' }), $PXF.lab, (New-Object Drawing.SolidBrush($PX.mut)), (New-Object Drawing.RectangleF(8, 212, 234, 34)), $sf) })
  $lv = New-Object Windows.Forms.ListView; $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.Location = '264,0'; $lv.Size = '660,440'; $lv.Anchor = 'Top,Left,Right,Bottom'; $lv.BorderStyle = 'None'
  $lv.BackColor = $PX.card; $lv.ForeColor = $PX.fg; $lv.Font = $PXF.mono; $lv.HeaderStyle = 'Nonclickable'
  foreach ($c in @(@('Cảm biến', 330), @('Hiện tại', 105), @('Thấp nhất', 105), @('Cao nhất', 105))) { [void]$lv.Columns.Add($c[0], $c[1]) }
  Set-PxListView $lv; $b.Controls.Add($lv); $script:PxSenLv = $lv; $script:PxSenHero = $hero
  $unit = { param($ty) switch ($ty) { 'Temperature' { '°C' } 'Fan' { 'rpm' } 'Power' { 'W' } 'Voltage' { 'V' } 'Clock' { 'MHz' } 'Load' { '%' } default { '' } } }
  $tick = {
    $sn = @(Get-Sensors | Where-Object { $_.hwType -ne 'Memory' -and ($_.type -in 'Temperature','Fan','Power','Clock' -or ($_.type -eq 'Load' -and $_.name -match 'Total|GPU Core')) -and -not ($_.type -eq 'Clock' -and $_.value -le 0) })
    $S = $script:PxSen; $t = $sn | Where-Object { $_.hwType -eq 'Cpu' -and $_.type -eq 'Temperature' -and $_.name -match 'Package|Tctl|Core Max|Average' } | Select-Object -First 1; $S.cpu = $(if ($t) { $t.value } else { try { $tz = Get-CimInstance -Namespace root/wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop | Sort-Object CurrentTemperature -Descending | Select-Object -First 1; if ($tz -and $tz.CurrentTemperature -gt 2732) { [math]::Round($tz.CurrentTemperature / 10 - 273.15, 1) } } catch {} })
    if (-not $S.cpu) { try { if (-not $script:NdSb) { $ndF = Join-Path $Root 'tools\nhiet-do-du-phong.ps1'; if (Test-Path $ndF) { $script:NdSb = [scriptblock]::Create((Get-Content -Raw -Encoding UTF8 $ndF) + "`nLay-NhietCpuDuPhong") } }; if ($script:NdSb) { $nd = & $script:NdSb; if ($nd) { $S.cpu = $nd.Do } } } catch {} }
    $lv = $script:PxSenLv; if (-not $lv -or $lv.IsDisposed) { return }; $lv.BeginUpdate(); $lv.Items.Clear()
    foreach ($x in $sn) { $k = "$($x.hw)|$($x.name)|$($x.type)"; if (-not $S.min.ContainsKey($k) -or $x.value -lt $S.min[$k]) { $S.min[$k] = $x.value }; if (-not $S.max.ContainsKey($k) -or $x.value -gt $S.max[$k]) { $S.max[$k] = $x.value }
      $uu = switch ($x.type) { 'Temperature' { '°C' } 'Fan' { 'rpm' } 'Power' { 'W' } 'Voltage' { 'V' } 'Clock' { 'MHz' } 'Load' { '%' } default { '' } }; $it = New-Object Windows.Forms.ListViewItem("$($x.hw) · $($x.name)")
      foreach ($vv in @($x.value, $S.min[$k], $S.max[$k])) { [void]$it.SubItems.Add("$([math]::Round($vv, 1)) $uu") }
      if ($x.type -eq 'Temperature' -and $x.value -gt 85) { $it.ForeColor = $PX.bad } elseif ($x.type -eq 'Temperature' -and $x.value -gt 70) { $it.ForeColor = $PX.warn }
      [void]$lv.Items.Add($it) }
    if (-not $sn.Count) { [void]$lv.Items.Add((New-Object Windows.Forms.ListViewItem('Không đọc được cảm biến (thiếu quyền quản trị hoặc máy không hỗ trợ)'))) }
    $lv.EndUpdate(); $script:PxSenHero.Invalidate()
  }
  $script:PxSenTick = $tick
  $tm = New-Object Windows.Forms.Timer; $tm.Interval = 1000; $tm.Add_Tick($tick)
  $script:PxSenTm = $tm; $u.form.Add_Shown({ & $script:PxSenTick; $script:PxSenTm.Start() }); $u.form.Add_FormClosed({ $script:PxSenTm.Stop(); $script:PxSenTm.Dispose() })
  $tl = New-Object Windows.Forms.Label; $tl.Location = '0,262'; $tl.Size = '250,120'; $tl.ForeColor = $PX.mut; $tl.Font = $PXF.s; $tl.Text = (PxTestTxt @('stress','cpubench','gpu')) -replace '   \|   ', "`n"; $b.Controls.Add($tl)
  Add-PxBtn $u.bar 'Test nóng CPU' $runStress 'stress'; Add-PxBtn $u.bar 'Test nóng CPU+GPU' { $script:StressGpu = $true; & $runStress } 'stress'; Add-PxBtn $u.bar 'Điểm hiệu năng CPU' $runBench 'cpubench'; Add-PxBtn $u.bar 'Card đồ hoạ (GPU)' { Show-CompPanel 5 } ''; Add-ToolBtns $u.bar @('lhm')
  $sl = New-Object Windows.Forms.Label; $sl.Text = 'Số đo theo thư viện LibreHardwareMonitor 0.9.6'; $sl.AutoSize = $true; $sl.ForeColor = $PX.mut; $sl.Font = $PXF.lab; $sl.Location = '0,392'; $b.Controls.Add($sl)
  return $u.form
}

function Show-GpuPanel {
  $d = $script:Data; $gp = @(foreach ($x in (A $d.gpu)) { $x })
  $u = New-PxForm 'CARD ĐỒ HOẠ' 'Card rời / onboard, VRAM, driver, màn hình, mã PCI' 'cpu'; $b = $u.body
  # ma PCI (VEN/DEV) doc tu PnP: van biet hang card khi USB boot chua co driver
  $pci = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { $_.PNPClass -eq 'Display' -or ("$($_.DeviceID)" -like 'PCI\*' -and (@($_.CompatibleID) -match 'CC_03').Count) } | ForEach-Object { $h = "$(@($_.HardwareID)[0])"; $v = if ($h -match 'VEN_(\w{4})') { switch ($matches[1]) { '10DE' { 'NVIDIA' } '8086' { 'Intel' } '1002' { 'AMD' } '1022' { 'AMD' } default { $matches[1] } } } else { '' }
    [pscustomobject]@{ name = "$($_.Name)"; ven = $v; id = $(if ($h -match '(VEN_\w{4}&DEV_\w{4})') { $matches[1] } else { $h }); err = [int]$_.ConfigManagerErrorCode } })
  $y = 0; $i = 0
  foreach ($q in $pci) {
    $g = $gp | Where-Object { $_.name -eq $q.name } | Select-Object -First 1
    $disc = ($q.ven -match 'NVIDIA|AMD') -and ($q.name -notmatch 'Radeon\(TM\) Graphics|Vega \d Graphics')
    $pairs = @( (PxP 'Tên' $q.name), (PxP 'Hãng chip' $(if ($q.ven) { $q.ven } else { '—' })), (PxP 'Loại' $(if ($disc) { 'Card rời' } else { 'Onboard (chung CPU)' }) $(if ($disc) { $PX.cyan })),
      (PxP 'Mã PCI' $q.id), (PxP 'VRAM' $(if ($g -and $g.vramGB) { "$($g.vramGB) GB" } else { '—' })),
      (PxP 'Driver' $(if ($g -and $g.driver) { "$($g.driver) ($($g.driverDate))" } elseif ($script:InPE) { 'USB boot: chưa có driver (bình thường)' } else { 'Chưa cài' }) $(if (-not ($g -and $g.driver) -and -not $script:InPE) { $PX.warn })),
      (PxP 'Độ phân giải' $(if ($g -and $g.res) { $g.res } else { '—' })) )
    $hd = New-Object Windows.Forms.Label; $hd.Text = "GPU $($i + 1)"; $hd.ForeColor = $PX.cyan; $hd.Font = $PXF.h; $hd.Location = "0,$y"; $hd.AutoSize = $true; $b.Controls.Add($hd)
    $gr = Add-PxGrid $b $pairs 0 ($y + 28) 600 170; $y += $gr.Height + 42; $i++
  }
  if (-not $pci.Count) { [void](Add-PxGrid $b @((PxP 'Card đồ hoạ' 'Không thấy thiết bị hiển thị')) 0 0 600) ; $y = 60 }
  $mon = @(Get-Detail $d | Where-Object { $_.g -eq 'Màn hình' } | ForEach-Object { PxP $_.l $_.v })
  if ($mon.Count) { $hd = New-Object Windows.Forms.Label; $hd.Text = 'MÀN HÌNH'; $hd.ForeColor = $PX.cyan; $hd.Font = $PXF.h; $hd.Location = "0,$y"; $hd.AutoSize = $true; $b.Controls.Add($hd); [void](Add-PxGrid $b $mon 0 ($y + 28) 900 170) }
  $b.AutoScroll = $true
  Add-PxBtn $u.bar 'Test nóng card đồ hoạ' $runGpu 'gpu'; Add-ToolBtns $u.bar @('monv')
  return $u.form
}

function Show-ScorePanel {
  $u = New-PxForm 'ĐIỂM MÁY' 'Các mục bị trừ điểm · bấm đúp để mở màn test liên quan' 'score'; $b = $u.body
  $bad = @($script:Rows | Where-Object { $_.s -eq 'bad' }); $warn = @($script:Rows | Where-Object { $_.s -eq 'warn' })
  $score = [math]::Max(0, 100 - 8 * $bad.Count - 3 * $warn.Count)
  [void](Add-PxHero $b 0 0 "$score" "$($bad.Count) lỗi · $($warn.Count) lưu ý" $score $(if ($score -ge 85) { $PX.ok } elseif ($score -ge 70) { $PX.cyan } else { $PX.warn }) '100 − 8 × lỗi − 3 × lưu ý')
  $lv = New-Object Windows.Forms.ListView; $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.Location = '264,0'; $lv.Size = '660,440'; $lv.Anchor = 'Top,Left,Right,Bottom'; $lv.BorderStyle = 'None'; $lv.BackColor = $PX.card; $lv.ForeColor = $PX.fg; $lv.Font = $PXF.mono
  foreach ($c in @(@('', 70), @('Mục', 210), @('Kết quả', 370))) { [void]$lv.Columns.Add($c[0], $c[1]) }
  foreach ($r in @($bad + $warn)) { $it = New-Object Windows.Forms.ListViewItem($(if ($r.s -eq 'bad') { 'LỖI' } else { 'LƯU Ý' })); $it.ForeColor = $(if ($r.s -eq 'bad') { $PX.bad } else { $PX.warn }); [void]$it.SubItems.Add("$($r.g) · $("$($r.l)".Trim())"); [void]$it.SubItems.Add("$($r.v)$(if ("$($r.n)".Trim()) { '  ·  ' + $r.n })"); $it.Tag = "$($r.g)"; [void]$lv.Items.Add($it) }
  if (-not $lv.Items.Count) { $it = New-Object Windows.Forms.ListViewItem('OK'); $it.ForeColor = $PX.ok; [void]$it.SubItems.Add('Không có mục nào bị trừ điểm'); [void]$lv.Items.Add($it) }
  Set-PxListView $lv
  $lv.Add_DoubleClick({ if ("$($this.SelectedItems[0].Text)".Trim() -eq 'Bảo hành hãng') { Open-Warranty; return }; $g = "$($this.SelectedItems[0].Tag)"; $ix = switch -Regex ($g) { 'Ổ cứng' { 1 } 'Pin' { 2 } 'RAM' { 3 } 'Nhiệt' { 4 } 'Card|đồ hoạ' { 5 } default { -1 } }; if ($ix -gt 0) { Show-CompPanel $ix } })
  $b.Controls.Add($lv)
  return $u.form
}

function Show-CompPanel([int]$idx) {
  if (-not $script:Data) { Msg 'Chưa có dữ liệu, đợi quét xong.'; return }
  $f = $null
  try { $f = switch ($idx) { 0 { Show-ScorePanel } 1 { Show-DiskPanel } 2 { Show-BatteryPanel } 3 { Show-RamPanel } 4 { Show-SensorPanel } 5 { Show-GpuPanel } } }
  catch { Write-AppLog "PANEL $idx : $($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)"; if ($env:LPCHECK_PANELSHOT) { throw }; Show-TileDetail $idx; return }
  if ($script:STP -and $f) { ST-Skin $f }
  if ($env:LPCHECK_PANELSHOT) { return $f }
  [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form)); $f.Dispose()
  Refresh-All
}

# bang thong so dang danh sach (du phong khi man test loi)
function Show-TileDetail([int]$idx) {
  if (-not $script:Data) { Msg 'Chưa có dữ liệu, đợi quét xong.'; return }
  $map = @{ 1 = @('Ổ CỨNG', @('Ổ cứng')); 2 = @('PIN', @('Pin')); 3 = @('RAM', @('RAM')); 4 = @('NHIỆT ĐỘ, CẢM BIẾN', @('Cảm biến')) }
  $rows = @()
  if ($idx -eq 0) { $ttl = 'ĐIỂM MÁY: CÁC MỤC TRỪ ĐIỂM'
    $rows = @($script:Rows | Where-Object { $_.s -eq 'bad' -or $_.s -eq 'warn' } | ForEach-Object { [pscustomobject]@{ l = "$(if ($_.s -eq 'bad') { '[LỖI] ' } else { '[LƯU Ý] ' })$("$($_.l)".Trim())"; v = "$($_.v)$(if ("$($_.n)".Trim()) { '  ·  ' + $_.n })" } }) }
  else { $ttl = $map[$idx][0]; $gs = $map[$idx][1]
    $rows = @(Get-Detail $script:Data | Where-Object { $gs -contains $_.g } | ForEach-Object { [pscustomobject]@{ l = $_.l; v = $_.v } })
    $rows += @($script:Rows | Where-Object { $gs -contains $_.g -and $_.s -ne 'info' } | ForEach-Object { [pscustomobject]@{ l = "Đánh giá · $("$($_.l)".Trim())"; v = "$($_.v)$(if ("$($_.n)".Trim()) { '  ·  ' + $_.n })" } }) }
  if (-not $rows.Count) { $rows = @([pscustomobject]@{ l = 'Không có dữ liệu'; v = 'Máy không báo thông tin này' }) }
  $f = New-Object Windows.Forms.Form; $f.Text = "$AppName · $ttl"; $f.Size = '760,480'; $f.StartPosition = 'CenterParent'; $f.BackColor = $TH.bg; $f.ForeColor = $TH.fg; $f.KeyPreview = $true
  $h = New-Object Windows.Forms.Label; $h.Text = $ttl; $h.Dock = 'Top'; $h.Height = 40; $h.Padding = '14,10,0,0'; $h.Font = New-Object Drawing.Font('Segoe UI Semibold', 12); $h.ForeColor = $TH.cyan
  $lv = New-Object Windows.Forms.ListView; $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.Dock = 'Fill'; $lv.HeaderStyle = 'None'; $lv.BorderStyle = 'None'; $lv.BackColor = $TH.card; $lv.ForeColor = $TH.fg
  $lv.Font = New-Object Drawing.Font('Consolas', 10)
  [void]$lv.Columns.Add('', 260); [void]$lv.Columns.Add('', 470)
  foreach ($r in $rows) { $it = New-Object Windows.Forms.ListViewItem("$($r.l)"); [void]$it.SubItems.Add("$($r.v)"); $it.ToolTipText = "$($r.v)"; [void]$lv.Items.Add($it) }
  $lv.ShowItemToolTips = $true
  $f.Add_KeyDown({ if ($_.KeyCode -eq 'Escape') { $f.Close() } })
  $f.Controls.Add($lv); $f.Controls.Add($h); [void]$(if ($script:STP) { ST-Skin $f }; $f.ShowDialog($form))
}
$tp1.Controls.Add($dash); $dash.SendToBack(); $lv1.BringToFront()
function Update-Dash {
  $d = $script:Data; if (-not $d) { return }
  $bad = @($script:Rows | Where-Object { $_.s -eq 'bad' }).Count; $warn = @($script:Rows | Where-Object { $_.s -eq 'warn' }).Count
  $score = [math]::Max(0, 100 - 8 * $bad - 3 * $warn); $lbl = if ($score -ge 85) { 'Tốt' } elseif ($score -ge 70) { 'Khá' } elseif ($score -ge 50) { 'Trung bình' } else { 'Kém' }
  $script:Tiles[0] = @{ k = 'ĐIỂM MÁY'; v = "$score/100"; s = "$lbl · $bad lỗi, $warn lưu ý"; p = $score; c = $(if ($score -ge 70) { $TH.cyan } else { $COL.warn }); ring = $true }
  $sm = @($d.smart) | Sort-Object { if ($null -ne (Disk-Health $_)) { Disk-Health $_ } else { 999 } } | Select-Object -First 1
  $smh = $(if ($sm) { Disk-Health $sm }); if ($sm -and $null -ne $smh) { $script:Tiles[1] = @{ k = 'Ổ CỨNG'; v = "$smh%"; s = "$(("$($sm.name)" -replace '\b(NVMe|SSD|\d+\s?GB)\b', '' -replace '\s+', ' ').Trim()) · $($sm.gb) GB$(if ($sm.temp) { " · $($sm.temp)°C" })"; p = $smh; c = $(if ($smh -ge 80) { $COL.ok } elseif ($smh -ge 50) { $COL.warn } else { $COL.bad }) } }
  elseif (@(A $d.disks | Where-Object { "$($_.bus)" -match 'RAID' -and "$($_.bus)" -ne 'USB' }).Count) { $script:Tiles[1] = @{ k = 'Ổ CỨNG'; v = 'RAID'; s = 'Ổ chạy chế độ RAID, không đọc được sức khoẻ'; p = 0; c = $TH.mut; tip = 'BIOS đang để ổ chạy qua RAID (Intel RST). Muốn đọc sức khoẻ: BIOS > SATA Operation = AHCI. Chỉ đổi khi sắp cài lại Win.' } }   # sep 12/11 15:01 Precision 5510
  elseif ($ik = @(@($d.disks) | Where-Object { $_ } | Where-Object { "$($_.bus)" -notmatch 'USB|Virtual' -and "$($_.name)" -notmatch 'Virtual Disk' }) | Select-Object -First 1) { $ip = $(if ($null -ne $ik.wear) { [math]::Max(0, 100 - [int]$ik.wear) } else { $null }); $script:Tiles[1] = @{ k = 'Ổ CỨNG'; v = $(if ($null -ne $ip) { "$ip%" } elseif ("$($ik.health)" -eq 'Healthy') { 'Tốt' } else { "$($ik.health)" }); s = "$(("$($ik.name)" -replace '\b(NVMe|SSD|\d+\s?GB)\b', '' -replace '\s+', ' ').Trim()) · $($ik.gb) GB"; p = $(if ($null -ne $ip) { $ip } else { 100 }); c = $(if ("$($ik.health)" -ne 'Healthy') { $COL.bad } elseif ($null -ne $ip -and $ip -lt 50) { $COL.warn } else { $COL.ok }); tip = 'Theo Windows (chưa đọc được SMART chi tiết). Bấm vào để xem ổ cứng.' } }   # B14.3 (15/11, Latitude 7420): khong co SMART van hien o trong may, bo USB
  $b = @($d.bat) | Select-Object -First 1
  if ($b -and $b.design) { $hh = [math]::Round($b.full * 100 / $b.design); $hc2 = [math]::Min(100, [math]::Max(0, $hh)); $script:Tiles[2] = @{ k = 'PIN'; v = "$hc2%"; s = "còn so với lúc mới · chai $(100 - $hc2)%"; tip = "Thực tế $(([double]$b.full).ToString('N0', [Globalization.CultureInfo]::GetCultureInfo('vi-VN'))) · Thiết kế $(([double]$b.design).ToString('N0', [Globalization.CultureInfo]::GetCultureInfo('vi-VN'))) mWh"; p = $hh; c = $(if ((100 - $hh) -ge $BatWarnWear) { $COL.warn } else { $TH.cyan }) } } else { $script:Tiles[2] = @{ k = 'PIN'; v = $(if ($script:InPE) { 'Chưa đọc được' } else { 'Không thấy pin' }); s = $(if ($script:InPE) { 'Trong USB boot chưa đọc được pin; xem trong Windows' } else { 'Máy để bàn hoặc chưa có driver pin' }); p = 0; c = $COL.ok } }   # 14/11 (Surface): khong khang dinh may khong co pin
  $rams = A $d.ram; $run = @($rams | ForEach-Object { [int]$_.mhz } | Where-Object { $_ -gt 0 } | Sort-Object | Select-Object -First 1)
  $ramHan = (@($rams).Count -gt 0 -and -not @($rams | Where-Object { -not $_.onboard }).Count -and ([int]$d.ramSlots - @($rams).Count) -le 0)   # B14.3 (15/11, Latitude 7420): RAM han nhieu chip -> the ghi 'han', khong ghi 8/8 khe
  $script:Tiles[3] = @{ k = 'RAM'; v = "$($d.ramGB) GB"; s = $(if ($ramHan) { "$(@($rams)[0].type) · hàn, không nâng cấp" } else { "$(@($rams)[0].type) · $(@($rams).Count)/$($d.ramSlots) khe" }); p = $(if ($d.ramSlots) { [math]::Round(@($rams).Count * 100 / $d.ramSlots) } else { 100 }); c = $TH.cyan }
  if ($d.cpuTempIdle) { $script:Tiles[4] = @{ k = 'NHIỆT CPU'; v = "$($d.cpuTempIdle)°C"; s = $(if ($d.cpuTempSrc -eq 'ACPI') { 'Lúc nghỉ · cảm biến mainboard' } else { 'Lúc nghỉ' }); p = [math]::Min(100.0, [double]"$(@($d.cpuTempIdle)[0])"); c = $(if ($d.cpuTempIdle -le 60) { $COL.ok } else { $COL.warn }) } } else { $script:Tiles[4] = @{ k = 'NHIỆT CPU'; v = $(if ($script:InPE) { 'Chưa đo được' } else { 'Không đọc được' }); s = $(if ($script:InPE) { 'Máy không có cảm biến cho USB boot đọc; đo trong Windows' } elseif (-not (Is-Admin)) { 'Mở app bằng quyền quản trị để đọc' } else { 'Windows chặn driver đọc nhiệt' }); tip = $(if ($script:InPE) { 'Máy không cho đọc cảm biến nhiệt khi chạy USB boot' } else { 'Cần chạy app bằng quyền quản trị' }); p = 0; c = $COL.ok } }
  if ($script:TT) { for ($ti = 0; $ti -lt $script:TileCtl.Count; $ti++) { $script:TT.SetToolTip($script:TileCtl[$ti], "$($script:Tiles[$ti].tip)") } }
  $title.Text = $(if ("$($d.model)" -like "$($d.maker)*") { "$($d.model)" } else { "$($d.maker) $($d.model)" })
  $sub.Text = "S/N $($d.serial) · $($d.cpu) · quét lúc $([DateTime]::Now.ToString('HH:mm dd/MM', [Globalization.CultureInfo]::InvariantCulture))"
  $script:HomeTxt = @($title.Text, $sub.Text)   # tieu de chung cho cac tab chua co tieu de rieng
  foreach ($t in $script:TileCtl) { $t.Invalidate() }
}
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class TmnDrag { [DllImport("user32.dll")] public static extern bool ReleaseCapture(); [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l); }' -ErrorAction SilentlyContinue
function Set-DeskWindow {
  $wa = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea; $k = $(if ($wa.Width -le 1400) { 0.96 } else { 0.82 })
  $form.FormBorderStyle = 'None'; $form.StartPosition = 'Manual'
  # khong che bang "THONG TIN MAY" goc tren phai desktop (sep 12/11 05:32): man rong -> app ben trai bang; man hep -> app nam duoi tieu de bang
  $ib = $null; try { $ibf = Join-Path $env:TEMP 'tmn-infobox.txt'; if (Test-Path $ibf) { $v = @((Get-Content $ibf -TotalCount 1) -split ',' | ForEach-Object { [int]$_ }); if ($v.Count -eq 4) { $ib = New-Object Drawing.Rectangle($v[0], $v[1], $v[2], $v[3]) } } } catch {}
  if (-not $ib) { $ib = New-Object Drawing.Rectangle(($wa.Right - 664), 40, 640, 220) }
  $minW = 1000; $roomL = $ib.Left - 16 - ($wa.Left + 16)
  if ($roomL -ge $minW) { $w = [int][math]::Min(1240, $roomL); $h = [int][math]::Min(800, $wa.Height - 32); $x = $wa.Left + 16 + [int](($roomL - $w) / 2); $y = $wa.Top + [int](($wa.Height - $h) / 2) }
  else { $w = [int][math]::Min(1240, $wa.Width - 16); $y = $wa.Top + 56; $h = [int][math]::Min(800, $wa.Bottom - $y - 8); $x = $wa.Left + [int](($wa.Width - $w) / 2) }
  $form.Bounds = New-Object Drawing.Rectangle($x, $y, $w, $h); $script:NormalBounds = $form.Bounds; $script:IsMax = $false
  $tb = New-Object Windows.Forms.Panel; $tb.Dock = 'Top'; $tb.Height = 32; $tb.BackColor = $(if ($script:STP) { $script:STP.side } else { [Drawing.Color]::FromArgb(24, 28, 36) })
  $tl = New-Object Windows.Forms.Label; $tl.Text = "  $AppName"; $tl.Dock = 'Fill'; $tl.TextAlign = 'MiddleLeft'; $tl.ForeColor = [Drawing.Color]::FromArgb(210, 220, 232); $tl.Font = New-Object Drawing.Font('Segoe UI', 9); $tl.Tag = 'white'
  $mkB = { param($txt, $hover) $b = New-Object Windows.Forms.Button; $b.Text = $txt; $b.Dock = 'Right'; $b.Width = 46; $b.FlatStyle = 'Flat'; $b.FlatAppearance.BorderSize = 0; $b.FlatAppearance.MouseOverBackColor = $hover; $b.ForeColor = [Drawing.Color]::FromArgb(220, 228, 238); $b.BackColor = $tb.BackColor; $b.Font = New-Object Drawing.Font('Segoe UI', 10); $b.TabStop = $false; $b.Tag = 'red'; $b.Name = 'tbar'; $b }
  $bx = & $mkB '✕' ([Drawing.Color]::FromArgb(196, 43, 28)); $bm = & $mkB '□' ([Drawing.Color]::FromArgb(60, 68, 82)); $bn = & $mkB '—' ([Drawing.Color]::FromArgb(60, 68, 82))
  $bx.Add_Click({ $form.Close() }); $bn.Add_Click({ $form.WindowState = 'Minimized' })
  $script:ToggleMax = { $wa2 = [Windows.Forms.Screen]::PrimaryScreen.WorkingArea; if ($script:IsMax) { $form.Bounds = $script:NormalBounds; $script:IsMax = $false } else { $script:NormalBounds = $form.Bounds; $form.Bounds = $wa2; $script:IsMax = $true } }
  $bm.Add_Click({ & $script:ToggleMax })
  $drag = { param($s, $e) if ($e.Button -eq 'Left' -and -not $script:IsMax) { [void][TmnDrag]::ReleaseCapture(); [void][TmnDrag]::SendMessage($form.Handle, 0xA1, [IntPtr]2, [IntPtr]::Zero) } }
  $tl.Add_MouseDown($drag); $tb.Add_MouseDown($drag); $tl.Add_DoubleClick({ & $script:ToggleMax })
  $tb.Controls.AddRange(@($tl, $bn, $bm, $bx)); $form.Controls.Add($tb); $tb.SendToBack()   # dock truoc nhat: nam tren cung, rong het cua so
}
function Apply-Theme {
  $dark = if ($script:ThemeMode -eq 'dark') { $true } elseif ($script:ThemeMode -eq 'light') { $false } else { Get-SysDark }; if ($env:LPCHECK_THEME) { $dark = ($env:LPCHECK_THEME -eq 'dark') }
  $np = Pal $dark; foreach ($k in $np.Keys) { $TH[$k] = $np[$k] }
  $COL.info = $TH.mut; $COL.na = $TH.mut
  Set-Theme $form
  $form.BackColor = $TH.bg; $top.BackColor = $TH.bg; $bar.BackColor = $TH.bg; $dash.BackColor = $TH.bg
  $side.BackColor = $TH.side; $logo.ForeColor = 'White'; $logo2.ForeColor = $TH.navText; $themeBtn.ForeColor = $TH.navText; $status.BackColor = $TH.side; $status.ForeColor = $TH.navText
  $title.ForeColor = $TH.titleText; $sub.ForeColor = $TH.mut
  $sel = $tabs.SelectedIndex; if ($sel -lt 0) { $sel = 0 }
  for ($i = 0; $i -lt $script:NavBtns.Count; $i++) { $on = ($i -eq $sel); $script:NavBtns[$i].BackColor = $(if ($on) { $TH.navActive } else { $TH.side }); $script:NavBtns[$i].ForeColor = $(if ($on) { $TH.navActiveText } else { $TH.navText }); $script:NavBtns[$i].Text = $script:NavBtns[$i].Tag.Text; $script:NavBtns[$i].Invalidate() }
  $lbl = @{ dark = 'Tối'; light = 'Sáng'; system = 'Theo hệ thống' }[$script:ThemeMode]
  $themeBtn.Text = "◐  Giao diện: $lbl"
  try { [LPDark]::Mode($dark) } catch {}
  foreach ($l in $script:LVs) {
    try { [LPDark]::Apply($l.Handle, $dark); [LPDark]::HideFocus($l.Handle) } catch {}
    $l.BackColor = $TH.card; $l.ForeColor = $TH.fg
    foreach ($it in $l.Items) { if ("$($it.Tag)" -eq '__grp') { $it.ForeColor = $TH.cyan; $it.BackColor = $TH.bg; if ($l.CheckBoxes) { $l.Invalidate() } } }
    $l.Invalidate(); $h = $script:LVHdr[$l.GetHashCode()]; if ($h) { $h.Invalidate() }
  }
  foreach ($t in $script:TileCtl) { $t.Invalidate() }
  if ($script:STP) { ST-Skin $form; $side.BackColor = $script:STP.side; foreach ($o in $script:NavBtns) { $o.Invalidate() } }
  $form.Refresh()
}
$themeBtn.Add_Click({ $script:ThemeMode = @{ system = 'dark'; dark = 'light'; light = 'system' }[$script:ThemeMode]; try { Set-Content $script:SettF $script:ThemeMode -Encoding ASCII } catch {}; Apply-Theme })
Tag-Labels $form
if ($script:STP) { $themeBtn.Visible = $false }
$form.Controls.Add($side); $side.SendToBack()
# --- ti le giao dien chung (TMN\tmn.ini: scale=1.0 / 1.1 / 1.25), phong khung + chu cung luc
function Get-UiScale { $s = 1.1; $ini = Join-Path $Root 'tmn.ini'; if (Test-Path $ini) { foreach ($ln in Get-Content $ini) { if ($ln -match '^\s*scale\s*=\s*([\d\.]+)') { $s = [double]$Matches[1] } } }; if ($env:TMN_SCALE) { $s = [double]$env:TMN_SCALE }; [math]::Max(0.8, [math]::Min(1.5, $s)) }
function Apply-UiScale([double]$k) {
  if ([math]::Abs($k - 1) -lt 0.01) { return }
  $mi = [Windows.Forms.Control].GetMethod('ShouldSerializeFont', [Reflection.BindingFlags]'NonPublic,Instance')
  $walk = { param($p) foreach ($x in @($p.Controls)) { try { if ($mi.Invoke($x, $null)) { $f = $x.Font; $x.Font = New-Object Drawing.Font($f.FontFamily, [float]($f.SizeInPoints * $k), $f.Style) } } catch {}
      if ($x -is [Windows.Forms.ListView]) { foreach ($col in $x.Columns) { $col.Width = [int]($col.Width * $k) } }
      if ($x.Controls.Count) { & $walk $x } } }
  $form.SuspendLayout(); & $walk $form
  $form.Font = New-Object Drawing.Font($form.Font.FontFamily, [float]($form.Font.SizeInPoints * $k), $form.Font.Style)
  $form.Scale((New-Object Drawing.SizeF([float]$k, [float]$k))); $form.ResumeLayout($true)
}
$script:UiK = Get-UiScale; try { [TmnBox]::Scale = [float]$script:UiK } catch {}; Apply-UiScale $script:UiK
$form.Size = New-Object Drawing.Size(1240, 800); if ($env:LPCHECK_SIZE) { $wh = $env:LPCHECK_SIZE -split 'x'; $form.Size = New-Object Drawing.Size([int]$wh[0], [int]$wh[1]) }; if ($env:TMN_DESKTOP -and -not $env:LPCHECK_SIZE) { Set-DeskWindow } elseif ($script:InPE -and -not $env:LPCHECK_TEST -and -not $env:TMN_DESKTOP) { Set-DeskWindow } elseif ($script:InPE -and -not $env:LPCHECK_SIZE) { $form.WindowState = 'Maximized' }   # mo tu TMN Desktop: cua so co vien, phong to vua vung tren taskbar
Apply-Theme

# che do kiem thu khong giao dien: dat bien moi truong LPCHECK_TEST=thu-muc-ket-qua
# xep nhom bai test: may tu cham len tren, bai tho xem xuong duoi
function Regroup-Tests($panel) {
  try {
    $ids = @($TESTS | ForEach-Object { $_.id }); $rows = @($panel.Controls | Where-Object { $_.Tag -is [string] -and ($ids -contains $_.Tag) })
    if (-not $rows.Count) { return }
    $mk = { param($txt) $h = New-Object Windows.Forms.Label; $h.Text = $txt; $h.Font = New-Object Drawing.Font('Segoe UI Semibold', 11); $h.ForeColor = $TH.cyan; $h.AutoSize = $true; $h.Margin = '0,10,0,4'; $h.Tag = 'grp'; $h }
    $auto = @($rows | Where-Object { Is-AutoTest $_.Tag }); $eye = @($rows | Where-Object { -not (Is-AutoTest $_.Tag) })
    $panel.SuspendLayout(); $i = @($panel.Controls | Where-Object { $rows -notcontains $_ }).Count
    if ($auto.Count) { $h1 = & $mk 'Máy tự chấm'; $panel.Controls.Add($h1); $panel.Controls.SetChildIndex($h1, $i); $i++; foreach ($r in $auto) { $panel.Controls.SetChildIndex($r, $i); $i++ } }
    if ($eye.Count) { $h2 = & $mk 'Thợ xem và chọn Đạt / Lỗi'; $panel.Controls.Add($h2); $panel.Controls.SetChildIndex($h2, $i); $i++; foreach ($r in $eye) { $panel.Controls.SetChildIndex($r, $i); $i++ } }
    $panel.ResumeLayout()
  } catch { Write-AppLog "Regroup: $($_.Exception.Message)" }
}
Regroup-Tests $testPanel; Regroup-Tests $deepPanel; Add-QueueBar $testPanel; Add-QueueBar $deepPanel; try { $pAll.Visible = $false } catch {}   # nut TEST TAT CA moi thay nut cu
# 01/12 (sep): USB boot khong tu mo cua so app; chi quet ngam de bang thong tin tren man hinh co du so lieu
if ($env:TMN_SCANONLY) { try { Get-LPScan | ConvertTo-Json -Depth 6 -Compress | Set-Content (Join-Path $env:TEMP 'tmn-scan.json') -Encoding UTF8 } catch { Write-AppLog "quet ngam loi: $($_.Exception.Message)" }; if ($script:LHM) { try { $script:LHM.Close() } catch {} }; exit }
if ($env:LPCHECK_TEST) {
  $out = $env:LPCHECK_TEST; New-Item $out -ItemType Directory -Force | Out-Null
  $t0 = Get-Date; $script:Data = Get-LPScan; try { $script:Data | ConvertTo-Json -Depth 6 -Compress | Set-Content (Join-Path $env:TEMP 'tmn-scan.json') -Encoding UTF8 } catch {} ; Refresh-All
"uiMs=$($script:SW0.ElapsedMilliseconds)" | Set-Content (Join-Path $out 'timing.txt')
if ($env:LPCHECK_ASKSHOT) { $script:Note['kb'] = 'Chưa nhận: Q A D'; Ask-Result 'kb' }
if ($env:LPCHECK_PANELSHOT) { foreach ($pi in 0..5) { try { $pf = Show-CompPanel $pi; $pf.StartPosition = 'Manual'; $pf.Location = '0,0'; $pf.Show(); $tw = Get-Date; while (((Get-Date) - $tw).TotalSeconds -lt 3) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 }
  $bm = New-Object Drawing.Bitmap($pf.Width, $pf.Height); $pf.DrawToBitmap($bm, (New-Object Drawing.Rectangle(0, 0, $pf.Width, $pf.Height))); $bm.Save((Join-Path $out "panel-$pi.png"), [Drawing.Imaging.ImageFormat]::Png); $bm.Dispose(); $pf.Close(); $pf.Dispose() } catch { "panel $pi : $($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)" | Add-Content (Join-Path $out 'panel-error.txt') -Encoding UTF8 } } }
  if ($env:LPCHECK_PRN_DRY) { try { $pr = Run-AutoPeripheral $true; Show-PeriphRows $pr; $status.Text = "Đã dò xong: $(@($pr).Count) mục. Bỏ tick 'Chỉ dò' rồi bấm lại để cài."; $pr | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $out 'periph.json') -Encoding UTF8 } catch { "$($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)" | Set-Content (Join-Path $out 'periph-error.txt') -Encoding UTF8 } }
  if ($env:LPCHECK_QUEUE) { $want = $env:LPCHECK_QUEUE -split ','; $script:QLoading = $true; foreach ($k in @($script:TestCB.Keys)) { if ($script:TestCB[$k].Enabled) { $script:TestCB[$k].Checked = ($want -contains $k) } }; $script:QLoading = $false; $form.Show(); $script:Batch = $true; Run-TestQueue $deepPanel $false; $script:Batch = $false; @{ res = $script:TRes; prog = $script:QBars[1].prog.Text; btns = @($script:TestBtn.Keys) } | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $out 'queue.json') -Encoding UTF8; $form.Hide() }
  # 05/12 B7: moc thu goi thang Test nong (LPCHECK_STRESS=1, them TMN_TEST_CPUGPU=1 de chay kem GPU). May khong quyen quan tri: gia lap cam bien rong de van thu duoc luong mo/tat trang GPU
  if ($env:LPCHECK_STRESS) { $script:Batch = $true; $form.Show(); $stressStub = $false
    if (-not (Open-LHM)) { $stressStub = $true; Write-AppLog 'thu stress: khong doc duoc cam bien, gia lap cam bien rong'; function script:Open-LHM { [pscustomobject]@{ Hardware = @() } } }
    try { & $runStress } catch { "$($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)" | Add-Content (Join-Path $out 'stress-error.txt') -Encoding UTF8 }
    @{ gia_lap = $stressStub; res = $script:TRes['stress']; note = $script:Note['stress'] } | ConvertTo-Json -Depth 4 | Set-Content (Join-Path $out 'stress.json') -Encoding UTF8
    $script:Batch = $false; $form.Hide() }
  # bai test chuyen sau an toan chay khong can bam (de kiem tra tu xa)
  if ($env:LPCHECK_DEEP) { $script:Batch = $true
    foreach ($rb in @($runEvents, $runBench, $runDiskW)) { try { & $rb } catch { "$($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)" | Add-Content (Join-Path $out 'deep-error.txt') -Encoding UTF8 } }
    if ($env:LPCHECK_DEEP -eq '2' -and (Is-Admin)) { try { & $runSmartSt } catch { "$($_.Exception.Message) @ $($_.InvocationInfo.ScriptLineNumber)" | Add-Content (Join-Path $out 'deep-error.txt') -Encoding UTF8 } }
    $script:Batch = $false; $script:TRes | ConvertTo-Json -Depth 3 | Set-Content (Join-Path $out 'deep.json') -Encoding UTF8 }
  # chup anh giao dien tung trang de kiem tra (khong can nguoi ngoi may)
  try { $form.StartPosition = 'Manual'; $form.Location = '0,0'; $form.Show(); [Windows.Forms.Application]::DoEvents()
    $swr = [Diagnostics.Stopwatch]::StartNew(); $tb0 = New-Object Drawing.Bitmap($form.Width, $form.Height); for ($q = 0; $q -lt 10; $q++) { $form.DrawToBitmap($tb0, (New-Object Drawing.Rectangle(0, 0, $form.Width, $form.Height))) }; $tb0.Dispose(); "renderMs=$([math]::Round($swr.ElapsedMilliseconds / 10))" | Add-Content (Join-Path $out 'timing.txt')
    for ($i = 0; $i -lt $tabs.TabPages.Count; $i++) { if (-not $script:NavBtns[$i]) { continue }; $script:NavBtns[$i].GetType().GetMethod('OnClick', [Reflection.BindingFlags]'NonPublic,Instance').Invoke($script:NavBtns[$i], @([EventArgs]::Empty)); for ($k = 0; $k -lt 5; $k++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 100 }
      $bmp = New-Object Drawing.Bitmap($form.Width, $form.Height); $form.DrawToBitmap($bmp, (New-Object Drawing.Rectangle(0, 0, $form.Width, $form.Height))); $bmp.Save((Join-Path $out ("ui-{0}.png" -f ($i + 1))), [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose() }
    $form.Hide() } catch { "$_" | Set-Content (Join-Path $out 'ui-error.txt') }
  Flush-PSErrors
  if ($script:LHM) { try { $script:LHM.Close() } catch {} }
  @{ seconds = [math]::Round(((Get-Date) - $t0).TotalSeconds); rows = $script:Rows; detail = (Get-Detail $script:Data); sw = $script:Data.sw; code = (Get-Code).Length } | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $out 'scan.json') -Encoding UTF8
  exit
}
try { Fix-DisabledAll $form } catch {}
foreach ($mr in @(Get-ChildItem (Join-Path $Root 'tools\mo-rong') -Filter '*.ps1' -File -ErrorAction SilentlyContinue | Sort-Object Name)) { try { . $mr.FullName } catch { Write-AppLog "mo-rong $($mr.Name): $($_.Exception.Message)" } }
# 05/12: Wi-Fi Surface rot giua chung trong boot (15:35 dat, 15:41 mat card). Ghi nhat ky khi card Wi-Fi mat/hien lai, 30 giay/lan, chi trong boot. Khong ghi SSID/BSSID/MAC
if ($script:InPE) { $script:WifiCo = $null; $script:WifiT = New-Object Windows.Forms.Timer; $script:WifiT.Interval = 30000
  $script:WifiT.Add_Tick({ try { $wo = (& netsh.exe wlan show interfaces 2>&1 | Out-String); $wco = [bool]($wo -match '(?im)^\s*(Name|Tên)\s*:')
    if ($wco -ne $script:WifiCo) { $wdv = @(Get-CimInstance Win32_PnPEntity -ErrorAction SilentlyContinue | Where-Object { "$($_.PNPClass)" -eq 'Net' -and "$($_.Name)" -match '(?i)wi-?fi|wireless|802\.11' } | ForEach-Object { "$($_.Name) ma=$($_.ConfigManagerErrorCode) $($_.Status)" }) -join ' ; '
      $wst = @(($wo -split "`r?`n") | Where-Object { $_ -match '(?i)^\s*(State|Trạng thái|Signal|Tín hiệu|Radio)' } | ForEach-Object { $_.Trim() }) -join ' ; '
      Write-AppLog ("wifi {0}: thiet bi: {1} | netsh: {2} | WlanSvc: {3}" -f $(if ($null -eq $script:WifiCo) { $(if ($wco) { 'luc dau co card' } else { 'luc dau khong co card' }) } elseif ($wco) { 'co lai card' } else { 'MAT card' }), $wdv, $wst, "$((Get-Service WlanSvc -ErrorAction SilentlyContinue).Status)") }
    # vua noi duoc mang (chua noi -> da noi): gui nhat ky ve sheet ngay, khong cho 10 phut (USB cua hang, tools\mo-rong\10-nhat-ky.ps1)
    $wcn = [bool]($wo -match '(?im)^\s*(State|Trạng thái)\s*:\s*(connected|đã kết nối)')
    if ($wcn -and $script:WifiNoi -eq $false) { Write-AppLog 'wifi da noi mang: gui nhat ky'; if (Get-Command Tmn-GuiNhatKy -ErrorAction SilentlyContinue) { try { Tmn-GuiNhatKy } catch {} } }
    $script:WifiNoi = $wcn
    $script:WifiCo = $wco } catch {} }); $script:WifiT.Start() }
[void]$form.ShowDialog()
