# tools\mo-rong\26-quet-khong-dung.ps1 - luc quet may: cua so van ve lai + do tung buoc quet (ban USB 11/12)
# Vi sao: quet may chay tren luong giao dien nen cua so dung 12-56 giay (nhat ky "dung hinh"). Ban nay KHONG doi noi dung quet:
#   - boc ham Get-LPScan va ham S: sau moi buoc quet cho cua so ve lai 1 lan, hien "buoc N";
#   - trong luc quet chan chuot/phim/dong ho (bo loc tin nhan) nen khong co gi chay chen vao giua, giong het truoc day;
#   - ghi nhat ky tong so giay + cac buoc cham tu 1,5 giay (chi so buoc + 48 ky tu dau cua doan lenh, khong co du lieu may).
# Bo loc khong nap duoc thi chi do thoi gian, khong ve lai (an toan nhu cu).
if (-not $env:LPCHECK_TEST -and -not $env:TMN_SCANONLY -and (Get-Command Get-LPScan -CommandType Function -ErrorAction SilentlyContinue)) {
  $script:QkDang = 0; $script:QkBuoc = 0; $script:QkCham = New-Object Collections.ArrayList; $script:QkLoc = $null
  try {
    if (-not ('TmnQk.Loc' -as [type])) { Add-Type -ReferencedAssemblies System.Windows.Forms -TypeDefinition @'
namespace TmnQk {
  public class Loc : System.Windows.Forms.IMessageFilter {
    public static bool Chan;
    public bool PreFilterMessage(ref System.Windows.Forms.Message m) {
      if (!Chan) return false; int x = m.Msg;
      return (x >= 0x100 && x <= 0x109) || (x >= 0x200 && x <= 0x20E) || (x >= 0xA0 && x <= 0xAD) || x == 0x113 || (x >= 0x240 && x <= 0x24F);
    }
  }
}
'@ }
    $script:QkLoc = New-Object TmnQk.Loc; [Windows.Forms.Application]::AddMessageFilter($script:QkLoc)
  } catch { $script:QkLoc = $null; Write-AppLog "quet khong dung: khong nap duoc bo loc ($($_.Exception.Message)), chi do thoi gian" }
  $script:QkGoc = ${function:Get-LPScan}
  function S([scriptblock]$b) {
    if ($script:QkDang -le 0) { try { & $b } catch {}; return }
    $__qkT = [Environment]::TickCount
    try { & $b } catch {}
    try {
      $__qkMs = ([Environment]::TickCount - $__qkT) -band 0x7FFFFFFF; $script:QkBuoc++
      if ($__qkMs -ge 1500 -and $script:QkCham.Count -lt 12) { $__qkTen = ("$b" -replace '\s+', ' ').Trim(); if ($__qkTen.Length -gt 48) { $__qkTen = $__qkTen.Substring(0, 48) }; [void]$script:QkCham.Add(('b{0}={1:N1}s [{2}]' -f $script:QkBuoc, ($__qkMs / 1000), $__qkTen)) }
      if ($script:QkLoc -and [TmnQk.Loc]::Chan -and $form -and $form.Visible) { if ($status -and -not $status.IsDisposed) { $status.Text = "Đang quét... bước $($script:QkBuoc)" }; [Windows.Forms.Application]::DoEvents() }
    } catch {}
  }
  function Get-LPScan {
    $script:QkDang++; $__qkT0 = [Environment]::TickCount
    if ($script:QkDang -eq 1) { $script:QkBuoc = 0; $script:QkCham.Clear(); if ($script:QkLoc) { [TmnQk.Loc]::Chan = $true } }
    try { & $script:QkGoc }
    finally {
      $script:QkDang--
      if ($script:QkDang -le 0) { $script:QkDang = 0; if ($script:QkLoc) { [TmnQk.Loc]::Chan = $false }
        try { Write-AppLog ('quet: {0:N1} giay, {1} buoc, ve lai {2} | cham: {3}' -f ((([Environment]::TickCount - $__qkT0) -band 0x7FFFFFFF) / 1000), $script:QkBuoc, $(if ($script:QkLoc) { 'co' } else { 'khong' }), $(if ($script:QkCham.Count) { $script:QkCham -join '; ' } else { 'khong buoc nao tren 1,5 giay' })) } catch {}
      }
    }
  }
}
