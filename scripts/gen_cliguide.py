#!/usr/bin/env python3
"""tFolderAudit – dựng các trang hướng dẫn nhúng vào app (app chọn bản theo ngôn ngữ giao diện):
  - src/tfa_cliguide.inc : hướng dẫn dòng lệnh – docs/huong-dan-dong-lenh.md (VI), docs/cli-guide.md (EN)
                           (--guide, ⓘ › Hướng dẫn dòng lệnh)
  - src/tfa_userguide.inc: hướng dẫn sử dụng giao diện – docs/huong-dan-su-dung.md (VI), docs/user-guide.md (EN)
                           (F1, ⓘ › Hướng dẫn sử dụng, --user-guide). Ảnh "![chú thích](tên)" → {IMG}tên.png – app thay {IMG}
                           bằng thư mục ảnh guide/<vi|en>/ của gói portable, không có ảnh thì bỏ khung ảnh.
  Tiêu đề "## Tên {#id}" → neo #id (F1 mở đúng mục của thẻ đang xem).
  Mỗi file có thêm hằng *_DOC_VI/EN (bản khối, convert_doc) cho cửa sổ hướng dẫn trong app (src/tfa_guideform.pas).
Chạy lại mỗi khi sửa tài liệu:  python3 scripts/gen_cliguide.py
"""
import html, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
D = lambda f: os.path.join(ROOT, 'docs', f)
JOBS = [
    ('tfa_cliguide.inc', 'CLI_GUIDE_HTML_', {'VI': D('huong-dan-dong-lenh.md'), 'EN': D('cli-guide.md')},
     {'vi': 'Hướng dẫn dòng lệnh · tinsoftware.net', 'en': 'Command-line guide · tinsoftware.net'}),
    ('tfa_userguide.inc', 'USER_GUIDE_HTML_', {'VI': D('huong-dan-su-dung.md'), 'EN': D('user-guide.md')},
     {'vi': 'Hướng dẫn sử dụng · tinsoftware.net', 'en': 'User guide · tinsoftware.net'}),
]

CSS = """
:root{--navy:#0F172A;--ink:#1E293B;--muted:#64748B;--line:#E2E8F0;--soft:#F8FAFC;--blue:#2563EB;--gold:#D99A00}
*{box-sizing:border-box}
body{margin:0;font-family:'Exo 2','Segoe UI',Arial,sans-serif;color:var(--ink);background:#fff;line-height:1.55;font-size:15px}
header{background:var(--navy);color:#fff;padding:18px 28px}
header b{font-family:'Chakra Petch','Segoe UI',sans-serif;font-size:22px}
header b span{color:var(--gold)} header b em{font-style:normal;color:#60A5FA}
header div{color:#94A3B8;font-size:13px}
nav{position:sticky;top:0;background:var(--soft);border-bottom:1px solid var(--line);padding:8px 28px;font-size:13px}
nav a{color:var(--blue);text-decoration:none;margin-right:10px;white-space:nowrap;display:inline-block;line-height:1.9}
main{max-width:1100px;margin:0 auto;padding:8px 28px 40px}
h1{font-family:'Chakra Petch','Segoe UI',sans-serif;font-size:26px;margin:22px 0 6px}
h2{scroll-margin-top:96px;font-family:'Chakra Petch','Segoe UI',sans-serif;font-size:20px;margin:30px 0 8px;padding-top:6px;border-top:2px solid var(--line)}
h3{font-size:16px;margin:20px 0 6px}
code{font-family:Consolas,'Cascadia Mono',monospace;font-size:13px;background:#F1F5F9;padding:1px 4px;border-radius:3px}
code.s{white-space:nowrap}
pre{background:var(--navy);color:#E2E8F0;padding:12px 14px;border-radius:6px;overflow:auto;font-size:13px;line-height:1.45}
pre code{background:none;padding:0;color:inherit;white-space:pre}
table{border-collapse:collapse;width:100%;margin:8px 0 14px;font-size:14px}
th,td{border:1px solid var(--line);padding:6px 8px;text-align:left;vertical-align:top}
th{background:var(--soft)}
ul{padding-left:22px} li{margin:3px 0}
footer{color:var(--muted);font-size:12px;text-align:center;padding:20px}
figure{margin:10px 0 16px}figure img{max-width:100%;border:1px solid var(--line);border-radius:6px;box-shadow:0 2px 8px rgba(15,23,42,.08)}
figcaption{color:var(--muted);font-size:13px;margin-top:4px}
ol{padding-left:22px}
"""


