# game-shop.ps1 - App TMN (anh Tien 03/12 08:11): choi 6 game cua shop ngay trong app + cai ve may khach.
# Choi: chep game sang thu muc tam cua may roi mo, nen rut USB van choi tiep. Cai ve: hoi khach dong y, chep vao
# %LOCALAPPDATA%\LaptopPlus-Game (khong can admin) + 1 bieu tuong ngoai Desktop. Go: xoa dung thu muc + bieu tuong do.
# Danh sach game doc tu thu muc games\<id>\index.html; nut Cap nhat tai game moi tu web (so SHA) nen game moi tu vao app.
# Khong dung trong boot (khong co trinh duyet). Goi:  . .\game-shop.ps1 ; $cm = Tao-MenuGame $Root
$script:GameShop = @(
    @{ Id = 'be-thong-minh';     Ten = 'Bé Thông Minh (trẻ em)' },
    @{ Id = 'ghep-chu-viet';     Ten = 'Ghép Chữ Việt' },
    @{ Id = 'go-phim-viet';      Ten = 'Gõ Phím Việt (luyện gõ, Word)' },
    @{ Id = 'hieu-may-tinh';     Ten = 'Hiểu Máy Tính (đố laptop)' },
    @{ Id = 'nhan-dien-lua-dao'; Ten = 'Nhận Diện Lừa Đảo' },
    @{ Id = 'trang-nguyen-viet'; Ten = 'Trạng Nguyên Việt (sử, địa)' }
)
$script:GameCaiDir = Join-Path $env:LOCALAPPDATA 'LaptopPlus-Game'
$script:GameLnk = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Game Laptop Plus.lnk'
$script:GameShopTep = $PSCommandPath

function Lay-TenGame($goc) {
    $ten = @{}; foreach ($g in $script:GameShop) { $ten[$g.Id] = $g.Ten }
    $ds = Join-Path $goc 'games\danh-sach.json'
    if (Test-Path $ds) { try { $j = [IO.File]::ReadAllText($ds, [Text.Encoding]::UTF8) | ConvertFrom-Json; foreach ($g in @($j.game)) { if ($g.id -and $g.ten) { $ten[[string]$g.id] = [string]$g.ten } } } catch {} }
    return $ten
}
function Lay-GameCoSan($goc) {
    $d = Join-Path $goc 'games'; if (-not (Test-Path $d)) { return @() }
    $ten = Lay-TenGame $goc; $ds = @()
    foreach ($t in @(Get-ChildItem $d -Directory -ErrorAction SilentlyContinue | Sort-Object Name)) {
        $f = Join-Path $t.FullName 'index.html'
        if ($t.Name -match '^[a-z0-9-]+$' -and (Test-Path $f)) { $n = $ten[$t.Name]; if (-not $n) { $n = $t.Name }; $ds += [pscustomobject]@{ Id = $t.Name; Ten = $n; Tep = $f } }
    }
    return $ds
}
function Cap-NhatGame($goc) {
    Add-Type -AssemblyName System.Windows.Forms
    $url = 'https://laptopplus247-afk.github.io/games/offline/'
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch {}
    $wc = New-Object Net.WebClient; $wc.Encoding = [Text.Encoding]::UTF8
    try { $txt = $wc.DownloadString($url + 'danh-sach.json'); $j = $txt | ConvertFrom-Json }
    catch { [void][Windows.Forms.MessageBox]::Show("Không tải được danh sách game (cần mạng): $($_.Exception.Message)", 'Cập nhật game', 'OK', 'Warning'); return 'khong-mang' }
    $moi = 0; $doi = 0; $loi = @(); $tam = Join-Path $env:TEMP 'LaptopPlus-Game-tai'
    if (-not (Test-Path $tam)) { New-Item -ItemType Directory -Path $tam -Force | Out-Null }
    foreach ($g in @($j.game)) {
        $id = [string]$g.id; $sha = ([string]$g.sha256).ToUpper()
        if ($id -notmatch '^[a-z0-9-]+$' -or $sha -notmatch '^[0-9A-F]{64}$') { $loi += $id; continue }
        $dich = Join-Path $goc "games\$id\index.html"
        if ((Test-Path $dich) -and (Get-FileHash $dich -Algorithm SHA256).Hash -eq $sha) { continue }
        $t = Join-Path $tam "$id.html"
        try { $wc.DownloadFile($url + "$id/index.html", $t) } catch { $loi += $id; continue }
        if ((Get-FileHash $t -Algorithm SHA256).Hash -ne $sha) { Remove-Item $t -Force; $loi += $id; continue }
        $co = Test-Path $dich
        try { [void](Chep-Game $t (Split-Path $dich)); if ($co) { $doi++ } else { $moi++ } } catch { $loi += $id }
        Remove-Item $t -Force -ErrorAction SilentlyContinue
    }
    try { [IO.File]::WriteAllText((Join-Path $goc 'games\danh-sach.json'), $txt, (New-Object Text.UTF8Encoding($false))) } catch {}
    $kq = "Thêm $moi game mới, cập nhật $doi game."
    if ($loi.Count) { $kq += "`nChưa tải được (sai mã kiểm hoặc lỗi mạng): " + ($loi -join ', ') }
    [void][Windows.Forms.MessageBox]::Show($kq + "`n`nMở lại app để thấy game mới trong menu.", 'Cập nhật game', 'OK', 'Information')
    return "moi $moi doi $doi loi $($loi.Count)"
}
function Chep-Game($tep, $dichDir) {
    if (-not (Test-Path $dichDir)) { New-Item -ItemType Directory -Path $dichDir -Force | Out-Null }
    $dich = Join-Path $dichDir 'index.html'
    Copy-Item -LiteralPath $tep -Destination $dich -Force
    if ((Get-FileHash $tep -Algorithm SHA256).Hash -ne (Get-FileHash $dich -Algorithm SHA256).Hash) { throw "chep loi $dichDir" }
    return $dich
}
# 06/12 sep "Game la 1 app rieng": mo game bang cua so rieng (Edge che do app: khong thanh dia chi, khong man chao, ho so rieng), khong co Edge thi mo nhu cu
$script:GameVbs = @'
Set sh = CreateObject("WScript.Shell") : Set fs = CreateObject("Scripting.FileSystemObject")
d = fs.GetParentFolderName(WScript.ScriptFullName) : e = ""
For Each p In Array(sh.ExpandEnvironmentStrings("%ProgramFiles(x86)%") & "\Microsoft\Edge\Application\msedge.exe", sh.ExpandEnvironmentStrings("%ProgramFiles%") & "\Microsoft\Edge\Application\msedge.exe")
  If e = "" And fs.FileExists(p) Then e = p
