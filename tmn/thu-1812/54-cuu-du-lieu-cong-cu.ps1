# tools\mo-rong\54-cuu-du-lieu-cong-cu.ps1 - tab Cuu du lieu: dung cong cu CO SAN tren USB truoc khi tai (X68 19/12).
# Ham Get-Tool cua app chi tim trong lib\ nen USB co san tools\testdisk van tai lai 2-3 phut, may khong mang thi bao khong tai duoc.
# Tep nay dinh nghia lai Get-Tool (cung ten, cung tham so): tim them tools\ cua USB; phan tai giu nhu cu; them dong nhat ky; xoa chu "Dang tai" khi xong.
function Get-Tool($exeName, $zipUrl, $page) {
  foreach ($cdlGoc in @($LibDir, (Join-Path "$Root" 'tools\testdisk'), (Join-Path "$Root" 'tools'))) {
    try {
      if (-not $cdlGoc -or -not (Test-Path -LiteralPath $cdlGoc)) { continue }
      $cdlP = Get-ChildItem -LiteralPath $cdlGoc -Recurse -Filter $exeName -File -ErrorAction SilentlyContinue | Select-Object -First 1
      if ($cdlP) { try { Write-AppLog "cuu du lieu: dung $exeName co san ($cdlGoc)" } catch {}; return $cdlP.FullName }
    } catch {}
  }
  try {
    $status.Text = "Đang tải $exeName từ trang chính chủ..."; $form.Refresh()
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $cdlZ = Join-Path $env:TEMP ([IO.Path]::GetFileName($zipUrl)); Invoke-WebRequest $zipUrl -OutFile $cdlZ -UseBasicParsing
    $cdlDst = Join-Path $LibDir 'rescue'; Expand-Archive $cdlZ -DestinationPath $cdlDst -Force
    try { Remove-Item -LiteralPath $cdlZ -Force -ErrorAction SilentlyContinue } catch {}
    $cdlP = Get-ChildItem $cdlDst -Recurse -Filter $exeName | Select-Object -First 1
    if ($cdlP) { $status.Text = "Đã tải xong $exeName."; try { Write-AppLog "cuu du lieu: da tai $exeName tu trang chinh chu" } catch {}; return $cdlP.FullName }
  } catch { try { Write-AppLog "cuu du lieu: khong tai duoc $exeName : $($_.Exception.Message)" } catch {} }
  try { $status.Text = "Chưa tải được $exeName." } catch {}
  Msg "Không tải được tự động. Mở trang tải chính chủ: $page"; Start-Process $page; return $null
}
