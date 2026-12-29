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
export function dirSizes(root, maxDepth = 4, max = 5000) {
  const all = [];
  const walk = (d, dep) => { for (const k of d.kids) { all.push([k.path, k.size]); if (dep < maxDepth) walk(k, dep + 1); } };
  walk(root, 1);
  // giữ tối đa `max` thư mục lớn nhất (bản lưu để so sánh không phình localStorage)
  if (all.length > max) all.sort((a, b) => b[1] - a[1]).length = max;
  return Object.fromEntries(all);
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
  }
  // lấy đủ kết quả rồi mới sắp lớn → nhỏ và cắt; total / totalSize = toàn bộ trước khi cắt
  out.sort((a, b) => b.s - a.s);
  const total = out.length, totalSize = out.reduce((t, f) => t + f.s, 0);
  if (out.length > limit) out.length = limit;
  return Object.assign(out, { total, totalSize });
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

// ── Tìm trùng theo tên (giống bản máy tính tfa_dupname): trùng tên · tên gần giống · chuỗi bản sao lưu ──
/** Chuẩn hoá tên: bỏ dấu (cả NFD macOS), chữ thường, đ→d, ký tự ngăn cách → 1 khoảng trắng */
export function normName(s) {
  return s.normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/[đĐ]/g, 'd').toLowerCase()
    .replace(/[^\p{L}\p{N}]+/gu, ' ').trim();
}
const MARKS = ['copy of', 'conflicted copy', 'copy', 'ban sao', 'sao chep', 'final', 'new', 'moi', 'old', 'cu', 'backup', 'bak', 'edited', 'sua', 'draft', 'nhap', 'latest'];
/** Bỏ dấu hiệu bản sao ở đầu / cuối tên: "(2)", "- Copy", "Copy of", "final", "_v2"… */
export function stripCopyMarks(raw) {
  let s = raw;
  while (/\s*[([]\d{1,3}[)\]]\s*$/.test(s)) s = s.replace(/\s*[([]\d{1,3}[)\]]\s*$/, '');
  s = ' ' + normName(s) + ' ';
  for (let changed = true; changed;) {
    changed = false;
    const v = s.match(/\s(v\d{1,3}|ver\s?\d{1,3}|rev\s?\d{1,3})\s*$/);
    if (v) { s = s.slice(0, v.index + 1); changed = true; }
    for (const m of MARKS) {
      const r = s.match(new RegExp('\\s' + m + '(\\s\\d{1,3})?\\s*$'));
      if (s.length > m.length + 3 && r) { s = s.slice(0, r.index + 1); changed = true; }
      const w = ' ' + m + ' ';
      if (s.startsWith(w) && s.length > w.length + 1) { s = s.slice(w.length - 1); changed = true; }
    }
  }
  return s.trim() || normName(raw);
}
/** Độ giống 2 tên (0–100, Levenshtein theo ký tự) */
export function nameSimilarity(a, b) {
  if (a === b) return 100;
  const x = [...a], y = [...b], n = x.length, m = y.length;
  if (!n || !m) return 0;
  const big = Math.max(n, m), dl = Math.floor((Math.abs(n - m) * 100) / big);
  if (dl > 50) return 100 - dl;
  let prev = Array.from({ length: m + 1 }, (_, j) => j);
  for (let i = 1; i <= n; i++) {
    const cur = [i];
    for (let j = 1; j <= m; j++) cur[j] = Math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (x[i - 1] === y[j - 1] ? 0 : 1));
    prev = cur;
  }
  return 100 - Math.round((prev[m] * 100) / big);
}
const okDate = (y, mo, d, h = 0, mi = 0, se = 0) => {
  if (y < 1990 || y > 2099 || h > 23 || mi > 59 || se > 59) return 0;
  const t = new Date(y, mo - 1, d, h, mi, se);
  return t.getFullYear() === y && t.getMonth() === mo - 1 && t.getDate() === d ? t.getTime() : 0;
};
const lastMatch = (re, s) => { let r = null, m; re.lastIndex = 0; while ((m = re.exec(s))) { r = m; re.lastIndex = m.index + 1; } return r; };
/** Tách mốc thời gian / số phiên bản trong tên (chưa có đuôi) → { base, stamp (ms|0), ver (-1 nếu không) } hoặc null */
export function splitStamp(name) {
  let stamp = 0, ver = -1, at = -1, len = 0, m;
  const tryAll = (re, fn) => {
    re.lastIndex = 0;
    while ((m = re.exec(name))) { const t = fn(m); if (t) { stamp = t; at = m.index + m[0].indexOf(m[1]); len = m[1].length; } re.lastIndex = m.index + 1; }
  };
  tryAll(/(?:^|\D)(((?:19|20)\d\d)[-_.]?(\d\d)[-_.]?(\d\d)(?:[-_ T.]?(\d\d)[-_:.h]?(\d\d)(?:[-_:.m]?(\d\d))?)?)(?=\D|$)/g,
    (g) => okDate(+g[2], +g[3], +g[4], +(g[5] || 0), +(g[6] || 0), +(g[7] || 0)));
  if (!stamp) tryAll(/(?:^|\D)((\d\d)[-_.]?(\d\d)[-_.]?((?:19|20)\d\d)(?:[-_ T.]?(\d\d)[-_:.h]?(\d\d))?)(?=\D|$)/g,
    (g) => okDate(+g[4], +g[3], +g[2], +(g[5] || 0), +(g[6] || 0)));
  if (!stamp) {
    m = name.match(/(?:[-_. ]v|[-_. ]ver|[-_. ]rev|\(|[-_. ])(\d{1,6})\)?\s*$/i);
    if (!m) return null;
    ver = +m[1]; at = m.index; len = m[0].length;
  }
  const base = normName(name.slice(0, at) + ' ' + name.slice(at + len)) || '#';
  return { base, stamp, ver };
}
const extLow = (n) => { const i = n.lastIndexOf('.'); return i > 0 ? n.slice(i + 1).toLowerCase() : ''; };
const noExt = (n) => { const i = n.lastIndexOf('.'); return i > 0 ? n.slice(0, i) : n; };
/** Đuôi sao lưu (.bak .old .001…) → coi là một phần tên */
export function splitNameExt(name) {
  const e = extLow(name);
  let nx = noExt(name), ext = e, bver = -1;
  if (/^(bak|old|backup|orig|prev|\d{3})$/.test(e)) {
    if (/^\d/.test(e)) bver = +e;
    const inner = extLow(nx);
    if (inner) nx = noExt(nx);
    ext = bver >= 0 ? inner + '.###' : inner ? inner + '.' + e : e;
  }
  return { nx, ext, bver };
}
const fileName = (p) => p.slice(p.lastIndexOf('/') + 1);
const dirOf = (p) => p.slice(0, Math.max(0, p.lastIndexOf('/'))).toLowerCase();
const fTime = (f) => f.st || f.m;
/**
 * Nhóm theo tên. mode: 'name' | 'similar' | 'series'. opt: { sim (50–100), across (series: gộp mọi thư mục), keep (số bản giữ), now }
 * Trả nhóm { kind, key, size, sameSize, score, files: [{...f, st, ver, keep}], waste, health }
 */
