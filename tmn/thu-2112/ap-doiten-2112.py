# ap-doiten-2112.py - dung ban de ten TMN-Boot cho ban khach tu tep DANG CO tren USB (ban USB viet 21/12). Chi doc nguon, ghi vao thu muc ra.
# dung: python -I ap-doiten-2112.py <au3> <si-run.ps1> <TmnSafeInstall.ps1> <thu muc ra>
import hashlib, sys, os
A = chr(38); N = b'\r\n'; out = sys.argv[4]
def doc(p):
    s = open(p, 'rb').read(); print('NGUON', os.path.basename(p), hashlib.sha256(s).hexdigest()[:8], len(s)); return s
def thay(s, o, n):
    assert s.count(o) == 1, 'moc khong khop dung 1 lan: ' + o.decode('latin1'); return s.replace(o, n)
def ghi(rel, s):
    p = os.path.join(out, *rel.split('/')); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(s)
    print('OK', rel, hashlib.sha256(s).hexdigest()[:8], len(s))
s = doc(sys.argv[1])
o = ('\t\tIf FileExists(Chr($i) ' + A + ' ":\\TMN-thu-re11\\TestMayNhanh.ps1") Then').encode()
n = ('\t\tIf FileExists(Chr($i) ' + A + ' ":\\TMN-Boot\\TestMayNhanh.ps1") Then').encode() + N + ('\t\t\t$app = Chr($i) ' + A + ' ":\\TMN-Boot"').encode() + N + b'\t\t\tExitLoop 2' + N + b'\t\tEndIf' + N
s = thay(s, o, n + o); s = thay(s, b'Ghi("khong thay TMN-thu-re11 tren USB")', b'Ghi("khong thay TMN-Boot / TMN-thu-re11 tren USB")')
ghi('de-len/boot/PhoenixPE-UserConfig.au3', s)
s = doc(sys.argv[2]); o = b"Join-Path $_.Root 'TMN-thu-re11'"
ghi('de-len/app/tools/si-run.ps1', thay(s, o, b"Join-Path $_.Root 'TMN-Boot'; " + o))
s = doc(sys.argv[3]); o = b"$c += (Join-Path $u 'TMN-thu-re11')"
ghi('de-len/app/tools/TmnSafeInstall.ps1', thay(s, o, b"$c += (Join-Path $u 'TMN-Boot'); " + o))
print('XONG')
