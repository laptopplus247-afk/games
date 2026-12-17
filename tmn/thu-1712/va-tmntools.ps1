# va-tmntools.ps1 - ban USB 17/12: bo hop hoi sao luu cu khi co man Cai Windows moi. Chi doc tep goc, ghi tep moi ra thu muc khac.
param([Parameter(Mandatory=$true)][string]$Goc, [Parameter(Mandatory=$true)][string]$Ra)
$ErrorActionPreference = 'Stop'
$b = [IO.File]::ReadAllBytes($Goc)
$sha = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b)) -replace '-', '').ToLower()
if ($sha -ne 'f7a6b514b7fcb5e794f6e1a57a6e66ad2794530181294d4b0c5bfc486b443e36') { throw "tep goc khac ma: $sha" }
$enc = New-Object Text.UTF8Encoding($true)
$s = [IO.File]::ReadAllText($Goc, $enc)
$cu = 'if (-not (TT-HoiSaoLuu)) { return }'
$moi = 'if (-not (((Test-Path -LiteralPath (Join-Path $PSScriptRoot ''TmnSafeInstallUI.ps1'')) -and ($env:TMN_UI_CU -ne ''1'')) -or (TT-HoiSaoLuu))) { return }'
$n = ([regex]::Matches($s, [regex]::Escape($cu))).Count
if ($n -ne 1) { throw "dong cu khop $n lan, can dung 1" }
$s2 = $s.Replace($cu, $moi)
[IO.File]::WriteAllText($Ra, $s2, $enc)
$b2 = [IO.File]::ReadAllBytes($Ra)
$sha2 = ([BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash($b2)) -replace '-', '').ToLower()
$loi = $null; [void][Management.Automation.Language.Parser]::ParseFile($Ra, [ref]$null, [ref]$loi)
"moi: $($b2.Length) byte, sha $sha2, parse loi: $(@($loi).Count), bom: $($b2[0] -eq 0xEF)"
