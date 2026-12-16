# TMN - chay cac buoc sau "Xoa va cai" trong TIEN TRINH RIENG (sep 12/11 06:04: B5 treo ca dem o buoc sao luu driver tren Dell 5520).
# Desktop chi khoi dong file nay roi thoat ngay, nen desktop co bi ban cung khong lam treo viec cai, va nguoc lai.
# Bang tien do chay bang bo dem gio rieng (khong vong lap DoEvents). Canh gac theo dong ho that: tong 10 phut, 3 phut khong them driver -> dung DISM (ca cay tien trinh) va di tiep.
param([Parameter(Mandatory)][string]$Job)
$ErrorActionPreference = 'Continue'
Add-Type -AssemblyName System.Windows.Forms, System.Drawing; [Windows.Forms.Application]::EnableVisualStyles()
$J = Get-Content $Job -Raw -Encoding UTF8 | ConvertFrom-Json
$logC = $J.log
function CW($m) { try { Add-Content $logC ("{0:HH:mm:ss} {1}" -f (Get-Date), $m) -Encoding UTF8 } catch {} }
try { [Windows.Forms.Application]::SetUnhandledExceptionMode([Windows.Forms.UnhandledExceptionMode]::CatchException) } catch {}
[Windows.Forms.Application]::add_ThreadException({ param($s, $e) CW "LOI giao dien: $($e.Exception.Message)" })
$script:SIAcct = $(if ($J.acct) { $J.acct } else { 'Admin' })
. (Join-Path $J.tools 'TmnSafeInstall.ps1')   # lay SI-Unattend
$stallSec = $(if ($env:TMN_TEST_STALL) { [int]$env:TMN_TEST_STALL } else { 180 }); $capSec = $(if ($env:TMN_TEST_CAP) { [int]$env:TMN_TEST_CAP } else { 600 })
CW "tien trinh cai rieng bat dau (pid $PID), canh gac: $stallSec giay khong them driver, tong $capSec giay"

# --- giao dien: cung bang mau voi app
$k = [double]$J.k; if ($k -le 0) { $k = 1.375 }
$dark = ($J.theme -eq 'LB'); $bg = $(if ($dark) { [Drawing.Color]::FromArgb(11, 31, 58) } else { [Drawing.Color]::FromArgb(22, 26, 32) }); $fg = [Drawing.Color]::FromArgb(236, 242, 248); $mut = [Drawing.Color]::FromArgb(160, 175, 196); $ac = [Drawing.Color]::FromArgb(78, 138, 229)
$pf = New-Object Windows.Forms.Form; $pf.Text = 'Đang chuẩn bị cài Windows'; $pf.FormBorderStyle = 'FixedDialog'; $pf.StartPosition = 'CenterScreen'; $pf.ControlBox = $false; $pf.TopMost = $true; $pf.BackColor = $bg; $pf.ForeColor = $fg; $pf.Font = New-Object Drawing.Font('Segoe UI', [float](10 * $k)); $pf.ClientSize = New-Object Drawing.Size([int](540 * $k), [int](220 * $k)); $pf.ShowInTaskbar = $true
$pSteps = @('Sao lưu driver của Windows cũ', 'Tạo file trả lời (chia ổ tự động)', 'Mở bộ cài Windows'); $noBk = -not $J.keepDrv; if ($noBk) { $pSteps = @('', 'Tạo file trả lời (chia ổ tự động)', 'Mở bộ cài Windows') }; $pl = @(); $y = [int](16 * $k)
foreach ($s in $pSteps) { $l = New-Object Windows.Forms.Label; $l.Text = "○  $s"; $l.AutoSize = $true; $l.Location = New-Object Drawing.Point([int](20 * $k), $y); $pf.Controls.Add($l); $pl += $l; if ($s) { $y += [int](30 * $k) } else { $l.Visible = $false } }
$pb = New-Object Windows.Forms.ProgressBar; $pb.Style = 'Marquee'; $pb.MarqueeAnimationSpeed = 30; $pb.Bounds = New-Object Drawing.Rectangle([int](20 * $k), ($y + [int](6 * $k)), [int](500 * $k), [int](14 * $k)); $pf.Controls.Add($pb)
$pt = New-Object Windows.Forms.Label; $pt.AutoSize = $false; $pt.ForeColor = $mut; $pt.Bounds = New-Object Drawing.Rectangle([int](20 * $k), ($y + [int](26 * $k)), [int](360 * $k), [int](48 * $k)); $pf.Controls.Add($pt)
$bs = New-Object Windows.Forms.Button; $bs.Text = 'Bỏ qua bước này'; $bs.FlatStyle = 'Flat'; $bs.ForeColor = $fg; $bs.FlatAppearance.BorderColor = $ac; $bs.AutoSize = $true; $bs.Location = New-Object Drawing.Point([int](390 * $k), ($y + [int](28 * $k))); $bs.Visible = $false; $pf.Controls.Add($bs)
function PS1($i, $st, $note = '') { $pl[$i].Text = "$(switch ($st) { 'run' { '◐' } 'ok' { '●' } 'skip' { '–' } 'bad' { '✕' } default { '○' } })  $($pSteps[$i])$(if ($note) { ': ' + $note })"; $pl[$i].ForeColor = $(switch ($st) { 'ok' { $ac } 'bad' { [Drawing.Color]::FromArgb(255, 110, 100) } 'skip' { $mut } default { $fg } }) }
function KillTree($proc) { try { if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }; Get-Process -Name dismhost -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue; CW "da dung tien trinh $($proc.Id) va dismhost" } catch { CW "dung tien trinh loi: $($_.Exception.Message)" } }   # WinPE khong co taskkill

