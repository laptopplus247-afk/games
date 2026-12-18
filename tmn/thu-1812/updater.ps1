# capnhat\updater.ps1 - cap nhat TMN qua mang (ban USB 03/12, thay updater cu 11/11 dung Google Drive)
# Nguon: GitHub Pages cua shop (du phong raw/jsDelivr, tep co the kem ban Google Drive 'd'). Chi tai tep da doi (so SHA256 tung tep), giu ban cu de quay lai.
# Khong dung toi: tmn.ini, wifi\, logs\, ISO/WIM, du lieu khach. Khong xoa, khong format.
# Dung:  -Root <thu muc TMN>  [-Kiem] chi xem co ban moi  [-QuayLai|-Rollback] tra ve ban truoc  [-Im] khong in  [-Auto] chay nen, ghi capnhat\ket-qua.txt
# CAP-NHAT-NGAY.cmd va QUAY-LAI-BAN-TRUOC.cmd cu van goi tep nay.
param(
  [string]$Root = $(Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)),
  [string]$Base = 'https://laptopplus247-afk.github.io/games/tmn/app/',
  [Alias('Check')][switch]$Kiem, [Alias('Rollback')][switch]$QuayLai, [switch]$Im, [switch]$Auto,
  [string]$KqFile = ''   # 18/12: app tren Windows goi -Check -KqFile <tep> (kieu updater cu 11/11) -> ghi 1 dong: moi|<ban>, xong|<ban>, khong, mang, loi
)
if ($Auto) { $Im = $true }
if (-not $Im) { try { [Console]::OutputEncoding = [Text.Encoding]::UTF8 } catch {} }
$ErrorActionPreference = 'Stop'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor 3072 } catch {}
$cn = Join-Path $Root 'capnhat'; if (-not (Test-Path $cn)) { New-Item -ItemType Directory $cn -Force | Out-Null }
$logDir = Join-Path $Root 'logs'; if (-not (Test-Path $logDir)) { New-Item -ItemType Directory $logDir -Force | Out-Null }
$logF = Join-Path $logDir ("capnhat-{0}.txt" -f (Get-Date -Format 'MMdd'))
$oldRoot = $(if ($Root -match 'Program Files') { Join-Path $env:LOCALAPPDATA 'TestMayNhanh\TMN-old' } else { Join-Path (Split-Path -Parent $Root) 'TMN-old' })
$lock = Join-Path $cn 'dang-cap-nhat.lock'
$cam = '^(tmn\.ini|build\.txt|wifi\\|logs\\|capnhat\\nguon\.json|capnhat\\ket-qua\.txt)|\.(iso|wim|esd)$'
$banF = Join-Path $Root 'build.txt'   # cung cho voi updater cu 11/11: dong 1 = ten ban, dong 2 = seq

