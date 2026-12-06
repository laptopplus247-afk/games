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
# 06/12: so dong goi + ban Google Drive
reg = json.load(open(os.path.join(here, 'da-phat-hanh.json'), encoding='utf-8'))
drv = json.load(open(os.path.join(here, 'drive-ids.json'), encoding='utf-8'))
for x in drv.get('chi_drive', []):  # {"p","sha","size","d"} tep lon chi co tren Drive
    files.append({'p': x['p'], 'sha': x['sha'], 'size': x['size'], 'd': x['d'], 'chi_drive': True})
for f in files:
    s8 = f['sha'][:8]; old = reg.setdefault(f['p'], [])
    f['old'] = [h for h in old if h != s8]
    if s8 not in old: old.append(s8)
    k = f['p'] + '|' + s8
    if k in drv and 'd' not in f: f['d'] = drv[k]
json.dump(reg, open(os.path.join(here, 'da-phat-hanh.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
files.sort(key=lambda x: x['p'])
vn = datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None) + datetime.timedelta(hours=7)
m = {'build': vn.strftime('c%m%d-%H%M'), 'seq': int(vn.strftime('%Y%m%d%H%M')), 'files': files}
json.dump(m, open(os.path.join(app, 'manifest.json'), 'w'), ensure_ascii=False, indent=1)
print(m['build'], m['seq'], len(files))
