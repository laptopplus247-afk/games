# tools\mo-rong\45-huong-dan-bios.ps1 - nut "Mật khẩu BIOS" trong app TMN (ban USB 06/12, yeu cau 09–10/11 "trang huong dan go mat khau BIOS chinh chu theo hang")
# Chi HUONG DAN cach chinh hang: chu may chung minh so huu, lien he hang. KHONG co ma vuot, KHONG pha, KHONG cong cu go.
$script:BiosHd = [ordered]@{
  'Dell'      = @('Dell yêu cầu chủ máy chứng minh sở hữu (hoá đơn, giấy tờ) và Service Tag.', 'Liên hệ hỗ trợ Dell, hãng cấp cách mở hoặc thay bo mạch theo bảo hành/dịch vụ.', 'https://www.dell.com/support')
  'HP'        = @('Máy HP đời mới dùng HP Sure Admin / mật khẩu quản trị BIOS: chỉ hãng hoặc quản trị công ty mở được.', 'Máy công ty cũ: hỏi bộ phận IT nơi bán; máy cá nhân: liên hệ HP kèm hoá đơn.', 'https://support.hp.com')
  'Lenovo'    = @('Mật khẩu Supervisor của ThinkPad không xoá được bằng tháo pin CMOS.', 'Chỉ trung tâm bảo hành Lenovo xử lý (thường thay bo mạch) khi có giấy tờ sở hữu.', 'https://pcsupport.lenovo.com')
  'ASUS'      = @('ASUS hỗ trợ khi chủ máy gửi hoá đơn và số serial.', 'Liên hệ trung tâm bảo hành ASUS.', 'https://www.asus.com/support/')
  'Acer'      = @('Acer cấp mã mở khi chủ máy chứng minh sở hữu qua hỗ trợ chính thức.', 'Liên hệ hỗ trợ Acer kèm hoá đơn và serial.', 'https://www.acer.com/support')
  'Microsoft' = @('Surface: mật khẩu UEFI do chủ máy hoặc công ty (SEMM) đặt; chỉ Microsoft hoặc quản trị công ty gỡ.', 'Máy công ty cũ: hỏi IT nơi bán; máy cá nhân: liên hệ Microsoft Support.', 'https://support.microsoft.com/surface')
  'Hãng khác' = @('Liên hệ hỗ trợ chính hãng kèm giấy tờ sở hữu.', 'Không mua máy còn khoá BIOS khi người bán không gỡ được trước.', '')
}
function Show-BiosHd {
  $hang = 'Hãng khác'; try { $mf = "$((Get-CimInstance Win32_ComputerSystem -ErrorAction Stop).Manufacturer)"; foreach ($k in $script:BiosHd.Keys) { if ($mf -match [regex]::Escape($k)) { $hang = $k } }; if ($mf -match 'Hewlett') { $hang = 'HP' } } catch {}
  $x = $script:BiosHd[$hang]
  $tx = "Máy: $hang`r`n`r`n- $($x[0])`r`n- $($x[1])`r`n`r`nLaptop Plus không phá hay vượt mật khẩu BIOS. Máy đang khoá: chỉ mua khi người bán gỡ được, hoặc mang ra shop để tư vấn đúng cách của hãng." + $(if ($x[2]) { "`r`n`r`nBấm Yes để mở trang hỗ trợ chính hãng." } else { '' })
  $kq = [Windows.Forms.MessageBox]::Show($form, $tx, 'Mật khẩu BIOS - cách chính hãng', $(if ($x[2]) { 'YesNo' } else { 'OK' }), 'Information')
  if ("$kq" -eq 'Yes' -and -not $script:InPE) { try { Start-Process $x[2] } catch {} }
  try { Write-AppLog "huong dan bios: $hang" } catch {}
}
$bBiosHd = Btn 'Mật khẩu BIOS' 120; $bar.Controls.Add($bBiosHd); $bBiosHd.Add_Click({ Show-BiosHd })
