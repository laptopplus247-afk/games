#!/usr/bin/env python3
# Tao tmn/app/manifest.json cho capnhat\updater.ps1 (ban USB). Chay lai moi lan doi tep trong tmn/app hoac tep ngoai.
import hashlib, json, os, time, datetime
here = os.path.dirname(os.path.abspath(__file__)); app = os.path.join(here, 'app')
BASE = 'https://laptopplus247-afk.github.io/games/tmn/'
ngoai = {  # duong dan tren USB -> tep trong tmn/
  'tools/kho-phan-mem.ps1': 'kho-phan-mem.ps1',
  'tools/kho-tich-hop.ps1': 'kho-tich-hop.ps1',
  # 'phan-mem/kho.json': 'kho.json',  # 06/12: bo, USB 1 khong co tep nay, khong day 7,9MB khi chua can
}
def sha(p): return hashlib.sha256(open(p, 'rb').read()).hexdigest()
files = []
for d, _, fs in os.walk(app):
    for f in fs:
        full = os.path.join(d, f); rel = os.path.relpath(full, app).replace(os.sep, '/')
        if rel == 'manifest.json': continue
        files.append({'p': rel, 'sha': sha(full), 'size': os.path.getsize(full)})
for p, src in ngoai.items():
    full = os.path.join(here, src)
    files.append({'p': p, 'sha': sha(full), 'size': os.path.getsize(full), 'u': BASE + src})
files.sort(key=lambda x: x['p'])
vn = datetime.datetime.utcnow() + datetime.timedelta(hours=7)
m = {'build': vn.strftime('c%m%d-%H%M'), 'seq': int(vn.strftime('%Y%m%d%H%M')), 'files': files}
json.dump(m, open(os.path.join(app, 'manifest.json'), 'w'), ensure_ascii=False, indent=1)
print(m['build'], m['seq'], len(files))