Next
g = sh.ExpandEnvironmentStrings("%LOCALAPPDATA%") & "\LaptopPlus-Game" : pr = g & "\edge-app"
If Not fs.FolderExists(g) Then fs.CreateFolder g
If Not fs.FolderExists(pr) Then fs.CreateFolder pr
If Not fs.FileExists(pr & "\First Run") Then fs.CreateTextFile(pr & "\First Run").Close
u = "file:///" & Replace(d, "\", "/") & "/index.html"
If e <> "" Then
  sh.Run """" & e & """ --app=""" & u & """ --user-data-dir=""" & pr & """ --no-first-run --no-default-browser-check --disable-features=Translate,msEdgeSyncPromo --window-size=1200,820", 1, False
Else
  sh.Run """" & d & "\index.html""", 1, False
End If
'@
function Viet-MoGameVbs($dir) { $p = Join-Path $dir 'mo-game.vbs'; [IO.File]::WriteAllText($p, ($script:GameVbs -replace "`r?`n", "`r`n"), (New-Object Text.UTF8Encoding($false))); return $p }
function Mo-HtmlApp($f) { $v = Viet-MoGameVbs (Split-Path $f -Parent); Start-Process -FilePath "$env:SystemRoot\System32\wscript.exe" -ArgumentList "//B `"$v`"" | Out-Null }
function Tao-LoiTatGame($lnk, $dir) {
    $v = Viet-MoGameVbs $dir; $sh = New-Object -ComObject WScript.Shell; $l = $sh.CreateShortcut($lnk)
    $l.TargetPath = "$env:SystemRoot\System32\wscript.exe"; $l.Arguments = "//B `"$v`""; $l.WorkingDirectory = $dir; $l.Description = 'Game Laptop Plus'
    $ed = @("${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe", "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
    $l.IconLocation = $(if ($ed) { "$ed,0" } else { "$env:SystemRoot\System32\imageres.dll,0" }); $l.Save()
}
function Mo-Game($game) {
    $tam = Join-Path $env:TEMP "LaptopPlus-Game\$($game.Id)"
    $f = Chep-Game $game.Tep $tam
    Mo-HtmlApp $f
    return "mo $($game.Id)"
}
function Tao-TrangChonGame($dir, $ds) {
    $dong = ($ds | ForEach-Object { "<a href=""$($_.Id)/index.html"">$([Net.WebUtility]::HtmlEncode($_.Ten))</a>" }) -join "`r`n"
    $html = "<!doctype html><html lang=""vi""><head><meta charset=""utf-8""><meta name=""viewport"" content=""width=device-width,initial-scale=1""><title>Game Laptop Plus</title>" +
        "<style>body{margin:0;font-family:Segoe UI,Arial,sans-serif;background:#F1F5F9;color:#0F172A}main{max-width:560px;margin:40px auto;padding:0 16px}h1{font-size:26px}" +
        "a{display:block;margin:10px 0;padding:16px 18px;background:#fff;border-radius:12px;color:#0F172A;text-decoration:none;font-size:18px;font-weight:600;box-shadow:0 1px 3px #0002}a:hover{background:#E0E7FF}p{color:#475569}</style></head>" +
        "<body><main><h1>Game Laptop Plus</h1><p>Chọn game để chơi. Chơi được cả khi không có mạng.</p>`r`n$dong`r`n<p>Game mới và quà của shop: laptopplus.vn</p></main></body></html>"
    [IO.File]::WriteAllText((Join-Path $dir 'index.html'), $html, (New-Object Text.UTF8Encoding($false)))
}
function Cai-GameVeMay($goc) {
    Add-Type -AssemblyName System.Windows.Forms
    $ds = @(Lay-GameCoSan $goc)
    if ($ds.Count -eq 0) { [void][Windows.Forms.MessageBox]::Show('Không thấy game trên USB (thư mục games).', 'Cài game', 'OK', 'Warning'); return 'khong-thay' }
    $ten = ($ds | ForEach-Object { "- $($_.Ten)" }) -join "`n"
    $hoi = "Cài $($ds.Count) game của Laptop Plus vào máy này:`n$ten`n`n- Chép vào thư mục người dùng (khoảng 0,3 MB), không cần quyền admin.`n- Thêm 1 biểu tượng ""Game Laptop Plus"" ngoài màn hình.`n- Mở cửa sổ game riêng, không cần mạng, không cần USB.`n- Gỡ bằng nút ""Gỡ game khỏi máy"" trong app.`n`nKhách đồng ý cài?"
    if ([Windows.Forms.MessageBox]::Show($hoi, 'Cài game về máy', 'YesNo', 'Question', 'Button2') -ne 'Yes') { return 'khach-tu-choi' }
    try {
        foreach ($g in $ds) { [void](Chep-Game $g.Tep (Join-Path $script:GameCaiDir $g.Id)) }
        Tao-TrangChonGame $script:GameCaiDir $ds
        Tao-LoiTatGame $script:GameLnk $script:GameCaiDir
        [void][Windows.Forms.MessageBox]::Show("Đã cài $($ds.Count) game. Mở biểu tượng ""Game Laptop Plus"" ngoài màn hình để chơi.", 'Cài game về máy', 'OK', 'Information')
        return "da-cai $($ds.Count)"
    } catch { [void][Windows.Forms.MessageBox]::Show("Cài chưa xong: $($_.Exception.Message)", 'Cài game về máy', 'OK', 'Error'); return 'loi' }
}
function Chep-GameVaoOEM($goc, $oemDir) {
    # Khi cai Win bang app: chep game vao $OEM$\$1 de Windows moi co san game (C:\Users\Public\LaptopPlus-Game) + bieu tuong o Desktop chung.
    $ds = @(Lay-GameCoSan $goc); if ($ds.Count -eq 0) { return 'khong-co-game' }
    $dg = Join-Path $oemDir '$1\Users\Public\LaptopPlus-Game'
    foreach ($g in $ds) { [void](Chep-Game $g.Tep (Join-Path $dg $g.Id)) }
    Tao-TrangChonGame $dg $ds
    $dk = Join-Path $oemDir '$1\Users\Public\Desktop'; if (-not (Test-Path $dk)) { New-Item -ItemType Directory -Path $dk -Force | Out-Null }
    [void](Viet-MoGameVbs $dg)
    try { $sh = New-Object -ComObject WScript.Shell; $l = $sh.CreateShortcut((Join-Path $dk 'Game Laptop Plus.lnk')); $l.TargetPath = 'C:\Windows\System32\wscript.exe'; $l.Arguments = '//B "C:\Users\Public\LaptopPlus-Game\mo-game.vbs"'; $l.WorkingDirectory = 'C:\Users\Public\LaptopPlus-Game'; $l.IconLocation = 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe,0'; $l.Description = 'Game Laptop Plus'; $l.Save() }
    catch { [IO.File]::WriteAllText((Join-Path $dk 'Game Laptop Plus.url'), "[InternetShortcut]`r`nURL=file:///C:/Users/Public/LaptopPlus-Game/index.html`r`n", (New-Object Text.UTF8Encoding($false))) }
    return "oem $($ds.Count) game"
}
function Go-GameKhoiMay {
    Add-Type -AssemblyName System.Windows.Forms
    if (-not (Test-Path $script:GameCaiDir) -and -not (Test-Path $script:GameLnk)) { [void][Windows.Forms.MessageBox]::Show('Máy này chưa cài game Laptop Plus.', 'Gỡ game', 'OK', 'Information'); return 'chua-cai' }
    if ([Windows.Forms.MessageBox]::Show('Gỡ game Laptop Plus và biểu tượng ngoài màn hình khỏi máy này?', 'Gỡ game', 'YesNo', 'Question', 'Button2') -ne 'Yes') { return 'huy' }
    try { if (Test-Path $script:GameCaiDir) { Remove-Item -LiteralPath $script:GameCaiDir -Recurse -Force }; if (Test-Path $script:GameLnk) { Remove-Item -LiteralPath $script:GameLnk -Force }; return 'da-go' }
    catch { [void][Windows.Forms.MessageBox]::Show("Gỡ chưa xong: $($_.Exception.Message)", 'Gỡ game', 'OK', 'Error'); return 'loi' }
}
function Tao-MenuGame($goc) {
    Add-Type -AssemblyName System.Windows.Forms
    $cm = New-Object Windows.Forms.ContextMenuStrip; $tf = $script:GameShopTep
    foreach ($g in @(Lay-GameCoSan $goc)) {
        $mi = $cm.Items.Add("Chơi: $($g.Ten)"); $gg = $g
        $mi.Add_Click({ try { . $tf; $k = Mo-Game $gg; if (Get-Command Write-AppLog -ErrorAction SilentlyContinue) { Write-AppLog "game: $k" } } catch { [void][Windows.Forms.MessageBox]::Show("Không mở được game: $($_.Exception.Message)", 'Game', 'OK', 'Error') } }.GetNewClosure())
    }
    if ($cm.Items.Count -eq 0) { [void]$cm.Items.Add('Chưa có game trên USB') }
    [void]$cm.Items.Add('-')
    $mc = $cm.Items.Add('Cài game về máy khách (khách đồng ý)'); $gc = $goc
    $mc.Add_Click({ . $tf; $k = Cai-GameVeMay $gc; if (Get-Command Write-AppLog -ErrorAction SilentlyContinue) { Write-AppLog "cai game: $k" } }.GetNewClosure())
    $mg = $cm.Items.Add('Gỡ game khỏi máy')
    $mg.Add_Click({ . $tf; $k = Go-GameKhoiMay; if (Get-Command Write-AppLog -ErrorAction SilentlyContinue) { Write-AppLog "go game: $k" } }.GetNewClosure())
    $mu = $cm.Items.Add('Cập nhật game mới từ web (cần mạng)')
    $mu.Add_Click({ . $tf; $k = Cap-NhatGame $gc; if (Get-Command Write-AppLog -ErrorAction SilentlyContinue) { Write-AppLog "cap nhat game: $k" } }.GetNewClosure())
    return $cm
}
