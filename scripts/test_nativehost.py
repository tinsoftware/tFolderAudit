#!/usr/bin/env python3
"""tFolderAudit – kiểm thử chương trình nhận của extension trình duyệt "tKit tinsoftware" (Native Messaging, tfa_nativehost).

  python3 scripts/test_nativehost.py <tfacli> <thư mục tạm>

Trình duyệt chạy bản dòng lệnh với tham số chrome-extension://<id>/ – khung tin = 4 byte độ dài (little-endian) + JSON UTF-8.
"Bản giao diện" là script giả (ghi lại tham số được gọi) qua ManualPath của tKit Link (TKIT_APPS_INI) – không mở cửa sổ thật.
Kiểm tra: tkit.hello (pages, actions), tfa.open (URL file có %XX → đường dẫn, mở đúng "<thư mục>" --page …), lỗi not_found /
bad_params / unknown_method, tkit.open trang lạ, tkit.status, tfa.downloads (thư mục Tải về theo XDG)."""
import json, os, struct, subprocess, sys, time, urllib.parse

CLI, T = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2])
EXT = 'chrome-extension://nijjajgpikhdjfnophlofihfamkgcmfd/'
fails = 0


def check(name, cond, info=''):
    global fails
    print(('OK   ' if cond else 'LỖI ') + name + ('' if cond else '  ' + str(info)))
    if not cond:
        fails += 1


def enc(o):
    b = json.dumps(o, ensure_ascii=False).encode()
    return struct.pack('<I', len(b)) + b


def run(msgs, env):
    p = subprocess.run([CLI, EXT], input=b''.join(enc(m) for m in msgs), capture_output=True, timeout=60, env=env)
    out, d, i = {}, p.stdout, 0
    while i + 4 <= len(d):
        n = struct.unpack('<I', d[i:i + 4])[0]
        o = json.loads(d[i + 4:i + 4 + n].decode())
        out[o.get('id')] = o
        i += 4 + n
    check('khung tin đọc hết (không lẫn chữ khác trong stdout)', i == len(d), d[i:i + 80])
    return out


def wait_launch(f):
    for _ in range(50):
        if os.path.exists(f) and open(f, encoding='utf-8').read().count('\n') >= 3:
            return open(f, encoding='utf-8').read().splitlines()
        time.sleep(0.1)
    return []


home, cfg, fake = os.path.join(T, 'home'), os.path.join(T, 'cfg'), os.path.join(T, 'gui')
data = os.path.join(T, 'Dữ liệu', 'Kế toán 2026')
dl = os.path.join(home, 'Tải về')
for d in (home, cfg, fake, data, dl, os.path.join(home, '.config')):
    os.makedirs(d, exist_ok=True)
launched = os.path.join(T, 'launched.txt')
gui = os.path.join(fake, 'tFolderAudit')
with open(gui, 'w') as f:
    f.write('#!/bin/sh\nprintf "%%s\\n" "$@" > "%s"\n' % launched)
os.chmod(gui, 0o755)
apps = os.path.join(T, 'apps.ini')
with open(apps, 'w', encoding='utf-8') as f:
    f.write('[tFolderAudit]\nManualPath=%s\n' % gui)
with open(os.path.join(home, '.config', 'user-dirs.dirs'), 'w', encoding='utf-8') as f:
    f.write('# xdg\nXDG_DOWNLOAD_DIR="$HOME/Tải về"\n')
env = dict(os.environ, HOME=home, TFA_CONFIG=cfg, TKIT_APPS_INI=apps, XDG_CONFIG_HOME='', TFA_LANG='vi')
env.pop('XDG_DOWNLOAD_DIR', None)

url = 'file://' + urllib.parse.quote(data)
r = run([{'id': 1, 'method': 'tkit.hello', 'lang': 'vi'},
         {'id': 2, 'method': 'tfa.open', 'params': {'value': url, 'page': 'perm'}, 'lang': 'vi'}], env)
