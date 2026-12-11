// tFolderAudit web – lõi phân tích (JS thuần, không đụng trình duyệt; dùng chung cho app.js và kiểm thử node --test).
// Đầu vào: danh sách file { p: đường dẫn tương đối "a/b/c.txt", s: byte, m: ngày sửa (ms) } + thư mục rỗng.
// Trình duyệt chỉ đọc được tên, cỡ, ngày sửa – không có phân quyền, chủ sở hữu, ngày tạo (những thứ đó: bản máy tính).

/** Số hiển thị: vi 1.250.000 · 3,6 – en 1,250,000 · 3.6 (tự định dạng, không dựa Intl của máy) */
export function fmtNum(n, max = 0, lang = 'vi') {
  if (!Number.isFinite(n)) return '–';
  const neg = n < 0, f = Math.pow(10, max);
  let v = Math.round(Math.abs(n) * f) / f;
  let [i, d = ''] = String(v.toFixed(max)).split('.');
  d = d.replace(/0+$/, '');
  const [th, dec] = lang === 'en' ? [',', '.'] : ['.', ','];
  i = i.replace(/\B(?=(\d{3})+(?!\d))/g, th);
  return (neg && v ? '-' : '') + i + (d ? dec + d : '');
}

/** Cỡ file kiểu Windows (1 KB = 1024 byte) */
export function fmtSize(n, lang = 'vi') {
  if (!Number.isFinite(n) || n < 1024) return fmtNum(Math.max(0, Math.round(n || 0)), 0, lang) + ' B';
  const u = ['KB', 'MB', 'GB', 'TB', 'PB'];
  let v = n / 1024, i = 0;
  while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
  return fmtNum(v, v < 10 ? 2 : v < 100 ? 1 : 0, lang) + ' ' + u[i];
}

const node = (name, path) => ({ name, path, size: 0, own: 0, files: 0, dirs: 0, newest: 0, kids: [] });

/** Dựng cây từ danh sách file (+ thư mục rỗng), cộng dồn lên cha, con xếp theo cỡ giảm dần */
export function buildTree(rootName, files, emptyDirs = []) {
  const root = node(rootName, ''), idx = new Map([['', root]]);
  const dirOf = (path) => {
    let d = idx.get(path);
    if (d) return d;
    const cut = path.lastIndexOf('/'), parent = dirOf(cut < 0 ? '' : path.slice(0, cut));
    d = node(cut < 0 ? path : path.slice(cut + 1), path);
    parent.kids.push(d); idx.set(path, d);
    return d;
  };
  for (const e of emptyDirs) if (e) dirOf(e);
  for (const f of files) {
    const cut = f.p.lastIndexOf('/'), d = dirOf(cut < 0 ? '' : f.p.slice(0, cut));
    d.own += f.s; d.size += f.s; d.files++;
    if (f.m > d.newest) d.newest = f.m;
  }
  const sum = (d) => {
    for (const k of d.kids) {
      sum(k);
      d.size += k.size; d.files += k.files; d.dirs += 1 + k.dirs;
      if (k.newest > d.newest) d.newest = k.newest;
    }
    d.kids.sort((a, b) => b.size - a.size || a.name.localeCompare(b.name));
  };
  sum(root);
  return root;
}

export function findNode(root, path) {
  if (!path) return root;
  let d = root;
  for (const part of path.split('/')) { d = d && d.kids.find((k) => k.name === part); if (!d) return null; }
  return d;
}

/** Thư mục (trừ gốc) tới độ sâu tối đa → cỡ (lưu lần quét để so sánh) */
export function dirSizes(root, maxDepth = 4) {
  const out = {};
  const walk = (d, dep) => { for (const k of d.kids) { out[k.path] = k.size; if (dep < maxDepth) walk(k, dep + 1); } };
  walk(root, 1);
  return out;
}

