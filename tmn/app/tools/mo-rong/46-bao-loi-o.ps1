# tools\mo-rong\46-bao-loi-o.ps1 - bao O CUNG LOI ngay luc mo app trong boot (sep go 14/12 16:51 "cho thêm báo lỗi ổ cứng").
# Sau khi boot nap driver xong: xem co cua Windows (khoa ghi, khong khoe, dung luong 0) + DOC THU 1 MB o dau, giua, cuoi tung o trong may.
# Chi DOC, khong ghi gi len o. Chay nen (khong dung hinh app). Khong dung den phan quet/cham diem cua app. Khong ghi serial vao nhat ky.
# ban 5 (23/12): khi khong thay o nao, ghi them bo dieu khien o (PCI lop 01) va ma loi driver de biet thieu driver (RAID/VMD) hay may khong gan o. Chi ma hang/thiet bi, khong so rieng cua may.
function BLO-DieuKhien { try { $bloDk = @(Get-CimInstance Win32_PnPEntity -ErrorAction Stop | Where-Object { "$($_.DeviceID)" -like 'PCI\*' -and (@($_.CompatibleID) -match 'CC_01').Count } | ForEach-Object { $bloH = "$(@($_.HardwareID)[0])"; $bloC = "$(@(@($_.CompatibleID) -match 'CC_01')[0])"; "$(if ($bloH -match 'VEN_\w{4}&DEV_\w{4}') { $Matches[0] } else { '?' }) $(if ($bloC -match 'CC_01\w{0,4}') { $Matches[0] } else { '' }) loi $($_.ConfigManagerErrorCode)" }); if ($bloDk.Count) { return ($bloDk -join ' ; ') } else { return 'khong thay bo dieu khien o nao' } } catch { return "khong doc duoc: $($_.Exception.Message)" } }
function BLO-Hien($bloDong, $bloCuoi) {
  try {
    $script:bloF = New-Object Windows.Forms.Form
    $script:bloF.Text = 'Ổ cứng có vấn đề'; $script:bloF.StartPosition = 'CenterScreen'; $script:bloF.FormBorderStyle = 'FixedDialog'; $script:bloF.MaximizeBox = $false; $script:bloF.MinimizeBox = $false
    $script:bloF.TopMost = $true; $script:bloF.BackColor = [Drawing.Color]::White; $script:bloF.Font = New-Object Drawing.Font('Segoe UI', 10)
    $script:bloF.AutoScaleMode = 'Dpi'; $script:bloF.ClientSize = New-Object Drawing.Size(560, 300)
    $script:bloL1 = New-Object Windows.Forms.Label; $script:bloL1.Text = 'Ổ CỨNG CÓ VẤN ĐỀ'; $script:bloL1.ForeColor = [Drawing.Color]::FromArgb(200, 30, 30); $script:bloL1.Font = New-Object Drawing.Font('Segoe UI', 13, [Drawing.FontStyle]::Bold)
    $script:bloL1.Location = New-Object Drawing.Point(16, 12); $script:bloL1.Size = New-Object Drawing.Size(528, 30)
    $script:bloL2 = New-Object Windows.Forms.Label; $script:bloL2.Text = (($bloDong -join "`r`n`r`n") + "`r`n`r`n" + $bloCuoi)
    $script:bloL2.Location = New-Object Drawing.Point(16, 48); $script:bloL2.Size = New-Object Drawing.Size(528, 196)
    $script:bloB = New-Object Windows.Forms.Button; $script:bloB.Text = 'Đã hiểu'; $script:bloB.Size = New-Object Drawing.Size(110, 34); $script:bloB.Location = New-Object Drawing.Point(434, 254)
    $script:bloB.Add_Click({ try { $script:bloF.Close() } catch {} })
    $script:bloF.Controls.AddRange(@($script:bloL1, $script:bloL2, $script:bloB))
    $script:bloF.Show()   # khong chan app: tho van bam test khac duoc
    # 18/12: bang nay hien khi mot hop khac cua app dang mo kieu chan (vd Sao chep o) thi bi Windows khoa theo, khong bam "Da hieu" duoc -> tu mo khoa lai moi 0,7 giay
    try { if (-not ('TmnBlo.W' -as [type])) { Add-Type -Namespace TmnBlo -Name W -MemberDefinition '[DllImport("user32.dll")] public static extern bool EnableWindow(System.IntPtr h, bool e); [DllImport("user32.dll")] public static extern bool IsWindowEnabled(System.IntPtr h);' }
      $script:bloMo = New-Object Windows.Forms.Timer; $script:bloMo.Interval = 700
      $script:bloMo.Add_Tick({ try { if (-not $script:bloF -or $script:bloF.IsDisposed -or -not $script:bloF.Visible) { $script:bloMo.Stop(); return }; if (-not [TmnBlo.W]::IsWindowEnabled($script:bloF.Handle)) { [void][TmnBlo.W]::EnableWindow($script:bloF.Handle, $true) } } catch {} })
      $script:bloMo.Start() } catch { try { Write-AppLog "loi o cung: khong dat duoc tu mo khoa bang: $($_.Exception.Message)" } catch {} }
  } catch { try { Write-AppLog "loi bao o cung: hien bang: $($_.Exception.Message)" } catch {} }
}
if ($script:InPE) {
  try {
    $script:bloTT = [hashtable]::Synchronized(@{ dang = ''; kq = @(); soO = 0; xong = $false; loi = ''; bo = @(); boTrong = 0 })
    $script:bloT0 = Get-Date; $script:bloPS = $null; $script:bloBd = $null
    $script:bloGoc = @("$Root", "$PSScriptRoot")
    $script:bloSB = {
      param($tt, $goc)
      try {
        Add-Type -TypeDefinition @'
using System; using System.IO; using System.Runtime.InteropServices; using Microsoft.Win32.SafeHandles;
public static class TmnDocO {
  [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
  static extern SafeFileHandle CreateFile(string n, uint acc, uint share, IntPtr sa, uint disp, uint flags, IntPtr t);
  // doc 1 MB tai vi tri pos cua o so n; tra ve so mili giay, hoac nem loi
  public static long Doc(int n, long pos) {
    SafeFileHandle h = CreateFile("\\\\.\\PhysicalDrive" + n, 0x80000000, 3, IntPtr.Zero, 3, 0, IntPtr.Zero);
    if (h.IsInvalid) throw new IOException("khong mo duoc o (ma " + Marshal.GetLastWin32Error() + ")");
    using (FileStream fs = new FileStream(h, FileAccess.Read, 1048576, false)) {
      byte[] b = new byte[1048576]; var sw = System.Diagnostics.Stopwatch.StartNew();
      fs.Seek(pos, SeekOrigin.Begin); int got = 0;
      while (got < b.Length) { int r = fs.Read(b, got, b.Length - got); if (r <= 0) break; got += r; }
      sw.Stop(); if (got < b.Length) throw new IOException("chi doc duoc " + got + " byte");
      return sw.ElapsedMilliseconds;
    }
  }
}
'@
        $boot = @()
        foreach ($p in @($goc) + @("$env:SystemDrive\")) { try { if ("$p" -match '^([A-Za-z]):') { $boot += (Get-Partition -DriveLetter $Matches[1] -ErrorAction Stop).DiskNumber } } catch {} }
        foreach ($l in [char[]](67..90)) { foreach ($d in 'TMN-thu-re11', 'TMN-Boot', 'TMN', 'ventoy\ventoy.json', 'PhoenixPE-UserConfig.au3', 'sources\boot.wim') { try { if (Test-Path -LiteralPath "$($l):\$d") { $boot += (Get-Partition -DriveLetter $l -ErrorAction Stop).DiskNumber; break } } catch {} } }
        try { foreach ($v in @(Get-Volume -ErrorAction Stop | Where-Object { "$($_.FileSystemLabel)" -match '^TMN-(BOOT|DATA|CAM)$' })) { try { $boot += ($v | Get-Partition -ErrorAction Stop).DiskNumber } catch {} } } catch {}
        $kq = @(); $so = 0; $bo = @(); $boTrong = 0   # ban 4: ghi ly do bo qua tung o de biet vi sao bao 'khong thay o'
        foreach ($o in @(Get-Disk -ErrorAction Stop | Sort-Object Number)) {
          if ("$($o.FriendlyName)" -match 'Arsenal|ImDisk|RAM ?disk|Virtual Disk') { $bo += "o $($o.Number) $($o.BusType) ao"; continue }
          if ($boot -contains $o.Number) { $bo += "o $($o.Number) $($o.BusType) $([math]::Round([double]$o.Size / 1GB)) GB coi la o boot"; if ("$($o.BusType)" -notin 'USB', 'SD', 'MMC', 'File Backed Virtual', 'Virtual') { $boTrong++ }; continue }
          if ("$($o.BusType)" -in 'USB', 'SD', 'MMC', 'File Backed Virtual', 'Virtual') { $bo += "o $($o.Number) $($o.BusType) o ngoai"; continue }
          $so++; $ten = "$("$($o.FriendlyName)".Trim()) ($([math]::Round([double]$o.Size / 1GB)) GB)"; $tt.dang = $ten; $ly = @()
          if (-not $o.Size) { $ly += 'máy nhận ra ổ nhưng dung lượng báo 0 (ổ chết hoặc lỏng chân cắm)' }
          else {
            if ($o.IsReadOnly) { $ly += 'ổ đang bị KHOÁ GHI (chỉ đọc), SSD sắp hỏng hay tự khoá như vậy' }
            if ("$($o.HealthStatus)" -match 'Unhealthy|Warning') { $ly += "Windows báo ổ không khoẻ ($($o.HealthStatus))" }
            if ("$($o.OperationalStatus)" -match 'No Media|Failed|IO Error|Lost Communication|Not Ready|Unusable') { $ly += "ổ báo trạng thái lỗi ($($o.OperationalStatus))" }
            $mb = 1048576; $cho = @(@('đầu', [long]0), @('giữa', [long]([math]::Floor($o.Size / 2 / $mb) * $mb)), @('cuối', [long]([math]::Max(0, ([math]::Floor($o.Size / $mb) - 2)) * $mb)))
            foreach ($c in $cho) {
              try { $ms = [TmnDocO]::Doc([int]$o.Number, [long]$c[1]); if ($ms -gt 8000) { $ly += "đọc rất chậm ở $($c[0]) ổ (1 MB mất $([math]::Round($ms / 1000)) giây)" } }
              catch { $m = "$($_.Exception.InnerException.Message)"; if (-not $m) { $m = "$($_.Exception.Message)" }; $m = ("$m" -replace '\s+', ' ').Trim(); $ly += "ĐỌC THỬ LỖI ở $($c[0]) ổ ($m)" }
            }
          }
          if ($ly.Count) { $kq += ("$ten`: " + ($ly -join '; ')) }
        }
        $tt.soO = $so; $tt.kq = @($kq); $tt.bo = @($bo); $tt.boTrong = $boTrong; $tt.dang = ''
      } catch { $tt.loi = "$($_.Exception.Message)" }
      $tt.xong = $true
    }
    $script:bloTm = New-Object Windows.Forms.Timer; $script:bloTm.Interval = 3000
    $script:bloTm.Add_Tick({
        try {
          if (-not $script:bloPS) {
            if (-not (Test-Path 'X:\tmn-nap-xong.txt') -and ((Get-Date) - $script:bloT0).TotalSeconds -lt 150) { return }
            $script:bloPS = [PowerShell]::Create(); [void]$script:bloPS.AddScript($script:bloSB.ToString()).AddArgument($script:bloTT).AddArgument($script:bloGoc)
            $script:bloAR = $script:bloPS.BeginInvoke(); $script:bloBd = Get-Date; return
          }
          $bloQua = ((Get-Date) - $script:bloBd).TotalSeconds -gt 120
          if (-not $script:bloTT.xong -and -not $bloQua) { return }
          $script:bloTm.Stop()
          $bloKq = @($script:bloTT.kq | Where-Object { $_ })
          if (-not $script:bloTT.xong) { $bloKq += "$(if ($script:bloTT.dang) { $script:bloTT.dang } else { 'Ổ cứng' }): ổ KHÔNG TRẢ LỜI khi đọc thử (quá 2 phút)" }
          else { try { $script:bloPS.Dispose() } catch {} }
          $bloGiay = [math]::Round(((Get-Date) - $script:bloBd).TotalSeconds)
          if ($script:bloTT.loi) { Write-AppLog "loi bao o cung: $($script:bloTT.loi)" }
          if ($bloKq.Count) { foreach ($bloD in $bloKq) { Write-AppLog "loi o cung: $bloD" }; BLO-Hien $bloKq 'Ổ như thế này thường không định dạng và không cài Windows được. Nên thay ổ hoặc cắm lại ổ rồi thử lại.' }
          elseif (-not $script:bloTT.loi) { if ($script:bloTT.soO -eq 0 -and [int]$script:bloTT.boTrong -gt 0) { Write-AppLog "o cung doc thu: 0 o duoc doc, co $($script:bloTT.boTrong) o trong may bi coi la o boot nen KHONG bao 'khong thay o' | bo qua: $(@($script:bloTT.bo) -join ' ; ') | $bloGiay giay | dieu khien o: $(BLO-DieuKhien)" } elseif ($script:bloTT.soO -eq 0) { Write-AppLog "loi o cung: khong thay o nao trong may (thieu driver o, hoac o chet/long) | bo qua: $(@($script:bloTT.bo) -join ' ; ') | $bloGiay giay | dieu khien o: $(BLO-DieuKhien)"; BLO-Hien @('KHÔNG THẤY Ổ CỨNG NÀO trong máy.') 'Có thể ổ đã chết hoặc lỏng chân cắm, hoặc bản boot này chưa có driver cho ổ của máy. Chưa thấy ổ thì chưa định dạng và chưa cài Windows được. Thử cắm lại ổ rồi boot lại.' } else { Write-AppLog "o cung doc thu: $($script:bloTT.soO) o, khong thay loi | $bloGiay giay" } }
        } catch { try { $script:bloTm.Stop(); Write-AppLog "loi bao o cung: $($_.Exception.Message)" } catch {} }
      })
    $script:bloTm.Start()
  } catch { try { Write-AppLog "loi bao o cung: khoi dong: $($_.Exception.Message)" } catch {} }
}