def inline(s):
    out, parts = '', re.split(r'(`[^`]*`)', s)
    for p in parts:
        if p.startswith('`') and p.endswith('`') and len(p) >= 2:
            # mã ngắn không ngắt dòng (tránh tách "--" của tham số); mã dài được ngắt để không tràn
            out += ('<code class="s">' if len(p) <= 42 else '<code>') + html.escape(p[1:-1]) + '</code>'
        else:
            t = html.escape(p)
            t = re.sub(r'\*\*(.+?)\*\*', r'<b>\1</b>', t)
            t = re.sub(r'\*(.+?)\*', r'<i>\1</i>', t)
            out += t
    return out


def slug(s):
    return 'm' + re.sub(r'[^0-9]', '', s.split('.')[0]) if re.match(r'\d+\.', s) else ''


def head_id(t):
    m = re.search(r'\s*\{#([\w-]+)\}\s*$', t)
    return (t[:m.start()], m.group(1)) if m else (t, '')


def convert(md, lang='vi', sub=''):
    lines = md.split('\n')
    body, nav, i = [], [], 0
    para, items, ordered = [], [], False

    def flush():
        nonlocal para, items
        if para:
            body.append('<p>' + inline(' '.join(para)) + '</p>')
            para = []
        if items:
            tag = 'ol' if ordered else 'ul'
            body.append('<%s>' % tag + ''.join('<li>' + inline(x) + '</li>' for x in items) + '</%s>' % tag)
            items = []

    title = 'tFolderAudit'
    while i < len(lines):
        l = lines[i]
        if l.startswith('```'):
            flush()
            i += 1
            code = []
            while i < len(lines) and not lines[i].startswith('```'):
                code.append(lines[i])
                i += 1
            body.append('<pre><code>' + html.escape('\n'.join(code)) + '</code></pre>')
        elif l.startswith('|'):
            flush()
            rows = []
            while i < len(lines) and lines[i].startswith('|'):
                cells = [c.strip() for c in re.split(r'(?<!\\)\|', lines[i].strip())[1:-1]]
                rows.append([c.replace('\\|', '|') for c in cells])
                i += 1
            i -= 1
            t = '<table><tr>' + ''.join('<th>' + inline(c) + '</th>' for c in rows[0]) + '</tr>'
            for r in rows[2:]:
                t += '<tr>' + ''.join('<td>' + inline(c) + '</td>' for c in r) + '</tr>'
            body.append(t + '</table>')
        elif re.match(r'!\[[^\]]*\]\([\w-]+\)\s*$', l):
            flush()
            cap, name = re.match(r'!\[([^\]]*)\]\(([\w-]+)\)', l).groups()
            body.append('<figure><img src="{IMG}%s.png" alt="%s" onerror="this.parentNode.remove()"><figcaption>%s</figcaption></figure>'
                        % (name, html.escape(cap), inline(cap)))
        elif l.startswith('### '):
            flush()
            t, a = head_id(l[4:])
            body.append(('<h3 id="%s">' % a if a else '<h3>') + inline(t) + '</h3>')
        elif l.startswith('## '):
            flush()
            t, a = head_id(l[3:])
            a = a or slug(t)
            body.append('<h2 id="%s">%s</h2>' % (a, inline(t)))
            if a:
                nav.append('<a href="#%s">%s</a>' % (a, html.escape(t)))
        elif l.startswith('# '):
            flush()
            title = l[2:]
            body.append('<h1>' + inline(title) + '</h1>')
        elif l.startswith('- ') or re.match(r'\d+\. ', l):
            o = not l.startswith('- ')
            if para or (items and o != ordered):
                flush()
            ordered = o
            items.append(l[2:] if not o else re.sub(r'^\d+\. ', '', l))
        elif l.startswith('  ') and items:
            items[-1] += ' ' + l.strip()
        elif l.strip() == '':
            flush()
        else:
            if items:
                flush()
            para.append(l.strip())
        i += 1
    flush()
    return ('<!DOCTYPE html><html lang="' + lang + '"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>' + html.escape(title) + '</title><style>' + CSS + '</style></head><body>'
            '<header><b><span>t</span><em>FolderAudit</em></b><div>' + sub + '</div></header>'
            '<nav>' + ' '.join(nav) + '</nav><main>' + '\n'.join(body) + '</main>'
            '<footer>tFolderAudit · tinsoftware.net</footer></body></html>')


