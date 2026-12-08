#!/usr/bin/env python3
"""tFolderAudit – công cụ cấp mã kích hoạt Pro (chỉ chạy ở máy tinsoftware, KHÔNG phát hành kèm app).

Khoá bí mật Ed25519 KHÔNG nằm trong repo: đặt biến môi trường TFA_LICENSE_PRIVATE_KEY (64 ký tự hex)
hoặc --key-file <file chứa dòng TFA_LICENSE_PRIVATE_KEY=…>.

  # cấp mã offline (mã dài TFA1-…, ghi kèm file .lic để gửi khách)
  python3 scripts/license/tfa_license.py issue --org "Công ty ABC" --seats 5 --plan perpetual -o abc.lic
  python3 scripts/license/tfa_license.py issue --org "Công ty ABC" --seats 5 --plan annual --exp 2027-12-31
  # kiểm tra / đọc một mã
  python3 scripts/license/tfa_license.py verify abc.lic
  # tạo mã ngắn ngẫu nhiên (kích hoạt online – nhập ở Quản trị tBox › Bản quyền tFolderAudit)
  python3 scripts/license/tfa_license.py shortkey
  # tạo cặp khoá mới (đổi khoá: thêm khoá công khai mới vào PUB_KEYS trong src/tfa_license.pas)
  python3 scripts/license/tfa_license.py genkey

Gói vĩnh viễn: mặc định được cập nhật 1 năm (--upd), hết hạn cập nhật vẫn dùng mãi các bản phát hành trước đó.
Gói theo năm : mặc định hết hạn sau 1 năm (--exp), hết hạn thì tính năng PRO khoá lại.
"""
import argparse, base64, datetime, json, os, re, secrets, sys

from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey, Ed25519PublicKey
from cryptography.hazmat.primitives import serialization as ser
from cryptography.exceptions import InvalidSignature

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def pub_keys():
    src = open(os.path.join(ROOT, 'src', 'tfa_license.pas'), encoding='utf-8').read()
    m = re.search(r'PUB_KEYS:[^=]*=\s*\((.*?)\);', src, re.S)
    return re.findall(r"'([0-9a-f]{64})'", m.group(1))


def b64u(b):
    return base64.urlsafe_b64encode(b).rstrip(b'=').decode()


def unb64u(s):
    return base64.urlsafe_b64decode(s + '=' * (-len(s) % 4))


def private_key(args):
    h = os.environ.get('TFA_LICENSE_PRIVATE_KEY', '')
    if args.key_file:
        for line in open(args.key_file, encoding='utf-8'):
            m = re.search(r'TFA_LICENSE_PRIVATE_KEY=([0-9a-fA-F]{64})', line)
            if m:
                h = m.group(1)
    if not re.fullmatch(r'[0-9a-fA-F]{64}', h or ''):
        sys.exit('Thiếu khoá bí mật: đặt TFA_LICENSE_PRIVATE_KEY (64 hex) hoặc --key-file')
    return Ed25519PrivateKey.from_private_bytes(bytes.fromhex(h))


def short_key():
    a = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ'   # bỏ 0 O 1 I cho dễ đọc
    return 'TFA-' + '-'.join(''.join(secrets.choice(a) for _ in range(4)) for _ in range(4))


def sign(k, payload):
    raw = json.dumps(payload, ensure_ascii=False, separators=(',', ':')).encode('utf-8')
    return 'TFA1-' + b64u(raw) + '.' + b64u(k.sign(raw))


def decode(code):
    code = re.sub(r'\s+', '', code)
    if os.path.isfile(code):
        code = re.sub(r'\s+', '', open(code, encoding='utf-8').read())
    if not code.startswith('TFA1-') or '.' not in code:
        raise ValueError('không phải mã TFA1-')
    p, s = code[5:].split('.', 1)
    raw, sig = unb64u(p), unb64u(s)
    for h in pub_keys():
        try:
            Ed25519PublicKey.from_public_bytes(bytes.fromhex(h)).verify(sig, raw)
            return json.loads(raw.decode('utf-8'))
        except InvalidSignature:
            pass
    raise ValueError('chữ ký không khớp khoá công khai nào trong app')