$S = @{ state = 'start'; t0 = $null; tLast = $null; nLast = -1; dp = $null; dst = ''; tot = 0; kd = ''; ua = ''; sp = $null; tLog = [datetime]::MinValue; skip = $false; done = $false }
$bs.Add_Click({ $S.skip = $true; CW 'tho bam Bo qua buoc nay' })
function Fail($step, $msg) { CW "LOI buoc $($step + 1): $msg"; PS1 $step 'bad'; $pb.Style = 'Blocks'; $pb.Value = 0; $pf.TopMost = $false; $tm.Stop()
  [void][Windows.Forms.MessageBox]::Show("Chưa cài được Windows (bước: $($pSteps[$step])).`n`nLỗi: $msg`n`n$(if (Test-Path (Join-Path (Split-Path -Parent (Split-Path -Parent $J.tools)) 'ventoy\ventoy.json')) { 'Cách khác: khởi động lại máy, ở menu USB chọn ""Cài Windows 11"" và tự chọn ổ.' } else { 'Cách khác: khởi động lại máy, vào TMN, bấm Cài Win làm lại. Vẫn lỗi thì gửi nhật ký dưới đây cho shop.' })`nNhật ký: TMN\logs\$(Split-Path $logC -Leaf)", 'Lỗi cài Windows'); $S.done = $true; $pf.Close() }