def convert_doc(md):
    """bản khối cho cửa sổ hướng dẫn trong app (tfa_guideform): mỗi dòng một khối, các trường cách nhau bằng TAB.
    H1 chữ · H2 neo chữ · H3 neo chữ · P chữ · LI chữ · OL số chữ · C dòng mã … /C · IMG tên chú thích · TR ô ô … (dòng TR
    đầu = tiêu đề bảng, /T kết thúc bảng). Chữ giữ **đậm**, *nghiêng*, `mã`."""
    lines, out, i = md.split('\n'), [], 0
    para, items, ordered = [], [], False
    T = lambda x: x.replace('\t', '    ')

    def flush():
        nonlocal para, items
        if para:
            out.append('P\t' + T(' '.join(para)))
            para = []
        for n, x in enumerate(items):
            out.append(('OL\t%d.\t' % (n + 1) if ordered else 'LI\t') + T(x))
        items = []

    while i < len(lines):
        l = lines[i]
        if l.startswith('```'):
            flush()
            i += 1
            while i < len(lines) and not lines[i].startswith('```'):
                out.append('C\t' + T(lines[i]))
                i += 1
            out.append('/C')
        elif l.startswith('|'):
            flush()
            n = 0
            while i < len(lines) and lines[i].startswith('|'):
                cells = [c.strip().replace('\\|', '|') for c in re.split(r'(?<!\\)\|', lines[i].strip())[1:-1]]
                if n != 1:
                    out.append('TR\t' + '\t'.join(T(c) for c in cells))
                n += 1
                i += 1
            i -= 1
            out.append('/T')
        elif re.match(r'!\[[^\]]*\]\([\w-]+\)\s*$', l):
            flush()
            cap, name = re.match(r'!\[([^\]]*)\]\(([\w-]+)\)', l).groups()
            out.append('IMG\t%s\t%s' % (name, T(cap)))
        elif l.startswith('### '):
            flush()
            t, a = head_id(l[4:])
            out.append('H3\t%s\t%s' % (a, T(t)))
        elif l.startswith('## '):
            flush()
            t, a = head_id(l[3:])
            out.append('H2\t%s\t%s' % (a or slug(t), T(t)))
        elif l.startswith('# '):
            flush()
            out.append('H1\t' + T(l[2:]))
        elif l.startswith('- ') or re.match(r'\d+\. ', l):
            o = not l.startswith('- ')
            if para or (items and o != ordered):
                flush()
            ordered = o
            items.append(l[2:] if not o else re.sub(r'^\d+\. ', '', l))
        elif l.startswith('  ') and items:
            items[-1] += ' ' + l.strip()
        elif l.strip() == '':
            flush()
        else:
            if items:
                flush()
            para.append(l.strip())
        i += 1
    flush()
    return '\n'.join(out)


def pascal_const(name, s, head=''):
    # chuỗi Pascal: chia đoạn ≤ 200 byte, dấu ' nhân đôi; ký tự xuống dòng = #10
    b = s.encode('utf-8')
    out, chunk = [], b''
    for line in s.split('\n'):
        lb = line.encode('utf-8')
        while len(lb) > 200:
            cut = 200
            while cut > 0 and (lb[cut] & 0xC0) == 0x80:
                cut -= 1
            out.append(lb[:cut])
            lb = lb[cut:]
        out.append(lb + b'\n')
    parts = []
    for p in out:
        t = p.decode('utf-8')
        nl = t.endswith('\n')
        t = t.rstrip('\n').replace("'", "''")
        parts.append("'" + t + "'" + (' + #10' if nl else ''))
    return (('{ sinh tự động bởi scripts/gen_cliguide.py từ %s – không sửa tay }\n' % head
             if head else '') + 'const\n  %s: string =\n    ' % name + ' +\n    '.join(parts) + ';\n')


for inc, const, src, subs in JOBS:
    out = []
    for k, f in src.items():
        page = convert(open(f, encoding='utf-8').read(), k.lower(), subs[k.lower()])
        head = '' if out else ' + '.join('docs/' + os.path.basename(x) for x in src.values())
        out.append(pascal_const(const + k, page, head))
        out.append(pascal_const(const.replace('_HTML_', '_DOC_') + k, convert_doc(open(f, encoding='utf-8').read())))
        print(inc, k, len(page.encode('utf-8')), 'byte')
    open(os.path.join(ROOT, 'src', inc), 'w', encoding='utf-8').write('\n'.join(out))