function Ghi([string]$s) { $l = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') $s"; try { Add-Content -LiteralPath $logF -Value $l -Encoding UTF8 } catch {}; if (-not $Im) { Write-Host $s } }
function Kq($ok, $msg, $tu, $len, $n) { [pscustomobject]@{ ok = [bool]$ok; msg = $msg; tu = $tu; len = $len; n = [int]$n } }
function Sha($p) { (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLower() }
function Tai($url, $out) {
  for ($i = 1; $i -le 3; $i++) {
    try { $wc = New-Object Net.WebClient; $wc.Headers['User-Agent'] = 'TMN-capnhat'; $wc.DownloadFile($url, $out); return } catch { if ($i -eq 3) { throw }; Start-Sleep -Seconds (2 * $i) }
  }
}
function DocBan {
  $f = $banF; $b = ''; $seq = 0
  if (Test-Path $f) { try { $j = (Get-Content -LiteralPath $f -Raw) | ConvertFrom-Json; if ($j.seq) { return @{ build = [string]$j.build; seq = [long]$j.seq } } } catch {}
    foreach ($l in (Get-Content -LiteralPath $f)) { if ($l -match '^(seq=)?\s*(\d{10,14})\s*$') { $seq = [long]$Matches[2] } elseif ($l -match '^build=(.+)') { $b = $Matches[1].Trim() } elseif (-not $b -and $l.Trim()) { $b = $l.Trim() } } }
  @{ build = $b; seq = $seq }
}
function GhiBan($b, $seq) { Set-Content -LiteralPath $banF -Value @($b, "$seq") -Encoding ASCII }

function Chay {
# ---------- quay lai ban truoc ----------
if ($QuayLai) {
  $bk = Get-ChildItem -LiteralPath $oldRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -First 1
  if (-not $bk) { Ghi 'Không có bản trước để quay lại.'; return (Kq $false 'Không có bản trước' '' '' 0) }
  $ds = Get-ChildItem -LiteralPath $bk.FullName -Recurse -File | Where-Object { $_.Name -ne 'ban.txt' }
  foreach ($f in $ds) { $rel = $f.FullName.Substring($bk.FullName.Length + 1); $dst = Join-Path $Root $rel; New-Item -ItemType Directory (Split-Path $dst) -Force | Out-Null; Copy-Item -LiteralPath $f.FullName -Destination $dst -Force }
  $moi = Join-Path $bk.FullName 'moi.txt'
  if (Test-Path $moi) { foreach ($rel in (Get-Content -LiteralPath $moi)) { if ($rel -and $rel -notmatch '\.\.') { $p = Join-Path $Root $rel; if (Test-Path -LiteralPath $p) { Remove-Item -LiteralPath $p -Force } } } }
  $bt = Join-Path $bk.FullName 'ban.txt'; if (Test-Path $bt) { Copy-Item -LiteralPath $bt -Destination $banF -Force }
  Rename-Item -LiteralPath $bk.FullName -NewName ($bk.Name + '-da-quay-lai')
  $b = DocBan; Ghi "Đã quay lại bản $($b.build)."; return (Kq $true "Đã quay lại bản $($b.build)" '' $b.build $ds.Count)
}

# ---------- doc ban moi ----------
$cur = DocBan
$tmp = Join-Path $env:TEMP ("tmn-cn-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
New-Item -ItemType Directory $tmp -Force | Out-Null
try {
  $mf = Join-Path $tmp 'manifest.json'
  # 06/12: doc danh sach tu 3 nguon GitHub (Pages, raw, jsDelivr), nguon nao duoc truoc thi dung
  $nguonMf = @($Base, 'https://raw.githubusercontent.com/laptopplus247-afk/games/main/tmn/app/', 'https://cdn.jsdelivr.net/gh/laptopplus247-afk/games@main/tmn/app/'); $loiMf = ''; $coMf = $false
  foreach ($nb in $nguonMf) { try { Tai ($nb + 'manifest.json?t=' + [DateTime]::UtcNow.Ticks) $mf; $coMf = $true; break } catch { $loiMf = $_.Exception.Message } }
  if (-not $coMf) { Ghi "Không kết nối được máy chủ cập nhật: $loiMf"; return (Kq $false 'Không có mạng hoặc máy chủ không trả lời' $cur.build '' 0) }
  $m = [IO.File]::ReadAllText($mf, [Text.Encoding]::UTF8) | ConvertFrom-Json
  if (-not $m.seq -or -not $m.files) { Ghi 'Tệp danh sách cập nhật hỏng.'; return (Kq $false 'Danh sách cập nhật hỏng' $cur.build '' 0) }
  if ([long]$m.seq -le $cur.seq) { Ghi "Đang là bản mới nhất ($($cur.build))."; return (Kq $true 'Đang là bản mới nhất' $cur.build $cur.build 0) }

  # tep can tai
  $can = @()
  foreach ($f in $m.files) {
    $rel = ([string]$f.p) -replace '/', '\'
    if (-not $rel -or $rel -match '\.\.|^[\\/]|:' -or $rel -match $cam) { continue }
    $dst = Join-Path $Root $rel
    if (Test-Path -LiteralPath $dst) {
      $sl = Sha $dst; if ($sl -eq ([string]$f.sha).ToLower()) { continue }
      # 06/12 (sep): chi thay khi tep tren USB la 1 ban cu da phat hanh (so 'old'); tep la hoac moi hon (chep tay o shop) thi giu nguyen
      if ($f.PSObject.Properties['old'] -and -not (@($f.old) | Where-Object { $sl.StartsWith(([string]$_).ToLower()) })) { Ghi "Giữ tệp trên USB (khác mọi bản đã phát hành): $rel ($($sl.Substring(0,8)))"; continue }
    }
    $u = $(if ("$($f.u)" -like 'https://laptopplus247-afk.github.io/games/*') { [string]$f.u } elseif ($f.chi_drive) { '' } else { $Base + (([string]$f.p) -replace '\\', '/') })
    $d = $(if ("$($f.d)" -match '^[\w-]{20,80}$') { 'https://drive.usercontent.google.com/download?id=' + $f.d + '&export=download&confirm=t' } else { '' })
    if (-not $u -and -not $d) { continue }
    $can += [pscustomobject]@{ rel = $rel; sha = ([string]$f.sha).ToLower(); size = [long]$f.size; url = $u; drive = $d }
  }
  $mb = [math]::Round((($can | Measure-Object size -Sum).Sum) / 1MB, 1)
  if ($Kiem) { Ghi "Có bản mới $($m.build): $($can.Count) tệp, $mb MB."; return (Kq $true "Có bản mới $($m.build)" $cur.build $m.build $can.Count) }
  if ((Test-Path $lock) -and ((Get-Item $lock).LastWriteTime -gt (Get-Date).AddMinutes(-30))) { Ghi 'Đang cập nhật ở cửa sổ khác.'; return (Kq $false 'Đang cập nhật ở cửa sổ khác' $cur.build $m.build 0) }
  Set-Content -LiteralPath $lock -Value (Get-Date -Format s); $script:CoLock = $true
  if (Test-Path (Join-Path $cn 'dang-cai.lock')) { Ghi 'App đang cài/kiểm máy, để lúc khác cập nhật.'; return (Kq $false 'Đang bận cài, để lúc khác' $cur.build $m.build 0) }
  $free = (Get-PSDrive -Name ($Root.Substring(0, 1)) -ErrorAction SilentlyContinue).Free
  if ($free -and $free -lt ([long]($mb * 2 * 1MB) + 50MB)) { Ghi "USB không đủ chỗ (cần ~$([math]::Ceiling($mb*2+50)) MB)."; return (Kq $false 'USB không đủ chỗ trống' $cur.build $m.build 0) }

  # 1) tai het ve thu muc tam, kiem SHA tung tep
  Ghi "Cập nhật $($cur.build) -> $($m.build): tải $($can.Count) tệp ($mb MB)."
  $i = 0
  foreach ($c in $can) {
    $i++; $out = Join-Path $tmp ('f\' + $c.rel); New-Item -ItemType Directory (Split-Path $out) -Force | Out-Null
    if (-not $Im) { Write-Progress -Activity 'Đang tải bản cập nhật' -Status "$i/$($can.Count): $($c.rel)" -PercentComplete ([int](100 * $i / [math]::Max(1, $can.Count))) }
    $okT = $false
    foreach ($uu in @($(if ($c.url) { $c.url + '?s=' + $c.sha.Substring(0, 8) }), $(if ($c.drive) { $c.drive + '&s=' + $c.sha.Substring(0, 8) })) | Where-Object { $_ }) {
      try { Tai $uu $out; if ((Sha $out) -eq $c.sha) { $okT = $true; break } else { Ghi "Sai mã kiểm, thử nguồn khác: $($c.rel)" } } catch { Ghi "Tải lỗi ($($_.Exception.Message)), thử nguồn khác: $($c.rel)" }
    }
    if (-not $okT) { throw "Tệp tải về sai mã kiểm hoặc không tải được: $($c.rel)" }
  }
  if (-not $Im) { Write-Progress -Activity 'Đang tải bản cập nhật' -Completed }

  # 2) cat ban cu cac tep sap thay
  $bk = Join-Path $oldRoot ("{0}-{1}" -f (Get-Date -Format 'yyyyMMdd-HHmmss'), ($cur.build -replace '[^\w\.-]', ''))
  New-Item -ItemType Directory $bk -Force | Out-Null
  $moi = @()
  foreach ($c in $can) { $src = Join-Path $Root $c.rel; if (Test-Path -LiteralPath $src) { $d = Join-Path $bk $c.rel; New-Item -ItemType Directory (Split-Path $d) -Force | Out-Null; Copy-Item -LiteralPath $src -Destination $d -Force } else { $moi += $c.rel } }
  if (Test-Path $banF) { Copy-Item -LiteralPath $banF -Destination (Join-Path $bk 'ban.txt') -Force }
  if ($moi.Count) { Set-Content -LiteralPath (Join-Path $bk 'moi.txt') -Value $moi -Encoding UTF8 }

  # 3) thay tep; loi giua chung thi tra lai tat ca
  $da = @()
  try {
    $i = 0
    foreach ($c in $can) {
      $i++; if (-not $Im) { Write-Progress -Activity 'Đang chép bản mới vào USB' -Status "$i/$($can.Count): $($c.rel)" -PercentComplete ([int](100 * $i / [math]::Max(1, $can.Count))) }
      $dst = Join-Path $Root $c.rel; New-Item -ItemType Directory (Split-Path $dst) -Force | Out-Null
      Copy-Item -LiteralPath (Join-Path $tmp ('f\' + $c.rel)) -Destination $dst -Force; $da += $c.rel
    }
    if (-not $Im) { Write-Progress -Activity 'Đang chép bản mới vào USB' -Completed }
  } catch {
    $err = $_.Exception.Message; Ghi "Lỗi khi chép ($err), trả lại bản cũ."
    foreach ($rel in $da) { $b0 = Join-Path $bk $rel; $dst = Join-Path $Root $rel; if (Test-Path -LiteralPath $b0) { Copy-Item -LiteralPath $b0 -Destination $dst -Force } elseif ($moi -contains $rel) { Remove-Item -LiteralPath $dst -Force -ErrorAction SilentlyContinue } }
    Remove-Item -LiteralPath $bk -Recurse -Force -ErrorAction SilentlyContinue
    return (Kq $false "Chép lỗi, đã giữ nguyên bản cũ ($err)" $cur.build $m.build 0)
  }
  GhiBan $m.build ([long]$m.seq)
  # giu 3 ban cu gan nhat
  Get-ChildItem -LiteralPath $oldRoot -Directory -ErrorAction SilentlyContinue | Sort-Object Name -Descending | Select-Object -Skip 3 | ForEach-Object { Remove-Item -LiteralPath $_.FullName -Recurse -Force -ErrorAction SilentlyContinue }
  Ghi "Đã cập nhật lên bản $($m.build) ($($can.Count) tệp)."
  return (Kq $true "Đã cập nhật lên bản $($m.build)" $cur.build $m.build $can.Count)
} catch {
  Ghi "Cập nhật lỗi: $($_.Exception.Message)"; return (Kq $false "Cập nhật lỗi: $($_.Exception.Message)" $cur.build '' 0)
} finally { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue; if ($script:CoLock) { Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue } }
}
$kq = Chay
if ($Auto) { try { Set-Content -LiteralPath (Join-Path $cn 'ket-qua.txt') -Value $kq.msg -Encoding UTF8 } catch {} }
if (-not $Im -and $kq) { Write-Host ''; Write-Host $kq.msg }
if ($KqFile) { try { $kqD = $(if (-not $kq) { 'loi' } elseif ($kq.msg -like 'Có bản mới*') { "moi|$($kq.len)" } elseif ($kq.msg -like 'Đã cập nhật lên bản*') { "xong|$($kq.len)" } elseif ($kq.msg -like 'Đang là bản mới nhất*') { 'khong' } elseif ($kq.msg -like 'Không có mạng*') { 'mang' } else { 'loi' })
    $kqT = Split-Path -Parent $KqFile; if ($kqT -and -not (Test-Path -LiteralPath $kqT)) { New-Item -ItemType Directory $kqT -Force | Out-Null }; Set-Content -LiteralPath $KqFile -Value $kqD -Encoding UTF8 } catch {}
  if ($kq -and $kq.msg -like 'Đang bận cài*') { exit 3 } }
$kq
