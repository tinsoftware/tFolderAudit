// tFolderAudit web – phần quét & hiển thị, chạy hết trên trình duyệt (không gửi gì lên máy chủ).
// Chọn thư mục: File System Access API (Chrome / Edge máy tính) hoặc <input webkitdirectory> (trình duyệt khác).
// Chữ giao diện lấy từ <script id="cfg"> (page.js › T[lang].app). Lõi tính toán: dirscan.js.
import {
  fmtNum, fmtSize, buildTree, findNode, dirSizes, byCat, byExt, byAge, AGES, CATS, catInfo, catOf, extOf,
  topFiles, findFiles, sameSize, dupGroups, nameGroupsAsync, sortGroups, compareSnaps, treemap, toCsv, isoMin,
} from './dirscan.js';
import { ic } from './icons.js';

const C = JSON.parse(document.getElementById('cfg').textContent);
const L = C.lang === 'en' ? 'en' : 'vi';
const SNAP_KEY = 'tfa-web.snaps', MAX_SNAPS = 20, FULL_HASH_MAX = 64 * 1024 * 1024; // lớn hơn → 16 đoạn mẫu (đọc cả file một lần tốn RAM gấp đôi cỡ file)
const PALETTE = ['#2b6cb0', '#2f855a', '#c05621', '#805ad5', '#b83280', '#0987a0', '#d69e2e', '#c53030', '#4a5568', '#38a169', '#975a16', '#2c7a7b'];
const $ = (s, r = document) => r.querySelector(s), $$ = (s, r = document) => [...r.querySelectorAll(s)];
const h = (s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const N = (n, d = 0) => fmtNum(n, d, L), S = (n) => fmtSize(n, L);
const tr = (k, o = {}) => String(C[k] || k).replace(/\{(\w+)\}/g, (_, x) => (o[x] != null ? o[x] : ''));
const pct = (a, b) => (b ? N((a / b) * 100, 1) + '%' : '–');
const catName = (id) => catInfo(id)[L];
const picker = () => window.showDirectoryPicker;
const loadSnaps = () => { try { const v = JSON.parse(localStorage.getItem(SNAP_KEY) || '[]'); return Array.isArray(v) ? v : []; } catch { return []; } };
// đầy bộ nhớ → bỏ dần bản cũ nhất rồi ghi lại; vẫn không vừa thì thôi (trả false)
const isQuota = (e) => e && (e.name === 'QuotaExceededError' || e.name === 'NS_ERROR_DOM_QUOTA_REACHED' || e.code === 22 || e.code === 1014);
const saveSnaps = (s) => {
  const a = s.slice(-MAX_SNAPS);
  for (;;) {
    try { localStorage.setItem(SNAP_KEY, JSON.stringify(a)); return true; } catch (e) {
      if (!isQuota(e) || a.length <= 1) return false;
      a.shift();
    }
  }
};
const fileOf = async (s) => (s instanceof File ? s : s.getFile());
const dl = (name, data, type = 'text/csv;charset=utf-8') => {
  const a = document.createElement('a'); a.href = URL.createObjectURL(new Blob([data], { type })); a.download = name;
  document.body.appendChild(a); a.click(); a.remove(); setTimeout(() => URL.revokeObjectURL(a.href), 5000);
};

// ── sáng / tối ──
const th = $('#th'), setTh = () => { th.innerHTML = ic(document.documentElement.dataset.theme === 'dark' ? 'moon' : 'sun'); };
setTh();
th.onclick = () => { const d = document.documentElement, n = d.dataset.theme === 'dark' ? 'light' : 'dark'; d.dataset.theme = n; try { localStorage.setItem('tfa-theme', n); } catch { /* */ } setTh(); };

const root = $('#app');
let dupOpt = { mode: 'content', min: 1048576, sim: 85, keep: 7, sort: 'waste' };
// gen: tăng mỗi lần quét mới – kết quả tìm trùng (async) của lần quét cũ bị bỏ
let gen = 0, scan = null, tab = 'tong', busy = false, stop = false, mapPath = '', dups = null, findRes = null, lastDir = null, cmpA = '', cmpB = '';
const open = new Set();

const head = () => `<div class="row"><button type="button" class="btn pri" id="pick">${ic('folder-open')}<span>${h(C.pick)}</span></button>
  <input type="file" id="inp" webkitdirectory multiple hidden>${scan ? `<button type="button" class="btn" id="rescan">${ic('rotate-ccw')}<span>${h(C.rescan)}</span></button>` : ''}</div>
  ${picker() ? '' : `<p class="note">${h(C.noPicker)}</p>`}`;
const progress = (n, size, cur) => `<div class="prog" role="status" aria-live="polite">${ic('loader-circle', 'ic spin')}<div><b>${h(C.scanning)} ${N(n)} ${h(C.files)} · ${S(size)}</b><small>${h(cur)}</small></div>
  <button type="button" class="btn sm" id="stop">${ic('square')}<span>${h(C.stop)}</span></button></div>`;
const TABS = ['tong', 'cay', 'map', 'lon', 'loai', 'tim', 'trung', 'so'];

function render() {
  root.innerHTML = head() + (scan
    ? `<div class="tabs">${TABS.map((k) => `<button type="button" data-tab="${k}" class="${tab === k ? 'on' : ''}">${h(C.tabs[k])}</button>`).join('')}</div><div id="body">${body()}</div>`
    : `<p class="empty">${h(C.empty)}${loadSnaps().length ? '<br>' + h(tr('saved', { n: loadSnaps().length })) : ''}</p>`);
  bind();
}
function body() {
  switch (tab) {
    case 'cay': return treeView();
    case 'map': return mapView();
    case 'lon': return bigView();
    case 'loai': return typeView();
    case 'tim': return findView();
    case 'trung': return dupView();
    case 'so': return cmpView();
    default: return overview();
  }
}
const bars = (rows, total) => (rows.length
  ? `<div class="bars">${rows.map(([n, v, sub, c], i) => `<div class="bar"><span class="n">${h(n)}<small>${h(sub)}</small></span><span class="bt"><i style="width:${total ? Math.max(0.5, (v / total) * 100) : 0}%;background:${c || PALETTE[i % PALETTE.length]}"></i></span><b>${S(v)}</b><span class="p">${pct(v, total)}</span></div>`).join('')}</div>`
  : `<p class="muted">${h(C.none)}</p>`);
const csvBtn = (k, label) => `<button type="button" class="btn sm" data-csv="${k}">${ic('download')}<span>${h(label || C.csv)}</span></button>`;

// ── Tổng quan ──
function overview() {
  const s = scan, t = s.tree;
  return `<div class="stats"><div><small>${h(C.stFolder)}</small><b>${h(s.root)}</b></div><div><small>${h(C.stSize)}</small><b>${S(t.size)}</b></div>
      <div><small>${h(C.stFiles)}</small><b>${N(t.files)}</b></div><div><small>${h(C.stDirs)}</small><b>${N(t.dirs)}</b></div>
      <div><small>${h(C.stAt)}</small><b>${isoMin(s.t)}</b></div><div><small>${h(C.stTime)}</small><b>${N(s.ms / 1000, 1)} ${h(C.sec)}</b></div></div>
    ${s.errs ? `<p class="small" style="color:var(--warn)">${ic('triangle-alert')} ${h(tr('errs', { n: N(s.errs) }))}</p>` : ''}
    <div class="card"><h3>${h(C.topDirs)}</h3>${bars(t.kids.slice(0, 8).map((k) => [k.name, k.size, N(k.files) + ' ' + C.files]), t.size)}</div>
    <div class="card"><h3>${h(C.byType)}</h3>${bars(byCat(s.files).slice(0, 6).map((c) => [catName(c.key), c.size, N(c.n) + ' ' + C.files, catInfo(c.key).color]), t.size)}</div>
    <div class="row">${csvBtn('dirs', C.csvDirs)}${csvBtn('files', C.csvFiles)}<button type="button" class="btn sm" id="report">${ic('printer')}<span>${h(C.report)}</span></button></div>`;
}

// ── Cây thư mục ──
function treeView() {
  const rows = [];
  const walk = (d, dep, parent) => {
    const shown = d.kids.slice(0, 300), pad = 6 + dep * 16;
    for (const k of shown) {
      const has = k.kids.length > 0, on = open.has(k.path);
      rows.push(`<tr data-p="${h(k.path)}" class="${has ? 'has' : ''}"${has ? ` tabindex="0" role="button" aria-expanded="${on}"` : ''}><td class="nm" style="padding-left:${pad}px"><span class="tg">${has ? (on ? '▾' : '▸') : '·'}</span>${ic('folder')}${h(k.name)}</td>
        <td class="r">${S(k.size)}</td><td class="pc"><span class="bt"><i style="width:${parent ? (k.size / parent) * 100 : 0}%"></i></span>${pct(k.size, parent)}</td>
        <td class="r">${N(k.files)}</td><td class="dt">${isoMin(k.newest)}</td></tr>`);
      if (has && on) walk(k, dep + 1, k.size);
    }
    if (d.kids.length > shown.length) rows.push(`<tr><td colspan="5" class="muted" style="padding-left:${pad}px">${h(tr('more', { n: N(d.kids.length - shown.length) }))}</td></tr>`);
    if (d.own && d.kids.length) rows.push(`<tr class="own"><td class="nm" style="padding-left:${pad}px"><span class="tg">·</span>${h(C.own)}</td><td class="r">${S(d.own)}</td><td class="pc">${pct(d.own, parent)}</td><td></td><td></td></tr>`);
  };
  walk(scan.tree, 0, scan.tree.size);
  return `<div class="row" style="margin-bottom:8px"><button type="button" class="btn sm" id="exp">${h(C.expand)}</button><button type="button" class="btn sm" id="col">${h(C.collapse)}</button>${csvBtn('dirs')}</div>
    <div class="scroll"><table><thead><tr><th>${h(C.colDir)}</th><th class="r">${h(C.colSize)}</th><th>${h(C.colPct)}</th><th class="r">${h(C.colFiles)}</th><th>${h(C.colNew)}</th></tr></thead>
    <tbody>${rows.join('') || `<tr><td colspan="5" class="muted">${h(C.noSub)}</td></tr>`}</tbody></table></div>`;
}

// ── Bản đồ dung lượng ──
const fullPath = (d) => (d.path ? scan.root + '/' + d.path : scan.root);
function mapView() {
  const cur = findNode(scan.tree, mapPath) || scan.tree; mapPath = cur.path;
  const items = [...cur.kids.slice(0, 120).map((k) => ({ n: k.name, v: k.size, p: k.path, dir: k.kids.length > 0 })), ...(cur.own ? [{ n: C.looseFiles, v: cur.own, p: '', dir: false }] : [])];
  const W = 1000, H = 640, rects = treemap(items.map((i) => i.v), 0, 0, W, H);
  const crumbs = ['', ...(mapPath ? mapPath.split('/').map((_, i, a) => a.slice(0, i + 1).join('/')) : [])];
  return `<div class="crumb">${crumbs.map((p, i) => `<button type="button" data-map="${h(p)}">${h(i ? p.slice(p.lastIndexOf('/') + 1) : scan.root)}</button>`).join(' › ')} <span class="muted">· ${S(cur.size)}</span></div>
    <svg class="map" viewBox="0 0 ${W} ${H}" role="group" aria-label="${h(tr('mapAria', { d: fullPath(cur), s: S(cur.size) }))}">${rects.map((r, j) => {
      const it = items[r.i], c = it.p ? PALETTE[j % PALETTE.length] : '#a0aec0', big = r.w > 110 && r.h > 56, maxc = Math.max(3, Math.floor(r.w / 14) - 1);
      return `<g${it.dir ? ` data-map="${h(it.p)}" class="go" tabindex="0" role="button" aria-label="${h(it.n)} – ${S(it.v)}"` : ''}><title>${h(it.n)} – ${S(it.v)} (${pct(it.v, cur.size)})</title><rect x="${r.x.toFixed(1)}" y="${r.y.toFixed(1)}" width="${Math.max(0, r.w - 2).toFixed(1)}" height="${Math.max(0, r.h - 2).toFixed(1)}" rx="4" fill="${c}"/>${big ? `<text x="${(r.x + 10).toFixed(1)}" y="${(r.y + 30).toFixed(1)}">${h(it.n.length > maxc ? it.n.slice(0, maxc) + '…' : it.n)}</text><text class="s" x="${(r.x + 10).toFixed(1)}" y="${(r.y + 54).toFixed(1)}">${S(it.v)}</text>` : ''}</g>`;
    }).join('')}</svg><p class="note">${h(C.mapHint)}</p>`;
}

// ── File lớn ──
const fileTable = (list) => `<div class="scroll"><table><thead><tr><th>${h(C.colFile)}</th><th class="r">${h(C.colSize)}</th><th>${h(C.colType)}</th><th>${h(C.colDate)}</th></tr></thead><tbody>${
  list.map((f) => `<tr><td class="fp">${h(f.p)}</td><td class="r">${S(f.s)}</td><td>${h(catName(catOf(f.p)))}</td><td class="dt">${isoMin(f.m)}</td></tr>`).join('') || `<tr><td colspan="4" class="muted">${h(C.none)}</td></tr>`}</tbody></table></div>`;
function bigView() {
  const list = topFiles(scan.files, 200);
  return `<div class="row" style="margin-bottom:8px"><span class="muted">${h(tr('top200', { s: S(list.reduce((t, f) => t + f.s, 0)) }))}</span>${csvBtn('big')}</div>${fileTable(list)}`;
}

// ── Loại & tuổi ──
function typeView() {
  const s = scan, total = s.tree.size, exts = byExt(s.files).slice(0, 40);
  return `<div class="card"><h3>${h(C.byType)}</h3>${bars(byCat(s.files).map((c) => [catName(c.key), c.size, N(c.n) + ' ' + C.files, catInfo(c.key).color]), total)}</div>
    <div class="card"><h3>${h(C.byAge)}</h3>${bars(byAge(s.files, Date.now()).map((a, i) => [AGES[i][L], a.size, N(a.n) + ' ' + C.files, ['#38a169', '#68d391', '#d69e2e', '#dd6b20', '#c53030', '#742a2a'][i]]), total)}<p class="note">${h(C.ageNote)}</p></div>
    <div class="card"><h3>${h(C.topExt)}</h3><div class="scroll"><table><thead><tr><th>${h(C.ext)}</th><th>${h(C.group)}</th><th class="r">${h(C.count)}</th><th class="r">${h(C.colSize)}</th><th class="r">%</th></tr></thead><tbody>
      ${exts.map((e) => `<tr><td><code>${h(e.key ? '.' + e.key : C.noExt)}</code></td><td>${h(catName(catOf('x.' + e.key)))}</td><td class="r">${N(e.n)}</td><td class="r">${S(e.size)}</td><td class="r">${pct(e.size, total)}</td></tr>`).join('')}</tbody></table></div>
      <div class="row" style="margin-top:8px">${csvBtn('ext')}</div></div>`;
}

// ── Tìm file ──
let findForm = {};
function findView() {
  const v = (k) => h(findForm[k] || '');
  return `<form class="form card" id="find">
      <label>${h(C.fName)}<input name="name" placeholder="${h(C.fNamePh)}" value="${v('name')}" autocomplete="off"></label>
      <label>${h(C.fExt)}<input name="ext" placeholder="${h(C.fExtPh)}" value="${v('ext')}" autocomplete="off"></label>
      <label>${h(C.fCat)}<select name="cat"><option value="">${h(C.all)}</option>${[...CATS, { id: 'other' }].map((c) => `<option value="${c.id}"${findForm.cat === c.id ? ' selected' : ''}>${h(catName(c.id))}</option>`).join('')}</select></label>
      <label>${h(C.fMin)}<input name="min" inputmode="decimal" placeholder="100" value="${v('min')}"></label>
      <label>${h(C.fMax)}<input name="max" inputmode="decimal" value="${v('max')}"></label>
      <label>${h(C.fBefore)}<input name="before" type="date" value="${v('before')}"></label>
      <div class="row full"><button type="submit" class="btn pri sm">${ic('search')}<span>${h(C.find)}</span></button>${findRes ? csvBtn('find') : ''}</div></form>
    ${findRes ? `<p class="muted">${h(tr('found', { n: N(findRes.total ?? findRes.length), s: S(findRes.totalSize ?? findRes.reduce((t, f) => t + f.s, 0)) }))}${(findRes.total ?? 0) > findRes.length ? h(C.max2000) : ''}</p>${fileTable(findRes.slice(0, 500))}` : ''}`;
}

// ── File trùng ──
const DMODES = ['content', 'name', 'similar', 'series'];
const sel = (id, opts, cur) => `<select id="${id}">${opts.map(([v, t]) => `<option value="${v}"${String(v) === String(cur) ? ' selected' : ''}>${h(t)}</option>`).join('')}</select>`;
function healthText(x) {
  if (x.k === 'stale') return tr('hStale', { a: N(x.age), p: x.per <= 1 ? C.hDaily : tr('hDays', { n: N(x.per) }) });
  if (x.k === 'gap') return tr('hGap', { n: N(x.n) });
  return tr('hSmall', { d: isoMin(x.f.st || x.f.m).slice(0, 10), s: S(x.f.s), m: S(x.med) });
}
function groupWhy(g) {
  if (g.kind === 'name') return g.sameSize ? C.whyNameSame : C.whyNameDiff;
  if (g.kind === 'similar') return tr('whySim', { n: g.score }) + (g.sameSize ? C.whySameSize : '');
  return g.health.length ? g.health.map(healthText).join(' · ') : C.whySeriesOk;
}
const GROUP_MAX = 50; // mỗi nhóm hiện tối đa 50 file (CSV đủ)
// băm lấy mẫu (file > FULL_HASH_MAX) – khoá nội bộ có tiền tố "s:", không phải SHA-256 cả file
const sampled = (g) => String(g.hash || '').startsWith('s:');
function dupView() {
  const o = dupOpt, m = o.mode;
  const form = `<div class="row">
      <label class="muted">${h(C.dupMode)} ${sel('dmode', DMODES.map((k) => [k, C['dm_' + k]]), m)}</label>
      ${m === 'content' ? `<label class="muted">${h(C.dupMin)} ${sel('dmin', [[1024, '1 KB'], [102400, '100 KB'], [1048576, '1 MB'], [10485760, '10 MB']], o.min)}</label>` : ''}
      ${m === 'similar' ? `<label class="muted">${h(C.dupSim)} ${sel('dsim', [[100, '100%'], [95, '95%'], [90, '90%'], [85, '85%'], [80, '80%'], [70, '70%']], o.sim)}</label>` : ''}
      ${m === 'series' ? `<label class="muted">${h(C.dupKeep)} ${sel('dkeep', [3, 7, 14, 30].map((n) => [n, tr('keepN', { n })]), o.keep)}</label>` : ''}
      <label class="muted">${h(C.dupSort)} ${sel('dsort', ['waste', 'name', 'size', 'date', 'count'].map((k) => [k, C['ds_' + k]]), o.sort)}</label>
      ${!dups ? `<button type="button" class="btn pri sm" id="dup">${ic('copy')}<span>${h(C.dupGo)}</span></button>` : ''}</div>`;
  if (!dups) return `<div class="card"><p>${h(C['dupIntro_' + m] || C.dupIntro)}</p>${form}<p class="note">${h(m === 'content' ? C.dupNote : C.dupNoteName)}</p></div>`;
  const list = sortGroups(dups, o.sort), waste = dups.reduce((t, g) => t + g.waste, 0), warn = dups.filter((g) => g.health && g.health.length).length;
  const head = m === 'series' ? tr('serRes', { n: N(dups.length), x: N(dups.reduce((t, g) => t + g.files.filter((f) => !f.keep).length, 0)), s: S(waste), w: N(warn) }) : tr('dupRes', { n: N(dups.length), s: S(waste) });
  return `<div class="card">${form}</div><div class="row" style="margin-bottom:8px"><span>${h(head)}</span>${csvBtn('dup')}<button type="button" class="btn sm" id="dupre">${h(C.dupAgain)}</button></div>
    ${m === 'series' ? `<p class="note">${h(C.serNote)}</p>` : ''}
    ${list.slice(0, 300).map((g) => `<details class="dg"${g.health && g.health.length ? ' open' : ''}><summary>${g.kind ? `<b>${h(g.key)}</b> ${h(tr(g.kind === 'series' ? 'serRow' : 'dupRow', { n: g.files.length, s: S(g.waste) }))}${g.health && g.health.length ? ` <span class="warn">${ic('triangle-alert')}</span>` : ''} <span class="muted">${h(groupWhy(g))}</span>`
      : `<b>${S(g.size)}</b> ${h(tr('dupRow', { n: g.files.length, s: S(g.waste) }))} <span class="muted">${h(g.files[0].p.slice(g.files[0].p.lastIndexOf('/') + 1))}</span>`}</summary>
      <ul>${g.files.slice(0, GROUP_MAX).map((f) => `<li${g.kind && !f.keep ? ' class="x"' : ''}><span class="fp">${h(f.p)}</span> <small class="muted">${S(f.s)} · ${isoMin(f.st || f.m)}${f.st ? ' ' + h(C.inName) : ''}${g.kind ? ' · ' + h(f.keep ? C.keepTag : g.kind === 'series' ? C.outTag : C.copyTag) : ''}</small></li>`).join('')}${g.files.length > GROUP_MAX ? `<li class="muted">${h(tr('moreFiles', { n: N(g.files.length - GROUP_MAX) }))}</li>` : ''}</ul>${g.hash ? (sampled(g)
      ? `<small class="warn">${ic('triangle-alert')} ${h(C.hashSampled)}</small>` : `<small class="muted">SHA-256 ${h(g.hash.slice(0, 16))}…</small>`) : ''}</details>`).join('')}`;
}
async function digest(buf) { return [...new Uint8Array(await crypto.subtle.digest('SHA-256', buf))].map((b) => b.toString(16).padStart(2, '0')).join(''); }
async function hashPart(f, full) {
  if (!full) return digest(await f.slice(0, 65536).arrayBuffer());
  if (f.size <= FULL_HASH_MAX) return digest(await f.arrayBuffer());
  const MB = 1048576, parts = [];
  for (let i = 0; i < 16; i++) { const at = Math.floor(((f.size - MB) * i) / 15); parts.push(new Uint8Array(await f.slice(at, at + MB).arrayBuffer())); }
  const all = new Uint8Array(parts.reduce((t, b) => t + b.length, 0)); let o = 0;
  for (const b of parts) { all.set(b, o); o += b.length; }
  return 's:' + (await digest(all.buffer));
}
async function runDups() {
  if (busy) return;
  const my = gen, b = $('#body', root);
  const progBox = (phase, done, total, sub) => { b.innerHTML = `<div class="prog" role="status" aria-live="polite">${ic('loader-circle', 'ic spin')}<div><b>${h(phase)}: ${N(done)} / ${N(total)}</b><small>${h(sub)}</small></div><button type="button" class="btn sm" id="stop">${ic('square')}<span>${h(C.stop)}</span></button></div>`; bindStop(); };
  if (dupOpt.mode !== 'content') {
    busy = true; stop = false;
    const n = scan.files.length, pc = (d, t) => Math.min(n, Math.round((d / (t || 1)) * n));
    progBox(C.dupNameRun, 0, n, '');
    const res = await nameGroupsAsync(scan.files, dupOpt.mode, { sim: dupOpt.sim, keep: dupOpt.keep },
      { onProgress: (d, t) => progBox(C.dupNameRun, pc(d, t), n, ''), stop: () => stop || my !== gen });
    if (my !== gen) return; // đã quét thư mục khác
    busy = false; stop = false; dups = res;
    b.innerHTML = dupView(); bindBody(); return;
  }
  const s = scan, min = dupOpt.min, groups = sameSize(s.files, min);
  const total = groups.reduce((t, g) => t + g.length, 0); let done = 0, last = 0; busy = true; stop = false;
  const show = (phase) => progBox(phase, done, total, C.dupRead);
  show(C.dupHead);
  const head1 = new Map();
  for (const g of groups) for (const f of g) {
    if (stop) break;
    try { head1.set(f.p, await hashPart(await fileOf(s.src.get(f.p)), false)); } catch { /* bỏ */ }
    done++; if (performance.now() - last > 200) { last = performance.now(); show(C.dupHead); }
  }
  const cand = dupGroups(s.files.filter((f) => head1.has(f.p)), head1).flatMap((g) => g.files), full = new Map(); done = 0;
  for (const f of cand) {
    if (stop) break;
    if (f.s <= 65536) full.set(f.p, head1.get(f.p));
    else { try { full.set(f.p, await hashPart(await fileOf(s.src.get(f.p)), true)); } catch { /* bỏ */ } }
    done++; if (performance.now() - last > 200) { last = performance.now(); show(C.dupFull); }
  }
  if (my !== gen) return; // đã quét thư mục khác
  busy = false; stop = false; dups = dupGroups(cand, full);
  b.innerHTML = dupView(); bindBody();
}

// ── So sánh ──
const curSnap = () => ({ id: 'now', root: scan.root, t: scan.t, size: scan.tree.size, files: scan.tree.files, dirs: dirSizes(scan.tree, 4, 5000) });
function cmpView() {
  const snaps = loadSnaps().filter((x) => x.root === scan.root).sort((a, b) => b.t - a.t);
  // lần quét dừng giữa chừng không đưa vào so sánh (thiếu dữ liệu → "giảm" giả)
  const all = [...(scan.stopped ? [] : [curSnap()]), ...snaps.filter((x) => x.t !== scan.t)];
  const part = scan.stopped ? `<p class="note">${h(C.cmpPartial)}</p>` : '';
  if (all.length < 2) return `<div class="card muted">${h(tr('cmpNone', { r: scan.root }))}</div>${part}`;
  if (!all.some((x) => x.id === cmpA)) cmpA = all[1].id;
  if (!all.some((x) => x.id === cmpB)) cmpB = all[0].id;
  const opt = (sel) => all.map((x) => `<option value="${x.id}"${x.id === sel ? ' selected' : ''}>${x.id === 'now' ? h(C.cmpNow) : isoMin(x.t)} – ${S(x.size)}</option>`).join('');
  return `<div class="form card"><label>${h(C.cmpOld)}<select id="ca">${opt(cmpA)}</select></label><label>${h(C.cmpNew)}<select id="cb">${opt(cmpB)}</select></label>
      <div class="row full"><button type="button" class="btn pri sm" id="cmp">${ic('git-compare')}<span>${h(C.cmpGo)}</span></button><button type="button" class="btn sm" id="cdel">${ic('trash-2')}<span>${h(C.cmpDel)}</span></button></div></div>${part}<div id="cout"></div>`;
}
function runCompare() {
  const snaps = loadSnaps(), cur = curSnap(), get = (id) => (id === 'now' ? cur : snaps.find((x) => x.id === id));
  let a = get(cmpA), b = get(cmpB); if (!a || !b) return;
  if (a.t > b.t) [a, b] = [b, a];
  const rows = compareSnaps(a, b), d = b.size - a.size, sign = (n) => (n > 0 ? '+' : n < 0 ? '−' : '') + S(Math.abs(n));
  $('#cout', root).innerHTML = `<div class="stats"><div><small>${isoMin(a.t)}</small><b>${S(a.size)}</b></div><div><small>${isoMin(b.t)}</small><b>${S(b.size)}</b></div><div><small>${h(C.cmpChg)}</small><b class="${d > 0 ? 'up' : 'down'}">${sign(d)}</b></div><div><small>${h(C.stFiles)}</small><b>${N(a.files)} → ${N(b.files)}</b></div></div>
    <div class="scroll"><table><thead><tr><th>${h(C.colDir)}</th><th class="r">${h(C.cmpOld)}</th><th class="r">${h(C.cmpNew)}</th><th class="r">${h(C.cmpChg)}</th></tr></thead><tbody>${
      rows.slice(0, 300).map((r) => `<tr><td class="fp">${h(r.path)}</td><td class="r">${r.a ? S(r.a) : `<span class="muted">${h(C.cmpNew0)}</span>`}</td><td class="r">${r.b ? S(r.b) : `<span class="muted">${h(C.cmpGone)}</span>`}</td><td class="r ${r.d > 0 ? 'up' : 'down'}">${sign(r.d)}</td></tr>`).join('') || `<tr><td colspan="4" class="muted">${h(C.cmpNoChg)}</td></tr>`}</tbody></table></div>`;
}

// ── Quét ──
async function scanHandle(dir) {
  const files = [], empty = [], src = new Map(); let errs = 0, size = 0, last = 0;
  const t0 = performance.now(); busy = true; stop = false; gen++;
  root.innerHTML = head() + progress(0, 0, dir.name); bindStop();
  const stack = [[dir, '']];
  while (stack.length && !stop) {
    const [d, base] = stack.pop(), fh = []; let n = 0;
    try {
      for await (const e of d.values()) {
        n++; const p = base ? base + '/' + e.name : e.name;
        if (e.kind === 'directory') stack.push([e, p]); else fh.push([e, p]);
      }
    } catch { errs++; continue; }
    if (!n && base) empty.push(base);
    for (let i = 0; i < fh.length && !stop; i += 64) {
      await Promise.all(fh.slice(i, i + 64).map(async ([f, p]) => {
        try { const x = await f.getFile(); files.push({ p, s: x.size, m: x.lastModified }); src.set(p, f); size += x.size; } catch { errs++; }
      }));
    }
    const now = performance.now();
    if (now - last > 150) { last = now; const el = $('.prog', root); if (el) { el.outerHTML = progress(files.length, size, base || dir.name); bindStop(); } await new Promise((r) => setTimeout(r)); }
  }
  finish(dir.name, files, empty, src, errs, performance.now() - t0);
}
function scanInput(list) {
  const files = [], src = new Map(), t0 = performance.now(); let rootName = '';
  for (const f of Array.from(list)) {
    const rel = f.webkitRelativePath || f.name, cut = rel.indexOf('/');
    if (!rootName) rootName = cut > 0 ? rel.slice(0, cut) : '';
    const p = cut > 0 ? rel.slice(cut + 1) : rel;
    files.push({ p, s: f.size, m: f.lastModified }); src.set(p, f);
  }
  finish(rootName || C.stFolder, files, [], src, 0, performance.now() - t0);
}
function finish(name, files, emptyDirs, src, errs, ms) {
  busy = false; const stopped = stop; stop = false; gen++;
  scan = { root: name, t: Date.now(), files, src, errs, ms, stopped, tree: buildTree(name, files, emptyDirs) };
  dups = null; findRes = null; findForm = {}; mapPath = ''; open.clear(); tab = 'tong';
  if (!stopped && files.length) { const s = loadSnaps(); s.push({ ...curSnap(), id: String(scan.t) }); saveSnaps(s); }
  render();
  if (stopped) $('#body', root)?.insertAdjacentHTML('afterbegin', `<p class="small" style="color:var(--warn)">${h(C.stopped)}</p>`);
}
function bindStop() { const b = $('#stop', root); if (b) b.onclick = () => { stop = true; }; }
async function pick() {
  if (busy) return;
  const p = picker();
  if (!p) { $('#inp', root).click(); return; }
  let dir;
  try { dir = await p.call(window, { id: 'tfa-web', mode: 'read' }); } catch { return; /* huỷ */ }
  lastDir = dir; await scanHandle(dir);
}

// ── Xuất ──
function csv(kind) {
  const s = scan, stamp = isoMin(s.t).replace(/[ :]/g, '-'), en = L === 'en';
  if (kind === 'dirs') {
    const rows = [], walk = (d, dep) => { for (const k of d.kids) { rows.push([k.path, dep, k.size, k.files, k.dirs, isoMin(k.newest)]); walk(k, dep + 1); } };
    walk(s.tree, 1);
    dl(`${en ? 'folders' : 'thu-muc'}-${stamp}.csv`, toCsv(en ? ['Folder', 'Level', 'Bytes', 'Files', 'Subfolders', 'Last modified'] : ['Thư mục', 'Cấp', 'Byte', 'Số file', 'Thư mục con', 'Sửa gần nhất'], rows));
  } else if (kind === 'files' || kind === 'big' || kind === 'find') {
    const list = kind === 'files' ? s.files : kind === 'big' ? topFiles(s.files, 200) : findRes || [];
    dl(`${en ? 'files' : 'file'}-${kind}-${stamp}.csv`, toCsv(en ? ['File', 'Bytes', 'Extension', 'Type', 'Modified'] : ['File', 'Byte', 'Đuôi', 'Loại', 'Ngày sửa'], list.map((f) => [f.p, f.s, extOf(f.p), catName(catOf(f.p)), isoMin(f.m)])));
  } else if (kind === 'ext') {
    dl(`${en ? 'extensions' : 'theo-duoi'}-${stamp}.csv`, toCsv(en ? ['Extension', 'Type', 'Files', 'Bytes'] : ['Đuôi', 'Loại', 'Số file', 'Byte'], byExt(s.files).map((e) => [e.key, catName(catOf('x.' + e.key)), e.n, e.size])));
  } else if (kind === 'dup' && dups && dupOpt.mode !== 'content') {
    const list = sortGroups(dups, dupOpt.sort);
    dl(`${en ? 'duplicates' : 'file-trung'}-${dupOpt.mode}-${stamp}.csv`, toCsv(en ? ['Group', 'Mode', 'Common name / series', 'Reason / warnings', 'File', 'Bytes', 'Modified', 'Timestamp in name', 'Role'] : ['Nhóm', 'Kiểu tìm', 'Tên chung / gốc chuỗi', 'Lý do / cảnh báo', 'File', 'Byte', 'Ngày sửa', 'Mốc trong tên', 'Vai trò'],
      list.flatMap((g, i) => g.files.map((f) => [i + 1, C['dm_' + g.kind], g.key, groupWhy(g), f.p, f.s, isoMin(f.m), f.st ? isoMin(f.st) : '', f.keep ? C.keepTag : g.kind === 'series' ? C.outTag : C.copyTag]))));
  } else if (kind === 'dup' && dups) {
    // match: full = SHA-256 cả file · sampled = chỉ 16 đoạn mẫu (cột SHA-256 để trống)
    dl(`${en ? 'duplicates' : 'file-trung'}-${stamp}.csv`, toCsv(en ? ['Group', 'Match', 'SHA-256', 'Bytes', 'File', 'Modified'] : ['Nhóm', 'Khớp', 'SHA-256', 'Byte', 'File', 'Ngày sửa'],
      dups.flatMap((g, i) => g.files.map((f) => [i + 1, sampled(g) ? 'sampled' : 'full', sampled(g) ? '' : g.hash, g.size, f.p, isoMin(f.m)]))));
  }
}
function report() {
  const s = scan, t = s.tree, W = 1000, H = 520, items = t.kids.slice(0, 60), rects = treemap(items.map((k) => k.size), 0, 0, W, H);
  const svg = `<svg viewBox="0 0 ${W} ${H}" style="width:100%;height:auto">${rects.map((r, j) => `<rect x="${r.x.toFixed(1)}" y="${r.y.toFixed(1)}" width="${Math.max(0, r.w - 2).toFixed(1)}" height="${Math.max(0, r.h - 2).toFixed(1)}" rx="4" fill="${PALETTE[j % PALETTE.length]}"/>${r.w > 80 && r.h > 34 ? `<text x="${(r.x + 8).toFixed(1)}" y="${(r.y + 20).toFixed(1)}" fill="#fff" font-size="14" font-weight="600">${h(items[r.i].name.slice(0, Math.floor(r.w / 9)))}</text><text x="${(r.x + 8).toFixed(1)}" y="${(r.y + 38).toFixed(1)}" fill="#fff" font-size="12">${S(items[r.i].size)}</text>` : ''}`).join('')}</svg>`;
  const row = (cells) => `<tr>${cells.map((c, i) => `<td${i ? ' class="n"' : ''}>${c}</td>`).join('')}</tr>`;
  const lv2 = [];
  for (const k of t.kids.slice(0, 30)) {
    lv2.push(row([`<b>${h(k.name)}</b>`, S(k.size), pct(k.size, t.size), N(k.files), isoMin(k.newest)]));
    for (const c of k.kids.slice(0, 5)) lv2.push(row([`&nbsp;&nbsp;&nbsp;↳ ${h(c.name)}`, S(c.size), pct(c.size, t.size), N(c.files), isoMin(c.newest)]));
  }
  const html = `<!doctype html><html lang="${L}"><head><meta charset="utf-8"><title>${h(C.rTitle)} – ${h(s.root)}</title>
<style>body{font:13px/1.45 "Exo 2",Segoe UI,Arial,sans-serif;color:#1a202c;margin:24px auto;max-width:1000px;padding:0 16px}h1{font:700 22px "Chakra Petch",Segoe UI,sans-serif;margin:0 0 4px}h2{font:600 16px "Chakra Petch",Segoe UI,sans-serif;margin:22px 0 8px;color:#2b6cb0}
.st{display:grid;grid-template-columns:repeat(4,1fr);gap:8px}.st div{background:#f0f4f8;border-radius:8px;padding:8px 10px}.st small{display:block;color:#718096}.st b{font-size:16px}
table{width:100%;border-collapse:collapse}td,th{border-bottom:1px solid #e2e8f0;padding:4px 6px;text-align:left}th{background:#edf2f7}td.n{text-align:right;white-space:nowrap}.ft{margin-top:24px;color:#718096;font-size:11px}@media print{body{margin:0}h2{break-after:avoid}}</style></head><body>
<h1>${h(C.rTitle)}</h1><div style="color:#718096">${h(s.root)} · ${h(C.rAt)} ${isoMin(s.t)} · tFolderAudit web</div>
<h2>${h(C.rSum)}</h2><div class="st"><div><small>${h(C.stSize)}</small><b>${S(t.size)}</b></div><div><small>${h(C.stFiles)}</small><b>${N(t.files)}</b></div><div><small>${h(C.stDirs)}</small><b>${N(t.dirs)}</b></div><div><small>${h(C.rErr)}</small><b>${N(s.errs)}</b></div></div>
<h2>${h(C.rMap)}</h2>${svg}
<h2>${h(C.rDirs)}</h2><table><tr><th>${h(C.colDir)}</th><th>${h(C.colSize)}</th><th>%</th><th>${h(C.colFiles)}</th><th>${h(C.colNew)}</th></tr>${lv2.join('')}</table>
<h2>${h(C.byType)}</h2><table><tr><th>${h(C.colType)}</th><th>${h(C.colSize)}</th><th>%</th><th>${h(C.colFiles)}</th></tr>${byCat(s.files).map((c) => row([h(catName(c.key)), S(c.size), pct(c.size, t.size), N(c.n)])).join('')}</table>
<h2>${h(C.byAge)}</h2><table><tr><th>${h(C.colDate)}</th><th>${h(C.colSize)}</th><th>%</th><th>${h(C.colFiles)}</th></tr>${byAge(s.files, Date.now()).map((a, i) => row([h(AGES[i][L]), S(a.size), pct(a.size, t.size), N(a.n)])).join('')}</table>
<h2>${h(C.rTop)}</h2><table><tr><th>${h(C.colFile)}</th><th>${h(C.colSize)}</th><th>${h(C.colDate)}</th></tr>${topFiles(s.files, 50).map((f) => row([h(f.p), S(f.s), isoMin(f.m)])).join('')}</table>
${dups && dups.length ? `<h2>${dupOpt.mode !== 'content' ? h(C['dm_' + dupOpt.mode]) + ' – ' : ''}${h(tr('rDup', { n: N(dups.length), s: S(dups.reduce((x, g) => x + g.waste, 0)) }))}</h2><table><tr><th>${h(C.colFile)}</th><th>${h(C.colSize)}</th><th>${h(C.rCopies)}</th></tr>${dups.slice(0, 50).map((g) => row([h(g.files.map((f) => f.p).join(' · ')), S(g.size), String(g.files.length)])).join('')}</table>` : ''}
<div class="ft">${h(C.rFoot)}</div></body></html>`;
  const w = window.open('', '_blank');
  if (w) { w.document.write(html); w.document.close(); setTimeout(() => { try { w.print(); } catch { /* */ } }, 400); }
  else dl(`${L === 'en' ? 'folder-report' : 'bao-cao-dung-luong'}-${isoMin(s.t).replace(/[ :]/g, '-')}.html`, html, 'text/html;charset=utf-8');
}

// ── Sự kiện ──
function bind() {
  $('#pick', root).onclick = () => void pick();
  const rs = $('#rescan', root); if (rs) rs.onclick = () => { if (busy) return; if (lastDir) void scanHandle(lastDir); else void pick(); };
  $('#inp', root).onchange = (e) => { const l = e.target.files; if (l && l.length) scanInput(l); };
  $$('[data-tab]', root).forEach((b) => { b.onclick = () => { if (busy) return; tab = b.dataset.tab; $$('[data-tab]', root).forEach((x) => x.classList.toggle('on', x === b)); $('#body', root).innerHTML = body(); bindBody(); }; });
  bindBody();
}
function bindBody() {
  const b = $('#body', root); if (!b) return;
  const re = () => { b.innerHTML = body(); bindBody(); };
  $$('[data-csv]', b).forEach((x) => { x.onclick = () => csv(x.dataset.csv); });
  const rp = $('#report', b); if (rp) rp.onclick = report;
  $$('tr.has', b).forEach((x) => { x.onclick = () => { const p = x.dataset.p; if (open.has(p)) open.delete(p); else open.add(p); re(); }; });
  const ex = $('#exp', b); if (ex) ex.onclick = () => { for (const k of scan.tree.kids) open.add(k.path); re(); };
  const co = $('#col', b); if (co) co.onclick = () => { open.clear(); re(); };
  $$('[data-map]', b).forEach((x) => { x.onclick = () => { mapPath = x.getAttribute('data-map') || ''; re(); }; });
  // dòng cây / ô bản đồ: Enter hoặc Space = bấm; giữ tiêu điểm sau khi vẽ lại
  $$('[role="button"][tabindex]', b).forEach((x) => {
    x.onkeydown = (e) => {
      if (e.key !== 'Enter' && e.key !== ' ') return;
      e.preventDefault();
      const key = x.dataset.p != null ? `[data-p="${CSS.escape(x.dataset.p)}"]` : '';
      x.dispatchEvent(new MouseEvent('click', { bubbles: true }));
      const nb = $('#body', root), el = (key && $(key, nb)) || $('[role="button"][tabindex]', nb);
      if (el) el.focus();
    };
  });
  const fm = $('#find', b);
  if (fm) fm.onsubmit = (e) => {
    e.preventDefault();
    findForm = Object.fromEntries(new FormData(fm).entries());
    const g = (k) => String(findForm[k] || '').trim();
    // yyyy-mm-dd → 0 giờ theo giờ máy (new Date('yyyy-mm-dd') là giờ UTC)
    const localDay = (v) => { const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(v); return m ? new Date(+m[1], +m[2] - 1, +m[3]).getTime() : undefined; };
    const mb = (k) => { const v = Number(g(k).replace(',', '.')); return g(k) && Number.isFinite(v) ? v * 1048576 : undefined; };
    findRes = findFiles(scan.files, { name: g('name'), ext: g('ext'), cat: g('cat') || undefined, min: mb('min'), max: mb('max'), before: localDay(g('before')) });
    re();
  };
  const du = $('#dup', b); if (du) du.onclick = () => void runDups();
  const dr = $('#dupre', b); if (dr) dr.onclick = () => { dups = null; re(); };
  const dm = $('#dmode', b); if (dm) dm.onchange = () => { dupOpt.mode = dm.value; dups = null; re(); };
  const dn = $('#dmin', b); if (dn) dn.onchange = () => { dupOpt.min = Number(dn.value); };
  const ds = $('#dsim', b); if (ds) ds.onchange = () => { dupOpt.sim = Number(ds.value); if (dups) void runDups(); };
  const dk = $('#dkeep', b); if (dk) dk.onchange = () => { dupOpt.keep = Number(dk.value); if (dups) void runDups(); };
  const so = $('#dsort', b); if (so) so.onchange = () => { dupOpt.sort = so.value; if (dups) re(); };
  const ca = $('#ca', b); if (ca) ca.onchange = () => { cmpA = ca.value; };
  const cb = $('#cb', b); if (cb) cb.onchange = () => { cmpB = cb.value; };
  const cm = $('#cmp', b); if (cm) cm.onclick = runCompare;
  const cd = $('#cdel', b); if (cd) cd.onclick = () => { if (!confirm(C.cmpDelQ)) return; saveSnaps(loadSnaps().filter((x) => x.root !== scan.root)); re(); };
}
render();