export const extOf = (p) => {
  const n = p.slice(p.lastIndexOf('/') + 1), i = n.lastIndexOf('.');
  return i > 0 && n.length - i <= 9 ? n.slice(i + 1).toLowerCase() : '';
};

/** Nhóm loại file theo đuôi – tên vi / en */
export const CATS = [
  { id: 'doc', vi: 'Văn bản', en: 'Documents', color: '#2b6cb0', ext: ['doc', 'docx', 'docm', 'odt', 'rtf', 'txt', 'md', 'pages', 'wpd'] },
  { id: 'xls', vi: 'Bảng tính', en: 'Spreadsheets', color: '#2f855a', ext: ['xls', 'xlsx', 'xlsm', 'xlsb', 'ods', 'csv', 'numbers'] },
  { id: 'ppt', vi: 'Trình chiếu', en: 'Presentations', color: '#c05621', ext: ['ppt', 'pptx', 'pptm', 'odp', 'key'] },
  { id: 'pdf', vi: 'PDF', en: 'PDF', color: '#c53030', ext: ['pdf', 'xps', 'oxps'] },
  { id: 'img', vi: 'Ảnh', en: 'Images', color: '#d69e2e', ext: ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'tif', 'tiff', 'webp', 'heic', 'heif', 'raw', 'cr2', 'cr3', 'nef', 'arw', 'dng', 'svg', 'ico'] },
  { id: 'vid', vi: 'Video', en: 'Video', color: '#805ad5', ext: ['mp4', 'mov', 'avi', 'mkv', 'wmv', 'flv', 'webm', 'm4v', 'mpg', 'mpeg', 'ts', 'mts', 'm2ts', '3gp', 'vob'] },
  { id: 'aud', vi: 'Âm thanh', en: 'Audio', color: '#b83280', ext: ['mp3', 'wav', 'flac', 'aac', 'm4a', 'ogg', 'wma', 'opus', 'aiff'] },
  { id: 'zip', vi: 'File nén', en: 'Archives', color: '#975a16', ext: ['zip', 'rar', '7z', 'tar', 'gz', 'tgz', 'bz2', 'xz', 'zst', 'cab'] },
  { id: 'iso', vi: 'Ảnh đĩa & sao lưu', en: 'Disk images & backups', color: '#4a5568', ext: ['iso', 'img', 'vhd', 'vhdx', 'vmdk', 'vdi', 'qcow2', 'bak', 'bkf', 'tib', 'wim', 'esd', 'pst', 'ost'] },
  { id: 'exe', vi: 'Cài đặt & chương trình', en: 'Installers & programs', color: '#e53e3e', ext: ['exe', 'msi', 'msix', 'appx', 'dll', 'apk', 'dmg', 'pkg', 'deb', 'rpm', 'bat', 'cmd', 'ps1', 'sh', 'jar'] },
  { id: 'cad', vi: 'Thiết kế & CAD', en: 'Design & CAD', color: '#0987a0', ext: ['psd', 'psb', 'ai', 'indd', 'eps', 'cdr', 'dwg', 'dxf', 'skp', 'max', 'blend', 'fbx', 'obj', 'stl', 'rvt', 'xd', 'fig', 'sketch'] },
  { id: 'db', vi: 'Cơ sở dữ liệu', en: 'Databases', color: '#2c7a7b', ext: ['mdb', 'accdb', 'sqlite', 'db', 'sql', 'mdf', 'ldf', 'ndf', 'dbf', 'fdb'] },
  { id: 'code', vi: 'Mã nguồn', en: 'Source code', color: '#38a169', ext: ['js', 'ts', 'py', 'java', 'c', 'cpp', 'h', 'cs', 'php', 'go', 'rs', 'pas', 'html', 'css', 'json', 'xml', 'yml', 'yaml'] },
];
export const OTHER_CAT = { id: 'other', vi: 'Khác', en: 'Other', color: '#a0aec0', ext: [] };
const CAT_BY_EXT = new Map(CATS.flatMap((c) => c.ext.map((e) => [e, c.id])));
export const catOf = (p) => CAT_BY_EXT.get(extOf(p)) || 'other';
export const catInfo = (id) => CATS.find((c) => c.id === id) || OTHER_CAT;

