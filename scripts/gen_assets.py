#!/usr/bin/env python3
"""tFolderAudit – sinh tài nguyên nhúng vào exe.
- Biểu tượng Lucide (gói npm lucide-static) → PNG nhiều cỡ, nhiều màu.
- Logo tfa-logo.svg → PNG 64/256 và tfa.ico (16…256) cho exe.
- Danh sách tài nguyên cho lazres → assets/tfa_assets.res
Cách chạy: scripts/build-assets.sh (tự tải lucide-static, cần python3 + cairosvg + pillow)."""
import os, re, sys, io
import cairosvg
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
ASSETS = os.path.join(ROOT, 'assets')
OUT = os.path.join(ASSETS, 'gen')
LUCIDE = sys.argv[1]  # thư mục icons/ của lucide-static
os.makedirs(OUT, exist_ok=True)

COLORS = {'W': '#FFFFFF', 'D': '#334155', 'G': '#D99A00', 'R': '#DC2626', 'M': '#64748B', 'B': '#2563EB', 'E': '#15803D'}
SIZES = [16, 20, 24, 32, 40]
ICONS = {
    'W': 'layout-dashboard scan-search octagon-alert play square folder-open file-text file-down sheet settings-2 info shield-check shield-alert refresh-cw hard-drive a-large-small table-2 triangle-alert git-compare folder-plus check languages funnel save send calendar-clock key shopping-cart book-open plus plug zap usb archive clipboard-check siren user-x cloud-download rotate-cw folder-input',
    'D': ('book-open eraser folder-open play square refresh-cw trash-2 copy external-link folder-search square-terminal terminal '
          'file-text file-down sheet chart-pie list-tree files calendar-clock triangle-alert arrow-up-from-line '
          'eye eye-off settings-2 info x folder-input folder-tree hard-drive shield-check shield-alert scan-search file '
          'folder-cog folder-x building-2 network pencil plus image save users palette git-compare table-2 tags user-search a-large-small folder-plus history ellipsis list-checks languages arrow-up-down archive link undo-2 octagon-alert '
          'copy-plus circle-help file-spreadsheet arrow-up arrow-down arrow-up-to-line arrow-down-to-line arrow-left arrow-right '
          'arrow-left-to-line arrow-right-to-line user-x user-check chevrons-down-up rotate-ccw usb disc server '
          'layout-dashboard house panel-right panel-bottom chevrons-up-down sliders-horizontal search ban funnel '
          'file-search wrench folder-sync workflow badge-check mail send layers cloud log-in plug key clipboard shopping-cart mouse-pointer-click pause bell-off shapes file-pen bot heart-pulse zap folder-lock wallet timer trending-up truck file-check share-2 clipboard-check siren'),
    'G': 'folder folder-open',
    'R': 'trash-2 folder-lock triangle-alert archive link octagon-alert folder-x heart',
    'M': 'file folder-symlink hard-drive folder',
    # B: thẻ con đang chọn (thanh thẻ con ngang / dọc)
    'B': 'code-xml hard-drive heart-pulse chart-pie calendar-clock triangle-alert file-search shapes bot link files copy folder-plus folder-sync workflow git-compare eye scan-search mail users mouse-pointer-click badge-check trash-2 usb shield-check zap table-2 user-search timer trending-up wallet truck clipboard-check siren share-2',
    'E': 'folder-plus',
}

entries = []  # (file, resname)

def render_icon(name, ckey, size):
    svg = open(os.path.join(LUCIDE, name + '.svg'), encoding='utf-8').read()
    svg = svg.replace('stroke="currentColor"', 'stroke="%s"' % COLORS[ckey])
    # nét 2px ở cỡ 24 → giữ độ dày trực quan ổn ở 16
    if size <= 16:
        svg = re.sub(r'stroke-width="[\d.]+"', 'stroke-width="2.25"', svg)
    png = cairosvg.svg2png(bytestring=svg.encode(), output_width=size, output_height=size)
    res = 'I_%s_%s_%d' % (name.upper().replace('-', '_'), ckey, size)
    fn = os.path.join(OUT, res.lower() + '.png')
    open(fn, 'wb').write(png)
    entries.append((fn, res))

for ckey, names in ICONS.items():
    for n in names.split():
        for s in SIZES:
            render_icon(n, ckey, s)

logo = os.path.join(ASSETS, 'brand', 'tfa-logo.svg')
for s in (32, 64, 128, 256):
    fn = os.path.join(OUT, 'logo_%d.png' % s)
    cairosvg.svg2png(url=logo, write_to=fn, output_width=s, output_height=s)
    entries.append((fn, 'LOGO_%d' % s))
# icon exe: cỡ nhỏ dạng BMP 32-bit (tương thích mọi loader, kể cả LCL), 256 dạng PNG
def write_ico(path, src_svg, sizes):
    import io, struct
    frames = []
    for s in sizes:
        png = cairosvg.svg2png(url=src_svg, output_width=s, output_height=s)
        if s >= 256:
            frames.append((s, png))
            continue
        im = Image.open(io.BytesIO(png)).convert('RGBA')
        px = im.load()
        xor = bytearray()
        for y in range(s - 1, -1, -1):
            for x in range(s):
                r, g, b, a = px[x, y]
                xor += bytes((b, g, r, a))
        row = ((s + 31) // 32) * 4
        andm = bytes(row * s)
        hdr = struct.pack('<IiiHHIIiiII', 40, s, s * 2, 1, 32, 0, len(xor) + len(andm), 0, 0, 0, 0)
        frames.append((s, hdr + bytes(xor) + andm))
    out = struct.pack('<HHH', 0, 1, len(frames))
    off = 6 + 16 * len(frames)
    body = b''
    for s, data in frames:
        out += struct.pack('<BBBBHHII', s % 256, s % 256, 0, 0, 1, 32, len(data), off)
        off += len(data)
        body += data
    open(path, 'wb').write(out + body)

# logo các app tinsoftware khác (ô giới thiệu ở thanh trạng thái – tfa_promo): assets/brand/apps/<khoá>.svg → APP_<KHOÁ>_<cỡ>
APPS = os.path.join(ASSETS, 'brand', 'apps')
for f in sorted(os.listdir(APPS)):
    if f.endswith('.svg'):
        key = f[:-4].upper()
        for s in (16, 20, 24, 32, 40):
            fn = os.path.join(OUT, 'app_%s_%d.png' % (key.lower(), s))
            cairosvg.svg2png(url=os.path.join(APPS, f), write_to=fn, output_width=s, output_height=s)
            entries.append((fn, 'APP_%s_%d' % (key, s)))

write_ico(os.path.join(ASSETS, 'brand', 'tfa.ico'), logo, [16, 20, 24, 32, 40, 48, 64, 128, 256])

fonts = os.path.join(ASSETS, 'fonts')
for f, r in (('Exo2-Regular.ttf', 'FONT_EXO2_R'), ('Exo2-Bold.ttf', 'FONT_EXO2_B'),
             ('ChakraPetch-SemiBold.ttf', 'FONT_CHAKRA_SB'), ('ChakraPetch-Bold.ttf', 'FONT_CHAKRA_B')):
    entries.append((os.path.join(fonts, f), r))

with open(os.path.join(OUT, 'reslist.txt'), 'w') as fh:
    for fn, res in entries:
        fh.write('%s=%s\n' % (fn, res))
print(len(entries), 'tài nguyên')