h = r.get(1, {}).get('result', {})
check('tkit.hello: key tfa, protocol 1', h.get('key') == 'tfa' and h.get('protocol') == 1, h)
acts = {a['id']: a for a in h.get('actions', [])}
check('tkit.hello: hành động tfa.open (selection,link,page · match path · action)',
      'tfa.open' in acts and acts['tfa.open']['contexts'] == ['selection', 'link', 'page'] and acts['tfa.open']['match'] == 'path'
      and acts['tfa.open']['kind'] == 'action', acts)
check('tkit.hello: hành động tfa.downloads (popup)', 'tfa.downloads' in acts and acts['tfa.downloads']['contexts'] == ['popup'], acts)
check('tkit.hello: trang mở thẳng (access, migrate…)', {'access', 'migrate', 'permfix'} <= {p['id'] for p in h.get('pages', [])}, h)
check('tkit.hello: pro / update / page', 'pro' in h and 'update' in h and h.get('page', '').startswith('https://tinsoftware.net/'), h)
res = r.get(2, {}).get('result', {})
check('tfa.open: kết quả "Đã mở trong tFolderAudit"', res.get('summary') == 'Đã mở trong tFolderAudit' and res.get('level') == 'ok', r.get(2))
a = wait_launch(launched)
check('tfa.open: mở bản giao diện "<thư mục>" --page perm (URL file đã giải mã %XX)', a == [data, '--page', 'perm'], a)

os.remove(launched)
r = run([{'id': 3, 'method': 'tfa.open', 'params': {'value': os.path.join(T, 'khong-co')}},
         {'id': 4, 'method': 'tfa.open', 'params': {'value': 'https://example.com/a'}},
         {'id': 5, 'method': 'tfa.open', 'params': {'value': data, 'page': 'khong-co'}},
         {'id': 6, 'method': 'tkit.open', 'params': {'page': 'tree'}},
         {'id': 7, 'method': 'khong.co'},
         {'id': 8, 'method': 'tkit.status'},
         {'id': 9, 'method': 'tfa.downloads', 'lang': 'en'}], env)
err = lambda k: r.get(k, {}).get('error', {}).get('code')
check('tfa.open: thư mục không có → not_found', err(3) == 'not_found', r.get(3))
check('tfa.open: URL web → bad_params', err(4) == 'bad_params', r.get(4))
check('tfa.open: trang lạ → bad_params', err(5) == 'bad_params', r.get(5))
check('tkit.open: trang phải quét trước (tree) → bad_params', err(6) == 'bad_params', r.get(6))
check('lệnh lạ → unknown_method', err(7) == 'unknown_method', r.get(7))
check('tkit.status: có lines', isinstance(r.get(8, {}).get('result', {}).get('lines'), list), r.get(8))
check('tfa.downloads (en): "Opened in tFolderAudit"', r.get(9, {}).get('result', {}).get('summary') == 'Opened in tFolderAudit', r.get(9))
a = wait_launch(launched)
check('tfa.downloads: thư mục Tải về theo XDG_DOWNLOAD_DIR, --page files', a == [dl, '--page', 'files'], a)

# tin sai kiểu (tkit_browser): không làm sập chương trình nhận, lệnh sau vẫn được trả lời
r = run([{'id': 10, 'method': 'tkit.status', 'params': 'x', 'lang': 5},
         {'id': 11, 'method': {'a': 1}, 'params': [1]},
         {'id': 12, 'method': 'tkit.status', 'params': None}], env)
check('params là chuỗi / lang là số → vẫn trả lời', isinstance(r.get(10, {}).get('result', {}).get('lines'), list), r.get(10))
check('method không phải chuỗi → unknown_method', err(11) == 'unknown_method', r.get(11))
check('params null → vẫn trả lời', isinstance(r.get(12, {}).get('result', {}).get('lines'), list), r.get(12))

print('== TẤT CẢ ĐẠT' if fails == 0 else '== CÓ %d LỖI' % fails)
sys.exit(1 if fails else 0)