$tm = New-Object Windows.Forms.Timer; $tm.Interval = 400
$tm.Add_Tick({ try {
  $now = Get-Date
  switch ($S.state) {
    'start' {
      $S.state = 'export'; $S.t0 = $now; $S.tLast = $now
      if (-not $J.keepDrv) { CW 'xoa ca o: khong sao luu driver (sep 12/11 06:18: khong luu driver tren USB)'; $S.state = 'unattend'; return }
      PS1 0 'run'; $pt.Text = 'Đang tìm Windows cũ trên ổ đã chọn…'
      $win = $J.win; if (-not $win -and $env:TMN_TEST_SLOWDRV -and (Test-Path 'X:\Windows\System32\config\SYSTEM')) { $win = 'X:\'; CW 'THU: buoc sao luu keo dai' }
      if (-not $win) { PS1 0 'skip' 'không có Windows đọc được (ổ trống hoặc mã hoá)'; CW 'khong co Windows doc duoc: bo qua giu driver'; $S.state = 'unattend'; return }
      $S.dst = $J.dst; New-Item -ItemType Directory -Force $S.dst | Out-Null
      $S.tot = @(Get-ChildItem "$($win)Windows\INF" -Filter 'oem*.inf' -ErrorAction SilentlyContinue).Count; if ($S.tot -gt 0) { $pb.Style = 'Blocks'; $pb.Maximum = $S.tot; $pb.Value = 0 }
      if ($env:TMN_TEST_HANGDRV) { $S.dp = Start-Process powershell -ArgumentList '-NoProfile', '-Command', 'Start-Sleep 100000' -PassThru -WindowStyle Hidden; CW 'THU: tien trinh sao luu gia treo mai mai' }
      else { $S.dp = Start-Process dism.exe -ArgumentList "/English /Image:$win /Export-Driver /Destination:`"$($S.dst)`"" -PassThru -WindowStyle Hidden }
      CW "DISM export tu $win -> $($S.dst), tong $($S.tot) driver, pid $($S.dp.Id)"; $bs.Visible = $true
    }
    'export' {
      $n = @(Get-ChildItem $S.dst -Directory -ErrorAction SilentlyContinue).Count; if ($n -ne $S.nLast) { $S.nLast = $n; $S.tLast = $now }
      $el = [int]($now - $S.t0).TotalSeconds; $idle = [int]($now - $S.tLast).TotalSeconds
      if ($S.tot -gt 0) { $pb.Value = [math]::Min($S.tot, $n) }
      $pt.Text = "Đang sao lưu driver của Windows cũ: $n / $(if ($S.tot) { $S.tot } else { '?' }) driver, $el giây…"
      if (($now - $S.tLog).TotalSeconds -ge 10) { $S.tLog = $now; CW "sao luu: $n driver, $el giay, $idle giay chua them" }
      $slow = ($env:TMN_TEST_SLOWDRV -and $el -lt [int]$env:TMN_TEST_SLOWDRV)
      $why = $(if ($S.skip) { 'thợ bỏ qua' } elseif ($el -ge $capSec) { "quá $([int]($capSec / 60)) phút, tự bỏ qua" } elseif ($idle -ge $stallSec -and -not $S.dp.HasExited) { "đứng yên $idle giây, tự bỏ qua" } else { '' })
      if ($why) { KillTree $S.dp; $bs.Visible = $false; $pb.Style = 'Marquee'; PS1 0 'skip' $why; CW "giu driver: dung ($why), da co $n driver"; $S.state = 'unattend'; return }
      if ($S.dp.HasExited -and -not $slow) { $bs.Visible = $false; $pb.Style = 'Marquee'; CW "DISM ma $($S.dp.ExitCode), $n driver"; if ($S.dp.ExitCode -eq 0 -and $n) { $S.kd = $S.dst; PS1 0 'ok' "$n driver" } else { PS1 0 'skip' "DISM mã $($S.dp.ExitCode)" }; $S.state = 'unattend' }
    }
    'unattend' {
      PS1 1 'run'; $pt.Text = 'Đang tạo file trả lời…'
      try { if (-not (Test-Path $J.base)) { throw "không thấy $($J.base) trên USB" }
        $tmnX = Split-Path -Parent $J.tools
        $drvArr = @($S.kd)
        try {
          $cs2 = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
          if ("$($cs2.Manufacturer)".Trim() -match 'Microsoft') {
            $sdb = Join-Path $tmnX 'lib\surface-drv.json'
            if (Test-Path $sdb) {
              $db2 = Get-Content $sdb -Raw -Encoding UTF8 | ConvertFrom-Json
              $mdl2 = "$($cs2.Model)".Trim(); $sku2 = "$($cs2.SystemSKUNumber)".Trim(); $cpu2 = "$((Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1).Name)"
              $entry2 = $null; foreach ($e2 in $db2.may) { if ($mdl2 -match $e2.model -and (-not $e2.sku -or $sku2 -match $e2.sku) -and (-not $e2.cpu -or $cpu2 -match $e2.cpu)) { $entry2 = $e2; break } }
              if ($entry2) {
                $infd2 = Join-Path $tmnX "surface\$($entry2.id)\inf"
                if (Test-Path $infd2) { $drvArr += $infd2; CW "Surface: nhan doi may $($entry2.ten), kem duong dan driver chinh chu (khong qua X:) $infd2" }
                else { CW "Surface: nhan doi may $($entry2.ten) nhung chua co thu muc inf tren USB ($infd2)" }
              } else { CW "Surface: khong nhan duoc doi may (model '$mdl2' sku '$sku2')" }
            }
          }
        } catch { CW "nhan Surface loi: $($_.Exception.Message)" }
        $S.ua = SI-Unattend $J.base ([int]$J.disk) ([int]$J.index) ([bool]$J.uefi) $drvArr ([int]$J.cGB) ([int]$J.nParts) ([long]$J.diskMB) $script:SIAcct
        if (-not (Test-Path $S.ua)) { throw 'không ghi được file trả lời' }; try { Copy-Item $S.ua (Join-Path (Split-Path $logC) 'tmn-unattend-lan-cuoi.xml') -Force } catch {}
        # bo cau hinh: file tra loi + $OEM$ (app, chuoi sau cai, SetupComplete) -> Setup chep sang o cai truoc lan khoi dong lai dau; rut USB sau do van du
        $tmn = Split-Path -Parent $J.tools
        $xFreeMB = $(if (Test-Path 'X:\') { try { [math]::Floor((Get-PSDrive X).Free / 1MB) } catch { $null } } else { $null })
        $cs = $(if ($null -ne $xFreeMB -and $xFreeMB -gt 300) { 'X:\tmncs' } elseif ($null -ne $xFreeMB) { Join-Path $tmn 'tam-cai\tmncs' } else { Join-Path $env:TEMP 'tmncs' })
        CW "X: con $(if ($null -ne $xFreeMB) { "$xFreeMB MB" } else { 'khong co X:' }), staging $cs"
        $S.cs = $cs
        if (Test-Path $cs) { Remove-Item $cs -Recurse -Force }
        $o1 = Join-Path $cs '$OEM$\$1'; $ad = Join-Path $o1 'Program Files\Test May Nhanh'; $sc = Join-Path $o1 'ProgramData\TMN\sau-cai'; $ss = Join-Path $cs '$OEM$\$$\Setup\Scripts'
        New-Item -ItemType Directory -Force "$ad\tools", $sc, $ss | Out-Null
        foreach ($fi in 'TestMayNhanh.ps1', 'DOC-TRUOC-KHI-DUNG.txt', 'ping.txt', 'build.txt') { if (Test-Path "$tmn\$fi") { Copy-Item "$tmn\$fi" $ad -Force } }
        foreach ($fi in 'TmnStyle.ps1', 'TmnTools.ps1', 'TmnSafeInstall.ps1', 'tools.json', 'TmnQr.cs') { if (Test-Path "$tmn\tools\$fi") { Copy-Item "$tmn\tools\$fi" "$ad\tools" -Force } }
        foreach ($tf in @(Get-ChildItem "$tmn\tools\*" -File -Include '*.ps1', '*.cs', '*.json' -ErrorAction SilentlyContinue)) { if ($tf.Name -notmatch '^(si-run|TmnGhost|tmn-nguon)') { Copy-Item $tf.FullName "$ad\tools" -Force } }   # 06/12 sep 'cho sua si-run': app tren C du tools (Kho phan mem, Game, nhiet do du phong...)
        foreach ($dd in 'lib', 'licenses', 'games', 'phan-mem') { if (Test-Path "$tmn\$dd") { Copy-Item "$tmn\$dd" "$ad\$dd" -Recurse -Force } }
        # 06/12: app trong boot co the chay tu ban chep (X:) khong co games\ -> tim games\ o goc app roi tren moi o (TMN-thu-re11\games, TMN\games)
        $script:GameGoc = $null; foreach ($gc in @($tmn) + @(Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.Root 'TMN-thu-re11'; Join-Path $_.Root 'TMN' })) { if ($gc -and (Test-Path (Join-Path $gc 'games\*\index.html'))) { $script:GameGoc = $gc; break } }
        if ($script:GameGoc) { if (-not (Test-Path "$ad\games")) { Copy-Item (Join-Path $script:GameGoc 'games') "$ad\games" -Recurse -Force }; CW "game: lay tu $($script:GameGoc)" } else { CW 'game: KHONG thay thu muc games tren o nao' }
New-Item -ItemType Directory -Force "$ad\capnhat" | Out-Null; foreach ($fi in 'updater.ps1', 'nguon.json') { if (Test-Path "$tmn\capnhat\$fi") { Copy-Item "$tmn\capnhat\$fi" "$ad\capnhat" -Force } }   # B15: app da cai tu cap nhat bang dung bo cap nhat cua USB
        if (Test-Path "$tmn\desktop\tmn.ico") { Copy-Item "$tmn\desktop\tmn.ico" $ad -Force }
        foreach ($fi in 'after-install.ps1', 'cai-app.ps1', 'an.vbs', 'dat.cmd', 'fl.cmd') { Copy-Item "$tmn\desktop\$fi" $sc -Force }; Copy-Item "$tmn\desktop\an.vbs" $ad -Force; if (Test-Path "$tmn\phan-mem-sau-cai.txt") { Copy-Item "$tmn\phan-mem-sau-cai.txt" (Join-Path $o1 'ProgramData\TMN\phan-mem-sau-cai.txt') -Force }
        $usbNet = Join-Path (Split-Path -Parent $tmn) 'Drivers\Net'; if (-not (Test-Path $usbNet)) { $usbNet = Join-Path $tmn 'drivers\net' }; if (Test-Path $usbNet) { $nsz = (Get-ChildItem $usbNet -Recurse -File | Measure-Object Length -Sum).Sum; if ($nsz -lt 900MB) { Copy-Item $usbNet (Join-Path $o1 'ProgramData\TMN\drivers\net') -Recurse -Force; CW "kem goi driver mang ($([int]($nsz / 1MB)) MB)" } }
        try { if (-not $env:LOCALAPPDATA) { $env:LOCALAPPDATA = $env:TEMP }; $gsF = Join-Path $tmn 'tools\game-shop.ps1'; if ((Test-Path $gsF) -and $script:GameGoc) { . $gsF; CW "game OEM: $(Chep-GameVaoOEM $script:GameGoc (Split-Path $o1 -Parent))" } else { CW "game OEM: bo qua (game-shop $(Test-Path $gsF), games $([bool]$script:GameGoc))" } } catch { CW "game OEM loi: $($_.Exception.Message)" }   # game shop vao may moi: C:\Users\Public\LaptopPlus-Game + bieu tuong Desktop chung (luat 145, 03/12)
        # loi tat co san trong $OEM$ (Setup chep truoc lan khoi dong lai): may co key OEM trong BIOS thi Windows KHONG chay SetupComplete (sep 12/11 15:35 Precision 5510 Win 10)
        $pd = Join-Path $o1 'Users\Public\Desktop'; $sm = Join-Path $o1 'ProgramData\Microsoft\Windows\Start Menu\Programs'; $su = Join-Path $sm 'StartUp'; New-Item -ItemType Directory -Force $pd, $su | Out-Null
        foreach ($lk in @(Get-ChildItem "$tmn\desktop\*.lnk" -ErrorAction SilentlyContinue)) { if ($lk.Name -like 'tmn-sau-cai*') { Copy-Item $lk.FullName $su -Force } else { Copy-Item $lk.FullName $pd -Force; Copy-Item $lk.FullName $sm -Force } }        Set-Content (Join-Path $o1 'ProgramData\TMN\dang-cai-win.txt') "$((Get-Date).ToString('yyyy-MM-dd HH:mm')) | uefi=$($J.uefi) | o $($J.disk)" -Encoding ASCII   # co "dang cai do": xoa khi Windows tu khoi dong (cai-app)
foreach ($atf in @(Get-ChildItem "$tmn\*-autotest.txt" -ErrorAction SilentlyContinue)) { Copy-Item $atf.FullName (Join-Path $o1 "ProgramData\TMN\$($atf.Name)") -Force; CW "THU: kem $($atf.Name)" }   # chi USB thu tren may ao moi co file nay
        if (-not $env:TMN_TEST_NOSC) {
        Set-Content (Join-Path $ss 'SetupComplete.cmd') "@echo off`r`npowershell -NoProfile -ExecutionPolicy Bypass -File ""%SystemDrive%\ProgramData\TMN\sau-cai\cai-app.ps1""`r`n" -Encoding ASCII
        } else { CW 'THU: khong dat SetupComplete' }
        $ua2 = Join-Path $cs 'tmn-unattend.xml'; Copy-Item $S.ua $ua2 -Force; $S.ua = $ua2
        if ($env:TMN_TEST_NOSC) { [xml]$ux = Get-Content $ua2 -Raw -Encoding UTF8; foreach ($n in @($ux.GetElementsByTagName('FirstLogonCommands'))) { [void]$n.ParentNode.RemoveChild($n) }; $ux.Save($ua2); CW 'THU: bo FirstLogonCommands (gia lap may key OEM)' }
if (@(Get-ChildItem "$tmn\*-autotest.txt" -ErrorAction SilentlyContinue).Count) { [xml]$ux = Get-Content $ua2 -Raw -Encoding UTF8; $rs = @($ux.GetElementsByTagName('RunSynchronous')) | Where-Object { $_.ParentNode.ParentNode.GetAttribute('pass') -eq 'specialize' } | Select-Object -First 1; if ($rs) { $nsu = $rs.NamespaceURI; $c0 = $ux.CreateElement('RunSynchronousCommand', $nsu); $at = $ux.CreateAttribute('wcm', 'action', 'http://schemas.microsoft.com/WMIConfig/2002/State'); $at.Value = 'add'; [void]$c0.Attributes.Append($at); $o0 = $ux.CreateElement('Order', $nsu); $o0.InnerText = '30'; $p0 = $ux.CreateElement('Path', $nsu); $p0.InnerText = 'reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System /v ConsentPromptBehaviorAdmin /t REG_DWORD /d 0 /f'; [void]$c0.AppendChild($o0); [void]$c0.AppendChild($p0); [void]$rs.AppendChild($c0); $ux.Save($ua2); CW 'THU: may ao tat hoi UAC de thu cai phan mem (chi USB thu)' } }   # chi khi USB thu co sw-autotest.txt; USB that khong co
        $n = @(Get-ChildItem $cs -Recurse -File).Count; CW "bo cau hinh $cs : $n file (app + chuoi sau cai + SetupComplete)"
        if (-not (Test-Path "$ad\TestMayNhanh.ps1") -or -not (Test-Path "$sc\after-install.ps1")) { throw 'không chuẩn bị được app để chép vào máy' }
        CW "file tra loi: $($S.ua)"; PS1 1 'ok'; $S.state = 'setup' } catch { Fail 1 $_.Exception.Message }
    }
    'setup' {
      PS1 2 'run'; $pt.Text = 'Đang mở bộ cài Windows (khoảng 10–40 giây)…'
      try {
        $xFreeMB2 = $(if (Test-Path 'X:\') { try { [math]::Floor((Get-PSDrive X).Free / 1MB) } catch { $null } } else { $null })
        CW "X: con (truoc khi mo setup.exe) $(if ($null -ne $xFreeMB2) { "$xFreeMB2 MB" } else { 'khong co X:' })"
        if ($null -ne $xFreeMB2 -and $xFreeMB2 -lt 400) {
          CW "X: duoi 400MB, don tam de co cho cho Setup"
          try {
            if ((Test-Path 'X:\tmncs') -and ($S.cs -ne 'X:\tmncs')) { Remove-Item 'X:\tmncs' -Recurse -Force -ErrorAction SilentlyContinue; CW 'da don X:\tmncs cu (khong phai staging dang dung)' }
          } catch { CW "don X:\tmncs cu loi: $($_.Exception.Message)" }
          try { Get-ChildItem (Join-Path $env:TEMP 'lp-*.wav'), (Join-Path $env:TEMP 'lp-*.xml') -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue } catch {}
          try { Get-ChildItem 'X:\' -Filter 'tmn-cn-*' -ErrorAction SilentlyContinue | Where-Object { $_.FullName -ne $S.cs } | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue } catch {}
          $xFreeMB2b = $(if (Test-Path 'X:\') { try { [math]::Floor((Get-PSDrive X).Free / 1MB) } catch { $null } } else { $null })
          CW "X: con sau khi don $(if ($null -ne $xFreeMB2b) { "$xFreeMB2b MB" } else { 'khong co X:' })"
        }
      } catch { CW "kiem/don X: loi: $($_.Exception.Message)" }
      try { $drv = $J.drv; $exe = $(if (Test-Path "$($drv):\sources\setup.exe") { "$($drv):\sources\setup.exe" } elseif (Test-Path "$($drv):\setup.exe") { "$($drv):\setup.exe" } else { throw "không thấy setup.exe trong ISO ($drv`:)" })
        if (-not $J.uefi) { try { $S.ub = $null; $usbRoot = Split-Path -Parent (Split-Path -Parent $J.tools); $bd = (Get-Partition -DriveLetter $usbRoot.Substring(0, 1) -ErrorAction Stop).DiskNumber
            foreach ($pp in @(Get-Partition -DiskNumber $bd)) { $Lb = "$($pp.DriveLetter)"; if ($Lb -match '[A-Z]' -and (Test-Path "$($Lb):\Boot\BCD")) { $bk = 'X:\tmn-usb-boot-bak'; New-Item -ItemType Directory -Force $bk | Out-Null; & attrib -r -s -h "$($Lb):\Boot\BCD" 2>$null; Copy-Item "$($Lb):\Boot\BCD" $bk -Force; if (Test-Path "$($Lb):\bootmgr") { & attrib -r -s -h "$($Lb):\bootmgr" 2>$null; Copy-Item "$($Lb):\bootmgr" $bk -Force }; Copy-Item "$($Lb):\Boot\BCD" "$($Lb):\Boot\BCD.tmn-bak" -Force; if (Test-Path "$($Lb):\bootmgr") { Copy-Item "$($Lb):\bootmgr" "$($Lb):\bootmgr.tmn-bak" -Force }; $S.ub = "$($Lb):"; $S.ubh = (Get-FileHash "$($Lb):\Boot\BCD").Hash; CW "Legacy: da sao luu file khoi dong cua USB ($($S.ub))"; break } } } catch { CW "Legacy: sao luu file khoi dong USB loi: $($_.Exception.Message)" } }        if ($J.bypass) { foreach ($nm in 'BypassTPMCheck', 'BypassSecureBootCheck', 'BypassRAMCheck', 'BypassCPUCheck') { & reg add HKLM\SYSTEM\Setup\LabConfig /v $nm /t REG_DWORD /d 1 /f | Out-Null }; CW 'tho bam Van cai: bat bo qua kiem tra cua bo cai Win 11 (LabConfig)' }
        $S.sp = Start-Process $exe -ArgumentList "/unattend:`"$($S.ua)`"" -PassThru; CW "mo $exe (pid $($S.sp.Id))"; $S.t0 = $now; $S.state = 'wait' } catch { Fail 2 $_.Exception.Message }
    }
    'wait' {
      $el = ($now - $S.t0).TotalSeconds
      $up = @(Get-Process -Name SetupHost, setup -ErrorAction SilentlyContinue)
      if ($S.sp.HasExited -and -not $up.Count) { Fail 2 "Setup thoát ngay (mã $($S.sp.ExitCode)). Máy có thể thiếu TPM 2.0 / Secure Boot cho Windows 11, hoặc ISO lỗi."; return }
      if (@($up | Where-Object { $_.MainWindowHandle -ne 0 }).Count -or $el -ge 90) { CW "Setup $(if ($el -lt 90) { 'da hien cua so' } else { 'van chay, chua thay cua so sau 90 giay' })"; PS1 2 'ok'; $tm.Stop(); $S.done = $true; $pf.Close() }
    }
  }
} catch { CW "LOI bo dem: $($_.Exception.Message)" } })
$pf.Add_Shown({ $tm.Start() })
$pf.Add_FormClosing({ if (-not $S.done) { $_.Cancel = $true } })   # khong dong bang giua chung
[void]$pf.ShowDialog()
# --- canh Setup toi het pha dau (sep 12/11 11:56: cai xong khoi dong lai lai vao boot). Khong doi thu tu boot lau dai, khong dung BIOS.
if ($S.sp -and -not $env:TMN_TEST_NOWATCH) {
  $tEnd = (Get-Date).AddHours(2); $setNext = 0
  function Set-BootNext { try { $fw = (& bcdedit /enum firmware) -join "`n"; $blk = @($fw -split "`n\s*`n" | Where-Object { $_ -match 'Windows Boot Manager' }); if (-not $blk.Count) { return $false }
      $idn = [regex]::Match($blk[0], '(?m)^identifier\s+(\{[^}]+\})').Groups[1].Value; if (-not $idn) { return $false }
      $o = & bcdedit /set '{fwbootmgr}' bootsequence $idn 2>&1; if ($LASTEXITCODE -eq 0) { return $idn } else { CW "dat boot ke tiep loi: $o"; return $false } } catch { return $false } }
  # 15/12 (sep go "cho sua loi cai win"): HP Spectre 13-ae0 Setup bao "could not update the computer's boot configuration";
  # nhat ky: vong nay da ghi bien khoi dong UEFI 227 lan (3 giay/lan) TRONG LUC Setup chay. Sua: khong ghi gi vao firmware
  # cho toi khi Setup da tu dat xong file khoi dong len phan vung EFI cua o dich; khi do cho 6 giay roi ghi DUNG 1 lan
  # (loi thi thu lai toi da 3 lan, cach 5 giay). Setup thoat ma chua ghi thi ghi 1 lan nhu cu.
  function Test-EspXong { try { foreach ($pe in @(Get-Partition -DiskNumber ([int]$J.disk) -ErrorAction Stop | Where-Object { "$($_.GptType)" -eq '{c12a7328-f81f-11d2-ba4b-00a0c93ec93b}' })) { foreach ($ap in @($pe.AccessPaths)) { if ("$ap") { $gk = "$ap".TrimEnd('\') + '\EFI\Microsoft\Boot'; if ((Test-Path -LiteralPath "$gk\bootmgfw.efi") -and (Test-Path -LiteralPath "$gk\BCD")) { $bcdF = Get-Item -LiteralPath "$gk\BCD" -Force -ErrorAction Stop; if ($bcdF.LastWriteTime -ge $canhTu) { return $true } } } } } } catch {}; return $false }
  $canhTu = (Get-Date).AddSeconds(-5); $espLuc = $null; $thuDat = 0
  while ((Get-Date) -lt $tEnd) {
    $up = @(Get-Process -Name SetupHost, setup -ErrorAction SilentlyContinue)
    if ($J.uefi -and $setNext -eq 0 -and $thuDat -lt 3) {
      if (-not $espLuc -and (Test-EspXong)) { $espLuc = Get-Date; CW 'Setup da dat file khoi dong len phan vung EFI cua o dich' }
      $denLuc = ($espLuc -and ((Get-Date) - $espLuc).TotalSeconds -ge (6 + 5 * $thuDat)) -or (-not $up.Count)
      if ($denLuc) { $thuDat++; $rs = Set-BootNext; if ($rs) { $setNext++; CW "da dat lan khoi dong ke tiep (1 lan) vao Windows Boot Manager $rs | lan thu $thuDat | $(if ($espLuc) { 'sau khi Setup dat file khoi dong' } else { 'Setup da thoat, chua thay file khoi dong' })" } }
    }
    if (-not $up.Count) { break }; Start-Sleep 3 }
  # Legacy: Setup co the ghi file khoi dong len o BIOS dau tien (USB). Tra lai USB nhu cu, va dat file khoi dong Windows len chinh o vua cai.
  if (-not $J.uefi -and $S.ub) { try { $bk = 'X:\tmn-usb-boot-bak'; $now2 = (Get-FileHash "$($S.ub)\Boot\BCD").Hash
      if ($now2 -ne $S.ubh) { CW 'Legacy: Setup da sua menu USB de vao Windows -> giu nguyen toi luc dang nhap (cai-app tra lai tu BCD.tmn-bak)' } else { CW 'Legacy: file khoi dong cua USB khong bi doi' }
      $wp = $null; $sp = $null; foreach ($pp in @(Get-Partition -DiskNumber ([int]$J.disk))) { $Lw = "$($pp.DriveLetter)"; if (-not ($Lw -match '[A-Z]')) { try { $pp | Add-PartitionAccessPath -AssignDriveLetter -ErrorAction Stop; $pp = Get-Partition -DiskNumber $pp.DiskNumber -PartitionNumber $pp.PartitionNumber; $Lw = "$($pp.DriveLetter)" } catch {} }
        if ($Lw -match '[A-Z]') { if (Test-Path "$($Lw):\Windows\System32\winload.exe") { $wp = "$($Lw):" }; if ($pp.IsActive) { $sp = "$($Lw):" } } }
      if ($wp -and $sp) { $o = & bcdboot "$wp\Windows" /s $sp /f BIOS 2>&1; CW "Legacy: bcdboot $wp -> $sp : $o" } else { CW "Legacy: khong tim thay phan vung Windows ($wp) / he thong ($sp) tren o $($J.disk)" } } catch { CW "Legacy: xu ly file khoi dong loi: $($_.Exception.Message)" } }  # kiem o vua cai co file khoi dong dung kieu may khong
  try { $sysOk = $false; foreach ($p in @(Get-Partition -DiskNumber ([int]$J.disk) -ErrorAction Stop)) { $L = "$($p.DriveLetter)"; if (-not ($L -match '[A-Z]')) { try { $p | Add-PartitionAccessPath -AssignDriveLetter -ErrorAction Stop; $p = Get-Partition -DiskNumber $p.DiskNumber -PartitionNumber $p.PartitionNumber; $L = "$($p.DriveLetter)" } catch {} }
      if ($L -match '[A-Z]') { if ($J.uefi -and (Test-Path "$($L):\EFI\Microsoft\Boot\bootmgfw.efi")) { $sysOk = $true }; if (-not $J.uefi -and (Test-Path "$($L):\bootmgr") -and (Test-Path "$($L):\Boot\BCD")) { $sysOk = $true } } }
    CW "het pha dau Setup: o $($J.disk) $(if ($J.uefi) { 'UEFI' } else { 'Legacy' }) co file khoi dong: $sysOk | dat boot ke tiep: $setNext lan" } catch { CW "kiem o sau cai loi: $($_.Exception.Message)" }
  # Setup dung som (khong tao file khoi dong): chep nhat ky cua bo cai len USB va bao 1 cau, khong im lang quay ve man TMN (13/11, may ao co mang tu dau)
  if (-not $sysOk) { try { $ld = Join-Path $tmn ('logs\setup-dung-som-' + (Get-Date).ToString('MMdd-HHmmss')); New-Item -ItemType Directory -Force $ld | Out-Null
      foreach ($pf in @('X:\$WINDOWS.~BT\Sources\Panther\setupact.log', 'X:\$WINDOWS.~BT\Sources\Panther\setuperr.log', 'X:\Windows\Panther\setupact.log', 'X:\Windows\Panther\setuperr.log', 'X:\Windows\Panther\UnattendGC\setupact.log')) { if (Test-Path -LiteralPath $pf) { Copy-Item -LiteralPath $pf (Join-Path $ld (($pf -replace '[:\\$~]', '_').Trim('_'))) -Force } }
      foreach ($dl in [char[]](67..90)) { $pb = "$($dl):\`$WINDOWS.~BT\Sources\Panther"; if (Test-Path -LiteralPath $pb) { Copy-Item -LiteralPath "$pb\setupact.log", "$pb\setuperr.log" $ld -Force -ErrorAction SilentlyContinue } }
      $er = @(Get-ChildItem $ld -Filter '*setuperr*' -ErrorAction SilentlyContinue | ForEach-Object { Get-Content $_.FullName -Tail 5 }) | Select-Object -Last 5; CW "SETUP DUNG SOM, nhat ky: $ld | $($er -join ' / ')"
      [void][Windows.Forms.MessageBox]::Show("Bộ cài Windows dừng sớm, máy chưa được cài.`nBấm Cài Win lại; vẫn dừng thì rút dây mạng rồi thử. Nhật ký đã lưu trên USB.", 'Cài Windows') } catch { CW "chep nhat ky Setup loi: $($_.Exception.Message)" } }
}
CW 'tien trinh cai rieng ket thuc'