export function nameGroups(files, mode, opt = {}) {
  const it = nameGroupsGen(files, mode, opt); let r;
  while (!(r = it.next()).done);
  return r.value;
}
const now_ = () => (globalThis.performance || Date).now();
/**
 * Như nameGroups nhưng chia nhỏ: nhường trình duyệt mỗi ~ctl.slice ms (mặc định 20).
 * ctl: { slice, onProgress(done, total), stop() → true để dừng (trả null) }
 */
export async function nameGroupsAsync(files, mode, opt = {}, ctl = {}) {
  const it = nameGroupsGen(files, mode, opt), slice = ctl.slice || 20;
  let r, t = now_();
  while (!(r = it.next()).done) {
    if (now_() - t < slice) continue;
    if (ctl.stop && ctl.stop()) return null;
    if (ctl.onProgress) ctl.onProgress(r.value[0], r.value[1]);
    await new Promise((ok) => setTimeout(ok));
    t = now_();
  }
  return ctl.stop && ctl.stop() ? null : r.value;
}
// lõi nhóm theo tên – yield [đã làm, tổng] thỉnh thoảng để bản async nhường luồng
function* nameGroupsGen(files, mode, opt) {
  const sim = Math.min(100, Math.max(50, opt.sim || 85)), keep = Math.max(1, opt.keep || 7), now = opt.now || Date.now();
  const items = files.map((f) => ({ ...f, st: 0, ver: -1 })), keyOf = new Map(), out = [];
  let done = 0, total = items.length * 2;
  const step = function* () { if ((++done & 255) === 0) yield [done, total]; };
  const add = (k, f) => { const g = keyOf.get(k); if (g) g.push(f); else keyOf.set(k, [f]); };
  if (mode === 'name') for (const f of items) { const n = fileName(f.p); add(normName(noExt(n)) + '|' + extLow(n), f); yield* step(); }
  else if (mode === 'series') {
    for (const f of items) {
      yield* step();
      const { nx, ext, bver } = splitNameExt(fileName(f.p)), s = splitStamp(nx);
      let base = '';
      if (s) { base = s.base; if (s.stamp) f.st = s.stamp; f.ver = s.ver; } else if (bver >= 0) { base = normName(nx); f.ver = bver; }
      if (base) add((opt.across ? '' : dirOf(f.p) + '|') + base + '|' + ext, f);
    }
  } else {
    // tên gần giống: khoá đã bỏ dấu / đuôi bản sao, rồi độ giống trong cùng đuôi + 2 ký tự đầu
    const par = items.map((_, i) => i), score = items.map(() => 100);
    const find = (x) => { while (par[x] !== x) { par[x] = par[par[x]]; x = par[x]; } return x; };
    const norm = [], sk = [], ex = [], exact = new Map(), coarse = new Map();
    for (let i = 0; i < items.length; i++) {
      const n = noExt(fileName(items[i].p)), s = splitStamp(n);
      norm.push(stripCopyMarks(n)); sk.push(s ? s.stamp + '/' + s.ver : ''); ex.push(extLow(fileName(items[i].p)));
      const k = ex[i] + '|' + norm[i], j = exact.get(k);
      if (j === undefined) exact.set(k, i); else par[find(i)] = find(j);
      const c = ex[i] + '|' + norm[i].slice(0, 2), b = coarse.get(c); if (b) b.push(i); else coarse.set(c, [i]);
      yield* step();
    }
    // tổng việc = mỗi file 1 lượt + số cặp có thể so (ước, để thanh tiến độ không đứng)
    let pairs = 0;
    if (sim < 100) for (const b of coarse.values()) if (b.length >= 2 && b.length <= 1500) pairs += (b.length * (b.length - 1)) / 2;
    done = items.length; total = items.length * 2 + pairs;
    if (sim < 100) for (const b of coarse.values()) {
      if (b.length < 2 || b.length > 1500) continue;
      b.sort((x, y) => norm[x].length - norm[y].length);
      for (let a = 0; a < b.length; a++) {
        const na = norm[b[a]];
        done += b.length - a - 1; yield [done, total];
        if (na.length < 4) continue;
        for (let c = a + 1; c < b.length; c++) {
          const nb = norm[b[c]];
          if ((nb.length - na.length) * 100 > (100 - sim) * Math.max(na.length, nb.length)) break;
          if (find(b[a]) === find(b[c])) continue;
          if (sk[b[a]] && sk[b[c]] && sk[b[a]] !== sk[b[c]]) continue;
          const sc = nameSimilarity(na, nb);
          if (sc >= sim) { par[find(b[c])] = find(b[a]); score[b[a]] = Math.min(score[b[a]], sc); score[b[c]] = Math.min(score[b[c]], sc); }
        }
      }
    }
    items.forEach((f, i) => { f._n = norm[i]; f._sc = score[i]; add(String(find(i)), f); });
    done = total - items.length;
  }
  for (const [k, g] of keyOf) {
    done += g.length; yield [done, total];
    if (g.length < 2) continue;
    if (mode === 'name' && new Set(g.map((f) => dirOf(f.p))).size < 2) continue;
    // chuỗi phải có ≥ 2 mốc / số phiên bản khác nhau ("Quý 3" ở hai thư mục không phải chuỗi sao lưu)
    if (mode === 'series' && new Set(g.map((f) => f.st + '/' + f.ver)).size < 2) continue;
    const grp = { kind: mode, size: g[0].s, sameSize: g.every((f) => f.s === g[0].s), score: 100, files: g, waste: 0, health: [] };
    if (mode === 'name') grp.key = fileName(g[0].p);
    else if (mode === 'similar') { grp.key = g[0]._n; grp.score = g.reduce((m, f) => Math.min(m, f._sc), 100); }
    else { const p = k.split('|'); grp.key = p[p.length - 2] + '.' + p[p.length - 1]; }
    if (mode === 'series') {
      g.sort((a, b) => ((a.st || b.st) && a.st !== b.st ? b.st - a.st : a.ver !== b.ver ? b.ver - a.ver : b.m - a.m || (a.p < b.p ? 1 : -1)));
      g.forEach((f, i) => { f.keep = i < keep; });
      grp.waste = g.filter((f) => !f.keep).reduce((t, f) => t + f.s, 0);
      grp.health = seriesHealth(g, now);
    } else {
      g.sort((a, b) => a.m - b.m); g.forEach((f, i) => { f.keep = i === 0; });
      grp.waste = g.slice(1).reduce((t, f) => t + f.s, 0);
    }
    out.push(grp);
  }
  return out.sort((a, b) => b.waste - a.waste || b.files.length - a.files.length);
}
/** Sức khoẻ chuỗi sao lưu (đã sắp mới → cũ): [{ k: 'stale', age, per } | { k: 'gap', n } | { k: 'small', f, med }] */
export function seriesHealth(g, now = Date.now()) {
  const out = [], n = g.length, D = 86400000;
  if (n < 3) return out;
  const med = (a) => { const s = [...a].sort((x, y) => x - y); return s[Math.floor(s.length / 2)]; };
  const diffs = []; for (let i = 0; i < n - 1; i++) diffs.push((fTime(g[i]) - fTime(g[i + 1])) / D);
  const md = med(diffs);
  if (md >= 1 / 48) {
    const age = (now - fTime(g[0])) / D;
    if (age > Math.max(2 * md, 2)) out.push({ k: 'stale', age: Math.round(age), per: Math.round(md) });
    let gaps = 0; for (const d of diffs) if (d > 2.5 * md) gaps += Math.max(1, Math.round(d / md) - 1);
    if (gaps) out.push({ k: 'gap', n: gaps });
  }
  const ms = med(g.map((f) => f.s)), small = g.find((f) => ms > 0 && (f.s === 0 || f.s < ms * 0.5));
  if (small) out.push({ k: 'small', f: small, med: ms });
  return out;
}
/** Sắp nhóm: waste | name | size | date | count */
export function sortGroups(groups, by = 'waste') {
  const name = (g) => (g.key || '').toLowerCase(), newest = (g) => g.files.reduce((m, f) => Math.max(m, f.st || f.m), 0);
  const cmp = { name: (a, b) => name(a).localeCompare(name(b)), size: (a, b) => b.size - a.size, date: (a, b) => newest(b) - newest(a),
    count: (a, b) => b.files.length - a.files.length, waste: (a, b) => b.waste - a.waste }[by] || ((a, b) => b.waste - a.waste);
  return [...groups].sort(cmp);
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
    const s = row.reduce((t, r) => t + r.a, 0), mx = row.reduce((m, r) => Math.max(m, r.a), 0), mn = row.reduce((m, r) => Math.min(m, r.a), Infinity);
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

// ô chữ bắt đầu = + - @ TAB CR → thêm ' (chặn công thức khi mở bằng Excel); ô số / chuỗi số thuần (-5) giữ nguyên
const cell = (v) => {
  let s = String(v == null ? '' : v);
  if (typeof v !== 'number' && /^[=+\-@\t\r]/.test(s) && !/^[+-]?\d+([.,]\d+)?$/.test(s)) s = "'" + s;
  return /[",\n\r;]/.test(s) ? '"' + s.replace(/"/g, '""') + '"' : s; };
/** CSV có BOM (Excel đọc đúng tiếng Việt); số byte là số nguyên */
export const toCsv = (head, rows) => '﻿' + [head, ...rows].map((r) => r.map(cell).join(',')).join('\r\n') + '\r\n';
/** yyyy-mm-dd hh:mm theo giờ máy */
export const isoMin = (ms) => {
  if (!ms) return '';
  const d = new Date(ms), p = (n) => String(n).padStart(2, '0');
  return d.getFullYear() + '-' + p(d.getMonth() + 1) + '-' + p(d.getDate()) + ' ' + p(d.getHours()) + ':' + p(d.getMinutes());
};
