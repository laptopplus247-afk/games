# tools\mo-rong\53-menu-start.ps1 - MENU START cua TMN trong boot (UT-24, sep 15/12 09:10 "nut start tu truoc den gio van khong bam duoc").
# Ban boot khong co thanh phan menu Start cua Windows (X65 18/12) nen nut Start va phim Windows khong ra gi.
# Tep nay dat 1 o gan nhu trong suot phu len nut Start + nghe phim Windows, bam thi hien menu nho cua TMN. Chi chay trong boot. Khong sua boot.wim.
function TMS-Chay($tmsTep, $tmsTs) { try { if ($tmsTs) { Start-Process $tmsTep -ArgumentList $tmsTs } else { Start-Process $tmsTep } } catch { try { Write-AppLog "menu start: khong mo duoc $tmsTep : $($_.Exception.Message)" } catch {} } }
function TMS-Vung {
  # tra ve [x, y, rong, cao] cua nut Start; khong tim thay thi $null
  try {
    $tmsTb = [TmnStart.W]::FindWindow('Shell_TrayWnd', [NullString]::Value); if ($tmsTb -eq [IntPtr]::Zero) { return $null }
    $tmsR = New-Object TmnStart.W+RECT
    $tmsNut = [TmnStart.W]::FindWindowEx($tmsTb, [IntPtr]::Zero, 'Start', [NullString]::Value)
    if ($tmsNut -ne [IntPtr]::Zero -and [TmnStart.W]::GetWindowRect($tmsNut, [ref]$tmsR) -and ($tmsR.R - $tmsR.L) -ge 16 -and ($tmsR.B - $tmsR.T) -ge 16) { return @($tmsR.L, $tmsR.T, ($tmsR.R - $tmsR.L), ($tmsR.B - $tmsR.T)) }
    if (-not [TmnStart.W]::GetWindowRect($tmsTb, [ref]$tmsR)) { return $null }
    $tmsW = $tmsR.R - $tmsR.L; $tmsH = $tmsR.B - $tmsR.T; if ($tmsW -lt 16 -or $tmsH -lt 16) { return $null }
    if ($tmsW -ge $tmsH) { $tmsC = [Math]::Min([int]$tmsH, 64); return @($tmsR.L, $tmsR.T, [Math]::Max([int]$tmsC, 40), $tmsH) }   # thanh ngang: o vuong dau ben trai
    return @($tmsR.L, $tmsR.T, $tmsW, [Math]::Min([int]$tmsW, 64))                                                                  # thanh doc: o tren cung
  } catch { return $null }
}
function TMS-Hien {
  try {
    if (-not $script:tmsO -or $script:tmsO.IsDisposed) { return }
    $tmsB = $script:tmsO.Bounds
    $script:tmsM.Show((New-Object Drawing.Point($tmsB.Left, $tmsB.Top)), [Windows.Forms.ToolStripDropDownDirection]::AboveRight)
  } catch { try { Write-AppLog "menu start: loi hien menu: $($_.Exception.Message)" } catch {} }
}
if ($script:InPE) {
  try {
    if (-not ('TmnStart.W' -as [type])) { Add-Type -Namespace TmnStart -Name W -MemberDefinition '[StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; } [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t); [DllImport("user32.dll", CharSet = CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t); [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r); [DllImport("user32.dll")] public static extern short GetAsyncKeyState(int k); [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int w, int c, uint f); [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr h, int i); [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr h, int i, int v);' -ErrorAction Stop }
    $script:tmsM = New-Object Windows.Forms.ContextMenuStrip; $script:tmsM.Font = New-Object Drawing.Font('Segoe UI', 10); $script:tmsM.ShowImageMargin = $false
    $tmsI = $script:tmsM.Items.Add('Mở Test Máy Nhanh'); $tmsI.Add_Click({ try { if ($form.WindowState -eq 'Minimized') { $form.WindowState = 'Normal' }; $form.Activate(); $form.BringToFront() } catch {} })
    [void]$script:tmsM.Items.Add((New-Object Windows.Forms.ToolStripSeparator))
    $tmsI = $script:tmsM.Items.Add('Mở ổ đĩa và thư mục'); $tmsI.Add_Click({ TMS-Chay 'explorer.exe' '/e,' })
    $tmsI = $script:tmsM.Items.Add('Quản lý tác vụ'); $tmsI.Add_Click({ TMS-Chay 'taskmgr.exe' $null })
    $tmsI = $script:tmsM.Items.Add('Dòng lệnh'); $tmsI.Add_Click({ TMS-Chay 'cmd.exe' $null })
    [void]$script:tmsM.Items.Add((New-Object Windows.Forms.ToolStripSeparator))
    $tmsI = $script:tmsM.Items.Add('Khởi động lại máy'); $tmsI.Add_Click({ try { if ([TmnBox]::Show('Khởi động lại máy bây giờ?', $AppName, 'YesNo', 'Question') -eq 'Yes') { Tmn-Power 'reboot' } } catch {} })
    $tmsI = $script:tmsM.Items.Add('Tắt máy'); $tmsI.Add_Click({ try { if ([TmnBox]::Show('Tắt máy bây giờ?', $AppName, 'YesNo', 'Question') -eq 'Yes') { Tmn-Power 'shutdown' } } catch {} })
    $script:tmsO = New-Object Windows.Forms.Form
    $script:tmsO.FormBorderStyle = 'None'; $script:tmsO.ShowInTaskbar = $false; $script:tmsO.StartPosition = 'Manual'; $script:tmsO.TopMost = $true
    $script:tmsO.BackColor = [Drawing.Color]::Black; $script:tmsO.Opacity = 0.02; $script:tmsO.Size = New-Object Drawing.Size(1, 1); $script:tmsO.Location = New-Object Drawing.Point(-200, -200)
    $script:tmsO.Add_MouseUp({ TMS-Hien })
    $script:tmsDaGhi = $false; $script:tmsWin = $false; $script:tmsKhac = $false; $script:tmsDem = 0
    $script:tmsT = New-Object Windows.Forms.Timer; $script:tmsT.Interval = 40
    $script:tmsT.Add_Tick({
        try {
          # phim Windows: nha phim ma khong kem phim khac thi hien menu
          $tmsDn = (([TmnStart.W]::GetAsyncKeyState(0x5B) -band 0x8001) -ne 0) -or (([TmnStart.W]::GetAsyncKeyState(0x5C) -band 0x8001) -ne 0)   # 0x0001 = da nhan tu lan hoi truoc (cu go ngan)
          if ($tmsDn) {
            if (-not $script:tmsWin) { $script:tmsWin = $true; $script:tmsKhac = $false }
            foreach ($tmsK in 0x41..0x5A + 0x30..0x39 + @(0x09, 0x0D, 0x20, 0x25, 0x26, 0x27, 0x28)) { if (([TmnStart.W]::GetAsyncKeyState($tmsK) -band 0x8000) -ne 0) { $script:tmsKhac = $true; break } }
          } elseif ($script:tmsWin) { $script:tmsWin = $false; if (-not $script:tmsKhac) { if ($script:tmsM.Visible) { $script:tmsM.Close() } else { TMS-Hien } } }
          # moi ~2 giay (50 nhip x 40 ms): dat lai o phu len nut Start (thanh tac vu co the hien cham hoac doi cho)
          $script:tmsDem++; if ($script:tmsDem % 50 -ne 1) { return }
          $tmsV = TMS-Vung; if (-not $tmsV) { return }
          if (-not $script:tmsO.Visible) {
            $script:tmsO.Show()
            try { $tmsEx = [TmnStart.W]::GetWindowLong($script:tmsO.Handle, -20); [void][TmnStart.W]::SetWindowLong($script:tmsO.Handle, -20, ($tmsEx -bor 0x08000000 -bor 0x80)) } catch {}   # khong cuop focus, khong hien trong Alt+Tab
          }
          [void][TmnStart.W]::SetWindowPos($script:tmsO.Handle, [IntPtr](-1), [int]$tmsV[0], [int]$tmsV[1], [int]$tmsV[2], [int]$tmsV[3], 0x0010)
          if (-not $script:tmsDaGhi) { $script:tmsDaGhi = $true; Write-AppLog "menu start: da dat o len nut Start $($tmsV[0]),$($tmsV[1]) $($tmsV[2])x$($tmsV[3])" }
        } catch { if (-not $script:tmsLoi) { $script:tmsLoi = $true; try { Write-AppLog "loi menu start: $($_.Exception.Message)" } catch {} } }
      })
    $script:tmsT.Start()
  } catch { try { Write-AppLog "loi menu start: khong dung duoc: $($_.Exception.Message)" } catch {} }
}
