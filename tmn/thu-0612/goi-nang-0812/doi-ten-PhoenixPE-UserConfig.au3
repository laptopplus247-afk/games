; TMN: PhoenixPE tu chay tep nay luc khoi dong (dat o goc phan vung khoi dong Y:). Chi chay trong loi boot.
; 1) hinh nen TMN va bang thong tin may  2) tao bieu tuong  3) nap driver camera, mang  4) tu mo app Test May Nhanh.
If StringLeft(@SystemDir, 2) <> "X:" Then Exit

Local $log = "X:\tmn-userconfig.log"

Global $gLogUsb = ""
Global $gDaNap = "|"
; 08/12 (sep: sua chung cho moi driver, moi may): thiet bi dang chay driver CHUNG cua Windows (ten INF trong danh sach nay) van duoc nap goi dung ma tren USB.
; Mac dinh chi nhom am thanh (L590 khong co tieng vi hdaudio chung chiem cho). Them/bot bang tep drivers\pe10\nang-cap.txt (moi dong 1 ten INF; dong "tat" = tat han).
Global $gNangCap = "|hdaudio.inf|hdaudbus.inf|"
Global $gNangTat = False ; sau 3 vong thi thoi tim goi nang cap (tranh nap lan luot nhieu INF cho 1 thiet bi khong chiu doi driver)
Global $gKichCo = ""
Func Ghi($m)
	Local $d = @HOUR & ":" & @MIN & ":" & @SEC & " " & $m
	FileWriteLine("X:\tmn-userconfig.log", $d)
	; 05/12: ghi them ra USB ngay tung dong (may sap giua chung thi van biet dang nap driver nao)
	If $gLogUsb <> "" Then FileWriteLine($gLogUsb, $d)
EndFunc