def add_year(d, n=1):
    try:
        return d.replace(year=d.year + n)
    except ValueError:
        return d.replace(year=d.year + n, day=28)


def cmd_issue(a):
    k = private_key(a)
    today = datetime.date.today()
    iss = datetime.date.fromisoformat(a.iss) if a.iss else today
    p = {'app': 'tfa', 'v': 1, 'id': a.id or ('L-' + iss.strftime('%y%m%d') + '-' + secrets.token_hex(3).upper()),
         'org': a.org, 'seats': a.seats, 'plan': a.plan, 'iss': iss.isoformat()}
    if a.plan == 'annual':
        exp = datetime.date.fromisoformat(a.exp) if a.exp else add_year(iss)
        p['exp'] = exp.isoformat()
        p['upd'] = (datetime.date.fromisoformat(a.upd) if a.upd else exp).isoformat()
    else:
        if a.exp:
            p['exp'] = a.exp
        p['upd'] = a.upd or add_year(iss).isoformat()
        if a.upd == 'none':
            del p['upd']
    if a.key:
        p['key'] = a.key
    if a.mid:
        p['mid'] = a.mid.upper()
    code = sign(k, p)
    print(code)
    if a.out:
        open(a.out, 'w', encoding='utf-8').write(code + '\n')
        print('ghi', a.out, file=sys.stderr)
    print(json.dumps(p, ensure_ascii=False, indent=1), file=sys.stderr)


def cmd_verify(a):
    try:
        print(json.dumps(decode(a.code), ensure_ascii=False, indent=1))
    except Exception as e:
        sys.exit('KHÔNG HỢP LỆ: %s' % e)


def cmd_genkey(a):
    k = Ed25519PrivateKey.generate()
    raw = k.private_bytes(ser.Encoding.Raw, ser.PrivateFormat.Raw, ser.NoEncryption())
    pk8 = k.private_bytes(ser.Encoding.DER, ser.PrivateFormat.PKCS8, ser.NoEncryption())
    pub = k.public_key().public_bytes(ser.Encoding.Raw, ser.PublicFormat.Raw)
    print('TFA_LICENSE_PRIVATE_KEY=' + raw.hex())
    print('Worker secret TFA_LICENSE_KEY (PKCS8 base64): ' + base64.b64encode(pk8).decode())
    print('Khoá công khai (thêm vào PUB_KEYS – src/tfa_license.pas): ' + pub.hex())


def main():
    ap = argparse.ArgumentParser(description='tFolderAudit – cấp mã kích hoạt Pro')
    sp = ap.add_subparsers(dest='cmd', required=True)
    i = sp.add_parser('issue', help='cấp mã dài (offline)')
    i.add_argument('--org', required=True, help='tên tổ chức (hiện trong app)')
    i.add_argument('--seats', type=int, default=1, help='số máy')
    i.add_argument('--plan', choices=['perpetual', 'annual'], default='perpetual')
    i.add_argument('--exp', help='hết hạn (YYYY-MM-DD) – gói theo năm, mặc định +1 năm')
    i.add_argument('--upd', help='cập nhật tới (YYYY-MM-DD | none) – gói vĩnh viễn, mặc định +1 năm')
    i.add_argument('--iss', help='ngày cấp (mặc định hôm nay)')
    i.add_argument('--id', help='số mã (mặc định tự sinh)')
    i.add_argument('--key', help='mã ngắn TFA-… đi kèm (để app kích hoạt online gắn máy sau này)')
    i.add_argument('--mid', help='gắn mã máy (XXXX-XXXX-XXXX-XXXX) – thường để trống')
    i.add_argument('-o', '--out', help='ghi file .lic')
    i.add_argument('--key-file')
    v = sp.add_parser('verify', help='đọc & kiểm tra mã / file .lic')
    v.add_argument('code')
    sp.add_parser('shortkey', help='tạo mã ngắn ngẫu nhiên')
    sp.add_parser('genkey', help='tạo cặp khoá mới')
    a = ap.parse_args()
    if a.cmd == 'issue':
        cmd_issue(a)
    elif a.cmd == 'verify':
        cmd_verify(a)
    elif a.cmd == 'shortkey':
        print(short_key())
    else:
        cmd_genkey(a)


if __name__ == '__main__':
    main()
