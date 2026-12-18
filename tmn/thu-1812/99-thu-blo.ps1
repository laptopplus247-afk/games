# TEP THU, KHONG PHAT HANH, KHONG CHEP LEN USB. Viec X64b: goi bang do cua tep 46 sau 120 giay de thu ca "bang hien SAU khi hop khac dang mo".
try {
  $script:thuBloT = New-Object Windows.Forms.Timer; $script:thuBloT.Interval = 120000
  $script:thuBloT.Add_Tick({ try { $script:thuBloT.Stop(); Write-AppLog 'thu-blo: goi bang do thu (X64b)'; BLO-Hien @('BẢNG THỬ X64b: bảng đỏ hiện sau khi hộp khác đang mở.') 'Bấm Đã hiểu để đóng.' } catch { try { Write-AppLog "thu-blo loi: $($_.Exception.Message)" } catch {} } })
  $script:thuBloT.Start(); Write-AppLog 'thu-blo: da hen 120 giay'
} catch {}
