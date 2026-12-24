# ap-doiten-2412.py - ban khach TMN-Boot: 6 tep con ghi cung ten thu muc 'TMN-thu-re11' (moi tep 1-3 cho, doi het) doi thanh 'TMN-Boot'.
# Ban USB viet 24/12. Chi doc nguon, ghi vao <thu muc ra>/de-len/app/... ; chay SAU ap-doiten-2112.py (cung thu muc ra).
# dung: python -I ap-doiten-2412.py <thu muc app tren USB, vd G:\TMN-thu-re11> <thu muc ra>
import hashlib, sys, os
app = sys.argv[1]; out = sys.argv[2]
TEP = ['desktop/after-install.ps1', 'lib/cuuho/tmnboot.ps1', 'lib/cai-driver-wu.ps1', 'lib/cai-lai-win.ps1', 'tools/bieu-tuong-boot.ps1', 'tools/TmnTools.ps1']
O = b'TMN-thu-re11'; M = b'TMN-Boot'
kq = []
for rel in TEP:
    s = open(os.path.join(app, *rel.split('/')), 'rb').read()
    print('NGUON', rel, hashlib.sha256(s).hexdigest()[:8], len(s))
    assert 1 <= s.count(O) <= 3, 'so cho TMN-thu-re11 la: ' + rel + ' (' + str(s.count(O)) + ')'
    print('  doi', s.count(O), 'cho')
    kq.append((rel, s.replace(O, M)))
for rel, s in kq:
    p = os.path.join(out, 'de-len', 'app', *rel.split('/')); os.makedirs(os.path.dirname(p), exist_ok=True); open(p, 'wb').write(s)
    print('OK', rel, hashlib.sha256(s).hexdigest()[:8], len(s))
print('XONG')