const agg = (files, key) => {
  const m = new Map();
  for (const f of files) {
    const k = key(f), a = m.get(k) || { key: k, n: 0, size: 0 };
    a.n++; a.size += f.s; m.set(k, a);
  }
  return [...m.values()].sort((a, b) => b.size - a.size || b.n - a.n);
};
export const byCat = (files) => agg(files, (f) => catOf(f.p));
export const byExt = (files) => agg(files, (f) => extOf(f.p));

/** Tuổi file theo ngày sửa */
export const AGES = [
  { id: 'a30', vi: 'Dưới 30 ngày', en: 'Under 30 days', days: 30 },
  { id: 'a90', vi: '1 – 3 tháng', en: '1 – 3 months', days: 90 },
  { id: 'a365', vi: '3 – 12 tháng', en: '3 – 12 months', days: 365 },
  { id: 'a2y', vi: '1 – 2 năm', en: '1 – 2 years', days: 730 },
  { id: 'a5y', vi: '2 – 5 năm', en: '2 – 5 years', days: 1826 },
  { id: 'old', vi: 'Trên 5 năm', en: 'Over 5 years', days: Infinity },
];
export function ageOf(m, now) {
  const d = (now - m) / 864e5;
  return (AGES.find((a) => d < a.days) || AGES[AGES.length - 1]).id;
}
export const byAge = (files, now) => {
  const r = agg(files, (f) => ageOf(f.m, now));
  return AGES.map((a) => r.find((x) => x.key === a.id) || { key: a.id, n: 0, size: 0 });
};

/** n file lớn nhất */
export function topFiles(files, n = 100) {
  const out = [];
  for (const f of files) {
    if (out.length < n) { out.push(f); if (out.length === n) out.sort((a, b) => b.s - a.s); continue; }
    if (f.s <= out[n - 1].s) continue;
    let i = n - 1;
    while (i > 0 && out[i - 1].s < f.s) i--;
    out.splice(i, 0, f); out.pop();
  }
  return out.length < n ? out.sort((a, b) => b.s - a.s) : out;
}

/** Tên chứa / mẫu *? → RegExp (không phân biệt hoa thường) */
export function globRe(s) {
  const t = String(s || '').trim();
  if (!t) return null;
  const q = t.replace(/[.+^${}()|[\]\\]/g, '\\$&');
  return /[*?]/.test(t) ? new RegExp('^' + q.replace(/\*/g, '.*').replace(/\?/g, '.') + '$', 'i') : new RegExp(q, 'i');
}
/** Tìm file: { name, ext, cat, min, max (byte), before, after (ms) } */
export function findFiles(files, q, limit = 2000) {
  const re = q.name ? globRe(q.name) : null;
  const exts = String(q.ext || '').toLowerCase().split(/[\s,;]+/).map((x) => x.replace(/^\*?\./, '')).filter(Boolean);
  const out = [];
  for (const f of files) {
    if (q.min != null && f.s < q.min) continue;
    if (q.max != null && f.s > q.max) continue;
    if (q.before != null && f.m >= q.before) continue;
    if (q.after != null && f.m < q.after) continue;
    if (exts.length && !exts.includes(extOf(f.p))) continue;
    if (q.cat && catOf(f.p) !== q.cat) continue;
    if (re && !re.test(f.p.slice(f.p.lastIndexOf('/') + 1))) continue;
    out.push(f);
    if (out.length >= limit) break;
  }
  return out.sort((a, b) => b.s - a.s);
}

