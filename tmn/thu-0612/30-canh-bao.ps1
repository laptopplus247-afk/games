# tools\mo-rong\30-canh-bao.ps1 - canh bao suc khoe may khi khach mo app TMN trong Windows (ban USB 06/12, sep 21:41)
# Chi DOC may, khong gui du lieu di dau, khong tu sua. Quet nen (runspace) 3 giay sau khi mo app, co canh bao moi hien cua so.
# Tat: tmn.ini canh_bao=0, hoac tick "Khong hien lai 7 ngay". Khong chay trong boot (WinPE) va khi app chay thu tu dong.
$script:CbOn = (-not $script:InPE) -and (-not $env:LPCHECK_TEST) -and (-not $env:LPCHECK_STRESS)
try { if ((Get-IniVal 'canh_bao') -eq '0') { $script:CbOn = $false } } catch {}
$script:CbHen = Join-Path $env:LOCALAPPDATA 'LaptopPlus-TMN\canh-bao-hen.txt'
try { if ((Test-Path $script:CbHen) -and ([DateTime]::Parse((Get-Content $script:CbHen -Raw).Trim()) -gt (Get-Date))) { $script:CbOn = $false } } catch {}
$script:CbQuet = {
  $kq = New-Object Collections.ArrayList
  function Them($muc, $ten, $vi, $lam) { [void]$kq.Add([pscustomobject]@{ muc = $muc; ten = $ten; vi = $vi; lam = $lam }) }
  # 1. o cung
  try { foreach ($d in @(Get-PhysicalDisk -ErrorAction Stop)) { if ("$($d.HealthStatus)" -ne 'Healthy' -and "$($d.HealthStatus)" -ne '0') { Them 2 "Ổ cứng $($d.FriendlyName) báo không khoẻ" "Windows ghi nhận ổ ở trạng thái $($d.HealthStatus)." 'Sao lưu dữ liệu quan trọng ngay, rồi mang máy ra shop kiểm tra ổ.' }
      try { $rc = $d | Get-StorageReliabilityCounter -ErrorAction Stop; if ($rc.Wear -ge 90) { Them 2 "Ổ SSD $($d.FriendlyName) đã mòn $($rc.Wear)%" 'SSD gần hết tuổi ghi.' 'Sao lưu dữ liệu và thay ổ sớm.' } elseif ($rc.Wear -ge 70) { Them 1 "Ổ SSD $($d.FriendlyName) đã mòn $($rc.Wear)%" 'SSD đã dùng nhiều.' 'Nên sao lưu định kỳ, tính chuyện thay ổ.' } } catch {} } } catch {}
  try { foreach ($p in @(Get-CimInstance -Namespace root\wmi -ClassName MSStorageDriver_FailurePredictStatus -ErrorAction Stop)) { if ($p.PredictFailure) { Them 2 'Ổ cứng báo sắp hỏng (SMART)' 'Chip theo dõi trong ổ báo nguy cơ hỏng.' 'Sao lưu dữ liệu ngay, mang máy ra shop thay ổ.'; break } } } catch {}
  # 2. o C day
  try { $c = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$($env:SystemDrive)'"; $tr = $c.FreeSpace / [math]::Max(1, $c.Size)
    if ($c.FreeSpace -lt 5GB -or $tr -lt 0.05) { Them 2 ("Ổ C sắp đầy (còn {0:N1} GB)" -f ($c.FreeSpace / 1GB)) 'Ổ C đầy làm máy chậm, lỗi cập nhật, treo.' 'Xoá tệp tạm (Cài đặt > Lưu trữ > Tệp tạm thời), chuyển ảnh/video sang ổ khác.' }
    elseif ($c.FreeSpace -lt 15GB -or $tr -lt 0.12) { Them 1 ("Ổ C còn ít chỗ ({0:N1} GB)" -f ($c.FreeSpace / 1GB)) 'Sắp tới ngưỡng làm máy chậm.' 'Dọn tệp tạm, gỡ phần mềm không dùng.' } } catch {}
  # 3. pin
  try { $fc = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryFullChargedCapacity -ErrorAction Stop)[0].FullChargedCapacity; $dc = @(Get-CimInstance -Namespace root\wmi -ClassName BatteryStaticData -ErrorAction Stop)[0].DesignedCapacity
    if ($fc -gt 0 -and $dc -gt 0) { $sk = [math]::Round(100 * $fc / $dc); if ($sk -lt 50) { Them 2 "Pin chai nặng (còn $sk% so với lúc mới)" 'Pin giữ điện kém, có thể sập nguồn đột ngột.' 'Nên thay pin; shop có pin thay cho nhiều dòng máy.' } elseif ($sk -lt 70) { Them 1 "Pin đã chai (còn $sk%)" 'Thời gian dùng pin ngắn hơn lúc mới.' 'Tránh để pin cạn 0%, có thể tính chuyện thay pin.' } } } catch {}
  # 4. nhiet do
  try { $tz = @(Get-CimInstance -Namespace root\wmi -ClassName MSAcpi_ThermalZoneTemperature -ErrorAction Stop | ForEach-Object { ($_.CurrentTemperature / 10) - 273.15 } | Where-Object { $_ -gt 0 -and $_ -lt 130 }); if ($tz.Count) { $mx = [math]::Round(($tz | Measure-Object -Maximum).Maximum)
      if ($mx -ge 90) { Them 2 "Máy đang rất nóng ($mx°C)" 'Nóng quá làm máy chậm, tự tắt, hại linh kiện.' 'Vệ sinh quạt, tra lại keo tản nhiệt; shop làm trong ngày.' } elseif ($mx -ge 80) { Them 1 "Máy hơi nóng ($mx°C)" 'Nhiệt cao khi chưa chạy nặng thường do bụi quạt.' 'Kê máy chỗ thoáng, nên vệ sinh quạt.' } } } catch {}
  # 5. driver loi
  try { $dl = @(Get-CimInstance Win32_PnPEntity -ErrorAction Stop | Where-Object { $_.ConfigManagerErrorCode -and $_.ConfigManagerErrorCode -notin 22, 45 }); if ($dl.Count) { $tn = (@($dl | Select-Object -First 3 | ForEach-Object { if ($_.Name) { $_.Name } else { 'Thiết bị chưa rõ tên' } }) -join '; ')
      Them $(if ($dl.Count -ge 3) { 2 } else { 1 }) "$($dl.Count) thiết bị thiếu driver hoặc lỗi" $tn 'Mở app TMN > Driver để cài, hoặc nhắn shop hỗ trợ.' } } catch {}
  # 6. man xanh / tat dot ngot 14 ngay
  try { $tu = (Get-Date).AddDays(-14); $bs = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 1001; StartTime = $tu } -ErrorAction SilentlyContinue | Where-Object { $_.ProviderName -match 'WER-SystemErrorReporting|BugCheck' }).Count
    $kp = @(Get-WinEvent -FilterHashtable @{ LogName = 'System'; Id = 41; ProviderName = 'Microsoft-Windows-Kernel-Power'; StartTime = $tu } -ErrorAction SilentlyContinue).Count
    if ($bs -ge 2) { Them 2 "Máy bị màn xanh $bs lần trong 14 ngày" 'Thường do driver, RAM hoặc ổ cứng lỗi.' 'Cập nhật driver; vẫn bị thì mang ra shop test RAM và ổ.' } elseif ($bs -eq 1) { Them 1 'Máy bị màn xanh 1 lần gần đây' 'Có thể do driver hoặc phần mềm.' 'Theo dõi thêm; lặp lại thì nhắn shop.' }
    if ($kp -ge 3) { Them 1 "Máy tắt đột ngột $kp lần trong 14 ngày" 'Có thể do pin, nguồn, nóng hoặc treo.' 'Kiểm tra sạc, pin, vệ sinh quạt.' } } catch {}
  # 7. Windows kich hoat + cap nhat
  try { $lp = @(Get-CimInstance SoftwareLicensingProduct -Filter "ApplicationID='55c92734-d682-4d71-983e-d6ec3f16059f' AND PartialProductKey IS NOT NULL" -ErrorAction Stop); if ($lp.Count -and -not ($lp | Where-Object { $_.LicenseStatus -eq 1 })) { Them 1 'Windows chưa kích hoạt bản quyền' 'Một số tính năng bị giới hạn, hiện nhắc kích hoạt.' 'Shop có Windows bản quyền, nhắn shop để được tư vấn.' } } catch {}
  try { $hf = @(Get-HotFix -ErrorAction Stop | Where-Object { $_.InstalledOn } | Sort-Object InstalledOn -Descending)[0]; if ($hf -and $hf.InstalledOn -lt (Get-Date).AddDays(-90)) { Them 1 ("Windows {0} ngày chưa cập nhật" -f [math]::Floor(((Get-Date) - $hf.InstalledOn).TotalDays)) 'Thiếu bản vá bảo mật.' 'Mở Cài đặt > Windows Update > Kiểm tra cập nhật.' } } catch {}
  # 8. diet virus
  try { $av = @(Get-CimInstance -Namespace root\SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction Stop); if ($av.Count -and -not ($av | Where-Object { ([int]$_.productState -band 0x1000) -ne 0 })) { Them 2 'Không có phần mềm diệt virus nào đang bật' 'Máy dễ nhiễm mã độc, mất dữ liệu.' 'Bật lại Windows Security > Bảo vệ khỏi virus.' } } catch {}
  # 9. RAM
  try { $os = Get-CimInstance Win32_OperatingSystem; $tg = $os.TotalVisibleMemorySize * 1KB; $con = $os.FreePhysicalMemory * 1KB
    if ($tg -lt 3.5GB) { Them 1 ("Máy chỉ có {0:N0} GB RAM" -f ($tg / 1GB)) 'Windows 10/11 cần từ 8GB để chạy mượt.' 'Nâng RAM; shop tư vấn loại RAM hợp máy.' } elseif ($con / $tg -lt 0.08) { Them 1 ("RAM gần hết (còn {0:N1} GB)" -f ($con / 1GB)) 'Nhiều phần mềm đang chạy cùng lúc.' 'Tắt bớt tab trình duyệt, phần mềm không dùng; hay bị thì nâng RAM.' } } catch {}
  , @($kq | Sort-Object muc -Descending)
}
function Show-CanhBao($ds) {
  $nang = @($ds | Where-Object muc -eq 2).Count
  $f = New-Object Windows.Forms.Form; $f.Text = "$AppName · cảnh báo máy"; $f.StartPosition = 'CenterParent'; $f.FormBorderStyle = 'FixedDialog'; $f.MaximizeBox = $false; $f.MinimizeBox = $false
  $f.BackColor = [Drawing.Color]::FromArgb(22, 26, 32); $f.ForeColor = [Drawing.Color]::FromArgb(236, 242, 248); $f.Font = New-Object Drawing.Font('Segoe UI', 10); $f.ClientSize = New-Object Drawing.Size(620, 520)
  $h = New-Object Windows.Forms.Label; $h.Text = $(if ($nang) { "Máy có $nang vấn đề cần xử lý sớm" } else { 'Máy có vài điểm nên để ý' }); $h.Font = New-Object Drawing.Font('Segoe UI', 13, [Drawing.FontStyle]::Bold); $h.Location = '16,12'; $h.AutoSize = $true; $f.Controls.Add($h)
  $pn = New-Object Windows.Forms.FlowLayoutPanel; $pn.Location = '16,50'; $pn.Size = New-Object Drawing.Size(588, 400); $pn.AutoScroll = $true; $pn.FlowDirection = 'TopDown'; $pn.WrapContents = $false; $f.Controls.Add($pn)
  foreach ($x in $ds) { $l = New-Object Windows.Forms.Label; $l.AutoSize = $true; $l.MaximumSize = New-Object Drawing.Size(560, 0); $l.Margin = New-Object Windows.Forms.Padding(0, 0, 0, 12)
    $l.ForeColor = $(if ($x.muc -eq 2) { [Drawing.Color]::FromArgb(255, 110, 100) } else { [Drawing.Color]::FromArgb(255, 200, 90) })
    $l.Text = "$(if ($x.muc -eq 2) { '● NẶNG' } else { '● NHẸ' })  $($x.ten)`r`n    $($x.vi)`r`n    Nên làm: $($x.lam)"; $pn.Controls.Add($l) }
  $ck = New-Object Windows.Forms.CheckBox; $ck.Text = 'Không hiện lại trong 7 ngày'; $ck.Location = '16,462'; $ck.AutoSize = $true; $f.Controls.Add($ck)
  $bz = New-Object Windows.Forms.Button; $bz.Text = 'Nhắn Zalo shop'; $bz.Location = '330,484'; $bz.Size = New-Object Drawing.Size(140, 30); $bz.Add_Click({ try { Start-Process $ShopZalo } catch {} }); $f.Controls.Add($bz)
  $bd = New-Object Windows.Forms.Button; $bd.Text = 'Đóng'; $bd.Location = '480,484'; $bd.Size = New-Object Drawing.Size(124, 30); $bd.DialogResult = 'OK'; $f.Controls.Add($bd); $f.AcceptButton = $bd
  [void]$f.ShowDialog($form)
  if ($ck.Checked) { try { New-Item -ItemType Directory -Force (Split-Path $script:CbHen) | Out-Null; Set-Content $script:CbHen (Get-Date).AddDays(7).ToString('s') -Encoding UTF8 } catch {} }
}
if ($script:CbOn) {
  $script:CbPs = $null; $script:CbAr = $null; $script:CbN = 0
  $script:CbT = New-Object Windows.Forms.Timer; $script:CbT.Interval = 3000
  $script:CbT.Add_Tick({
      try {
        if (-not $script:CbPs) { $script:CbPs = [powershell]::Create(); [void]$script:CbPs.AddScript($script:CbQuet); $script:CbAr = $script:CbPs.BeginInvoke(); $script:CbT.Interval = 1000; return }
        $script:CbN++; if ($script:CbN -gt 120) { $script:CbT.Stop(); try { $script:CbPs.Stop() } catch {}; Write-AppLog 'canh bao: quet qua 2 phut, bo'; return }
        if (-not $script:CbAr.IsCompleted) { return }
        $script:CbT.Stop(); $r = @($script:CbPs.EndInvoke($script:CbAr)); $script:CbPs.Dispose(); $ds = @($r | ForEach-Object { $_ } | Where-Object { $_.ten })
        Write-AppLog ("canh bao: {0} muc ({1} nang)" -f $ds.Count, @($ds | Where-Object muc -eq 2).Count)
        if ($ds.Count) { Show-CanhBao $ds }
      } catch { $script:CbT.Stop(); Write-AppLog "canh bao loi: $($_.Exception.Message)" }
    })
  $script:CbT.Start()
}