; 04/12: chi nap INF co ma phan cung khop thiet bi dang co (chi-muc.csv lap san). Khong co chi muc thi nap nhu cu.
Func MaMay()
	Local $ds = "|", $goc = "HKLM\SYSTEM\CurrentControlSet\Enum"
	For $a = 1 To 100
		Local $bus = RegEnumKey($goc, $a)
		If @error Then ExitLoop
		For $b = 1 To 2000
			Local $tb = RegEnumKey($goc & "\" & $bus, $b)
			If @error Then ExitLoop
			For $c = 1 To 100
				Local $it = RegEnumKey($goc & "\" & $bus & "\" & $tb, $c)
				If @error Then ExitLoop
				Local $k = $goc & "\" & $bus & "\" & $tb & "\" & $it
				; 05/12 (sep: nap theo linh kien cho MOI linh kien, moi may): thiet bi da co driver (co gia tri Driver) thi bo qua,
				; chi lay ma cua thiet bi CHUA co driver -> moi thiet bi chi nap 1 lan, khong ghi de driver dang chay (vd Wi-Fi nap 2 goi).
				Local $drv = RegRead($k, "Driver")
				If Not @error Then
					; 08/12: driver dang chay la driver chung -> lay ma co &DEV_ (bo ma qua chung nhu PCI\CC_0403) de tim goi dung hang
					If $gNangCap = "|" Or $gNangTat Then ContinueLoop
					Local $infC = RegRead("HKLM\SYSTEM\CurrentControlSet\Control\Class\" & $drv, "InfPath")
					If @error Or $infC = "" Or Not StringInStr($gNangCap, "|" & $infC & "|") Then ContinueLoop
					For $ten In StringSplit("HardwareID,CompatibleIDs", ",", 2)
						Local $vv = RegRead($k, $ten)
						If @error Then ContinueLoop
						For $m1 In StringSplit($vv, @LF, 2)
							If StringInStr($m1, "&DEV_") Then $ds &= $m1 & "|"
						Next
					Next
					ContinueLoop
				EndIf
				For $ten In StringSplit("HardwareID,CompatibleIDs", ",", 2)
					Local $v = RegRead($k, $ten)
					If Not @error Then $ds &= StringReplace($v, @LF, "|") & "|"
				Next
			Next
		Next
	Next
	Return StringUpper($ds)
EndFunc

; 08/12: bang linh kien moi lan boot (logs\linh-kien.txt): ma dau tien | lop | INF dang chay (hoac CHUA CO DRIVER). Khong ghi so may.
Func BangLinhKien($tep)
	Local $goc = "HKLM\SYSTEM\CurrentControlSet\Enum", $ra = "===== linh kien " & @MDAY & "/" & @MON & " " & @HOUR & ":" & @MIN & " =====" & @CRLF
	For $bus In StringSplit("PCI,HDAUDIO,INTELAUDIO,ACPI,USB", ",", 2)
		For $b = 1 To 2000
			Local $tb = RegEnumKey($goc & "\" & $bus, $b)
			If @error Then ExitLoop
			For $c = 1 To 100
				Local $it = RegEnumKey($goc & "\" & $bus & "\" & $tb, $c)
				If @error Then ExitLoop
				Local $k = $goc & "\" & $bus & "\" & $tb & "\" & $it
				Local $hw = RegRead($k, "HardwareID")
				If @error Or $hw = "" Then ContinueLoop
				Local $inf = "CHUA CO DRIVER"
				Local $drv = RegRead($k, "Driver")
				If Not @error Then $inf = RegRead("HKLM\SYSTEM\CurrentControlSet\Control\Class\" & $drv, "InfPath")
				; ACPI va USB qua nhieu dong: chi ghi thiet bi chua co driver
				If ($bus = "ACPI" Or $bus = "USB") And $inf <> "CHUA CO DRIVER" Then ContinueLoop
				Local $dau = StringSplit($hw, @LF, 2)
				$ra &= $dau[0] & " | " & RegRead($k, "Class") & " | " & $inf & @CRLF
			Next
		Next
	Next
	Local $h = FileOpen($tep, 2)
	If $h = -1 Then Return
	FileWrite($h, $ra)
	FileClose($h)
EndFunc

; chi muc: moi dong thu-muc\tep.inf|MA1|MA2...  Tra nguoc: tung ma cua may tim trong ca tep (nhanh, so phan biet hoa thuong).
; dung luong (MB) can cho 1 INF: co trong kich-co.csv thi lay so do, khong thi lay ca thu muc nhu cu
Func KichCoInf($goc, $ten, $khoa)
	If $gKichCo <> "" Then
		Local $p = StringInStr($gKichCo, @LF & $khoa & "|")
		If $p > 0 Then
			Local $d = $p + StringLen($khoa) + 2
			Local $c = StringInStr($gKichCo, "|", 0, 1, $d)
			If $c > $d Then Return Number(StringMid($gKichCo, $d, $c - $d))
		EndIf
	EndIf
	Return DirGetSize($goc & "\" & $ten) / 1048576
EndFunc

Func DocChiMuc($tep)
	Local $t = FileRead($tep)
	If @error Or $t = "" Then Return ""
	$t = StringReplace($t, @CR, "")
	If StringRight($t, 1) <> @LF Then $t &= @LF
	; them dau | cuoi moi dong: dong co ma = ten|MA1|MA2|  ; dong khong co ma = ten||
	Return @LF & StringReplace($t, @LF, "|" & @LF)
EndFunc

Func TimKhop($t, $ds)
	Local $kq = "|", $daTim = "|"
	For $id In StringSplit($ds, "|", 2)
		If $id = "" Or StringInStr($daTim, "|" & $id & "|", 1) Then ContinueLoop
		$daTim &= $id & "|"
		Local $tu = 1
		While 1
			Local $p = StringInStr($t, "|" & $id & "|", 1, 1, $tu)
			If $p = 0 Then ExitLoop
			Local $dau = StringInStr($t, @LF, 1, -1, $p) + 1
			Local $khoa = StringMid($t, $dau, StringInStr($t, "|", 1, 1, $dau) - $dau)
			; 05/12 21:50 (sep: nap lau): moi ma chi lay 1 INF dau tien chua nap. Truoc 1 ma khop 2-3 thu muc trung goi
			; (Serial IO nap 3 lan, Wi-Fi AX nap 2 goi ~13 giay). INF dau nap that bai thi vong sau lay INF ke tiep.
			If Not StringInStr($gDaNap, "|" & $khoa & "|") Then
				If Not StringInStr($kq, "|" & $khoa & "|") Then $kq &= $khoa & "|"
				ExitLoop
			EndIf
			$tu = StringInStr($t, @LF, 1, 1, $p)
			If $tu = 0 Then ExitLoop
		WEnd
	Next
	Return $kq
EndFunc


; driver tren USB (nap vao RAM luc chay, khong dung vao loi). $loc: bieu thuc loc ten thu muc.
; Lap toi da 3 vong: nap xong bo dieu khien thi thiet bi con moi hien ra.
Func NapDriver($goc, $loc, $choThem = 0)
	Local $t = DocChiMuc($goc & "\chi-muc.csv")
	; 08/12: kich-co.csv = dung luong that tung INF (thu-muc\tep.inf|MB|...). Truoc do ca thu muc (SST 515-663MB) nen INF nho trong goi cung bi bo qua.
	$gKichCo = FileRead($goc & "\kich-co.csv")
	If @error Then $gKichCo = ""
	If $gKichCo <> "" Then $gKichCo = @LF & StringReplace($gKichCo, @CR, "")
	; 08/12: danh sach INF chung duoc phep nang cap (tep tuy chon tren USB, doi duoc qua cap nhat online khong can sua phan vung boot)
	Local $nc = FileRead($goc & "\nang-cap.txt")
	If Not @error And $nc <> "" Then
		$gNangCap = "|"
		For $d1 In StringSplit(StringReplace($nc, @CR, ""), @LF, 2)
			$d1 = StringStripWS($d1, 3)
			If $d1 = "tat" Then
				$gNangCap = "|"
				ExitLoop
			EndIf
			If $d1 <> "" And StringLeft($d1, 1) <> "#" Then $gNangCap &= $d1 & "|"
		Next
	EndIf
	Local $coChiMuc = ($t <> "")
	If Not $coChiMuc Then Ghi("khong co chi-muc.csv, nap tat ca")
	; ten cac INF co khai ma (INF khong co trong danh sach nay thi nap nhu cu)
	Local $coMa = "|"
	If $coChiMuc Then
		For $k In StringRegExp($t, "\n([^|\n]+)\|(?=[^|\n])", 3)
			$coMa &= $k & "|"
		Next
	EndIf
	; 05/12: bo ngoai le Surface Pro 7+ (truoc nap ca thu muc -surface-sp7plus khong theo ma). Moi may, moi linh kien deu theo ma.
	Local $doi = ""
	Local $rong = 0
	For $vong = 1 To 12
		Local $khopDs = "", $moi = 0
		$gNangTat = ($vong > 3)
		If $coChiMuc Then $khopDs = TimKhop($t, MaMay())
		; 05/12 22:05: moi vong nap 2 luot: luot 1 bo dieu khien bus (Serial IO GPIO/I2C/SPI/UART), luot 2 phan con lai.
		; Vong 28/29 nap cam ung THC + Wi-Fi TRUOC Serial IO (do bo nap trung) -> may treo luc boot 21:59. Ap moi may Intel.
		For $luot = 1 To 2
		Local $ds = FileFindFirstFile($goc & "\*")
		If $ds = -1 Then Return
		While 1
			Local $ten = FileFindNextFile($ds)
			If @error Then ExitLoop
			If Not StringInStr(FileGetAttrib($goc & "\" & $ten), "D") Then ContinueLoop
			If Not StringRegExp($ten, $loc) Then ContinueLoop
			; 05/12: driver camera KHONG nap luc boot (nap camera IPU luc boot lam hong Wi-Fi 18:43 va nghi gay man xanh 20:53).
			; Camera chi nap khi tho bam Test camera (desktop\tmn-camera-nap.ps1), theo ma linh kien.
			If StringRegExp($ten, "(?i)camera|^cam-cambien") Then ContinueLoop
			Local $di = FileFindFirstFile($goc & "\" & $ten & "\*.inf")
			If $di = -1 Then ContinueLoop
			While 1
				Local $inf = FileFindNextFile($di)
				If @error Then ExitLoop
				Local $khoa = $ten & "\" & $inf
				If StringInStr($gDaNap, "|" & $khoa & "|") Then ContinueLoop
				If ($luot = 1) <> (StringRegExp($inf, "(?i)^iaLPSS") = 1) Then ContinueLoop
				; INF moi them chua co trong chi muc, hoac INF khong co ma nao: nap nhu cu
				If $coChiMuc And Not ($doi <> "" And StringRight($ten, StringLen($doi)) = $doi) Then
					If StringInStr($coMa, "|" & $khoa & "|") And Not StringInStr($khopDs, "|" & $khoa & "|") Then ContinueLoop
				EndIf
				$gDaNap &= $khoa & "|"
				; 07/12: goi lon (vd am thanh Intel SST doi 8-11 ~515-663MB) chi nap khi o RAM X: va RAM con du, tranh treo may 2GB / het cho X:
				Local $kt = KichCoInf($goc, $ten, $khoa)
				If $kt > 100 Then
					Local $trongX = DriveSpaceFree("X:\"), $mem = MemGetStats(), $trongRam = $mem[2] / 1024
					If $kt + 100 > $trongX Or $kt + 512 > $trongRam Then
						Ghi("bo qua " & $khoa & ": goi " & Round($kt) & " MB, X: trong " & Round($trongX) & " MB, RAM trong " & Round($trongRam) & " MB")
						ContinueLoop
					EndIf
				EndIf
				$moi += 1
				Ghi("bat dau drvload " & $khoa)
				Local $m = RunWait('"' & @SystemDir & '\drvload.exe" "' & $goc & "\" & $khoa & '"', @SystemDir, @SW_HIDE)
				Ghi("drvload " & $khoa & " ma " & $m)
			WEnd
			FileClose($di)
		WEnd
		FileClose($ds)
		Next
		Ghi("nap driver " & $loc & " vong " & $vong & ": " & $moi & " tep")
		If Not $coChiMuc Then ExitLoop
		; 05/12 21:50: thiet bi con do driver cha tao ra (vd pin/cam ung Surface sau SAM hub, thiet bi sau bo dieu khien) hien ra cham.
		; Vong khong co gi moi thi cho them va do lai ma ($choThem lan, moi lan 2 giay). Van chi nap INF khop ma thiet bi chua co driver.
		If $moi = 0 Then
			$rong += 1
			If $rong > $choThem Then ExitLoop
			Sleep(2000)
		Else
			$rong = 0
			If $vong >= 4 And $choThem = 0 Then ExitLoop
			Sleep(1500) ; cho thiet bi con (vd cam ung sau Serial IO) hien ra roi moi do ma vong sau
		EndIf
	Next
EndFunc

; tim thu muc app tren USB (doi toi da 60 giay)
Local $app = ""
For $lan = 1 To 30
	For $i = Asc("C") To Asc("Z")
		If FileExists(Chr($i) & ":\TMN-Boot\TestMayNhanh.ps1") Then
			$app = Chr($i) & ":\TMN-Boot"
			ExitLoop 2
		EndIf
		If FileExists(Chr($i) & ":\TMN-thu-re11\TestMayNhanh.ps1") Then
			$app = Chr($i) & ":\TMN-thu-re11"
			ExitLoop 2
		EndIf
	Next
	Sleep(2000)
Next
If $app = "" Then
	Ghi("khong thay TMN-Boot / TMN-thu-re11 tren USB")
	Exit
EndIf
DirCreate($app & "\logs")
$gLogUsb = $app & "\logs\nap-boot.txt"
Ghi("===== boot " & @MDAY & "/" & @MON & " =====")
Ghi("app = " & $app)
; 06/12 (C3 boot nhanh): ghi so giay tu luc Windows mini bat dau chay, de do tung doan khoi dong
Local $tk = DllCall("kernel32.dll", "uint64", "GetTickCount64")
If IsArray($tk) Then Ghi("da chay " & Round($tk[0] / 1000, 1) & " giay ke tu luc nap loi boot")
Local $ps = @SystemDir & "\WindowsPowerShell\v1.0\powershell.exe"
If Not FileExists($ps) Then
	Ghi("loi boot nay khong co PowerShell")
	Exit
EndIf
Local $thamso = '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\TestMayNhanh.ps1"'

; 01/12 (sep): man hinh chinh cua loi boot len la ve logo TMN + bang thong tin ngay; viec nap driver lam sau
For $i = 1 To 120
	If ProcessExists("explorer.exe") Or ProcessExists("WinXShell.exe") Then ExitLoop
	Sleep(500)
Next
Ghi("man hinh chinh da len")
Sleep(1500)
Run('"' & $ps & '" -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\desktop\tmn-bang-may.ps1"', $app, @SW_HIDE)
Ghi("mo bang thong tin: " & @error)
DirCreate(@DesktopCommonDir)
FileCreateShortcut($ps, @DesktopCommonDir & "\Test May Nhanh.lnk", $app, $thamso, "Test May Nhanh", $app & "\desktop\tmn.ico", "", 0, @SW_HIDE)
Ghi("tao bieu tuong: " & @error)
FileCreateShortcut($ps, @DesktopCommonDir & "\Cai Windows.lnk", $app, '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\desktop\tmn-cai-win.ps1"', "Cai Windows", @SystemDir & "\imageres.dll", "", 109, @SW_HIDE)
Ghi("tao bieu tuong cai Windows: " & @error)
; 05/12: Wi-Fi len man hinh som (Khoi dong lai/Tat may do tmn-bang-may.ps1 tao, khong tao trung o day)
FileCreateShortcut($ps, @DesktopCommonDir & "\Wi-Fi.lnk", $app, '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\desktop\tmn-wifi.ps1"', "Wi-Fi", @SystemDir & "\shell32.dll", "", 17, @SW_HIDE)
Ghi("tao bieu tuong Wi-Fi som: " & @error)
; 04/12 (sep chot 01/12): vao boot la app tu mo ngay. Nap driver o cung truoc de app thay o, con lai nap phia sau.
; 06/12: tu dong dong hop PhoenixPE Fastboot Detector (may dang ngu dong), khong doi o may
Run('"' & @AutoItExe & '" /AutoIt3ExecuteScript "' & $app & '\desktop\tmn-an-fastboot.au3"', $app, @SW_HIDE)
Ghi("an hop fastboot: " & @error)
NapDriver($app & "\drivers\pe10", "^vmd")
Run('"' & $ps & '" ' & $thamso, $app, @SW_HIDE)
Ghi("tu mo app: " & @error)
; camera (loi boot khong tu gan usbvideo)
Local $rc = RunWait(@SystemDir & "\drvload.exe " & @WindowsDir & "\INF\usbvideo.inf", @SystemDir, @SW_HIDE)
Ghi("drvload usbvideo ma " & $rc)

NapDriver($app & "\drivers\pe10", "^(?!vmd)", 1)
Run('"' & $ps & '" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\tools\bieu-tuong-boot.ps1" -Goc "' & $app & '\tools"', $app, @SW_HIDE)
Ghi("bieu tuong cong cu: " & @error)
; bat dich vu mang va ghi phieu chan doan vao <app>\logs\mang-pe.txt
Run('"' & @SystemDir & '\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\desktop\tmn-mang-pe.ps1"', $app, @SW_HIDE)
Ghi("mo kiem mang: " & @error)
Local $tk2 = DllCall("kernel32.dll", "uint64", "GetTickCount64")
If IsArray($tk2) Then Ghi("nap driver xong luc " & Round($tk2[0] / 1000, 1) & " giay")
BangLinhKien($app & "\logs\linh-kien.txt")
Ghi("ghi bang linh kien: nang cap = " & $gNangCap)
; 01/12: chi dua sang phan da dat tren may that o loi cu: nut Wi-Fi va tu noi Wi-Fi da nho
Func BieuTuong($ten, $dich, $thamso, $icon, $so, $hien)
	DirCreate(@ProgramsCommonDir & "\TMN")
	FileCreateShortcut($dich, @DesktopCommonDir & "\" & $ten & ".lnk", $app, $thamso, $ten, $icon, "", $so, $hien)
	FileCreateShortcut($dich, @ProgramsCommonDir & "\TMN\" & $ten & ".lnk", $app, $thamso, $ten, $icon, "", $so, $hien)
EndFunc
Local $an = '-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "' & $app & '\desktop\'
BieuTuong("Wi-Fi", $ps, $an & 'tmn-wifi.ps1"', @SystemDir & "\shell32.dll", 17, @SW_HIDE)
Ghi("tao bieu tuong Wi-Fi xong")
Run('"' & $ps & '" ' & $an & 'tmn-wifi.ps1" -TuNoi', $app, @SW_HIDE)
Ghi("tu noi Wi-Fi da nho: " & @error)
; 01/12 (sep): vao boot la app tu mo (phong to, tru thanh tac vu); tho bam nut thu nho tren thanh tieu de de ve man hinh. App tu quet nen bang thong tin tu day du.
FileCopy($log, $app & "\logs\moc-boot.txt", 9)