/** Nhóm file cùng cỡ (≥ minSize, ≥ 2 file) – ứng viên trùng */
export function sameSize(files, minSize = 1) {
  const m = new Map();
  for (const f of files) if (f.s >= minSize) { const g = m.get(f.s); if (g) g.push(f); else m.set(f.s, [f]); }
  return [...m.values()].filter((g) => g.length > 1).sort((a, b) => b[0].s * (b.length - 1) - a[0].s * (a.length - 1));
}
/** Gom theo mã băm (Map path → hash) → nhóm trùng thật, lãng phí nhiều trước */
export function dupGroups(files, hashOf) {
  const m = new Map();
  for (const f of files) {
    const h = hashOf.get(f.p);
    if (!h) continue;
    const k = f.s + ':' + h, g = m.get(k);
    if (g) g.push(f); else m.set(k, [f]);
  }
  return [...m.entries()].filter(([, g]) => g.length > 1)
    .map(([k, g]) => ({ hash: k.slice(k.indexOf(':') + 1), size: g[0].s, files: g.sort((a, b) => a.m - b.m), waste: g[0].s * (g.length - 1) }))
    .sort((a, b) => b.waste - a.waste);
}

/** So sánh 2 lần quét (a cũ, b mới) theo thư mục – chỉ dòng có đổi */
export function compareSnaps(a, b) {
  const keys = new Set([...Object.keys(a.dirs), ...Object.keys(b.dirs)]), out = [];
  for (const k of keys) {
    const x = a.dirs[k] || 0, y = b.dirs[k] || 0;
    if (x !== y) out.push({ path: k, a: x, b: y, d: y - x });
  }
  return out.sort((p, q) => Math.abs(q.d) - Math.abs(p.d) || p.path.localeCompare(q.path));
}

/** Treemap kiểu squarified – hình chữ nhật { i, x, y, w, h } theo chỉ số đầu vào (giá trị ≤ 0 bỏ qua) */
export function treemap(values, x, y, w, h) {
  const items = values.map((v, i) => ({ v, i })).filter((o) => o.v > 0).sort((a, b) => b.v - a.v);
  const total = items.reduce((s, o) => s + o.v, 0), out = [];
  if (!total || w <= 0 || h <= 0) return out;
  const scale = (w * h) / total;
  let rest = items.map((o) => ({ ...o, a: o.v * scale }));
  const worst = (row, side) => {
    const s = row.reduce((t, r) => t + r.a, 0), mx = Math.max(...row.map((r) => r.a)), mn = Math.min(...row.map((r) => r.a));
    return Math.max((side * side * mx) / (s * s), (s * s) / (side * side * mn));
  };
  while (rest.length) {
    const side = Math.min(w, h), row = [rest[0]];
    let k = 1;
    while (k < rest.length && worst([...row, rest[k]], side) <= worst(row, side)) { row.push(rest[k]); k++; }
    rest = rest.slice(k);
    const s = row.reduce((t, r) => t + r.a, 0);
    if (w >= h) {
      const cw = s / h; let cy = y;
      for (const r of row) { const rh = r.a / cw; out.push({ i: r.i, x, y: cy, w: cw, h: rh }); cy += rh; }
      x += cw; w -= cw;
    } else {
      const ch = s / w; let cx = x;
      for (const r of row) { const rw = r.a / ch; out.push({ i: r.i, x: cx, y, w: rw, h: ch }); cx += rw; }
      y += ch; h -= ch;
    }
  }
  return out;
}

const cell = (v) => { const s = String(v == null ? '' : v); return /[",\n\r;]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; };
/** CSV có BOM (Excel đọc đúng tiếng Việt); số byte là số nguyên */
export const toCsv = (head, rows) => '﻿' + [head, ...rows].map((r) => r.map(cell).join(',')).join('\r\n') + '\r\n';
/** yyyy-mm-dd hh:mm theo giờ máy */
export const isoMin = (ms) => {
  if (!ms) return '';
  const d = new Date(ms), p = (n) => String(n).padStart(2, '0');
  return d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) + ' ' + p(d.getHours()) + ':' + p(d.getMinutes());
};
