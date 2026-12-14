# thu-luoi-rong.ps1 - CHI DE THU tren may ao (X41): co y dat luoi bieu tuong desktop rong 205x130 nhu may that HP ProBook, de xem tmn-bang-may tu xep lai.
Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class ThuLuoi { [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindow(string c, string t); [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern IntPtr FindWindowEx(IntPtr p, IntPtr a, string c, string t); [DllImport("user32.dll")] public static extern IntPtr SendMessage(IntPtr h, int m, IntPtr w, IntPtr l); }'
$pm = [ThuLuoi]::FindWindow('Progman', [NullString]::Value); $dv = [ThuLuoi]::FindWindowEx($pm, [IntPtr]::Zero, 'SHELLDLL_DefView', [NullString]::Value); $lv = [ThuLuoi]::FindWindowEx($dv, [IntPtr]::Zero, 'SysListView32', [NullString]::Value)
if ($lv -eq [IntPtr]::Zero) { 'KQ thu-luoi=LOI khong thay danh sach bieu tuong'; exit 1 }
$truoc = [ThuLuoi]::SendMessage($lv, 0x1033, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
[void][ThuLuoi]::SendMessage($lv, 0x1035, [IntPtr]::Zero, [IntPtr]((130 -shl 16) -bor 205))
[void][ThuLuoi]::SendMessage($lv, 0x1016, [IntPtr]::Zero, [IntPtr]::Zero)
$sau = [ThuLuoi]::SendMessage($lv, 0x1033, [IntPtr]::Zero, [IntPtr]::Zero).ToInt64()
"KQ thu-luoi=OK truoc $($truoc -band 0xFFFF)x$(($truoc -shr 16) -band 0xFFFF) sau $($sau -band 0xFFFF)x$(($sau -shr 16) -band 0xFFFF)"
