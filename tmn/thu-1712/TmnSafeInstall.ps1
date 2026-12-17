# Cai Win an toan (sep 11/11): tho chon O CAI trong man hinh cua TMN (an o USB boot), xac nhan 1 lan ten + dung luong o se xoa,
# roi chay Setup cua Microsoft voi file tra loi tu chia dung o do (Setup khong hoi chon o nua). Dung trong USB boot.
# Tim dung thu muc goc app tren USB: ban hien hanh ten TMN-thu-re11, ban cu (truoc doi ten) ten TMN. Uu tien thu muc co san tools\si-run.ps1.
function SI-TmnDir {
  $c = @(); if ($script:TTTmn) { $c += $script:TTTmn }
  $u = $(if ($script:TTTmn) { Split-Path -Parent $script:TTTmn } else { $null })
  if ($u) { $c += (Join-Path $u 'TMN-thu-re11'); $c += (Join-Path $u 'TMN') }
  foreach ($d in $c) { if ($d -and (Test-Path (Join-Path $d 'tools\si-run.ps1'))) { return $d } }
  if ($c.Count) { return $c[0] }
  return $null
}
function SI-BootDiskNumbers {
  $usb = Split-Path -Parent $script:TTTmn; $L = $usb.Substring(0, 1)
  $n = @(); try { $n += (Get-Partition -DriveLetter $L -ErrorAction Stop).DiskNumber } catch {}
  foreach ($d in [char[]](67..90)) { if (Test-Path "$($d):\ventoy\ventoy.json") { try { $n += (Get-Partition -DriveLetter $d -ErrorAction Stop).DiskNumber } catch {} } }
  @($n | Select-Object -Unique)
}
# mau file tra loi: chung trong TMN\tools (USB Ventoy va USB boot thang); USB Ventoy cu con ban o ventoy\script
function SI-Template([string]$usb) { foreach ($p in (Join-Path (SI-TmnDir) 'tools\tmn-win-unattend.xml'), (Join-Path $usb 'ventoy\script\tmn-win-unattend.xml')) { if (Test-Path $p) { try { [xml]$x = Get-Content $p -Raw -Encoding UTF8; if ($x.unattend) { return $p } } catch {} } }; Join-Path (SI-TmnDir) 'tools\tmn-win-unattend.xml' }
function SI-DiskInfo([bool]$showUsb) {
  $boot = SI-BootDiskNumbers; $out = @()
  foreach ($d in Get-Disk | Sort-Object Number) {
    if ("$($d.FriendlyName)" -match 'Arsenal|ImDisk|RAM ?disk') { continue }   # o ao cua USB boot (nap vao RAM), khong phai o cua may
    if ($boot -contains $d.Number) { continue }                          # o dang boot (USB TMN) khong bao gio hien
    if (-not $showUsb -and "$($d.BusType)" -in 'USB', 'SD', 'MMC') { continue }
    $pd = $null; try { $pd = Get-PhysicalDisk | Where-Object { $_.DeviceId -eq "$($d.Number)" } | Select-Object -First 1 } catch {}
    $kind = $(if ($pd -and "$($pd.MediaType)" -eq 'SSD') { 'SSD' } elseif ($pd -and "$($pd.MediaType)" -eq 'HDD') { 'HDD' } else { '' }); $bus = $(if ("$($d.BusType)" -eq 'NVMe') { 'NVMe' } else { "$($d.BusType)" })
    $state = 'trống'; $win = $false; $used = 0; $locked = $false
    foreach ($p in @(Get-Partition -DiskNumber $d.Number -ErrorAction SilentlyContinue)) {
      $v = $null; try { $v = $p | Get-Volume -ErrorAction Stop } catch {}
      if ($v) { if ("$($v.FileSystem)" -eq '' -and $p.Size -gt 1GB) { $locked = $true }; if ($v.Size) { $used += ($v.Size - $v.SizeRemaining) } }
      $L = $p.DriveLetter; if ($L -and "$L" -match '[A-Z]' -and (Test-Path "$($L):\Windows\System32\config\SYSTEM")) { $win = $true }
    }
    if ($win) { $state = 'đang có Windows' } elseif ($locked) { $state = 'có phân vùng mã hoá / không đọc được' } elseif ($used -gt 1GB) { $state = "ổ dữ liệu, đã dùng $([math]::Round($used / 1GB)) GB" }
    $out += [pscustomobject]@{ n = $d.Number; model = "$($d.FriendlyName)".Trim(); gb = [math]::Round($d.Size / 1GB); kind = (@($bus, $kind) | Where-Object { $_ }) -join ' '; state = $state; win = $win; usb = ("$($d.BusType)" -eq 'USB') }
  }
  $out
}
# Ten tai khoan cuc bo tao san khi cai Win (khong mat khau, quan tri, tu dang nhap lan dau). Doi 1 cho nay theo sep chot.
$script:SIAcct = 'Admin'
$script:SIWin11Policy = 'A'   # CHO SEP CHON (A/B/C) - chua phat hanh   # sep chon 11/11 17:54
# Goi y o C theo dung luong (bang sep chot 11/11 15:54). So GB = GiB Windows bao: o 128GB ~119, 240GB ~223, 480GB ~447, 1TB ~931.
# duoi ~100: 1 o C; 120/128GB: C 60 + D; 240-256GB: C 120 + D; 480-512GB: C 200 + D; tu 1TB: C 250, con lai chia doi D + E. Muc o giua: lay muc thap hon.
function SI-SuggestC([double]$gb) { if ($gb -lt 100) { 0 } elseif ($gb -lt 210) { 60 } elseif ($gb -lt 420) { 120 } elseif ($gb -lt 880) { 200 } else { 250 } }
function SI-Unattend([string]$base, [int]$disk, [int]$index, [bool]$uefi, $drvPath = '', [int]$cGB = 0, [int]$nParts = 2, [long]$diskMB = 0, [string]$acct = $script:SIAcct) {
  # $drvPath: 1 chuoi hoac mang nhieu chuoi duong dan (03/12: them nhieu duong dan cho driver Surface chinh chu, khong chi 1 duong giu driver cu)
  [xml]$x = Get-Content $base -Raw -Encoding UTF8; $ns = 'urn:schemas-microsoft-com:unattend'
  $setup = $x.unattend.settings | Where-Object { $_.pass -eq 'windowsPE' } | ForEach-Object { $_.component } | Where-Object { $_.name -eq 'Microsoft-Windows-Setup' }
  $cMB = $(if ($cGB -gt 0) { $cGB * 1024 } else { 0 })
  $parts = $(if ($uefi) { @(@(1, 'EFI', 260, 'FAT32', 'System'), @(2, 'MSR', 16, '', ''), @(3, 'Primary', $cMB, 'NTFS', 'Windows')) } else { @(@(1, 'Primary', 500, 'NTFS', 'System'), @(2, 'Primary', $cMB, 'NTFS', 'Windows')) })
  if ($cGB -gt 0 -and $nParts -ge 3 -and $diskMB -gt 0) { $dMB = [long][math]::Floor(($diskMB - 260 - 16 - 8 - $cMB) / 2); $parts += ,@(($parts.Count + 1), 'Primary', $dMB, 'NTFS', 'Du lieu'); $parts += ,@(($parts.Count + 1), 'Primary', 0, 'NTFS', 'Du lieu 2') }   # 3 o: C + D + E chia doi phan con lai
  elseif ($cGB -gt 0) { $parts += ,@(($parts.Count + 1), 'Primary', 0, 'NTFS', 'Du lieu') }   # o D: phan con lai
  $winPart = $(if ($uefi) { 3 } else { 2 })
  $cp = ''; $mp = ''; $mo = 0   # $mo: thu tu ModifyPartition phai lien nhau 1,2,3
  foreach ($q in $parts) { $cp += "<CreatePartition wcm:action=`"add`"><Order>$($q[0])</Order><Type>$($q[1])</Type>" + $(if ($q[2]) { "<Size>$($q[2])</Size>" } else { '<Extend>true</Extend>' }) + '</CreatePartition>'
    if ($q[3]) { $mo++; $mp += "<ModifyPartition wcm:action=`"add`"><Order>$mo</Order><PartitionID>$($q[0])</PartitionID><Format>$($q[3])</Format><Label>$($q[4])</Label>" + $(if (-not $uefi -and $q[0] -eq 1) { '<Active>true</Active>' } else { '' }) + '</ModifyPartition>' } }
  $frag = "<DiskConfiguration xmlns=`"$ns`" xmlns:wcm=`"http://schemas.microsoft.com/WMIConfig/2002/State`"><Disk wcm:action=`"add`"><DiskID>$disk</DiskID><WillWipeDisk>true</WillWipeDisk><CreatePartitions>$cp</CreatePartitions><ModifyPartitions>$mp</ModifyPartitions></Disk><WillShowUI>OnError</WillShowUI></DiskConfiguration>" +
          "<ImageInstall xmlns=`"$ns`"><OSImage>" + $(if ($index -gt 0) { "<InstallFrom><MetaData xmlns:wcm=`"http://schemas.microsoft.com/WMIConfig/2002/State`" wcm:action=`"add`"><Key>/IMAGE/INDEX</Key><Value>$index</Value></MetaData></InstallFrom>" } else { '' }) + "<InstallTo><DiskID>$disk</DiskID><PartitionID>$winPart</PartitionID></InstallTo><InstallToAvailablePartition>false</InstallToAvailablePartition><WillShowUI>OnError</WillShowUI></OSImage></ImageInstall>"   # dung thu tu trong luoc do cua Microsoft
  $tmp = New-Object Xml.XmlDocument; $wrap = $tmp.CreateElement('w'); $wrap.InnerXml = $frag
  $first = $setup.FirstChild; foreach ($node in @($wrap.ChildNodes)) { [void]$setup.InsertBefore($x.ImportNode($node, $true), $first) }   # DiskConfiguration, ImageInstall dung truoc RunSynchronous / UserData (thu tu Windows SIM)
  $drvPaths = @($drvPath) | Where-Object { $_ -and (Test-Path $_) } | Select-Object -Unique
  if ($drvPaths.Count) {   # driver giu lai tu Windows cu + driver Surface chinh chu (03/12): Setup nap vao Windows moi ngay luc cai (khong can mang, khong qua X:)
    $pe = $x.unattend.settings | Where-Object { $_.pass -eq 'windowsPE' }
    $pc = ''; $kv = 0; foreach ($dp in $drvPaths) { $kv++; $pc += "<PathAndCredentials wcm:action=`"add`" wcm:keyValue=`"$kv`"><Path>$([Security.SecurityElement]::Escape($dp))</Path></PathAndCredentials>" }
    $w2 = $tmp.CreateElement('w'); $w2.InnerXml = "<component xmlns=`"$ns`" xmlns:wcm=`"http://schemas.microsoft.com/WMIConfig/2002/State`" name=`"Microsoft-Windows-PnpCustomizationsWinPE`" processorArchitecture=`"amd64`" publicKeyToken=`"31bf3856ad364e35`" language=`"neutral`" versionScope=`"nonSxS`"><DriverPaths>$pc</DriverPaths></component>"
    [void]$pe.AppendChild($x.ImportNode($w2.FirstChild, $true))
  }
  # --- bo qua OOBE (may khong co mang van vao thang desktop): an man noi mang / tai khoan Microsoft / dieu khoan; tai khoan cuc bo quan tri, khong mat khau, tu dang nhap lan dau
  $acct = ($acct -replace '[^\p{L}\p{N} ._-]', '').Trim(); if (-not $acct) { $acct = 'User' }; $wcm = 'http://schemas.microsoft.com/WMIConfig/2002/State'
  $oo = $x.unattend.settings | Where-Object { $_.pass -eq 'oobeSystem' } | Select-Object -First 1
  if (-not $oo) { $oo = $x.CreateElement('settings', $ns); $oo.SetAttribute('pass', 'oobeSystem'); [void]$x.unattend.AppendChild($oo) }
  $sh = @($oo.component | Where-Object { $_.name -eq 'Microsoft-Windows-Shell-Setup' })[0]
  if (-not $sh) { $w3 = $tmp.CreateElement('w'); $w3.InnerXml = "<component xmlns=`"$ns`" name=`"Microsoft-Windows-Shell-Setup`" processorArchitecture=`"amd64`" publicKeyToken=`"31bf3856ad364e35`" language=`"neutral`" versionScope=`"nonSxS`" />"; $sh = $oo.AppendChild($x.ImportNode($w3.FirstChild, $true)) }
  foreach ($old in @($sh.ChildNodes | Where-Object { $_.LocalName -in 'OOBE', 'UserAccounts', 'AutoLogon' })) { [void]$sh.RemoveChild($old) }
  $ae = [Security.SecurityElement]::Escape($acct)
  $w4 = $tmp.CreateElement('w'); $w4.InnerXml = "<OOBE xmlns=`"$ns`"><HideEULAPage>true</HideEULAPage><HideOEMRegistrationScreen>true</HideOEMRegistrationScreen><HideOnlineAccountScreens>true</HideOnlineAccountScreens><HideWirelessSetupInOOBE>true</HideWirelessSetupInOOBE><HideLocalAccountScreen>true</HideLocalAccountScreen><ProtectYourPC>3</ProtectYourPC><SkipUserOOBE>true</SkipUserOOBE></OOBE>" +
    "<UserAccounts xmlns=`"$ns`"><LocalAccounts><LocalAccount xmlns:wcm=`"$wcm`" wcm:action=`"add`"><Name>$ae</Name><DisplayName>$ae</DisplayName><Group>Administrators</Group><Password><Value></Value><PlainText>true</PlainText></Password></LocalAccount></LocalAccounts></UserAccounts>" +
    "<AutoLogon xmlns=`"$ns`"><Enabled>true</Enabled><Username>$ae</Username><LogonCount>1</LogonCount><Password><Value></Value><PlainText>true</PlainText></Password></AutoLogon>"
  foreach ($node in @($w4.ChildNodes)) { $nn = $x.ImportNode($node, $true); if ($nn.LocalName -eq 'AutoLogon') { [void]$sh.InsertBefore($nn, $sh.FirstChild) } else { [void]$sh.AppendChild($nn) } }   # thu tu: AutoLogon, FirstLogonCommands, OOBE, UserAccounts
  # ngon ngu / ban phim / vung o buoc OOBE: khong hoi man quoc gia, ban phim
  foreach ($old in @($oo.component | Where-Object { $_.name -eq 'Microsoft-Windows-International-Core' })) { [void]$oo.RemoveChild($old) }
  $w6 = $tmp.CreateElement('w'); $w6.InnerXml = "<component xmlns=`"$ns`" name=`"Microsoft-Windows-International-Core`" processorArchitecture=`"amd64`" publicKeyToken=`"31bf3856ad364e35`" language=`"neutral`" versionScope=`"nonSxS`"><InputLocale>0409:00000409</InputLocale><SystemLocale>en-US</SystemLocale><UILanguage>en-US</UILanguage><UserLocale>vi-VN</UserLocale></component>"
  [void]$oo.InsertBefore($x.ImportNode($w6.FirstChild, $true), $oo.FirstChild)
  # app + chuoi sau cai nam san tren o C (Setup chep thu muc $OEM$ cua bo cau hinh truoc lan khoi dong lai dau) -> rut USB sau do van co app (sep 12/11 08:1x: Dell 5520 khong co app)
  foreach ($old in @($setup.ChildNodes | Where-Object { $_.LocalName -eq 'UseConfigurationSet' })) { [void]$setup.RemoveChild($old) }
  $ucs = $x.CreateElement('UseConfigurationSet', $ns); $ucs.InnerText = 'true'; $ud = @($setup.ChildNodes | Where-Object { $_.LocalName -eq 'UserData' })[0]; if ($ud) { [void]$setup.InsertBefore($ucs, $ud) } else { [void]$setup.AppendChild($ucs) }
  $flc = @($sh.ChildNodes | Where-Object { $_.LocalName -eq 'FirstLogonCommands' })[0]
  if ($flc -and "$((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Manufacturer)" -notmatch 'Apple' -and -not $env:TMN_TEST_APPLE) { foreach ($sc0 in @($flc.ChildNodes)) { if ("$($sc0.Order)" -eq '1' -and "$($sc0.CommandLine)" -match 'bootcamp') { [void]$flc.RemoveChild($sc0) } }; $on = 0; foreach ($sc1 in @($flc.ChildNodes)) { if ($sc1.Order) { $on++; $sc1.Order = "$on" } } }   # may khong phai Mac: khong chay Boot Camp (sep 12/11: C:\TMN-BootCamp tren Dell)
  if ($flc) { $loc = '%SystemDrive%\ProgramData\TMN\sau-cai'; foreach ($sc in @($flc.ChildNodes)) { if ("$($sc.CommandLine)" -match 'after-install') { $sc.CommandLine = "cmd /c if exist $loc\fl.cmd (call $loc\fl.cmd) else (for %d in (D E F G H I J K L M N O P Q R S T U V W Y Z) do if exist %d:\TMN\desktop\fl.cmd call %d:\TMN\desktop\fl.cmd)"} } }
  # BypassNRO bang cach chinh thuc (khoa OOBE) o buoc specialize
  $sp = $x.unattend.settings | Where-Object { $_.pass -eq 'specialize' } | Select-Object -First 1
  if (-not $sp) { $sp = $x.CreateElement('settings', $ns); $sp.SetAttribute('pass', 'specialize'); [void]$x.unattend.InsertBefore($sp, $oo) }
  $w5 = $tmp.CreateElement('w'); $w5.InnerXml = "<component xmlns=`"$ns`" xmlns:wcm=`"$wcm`" name=`"Microsoft-Windows-Deployment`" processorArchitecture=`"amd64`" publicKeyToken=`"31bf3856ad364e35`" language=`"neutral`" versionScope=`"nonSxS`"><RunSynchronous><RunSynchronousCommand wcm:action=`"add`"><Order>1</Order><Path>reg add HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\OOBE /v BypassNRO /t REG_DWORD /d 1 /f</Path></RunSynchronousCommand><RunSynchronousCommand wcm:action=`"add`"><Order>2</Order><Path>reg add HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU /v AUOptions /t REG_DWORD /d 2 /f</Path></RunSynchronousCommand><RunSynchronousCommand wcm:action=`"add`"><Order>3</Order><Path>reg add HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate\AU /v NoAutoRebootWithLoggedOnUsers /t REG_DWORD /d 1 /f</Path></RunSynchronousCommand><RunSynchronousCommand wcm:action=`"add`"><Order>4</Order><Path>reg add HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate /v ExcludeWUDriversInQualityUpdate /t REG_DWORD /d 1 /f</Path></RunSynchronousCommand><RunSynchronousCommand wcm:action=`"add`"><Order>5</Order><Path>reg add HKLM\SYSTEM\CurrentControlSet\Control\BitLocker /v PreventDeviceEncryption /t REG_DWORD /d 1 /f</Path></RunSynchronousCommand><RunSynchronousCommand wcm:action=`"add`"><Order>6</Order><Path>net accounts /maxpwage:unlimited</Path></RunSynchronousCommand><RunSynchronousCommand wcm:action=`"add`"><Order>7</Order><Path>cmd /c if exist %SystemDrive%\ProgramData\TMN\sau-cai\dat.cmd %SystemDrive%\ProgramData\TMN\sau-cai\dat.cmd</Path></RunSynchronousCommand></RunSynchronous></component>"
  [void]$sp.AppendChild($x.ImportNode($w5.FirstChild, $true))
  $xFreeMB = $(if (Test-Path 'X:\') { try { [math]::Floor((Get-PSDrive X).Free / 1MB) } catch { $null } } else { $null })
  $td = SI-TmnDir; if (-not $td -and $PSScriptRoot) { $td = Split-Path -Parent $PSScriptRoot }
  $out = $(if ($null -ne $xFreeMB -and $xFreeMB -gt 300) { 'X:\tmn-unattend.xml' } elseif ($null -ne $xFreeMB -and $td -and (Test-Path $td)) { Join-Path $td 'tam-cai\tmn-unattend.xml' } else { Join-Path $env:TEMP 'tmn-unattend.xml' })
  $od = Split-Path -Parent $out; if (-not (Test-Path $od)) { New-Item -ItemType Directory -Force $od | Out-Null }
  $x.Save($out); $out
}
# key Windows OEM trong BIOS (bang ACPI MSDM): chi tra ve 5 ky tu cuoi de hien; key day du khong luu, khong ghi log
function SI-OemKeyTail {
  try { Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class SIFw { [DllImport("kernel32.dll")] public static extern uint GetSystemFirmwareTable(uint sig, uint id, byte[] buf, uint size); }' -ErrorAction SilentlyContinue
    $sig = 0x41435049; $id = [BitConverter]::ToUInt32([Text.Encoding]::ASCII.GetBytes('MSDM'), 0); $n = [SIFw]::GetSystemFirmwareTable($sig, $id, $null, 0); if ($n -lt 85) { return $null }
    $b = New-Object byte[] $n; [void][SIFw]::GetSystemFirmwareTable($sig, $id, $b, $n); $k = [Text.Encoding]::ASCII.GetString($b, 56, 29); $tail = $k.Substring(24); $k = $null; [Array]::Clear($b, 0, $b.Length)
    if ($tail -match '^[A-Z0-9]{5}$') { $tail } else { $null } } catch { $null }
}
function SI-Editions([string]$drive) {
  $wim = @(Get-ChildItem "$($drive):\sources" -Filter 'install.*' -ErrorAction SilentlyContinue)[0]; if (-not $wim) { return @() }
  $txt = (& dism.exe /English /Get-WimInfo "/WimFile:$($wim.FullName)") -join "`n"; $r = @()
  foreach ($m in [regex]::Matches($txt, 'Index : (\d+)\s*\nName : ([^\n]+)')) { $r += [pscustomobject]@{ i = [int]$m.Groups[1].Value; name = $m.Groups[2].Value.Trim() } }
  $r
}
# xuat driver ben thu ba cua Windows dang co tren o se xoa ra USB\TMN\driver-giu-lai\<serial> (dism offline). Loi / o ma hoa: bo qua, khong dung cai.
function SI-ExportDrivers([int]$disk, [string]$usb) {
  try {
    $win = $null; foreach ($p in @(Get-Partition -DiskNumber $disk -ErrorAction SilentlyContinue)) { $L = "$($p.DriveLetter)"; if ($L -match '[A-Z]' -and (Test-Path "$($L):\Windows\System32\config\SYSTEM")) { $win = "$($L):\" } }
    if (-not $win) { return '' }
    $sn = "$((Get-CimInstance Win32_BIOS).SerialNumber)".Trim() -replace '[^A-Za-z0-9_-]', ''; if (-not $sn) { $sn = 'may' }
    $dst = Join-Path (SI-TmnDir) "driver-giu-lai\$sn"; New-Item -ItemType Directory -Force $dst | Out-Null
    $free = (Get-PSDrive $usb.Substring(0, 1)).Free; if ($free -lt 2GB) { return '' }
    $p = Start-Process dism.exe -ArgumentList "/English /Image:$win /Export-Driver /Destination:`"$dst`"" -Wait -PassThru -WindowStyle Hidden
    if ($p.ExitCode -eq 0 -and @(Get-ChildItem $dst -Recurse -Filter *.inf -ErrorAction SilentlyContinue).Count) { return $dst } else { return '' }
  } catch { return '' }
}
function TT-SafeInstall($iso) {
  $k = 1.25 * $(if ($script:UiK) { $script:UiK } elseif ($TS) { $TS } else { 1.0 }); $bg = [Drawing.Color]::FromArgb(22, 26, 32); $fg = [Drawing.Color]::FromArgb(236, 242, 248); $mut = [Drawing.Color]::FromArgb(150, 165, 185); $ac = [Drawing.Color]::FromArgb(0, 160, 210)
  try { $m = Get-DiskImage -ImagePath $iso.FullName; if (-not $m.Attached) { [void](Mount-DiskImage -ImagePath $iso.FullName -ErrorAction Stop) }; $drv = (Get-DiskImage -ImagePath $iso.FullName | Get-Volume).DriveLetter } catch { [void](TT-Dlg "Không gắn được file ISO (mã lỗi $('0x{0:X8}' -f $_.Exception.HResult)). Chép lại file ISO vào USB rồi thử." @('OK') 'Cài Windows'); return }
  $uefi = $false; try { $uefi = ((Get-ItemProperty 'HKLM:\System\CurrentControlSet\Control' -Name PEFirmwareType).PEFirmwareType -eq 2) } catch {}
  $f = New-Object Windows.Forms.Form; $f.Text = 'Cài Windows - chọn ổ'; $f.FormBorderStyle = 'FixedDialog'; $f.StartPosition = 'CenterScreen'; $f.MaximizeBox = $false; $f.MinimizeBox = $false; $f.BackColor = $bg; $f.ForeColor = $fg; $f.Font = New-Object Drawing.Font('Segoe UI', [float](9.5 * $k)); $f.ClientSize = New-Object Drawing.Size([int](850 * $k), [int](420 * $k))
  $h = New-Object Windows.Forms.Label; $h.Text = "Chọn ổ để cài $($iso.BaseName -replace '_', ' ') (máy khởi động kiểu $(if ($uefi) { 'UEFI' } else { 'Legacy' })). Ổ USB boot đã được ẩn."; $h.AutoSize = $false; $h.Bounds = New-Object Drawing.Rectangle([int](16 * $k), [int](12 * $k), [int](818 * $k), [int](40 * $k))
  $lv = New-Object Windows.Forms.ListView; $lv.View = 'Details'; $lv.FullRowSelect = $true; $lv.MultiSelect = $false; $lv.HideSelection = $false; $lv.BackColor = [Drawing.Color]::FromArgb(30, 35, 43); $lv.ForeColor = $fg; $lv.BorderStyle = 'None'; $lv.Font = New-Object Drawing.Font('Segoe UI Semibold', [float](9.8 * $k)); $lv.Bounds = New-Object Drawing.Rectangle([int](16 * $k), [int](56 * $k), [int](818 * $k), [int](200 * $k))
  foreach ($colDef in @(@('Ổ', 50), @('Tên ổ', 300), @('Dung lượng', 100), @('Loại', 100), @('Đang có', 250))) { [void]$lv.Columns.Add($colDef[0], [int]($colDef[1] * $k)) }
  $cbU = New-Object Windows.Forms.CheckBox; $cbU.Text = 'Hiện cả ổ USB gắn ngoài'; $cbU.AutoSize = $true; $cbU.Location = New-Object Drawing.Point([int](16 * $k), [int](264 * $k)); $cbU.ForeColor = $mut
  # sep 01/12: may khong co key BIOS -> chon phien ban o man Setup; may co key -> o chon o day, mac dinh de Setup theo key (khong ghi /IMAGE/INDEX)
  $oem = SI-OemKeyTail; $ce = $null; $eds = @(); if ($oem) { $eds = @(SI-Editions $drv) }
  $le = New-Object Windows.Forms.Label; $le.AutoSize = $false; $le.Bounds = New-Object Drawing.Rectangle([int](16 * $k), [int](292 * $k), [int](505 * $k), [int](40 * $k))
  if ($oem -and $eds.Count) {
    $le.Text = 'Phiên bản:'; $le.AutoSize = $true; $le.Location = New-Object Drawing.Point([int](16 * $k), [int](300 * $k))
    $ce = New-Object Windows.Forms.ComboBox; $ce.DropDownStyle = 'DropDownList'; $ce.Bounds = New-Object Drawing.Rectangle([int](100 * $k), [int](296 * $k), [int](410 * $k), [int](26 * $k))
    [void]$ce.Items.Add("Để Setup chọn theo key trong BIOS (…$oem)"); foreach ($e in $eds) { [void]$ce.Items.Add("$($e.i). $($e.name)") }; $ce.SelectedIndex = 0
  } else { $le.Text = 'Phiên bản (Home, Pro…): chọn ở màn Setup của Windows.' }
  $cbD = New-Object Windows.Forms.CheckBox; $cbD.Text = 'Giữ driver của Windows cũ (wifi, touchpad…) và nạp lại khi cài'; $cbD.AutoSize = $true; $cbD.Checked = $false; $cbD.Visible = $false;   # sep 12/11 06:18: xoa ca o thi khong sao luu driver, khong luu driver len USB
   $cbD.Location = New-Object Drawing.Point([int](250 * $k), [int](264 * $k)); $cbD.ForeColor = $fg
  $lp = New-Object Windows.Forms.Label; $lp.Text = 'Chia ổ:'; $lp.AutoSize = $true; $lp.Location = New-Object Drawing.Point([int](530 * $k), [int](300 * $k))
  $cp = New-Object Windows.Forms.ComboBox; $cp.DropDownStyle = 'DropDownList'; $cp.Bounds = New-Object Drawing.Rectangle([int](585 * $k), [int](296 * $k), [int](80 * $k), [int](26 * $k)); [void]$cp.Items.AddRange(@('1 ổ', '2 ổ', '3 ổ'))
  $nc = New-Object Windows.Forms.NumericUpDown; $nc.Bounds = New-Object Drawing.Rectangle([int](672 * $k), [int](296 * $k), [int](70 * $k), [int](26 * $k)); $nc.Minimum = 40; $nc.Maximum = 4000; $nc.Value = 120; $nc.BackColor = [Drawing.Color]::FromArgb(36, 42, 52); $nc.ForeColor = $fg
  $lg = New-Object Windows.Forms.Label; $lg.Text = 'GB cho C'; $lg.AutoSize = $true; $lg.Location = New-Object Drawing.Point([int](748 * $k), [int](300 * $k)); $lg.ForeColor = $mut
  $cp.Add_SelectedIndexChanged({ $nc.Enabled = ($cp.SelectedIndex -ge 1); $lg.Enabled = $nc.Enabled }.GetNewClosure())
  $warn = New-Object Windows.Forms.Label; $warn.AutoSize = $false; $warn.Bounds = New-Object Drawing.Rectangle([int](16 * $k), [int](334 * $k), [int](818 * $k), [int](26 * $k)); $warn.ForeColor = [Drawing.Color]::FromArgb(255, 110, 100)
  $go = New-Object Windows.Forms.Button; $go.Text = 'Xoá ổ đã chọn và cài'; $go.FlatStyle = 'Flat'; $go.BackColor = [Drawing.Color]::FromArgb(196, 43, 28); $go.ForeColor = 'White'; $go.AutoSize = $true; $go.Padding = New-Object Windows.Forms.Padding([int](10 * $k), [int](3 * $k), [int](10 * $k), [int](3 * $k)); $go.Location = New-Object Drawing.Point([int](16 * $k), [int](370 * $k)); $go.Enabled = $false
  $man = New-Object Windows.Forms.Button; $man.Text = 'Tự chọn ổ trong Setup'; $man.FlatStyle = 'Flat'; $man.ForeColor = $fg; $man.FlatAppearance.BorderColor = $ac; $man.AutoSize = $true; $man.Padding = $go.Padding; $man.Location = New-Object Drawing.Point([int](250 * $k), [int](370 * $k))
  $cl = New-Object Windows.Forms.Button; $cl.Text = 'Đóng'; $cl.FlatStyle = 'Flat'; $cl.ForeColor = $fg; $cl.FlatAppearance.BorderColor = $ac; $cl.AutoSize = $true; $cl.Padding = $go.Padding; $cl.Location = New-Object Drawing.Point([int](740 * $k), [int](370 * $k)); $cl.DialogResult = 'Cancel'
  $SI = @{ disks = @() }   # dung chung giua cac nut (closure), khong dung $script:
  $fill = { $lv.Items.Clear(); $SI.disks = @(SI-DiskInfo $cbU.Checked); $pre = -1; $i = 0
    foreach ($d in $SI.disks) { $it = New-Object Windows.Forms.ListViewItem("$($d.n)"); foreach ($s in @($d.model, "$($d.gb) GB", $d.kind, $d.state)) { [void]$it.SubItems.Add("$s") }; if ($d.win -and $pre -lt 0) { $pre = $i }; [void]$lv.Items.Add($it); $i++ }
    if (-not $SI.disks.Count) { $warn.Text = 'Chưa thấy ổ cứng trong máy. Muốn kiểm tra máy đang có Windows: mở app trong Windows của máy. Chỉ khi cài Windows mới và không cần giữ dữ liệu: vào BIOS đổi RAID On sang AHCI/NVMe.' } elseif (@($SI.disks | Where-Object win).Count -gt 1) { $warn.Text = 'Có nhiều ổ đang có Windows: hãy chọn đúng ổ cần cài.' } else { $warn.Text = '' }
    if ($pre -ge 0 -and @($SI.disks | Where-Object win).Count -eq 1) { $lv.Items[$pre].Selected = $true } }.GetNewClosure()
  $cbU.Add_CheckedChanged($fill); $lv.Add_SelectedIndexChanged({ $go.Enabled = ($lv.SelectedItems.Count -eq 1)
    if ($lv.SelectedIndices.Count) { $gb = $SI.disks[$lv.SelectedIndices[0]].gb; $sug = SI-SuggestC $gb; if ($sug) { $cp.SelectedIndex = $(if ($gb -ge 880) { 2 } else { 1 }); $nc.Maximum = [math]::Max(40, $gb - 20); $nc.Value = $sug } else { $cp.SelectedIndex = 0 } } }.GetNewClosure())
  $man.Add_Click({ $f.Tag = 'manual'; $f.Close() }.GetNewClosure())
  $go.Add_Click({ $d = $SI.disks[$lv.SelectedIndices[0]]
    if ((TT-Dlg "Sẽ xoá hết cả ổ này, kể cả $(if ("$((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Manufacturer)" -match 'Apple' -or $env:TMN_TEST_APPLE) { 'macOS' } else { 'ổ D' }) và mọi dữ liệu trên đó: ổ $($d.n) $($d.model), $($d.gb) GB ($($d.state)).`n$(if ($cp.SelectedIndex -eq 2) { "Chia 3 ổ: C $([int]$nc.Value) GB, phần còn lại chia đôi thành D và E." } elseif ($cp.SelectedIndex -eq 1) { "Chia 2 ổ: C $([int]$nc.Value) GB + D phần còn lại." } else { 'Để 1 ổ C.' })`nỔ khác không bị đụng tới." @('Xoá và cài', 'Huỷ') 'Xác nhận xoá ổ') -ne 'Xoá và cài') { return }
    $f.Tag = @{ cGB = $(if ($cp.SelectedIndex -ge 1) { [int]$nc.Value } else { 0 }); nParts = $cp.SelectedIndex + 1; keepDrv = $cbD.Checked; disk = $d.n; index = $(if ($ce -and $ce.SelectedIndex -gt 0) { [int]("$($ce.SelectedItem)" -replace '\..*$', '') } else { 0 }) }; $f.Close() }.GetNewClosure())
  $f.Controls.AddRange(@($h, $lv, $cbU, $cbD, $le, $lp, $cp, $nc, $lg, $warn, $go, $man, $cl)); if ($ce) { $f.Controls.Add($ce) }; $f.CancelButton = $cl; & $fill
  if ($env:TMN_FORMSHOT) { $f.StartPosition = 'Manual'; $f.Location = '0,0'; $f.Show(); for ($q = 0; $q -lt 10; $q++) { [Windows.Forms.Application]::DoEvents(); Start-Sleep -Milliseconds 50 }; $bm = New-Object Drawing.Bitmap($f.Width, $f.Height); $f.DrawToBitmap($bm, (New-Object Drawing.Rectangle(0, 0, $f.Width, $f.Height))); $bm.Save($env:TMN_FORMSHOT); $f.Close(); return }   # chi de chup anh kiem tra
  if ($env:TMN_AUTODISK) { $f.Tag = @{ disk = [int]$env:TMN_AUTODISK; index = [int]$env:TMN_AUTOINDEX; cGB = [int]$env:TMN_AUTOCGB; nParts = $(if ($env:TMN_AUTOPARTS) { [int]$env:TMN_AUTOPARTS } else { 2 }) } } else {
    # 15/12: giao dien moi (tools\TmnSafeInstallUI.ps1). Thieu tep hoac loi -> man cu ben duoi, phan cai khong doi.
    $siMoi = $false; $siUi = Join-Path (SI-TmnDir) 'tools\TmnSafeInstallUI.ps1'
    if (-not $env:TMN_UI_CU -and (Test-Path $siUi)) { try { . $siUi; $f.Tag = SI-ChonMoi $iso "$drv" $uefi $k; $siMoi = $true } catch { $f.Tag = $null; try { Add-Content (Join-Path (SI-TmnDir) ('logs\cai-win-chon-' + (Get-Date).ToString('MMdd') + '.txt')) ("{0:HH:mm:ss} loi giao dien moi, quay ve man cu: {1}" -f (Get-Date), $_.Exception.Message) -Encoding UTF8 } catch {}; try { if ((Get-Command TT-HoiSaoLuu -ErrorAction Ignore) -and -not (TT-HoiSaoLuu)) { $siMoi = $true } } catch {} } }
    if (-not $siMoi) { [void]$f.ShowDialog() }
  }
  $sel = $f.Tag; $f.Dispose()
  function SIL($m) { try { $d = Join-Path (SI-TmnDir) 'logs'; New-Item -ItemType Directory -Force $d | Out-Null; Add-Content (Join-Path $d ('cai-win-chon-' + (Get-Date).ToString('MMdd') + '.txt')) ("{0:HH:mm:ss} {1}" -f (Get-Date), $m) -Encoding UTF8 } catch {} }
  # chuan Windows 11 (sep 12/11 15:04 Precision 5510 i7-6820HQ: Setup bao "This PC can't run Windows 11"). $script:SIWin11Policy: 'A' = bao truoc + Van cai / Win 10; 'B' = cai khong hoi; 'C' = khong cho, goi y Win 10.
  if ($sel -is [hashtable] -and "$($iso.Name)" -notmatch 'Win10|Windows.?10' -and (-not $env:TMN_AUTODISK -or $env:TMN_AUTOW11)) {   # TMN_AUTOW11: chi de thu tren may ao (tra loi thay tho)
    $miss = @()
    try { $cpu = "$((Get-CimInstance Win32_Processor | Select-Object -First 1).Name)"; if ($cpu -match 'Intel.*\bi[3579]-(\d{4,5})') { $mn = $Matches[1]; $gn = $(if ($cpu -match '\b(\d{1,2})th Gen\b') { [int]$Matches[1] } elseif ($mn.Length -eq 5 -or $mn.StartsWith('1')) { [int]$mn.Substring(0, 2) } else { [int]$mn.Substring(0, 1) }); if ($gn -lt 8) { $miss += "CPU đời $gn" } } elseif ($cpu -match 'Intel.*(Pentium|Celeron|Atom|Core\(TM\)2)') { $miss += 'CPU cũ' } elseif ($cpu -match 'AMD.*Ryzen \d (\d)\d{2,3}') { if ([int]$Matches[1] -lt 2) { $miss += 'CPU Ryzen đời 1' } } } catch {}
    try { $tp = Get-CimInstance -Namespace root\cimv2\Security\MicrosoftTpm Win32_Tpm -ErrorAction Stop; if (-not $tp) { $miss += 'không có TPM' } elseif ("$($tp.SpecVersion)" -notmatch '^2') { $miss += 'TPM 1.2' } } catch { $miss += 'không đọc được TPM' }
    if (-not $uefi) { $miss += 'đang chạy Legacy' }
    try { if ((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory -lt 3.8GB) { $miss += 'RAM dưới 4 GB' } } catch {}
    if ($miss.Count) { SIL "may khong du chuan Win 11: $($miss -join ', ') (che do $script:SIWin11Policy)"
      $pol = "$script:SIWin11Policy"; $i10 = @(Get-ChildItem (Split-Path $iso.FullName) -Filter '*.iso' -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'Win10|Windows.?10' }) | Select-Object -First 1
      if ($pol -eq 'B') { $sel.bypass = $true }
      else { $btn = @(); if ($pol -ne 'C') { $btn += 'Vẫn cài' }; if ($i10) { $btn += 'Cài Windows 10' }; $btn += 'Huỷ'
        $ans = if ($env:TMN_AUTOW11) { $env:TMN_AUTOW11 } else { TT-Dlg "Máy không đủ chuẩn Windows 11 ($($miss -join ', '))." $btn 'Windows 11' }
        if ($ans -eq 'Vẫn cài') { $sel.bypass = $true; SIL 'tho chon van cai Windows 11 (bo qua kiem tra cua bo cai)' }
        elseif ($ans -eq 'Cài Windows 10') { SIL 'tho chuyen sang Windows 10'; try { $m10 = Get-DiskImage -ImagePath $i10.FullName; if (-not $m10.Attached) { [void](Mount-DiskImage -ImagePath $i10.FullName -ErrorAction Stop) } } catch {}; TT-SafeInstall $i10; return }
        else { return } } } }
  # kieu khoi dong (sep 12/11 12:02 "phai hien bang hoi, vi du dang khoi dong bang legacy khuyen nghi chuyen sang uefi"): hoi TRUOC khi dung o
  if ($sel -is [hashtable] -and -not $uefi -and -not $env:TMN_AUTODISK) {
    $w10 = ("$($iso.Name)" -match 'Win10|Windows.?10'); $bl = $null; try { $bl = Get-Content (Join-Path $env:TEMP 'tmn-scan.json') -Raw -Encoding UTF8 | ConvertFrom-Json } catch {}
    $pw = $(if ($bl -and $bl.biosLock -and ($bl.biosLock.admin -or $bl.biosLock.setup)) { "`nBIOS có mật khẩu: cần mật khẩu chủ máy." } else { '' })
    $mk = "$((Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue).Manufacturer)"
    $hs = [ordered]@{ Dell = 'Dell: F2 > Boot Sequence > UEFI'; HP = 'HP: F10 > Advanced > Boot Options > tắt Legacy'; Lenovo = 'Lenovo: F1/F2 > Startup > UEFI Only'; ASUS = 'Asus: F2 > Boot > tắt CSM'; Acer = 'Acer: F2 > Boot > Boot Mode UEFI' }
    $mine = @($hs.Keys | Where-Object { $mk -match $_ }); $one = $(if ($mine.Count) { $hs[$mine[0]] } else { '' })
    while ($true) {
      $btn = @('Cách chuyển'); if ($w10) { $btn += 'Cài Legacy' }; $btn += 'Huỷ'
      $ans = TT-Dlg $(if ($w10) { 'Máy đang chạy kiểu Legacy. Nên chuyển sang UEFI rồi cài.' } else { 'Máy đang chạy kiểu Legacy. Windows 11 cần UEFI.' }) $btn 'Kiểu khởi động'
      if ($ans -eq 'Cách chuyển') { SIL 'tho xem cach chuyen UEFI'
        $txt = $(if ($one) { "$one`nLưu (F10), rồi F12 chọn USB mục UEFI." } else { (($hs.Values) -join "`n") + "`nLưu (F10), rồi chọn USB mục UEFI." }) + $pw
        $b2 = @('Khởi động lại'); if ($one) { $b2 += 'Hãng khác' }; $b2 += 'Đóng'
        $a2 = TT-Dlg $txt $b2 'Chuyển sang UEFI'
        if ($a2 -eq 'Hãng khác') { $a2 = TT-Dlg ((($hs.Values) -join "`n") + "`nLưu (F10), rồi chọn USB mục UEFI." + $pw) @('Khởi động lại', 'Đóng') 'Chuyển sang UEFI' }
        if ($a2 -eq 'Khởi động lại') { SIL 'tho khoi dong lai de doi UEFI'; & wpeutil reboot; return }; continue }
      if ($ans -eq 'Cài Legacy') { SIL 'tho chon van cai Windows 10 kieu Legacy (MBR)'; [void](TT-Dlg 'Kiểu Legacy: để USB cắm tới khi ra màn hình Windows, đừng rút giữa chừng.' @('OK') 'Cài Legacy'); break }
      SIL 'tho huy o buoc kieu khoi dong'; return }
  }
  if ($sel -is [hashtable] -and -not $env:TMN_AUTODISK) { $pd = @(TT-PendingInstall | Where-Object { $_.disk -eq $sel.disk }); if ($pd.Count -and (TT-Dlg "Ổ này đang cài Windows dở. Rút USB rồi khởi động lại là máy cài tiếp.`nVẫn xoá và cài lại?" @('Để máy cài tiếp', 'Xoá, cài lại') 'Cài Windows') -ne 'Xoá, cài lại') { return } }
  $usb = Split-Path -Parent $script:TTTmn; $base = SI-Template $usb
  if ($sel -eq 'manual') { Start-Process "$($drv):\setup.exe" -ArgumentList $(if (Test-Path $base) { "/unattend:`"$base`"" } else { '' }); return }
  if ($sel -isnot [hashtable]) { return }
  # --- sau khi xac nhan: cac buoc dai chay trong TIEN TRINH RIENG (tools\si-run.ps1) co bang tien do + canh gac rieng; desktop tra lai ngay (sep 12/11 06:04: B5 treo bang tien do ca dem)
  $logD = Join-Path (SI-TmnDir) 'logs'; try { New-Item -ItemType Directory -Force $logD | Out-Null } catch {}; $logC = Join-Path $logD ('cai-win-' + (Get-Date).ToString('MMdd-HHmmss') + '.txt')
  function CW($m) { try { Add-Content $logC ("{0:HH:mm:ss} {1}" -f (Get-Date), $m) -Encoding UTF8 } catch {} }
  CW "bat dau: o $($sel.disk), phien ban $($sel.index), C $($sel.cGB) GB, $($sel.nParts) o, giu driver: khong (xoa ca o), ISO $($iso.FullName) ($drv`:), UEFI $uefi"
  if (Get-Process -Name SetupHost, setup -ErrorAction SilentlyContinue) { CW 'Setup dang chay san: khong mo lan thu hai'; [void](TT-Dlg "Bộ cài Windows đang chạy rồi.`nĐợi bộ cài đang mở, hoặc khởi động lại máy rồi làm lại." @('OK') 'Cài Windows'); return }
  $sel.keepDrv = $false; $win = ''; if ($sel.keepDrv) { try { foreach ($pp in @(Get-Partition -DiskNumber $sel.disk -ErrorAction Stop)) { $Lt = "$($pp.DriveLetter)"; if ($Lt -match '[A-Z]' -and (Test-Path "$($Lt):\Windows\System32\config\SYSTEM")) { $win = "$($Lt):\" } } } catch { CW "doc phan vung loi: $($_.Exception.Message)" } }
  $sn = "$((Get-CimInstance Win32_BIOS -ErrorAction SilentlyContinue).SerialNumber)".Trim() -replace '[^A-Za-z0-9_-]', ''; if (-not $sn) { $sn = 'may' }
  $dMB = 0; try { $dMB = [long]((Get-Disk -Number $sel.disk -ErrorAction Stop).Size / 1MB) } catch { CW "doc dung luong o loi: $($_.Exception.Message)" }
  $tmnDir = SI-TmnDir
  $th = 'LA'; try { $ini = Join-Path $tmnDir 'tmn.ini'; if (Test-Path $ini) { foreach ($ln in Get-Content $ini) { if ($ln -match '^\s*theme\s*=\s*(\w+)') { $th = $Matches[1].ToUpper() } } } } catch {}
  $job = @{ log = $logC; tools = (Join-Path $tmnDir 'tools'); base = $base; bypass = [bool]$sel.bypass; disk = $sel.disk; index = $sel.index; uefi = $uefi; cGB = $(if ($sel.cGB) { $sel.cGB } else { 0 }); nParts = $(if ($sel.nParts) { $sel.nParts } else { 2 }); diskMB = $dMB
    keepDrv = $false; win = $win; dst = (Join-Path $tmnDir "driver-giu-lai\$sn"); drv = "$drv"; acct = $script:SIAcct; k = $k; theme = $th }
  $jf = Join-Path $env:TEMP ('tmn-cai-win-' + (Get-Date).ToString('HHmmss') + '.json'); $job | ConvertTo-Json | Set-Content $jf -Encoding UTF8
  $rn = Join-Path $tmnDir 'tools\si-run.ps1'
  if (-not (Test-Path $rn)) { CW "thieu $rn"; [void](TT-Dlg ("Thiếu tệp si-run.ps1 trên USB.`n" + $(if (Test-Path (Join-Path $usb 'ventoy\ventoy.json')) { 'Cách khác: khởi động lại máy, ở menu USB chọn "Cài Windows 11".' } else { 'Cắm USB vào máy có mạng để TMN tự cập nhật, hoặc tạo lại USB bằng TAO-USB-TMN.cmd.' })) @('OK') 'Lỗi cài Windows'); return }
  Start-Process powershell -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-WindowStyle', 'Hidden', '-File', "`"$rn`"", '-Job', "`"$jf`"" -WindowStyle Hidden
  CW "da chuyen sang tien trinh rieng ($jf)"
}
