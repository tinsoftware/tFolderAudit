#!/usr/bin/env python3
"""tFolderAudit – dựng hướng dẫn dòng lệnh từ docs/huong-dan-dong-lenh.md (tiếng Việt) và docs/cli-guide.md (tiếng Anh):
  - src/tfa_cliguide.inc : hai trang HTML nhúng vào app (--guide, menu ⓘ › Hướng dẫn dòng lệnh) – app chọn theo ngôn ngữ
Chạy lại mỗi khi sửa tài liệu:  python3 scripts/gen_cliguide.py
"""
import html, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = {'VI': os.path.join(ROOT, 'docs', 'huong-dan-dong-lenh.md'), 'EN': os.path.join(ROOT, 'docs', 'cli-guide.md')}
INC = os.path.join(ROOT, 'src', 'tfa_cliguide.inc')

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


def convert(md, lang='vi'):
    lines = md.split('\n')
    body, nav, i = [], [], 0
    para, items = [], []

    def flush():
        nonlocal para, items
        if para:
            body.append('<p>' + inline(' '.join(para)) + '</p>')
            para = []
        if items:
            body.append('<ul>' + ''.join('<li>' + inline(x) + '</li>' for x in items) + '</ul>')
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
        elif l.startswith('### '):
            flush()
            body.append('<h3>' + inline(l[4:]) + '</h3>')
        elif l.startswith('## '):
            flush()
            t = l[3:]
            a = slug(t)
            body.append('<h2 id="%s">%s</h2>' % (a, inline(t)))
            if a:
                nav.append('<a href="#%s">%s</a>' % (a, html.escape(t)))
        elif l.startswith('# '):
            flush()
            title = l[2:]
            body.append('<h1>' + inline(title) + '</h1>')
        elif l.startswith('- '):
            if para:
                flush()
            items.append(l[2:])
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
    sub = 'Command-line guide · tinsoftware.net' if lang == 'en' else 'Hướng dẫn dòng lệnh · tinsoftware.net'
    return ('<!DOCTYPE html><html lang="' + lang + '"><head><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            '<title>' + html.escape(title) + '</title><style>' + CSS + '</style></head><body>'
            '<header><b><span>t</span><em>FolderAudit</em></b><div>' + sub + '</div></header>'
            '<nav>' + ' '.join(nav) + '</nav><main>' + '\n'.join(body) + '</main>'
            '<footer>tFolderAudit · tinsoftware.net</footer></body></html>')


def pascal_const(name, s, head=True):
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
    return (('{ sinh tự động bởi scripts/gen_cliguide.py từ docs/huong-dan-dong-lenh.md + docs/cli-guide.md – không sửa tay }\n'
             if head else '') + 'const\n  %s: string =\n    ' % name + ' +\n    '.join(parts) + ';\n')


out = []
for k, f in SRC.items():
    page = convert(open(f, encoding='utf-8').read(), k.lower())
    out.append(pascal_const('CLI_GUIDE_HTML_' + k, page, not out))
    print(k, len(page.encode('utf-8')), 'byte')
open(INC, 'w', encoding='utf-8').write('\n'.join(out))
print('ghi', INC)
