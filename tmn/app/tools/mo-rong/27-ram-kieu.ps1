# 27-ram-kieu.ps1 - 14/12: ghi kieu gan RAM may tu khai (khong ghi so serial) de ban USB sua cach nhan RAM han / roi / CAMM. Chi ghi nhat ky, khong doi gi.
try {
    $tmnRKd = @(Get-CimInstance Win32_PhysicalMemory -ErrorAction Stop | ForEach-Object { 'loc=' + "$($_.DeviceLocator)" + ' bank=' + "$($_.BankLabel)" + ' ff=' + "$($_.FormFactor)" + ' smt=' + "$($_.SMBIOSMemoryType)" + ' td=' + "$($_.TypeDetail)" + ' gb=' + [math]::Round($_.Capacity / 1GB, 1) + ' part=' + "$($_.PartNumber)".Trim() })
    $tmnRKk = ''
    try { $tmnRKk = (@(Get-CimInstance Win32_PhysicalMemoryArray -ErrorAction Stop | ForEach-Object { "$($_.MemoryDevices)" }) -join '+') } catch {}
    Write-AppLog ('ram kieu (de sua loi nhan RAM han): khe=' + $tmnRKk + ' | ' + ($tmnRKd -join ' ; '))
} catch { try { Write-AppLog ('ram kieu: loi ' + $_.Exception.Message) } catch {} }
