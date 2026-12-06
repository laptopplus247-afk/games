# 06/12 (sep 10:54): sau cai Win, may Surface co mang -> tu cai bo driver chinh chu, khong can bam tay.
# Sua 2 tep tren BAN CHEP (tham so -Goc), moc phai khop dung 1 lan, sai thi dung.
param([Parameter(Mandatory)][string]$Goc)
$ErrorActionPreference = 'Stop'; $enc = [Text.UTF8Encoding]::new($true)
function Sua($rel, $sha8, [scriptblock]$fn) {
  $p = Join-Path $Goc $rel; if ((Get-FileHash $p).Hash.Substring(0,8) -ne $sha8) { throw "$rel khong phai ban $sha8, DUNG" }
  $s = [IO.File]::ReadAllText($p, $enc); $s2 = & $fn $s; [IO.File]::WriteAllText($p, $s2, $enc)
  $e = $null; [void][Management.Automation.Language.Parser]::ParseFile($p, [ref]$null, [ref]$e)
  "$rel -> SHA $((Get-FileHash $p).Hash) byte $((Get-Item $p).Length) ParseFile loi $($e.Count)" }
function Mot($s, $old, $new) { $n = ([regex]::Matches($s, [regex]::Escape($old))).Count; if ($n -ne 1) { throw "moc khop $n lan: $old" }; $s.Replace($old, $new) }
# 1) cai-surface.ps1: them -TuDong = bo qua buoc cho tho bam (van kiem sac/pin, chu ky Microsoft; KHONG tu khoi dong lai)
Sua 'lib\cai-surface.ps1' 'C7A3A10C' { param($s)
  if ($s -match '\$TuDong') { throw 'da co $TuDong, DUNG' }
  $s = Mot $s 'param([string]$GiaModel' 'param([switch]$TuDong, [string]$GiaModel'
  Mot $s 'if ($ChiTai) { $script:Go = $true } else {' 'if ($ChiTai -or $TuDong) { $script:Go = $true; if ($TuDong) { L ''TU DONG: sau cai Win, khong cho bam'' } } else {' }
# 2) after-install.ps1: buoc Surface sau buoc 4 (driver), truoc khi dat khoa WU
Sua 'desktop\after-install.ps1' 'D5B7E012' { param($s)
  $moc = "} else { W 'khong co mang: bo qua Windows Update'; Mark 3 'skip' 'chưa có mạng'; `$script:NoNet = `$true } }"
  $blk = @'
# 06/12 (sep 10:54): may Surface co mang -> tu cai bo driver chinh chu Microsoft (lib\cai-surface.ps1 -TuDong), moi may 1 lan, cho toi da 20 phut
if (-not $script:Stop) { try { $sfX = Join-Path $env:ProgramData 'TMN\surface-chinh-chu-xong.txt'; $sfM = "$((Get-CimInstance Win32_ComputerSystem).Model)"
  if ($sfM -match '^Surface' -and -not (Test-Path $sfX)) {
    $sfN = [Net.NetworkInformation.NetworkInterface]::GetIsNetworkAvailable() -and (Test-Connection -ComputerName 'www.msftconnecttest.com' -Count 1 -Quiet -ErrorAction SilentlyContinue)
    $sfS = @((Join-Path $T 'lib\cai-surface.ps1'), (Join-Path $env:ProgramFiles 'Test May Nhanh\lib\cai-surface.ps1')) | Where-Object { Test-Path $_ } | Select-Object -First 1
    if (-not $sfN) { W "surface: $sfM chua co mang, de lan sau (tac vu TMN-tim-driver)" } elseif (-not $sfS) { W 'surface: thieu lib\cai-surface.ps1' } else {
      W "surface: tu cai bo driver chinh chu cho $sfM ($sfS)"; $res.Text = 'Máy Surface: đang tự cài bộ driver chính chủ Microsoft (5–10 phút, cắm sạc)...'; [Windows.Forms.Application]::DoEvents()
      $sfP = Start-Process powershell.exe -ArgumentList "-NoProfile -STA -ExecutionPolicy Bypass -File `"$sfS`" -TuDong" -PassThru
      $sfT = Get-Date; while (-not $sfP.HasExited -and ((Get-Date) - $sfT).TotalMinutes -lt 20 -and -not $script:Stop) { Start-Sleep -Milliseconds 300; [Windows.Forms.Application]::DoEvents() }
      W "surface: cua so cai $(if ($sfP.HasExited) { "dong, ma $($sfP.ExitCode)" } else { 'van mo sau 20 phut, chay tiep' })"
      if ($sfP.HasExited) { Set-Content $sfX (Get-Date -Format s) -Encoding ASCII }; $res.Text = '' } } } catch { W "surface tu dong loi: $($_.Exception.Message)" } }
'@
  Mot $s $moc ($moc + "`r`n" + $blk.TrimEnd() ) }
