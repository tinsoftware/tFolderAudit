// Kiểm thử bản web (không cần mạng): node --test test/
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.js';
import { T, CSP } from '../src/page.js';
import { ARTICLES, TOPICS, artPath, topicPath, articleById } from '../src/articles.js';
import {
  buildTree, findNode, dirSizes, fmtSize, fmtNum, catOf, byCat, byAge, topFiles, findFiles, sameSize, dupGroups, compareSnaps, treemap, toCsv,
  nameGroups, nameGroupsAsync, sortGroups, normName, stripCopyMarks, splitStamp, splitNameExt, nameSimilarity,
} from '../public/dirscan.js';

const BASE = { basic: {}, zones: null };
const get = (path, init, env = { TFA_BASIC: BASE }) => worker.fetch(new Request('https://tfolderaudit.tinsoftware.net' + path, init), env);

test('trang vi / en: index mặc định, CSP chỉ script cùng trang, JSON-LD + Hỏi đáp, cấu hình app đủ khoá', async () => {
  for (const [p, lang] of [['/', 'vi'], ['/en', 'en']]) {
    const r = await get(p);
    assert.equal(r.status, 200);
    assert.equal(r.headers.get('content-security-policy'), CSP);
    assert.match(CSP, /script-src 'self'(;|$)/);
    assert.equal(r.headers.get('x-robots-tag'), null);
    const html = await r.text();
    assert.match(html, new RegExp(`<html lang="${lang}"`));
    assert.match(html, /<meta name="robots" content="index, follow/);
    assert.match(html, /<script type="module" src="\/app.js">/);
    assert.match(html, /tinsoftware\.net\/(en\/)?app\/tfolderaudit#plat/);
    const ld = JSON.parse(html.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/)[1]);
    const types = ld['@graph'].map((x) => x['@type']);
    assert.deepEqual(types, ['Organization', 'WebApplication', 'FAQPage', 'BreadcrumbList']);
    assert.equal(ld['@graph'][2].mainEntity.length, T[lang].faq.length);
    assert.equal((html.match(/<details class="box">/g) || []).length, T[lang].faq.length);
    const cfg = JSON.parse(html.match(/<script type="application\/json" id="cfg">([\s\S]*?)<\/script>/)[1]);
    assert.equal(cfg.lang, lang);
    assert.deepEqual(Object.keys(cfg).sort(), Object.keys({ lang, ...T.vi.app, intro: 1 }).sort());
  }
  assert.deepEqual(Object.keys(T.en.app).sort(), Object.keys(T.vi.app).sort());
  assert.equal(T.en.faq.length, T.vi.faq.length);
});

test('cấu hình quản trị: SEO, noindex, mã chèn, khu vực chèn, ads.txt, robots, sitemap', async () => {
  const A = { basic: { seoTitle: 'Tiêu đề QT', seoDesc: 'Mô tả QT', keywords: 'k1, k2', noindex: true, adsTxt: 'google.com, pub-1, DIRECT',
    headCode: '<script async src="https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js?client=ca-pub-1"></script>', bodyCode: '<!--B-->', footCode: '<!--F-->' },
    zones: { top: '<div id="zt">T</div>', mid: '', foot: '<div id="zf">F</div>', css: '.x{}', js: 'void 0' } };
  const env = { TFA_BASIC: A };
  const r = await get('/', undefined, env), html = await r.text(), csp = r.headers.get('content-security-policy');
  assert.match(html, /<title>Tiêu đề QT<\/title>/); assert.match(html, /content="Mô tả QT"/); assert.match(html, /content="k1, k2"/);
  assert.match(html, /noindex, nofollow/); assert.equal(r.headers.get('x-robots-tag'), 'noindex, nofollow');
  assert.match(html, /adsbygoogle\.js[^<]*<\/script><\/head><body><!--B-->/); assert.match(html, /<!--F-->\n<\/body>/);
  assert.match(html, /<div class="zone zone-top"><div id="zt">/); assert.match(html, /<div class="zone zone-foot">/); assert.doesNotMatch(html, /zone-mid/);
  assert.match(csp, /script-src 'self' 'unsafe-inline' https:\/\/pagead2\.googlesyndication\.com/); assert.match(csp, /frame-src .*doubleclick/);
  const en = await (await get('/en', undefined, env)).text();
  assert.doesNotMatch(en, /Tiêu đề QT/); // SEO quản trị chỉ áp trang tiếng Việt
  assert.equal(await (await get('/ads.txt', undefined, env)).text(), 'google.com, pub-1, DIRECT\n');
  assert.equal(await (await get('/robots.txt', undefined, env)).text(), 'User-agent: *\nDisallow: /\n');
  assert.doesNotMatch(await (await get('/sitemap.xml', undefined, env)).text(), /<url>/);
  assert.equal((await get('/ads.txt')).status, 404);
  const rb = await (await get('/robots.txt')).text();
  assert.match(rb, /Allow: \//); assert.match(rb, /Sitemap: https:\/\/tfolderaudit\.tinsoftware\.net\/sitemap\.xml/);
  const sm = await (await get('/sitemap.xml')).text();
  assert.equal((sm.match(/<url>/g) || []).length, (ARTICLES.length + TOPICS.length + 2) * 2); assert.match(sm, /hreflang="en"/);
  assert.match(await (await get('/llms.txt')).text(), /# tFolderAudit/);
});

test('đường dẫn khác: status, chính sách, /en/… , 404 API', async () => {
  const s = await (await get('/api/v1/status')).json();
  assert.equal(s.ok, true); assert.equal(s.index, true);
  assert.equal((await get('/api/x')).status, 404);
  const pr = await get('/privacy');
  assert.equal(pr.status, 302);
  assert.equal(pr.headers.get('location'), 'https://tinsoftware.net/app/tfolderaudit/privacy');
  assert.equal((await get('/en/abc')).status, 404);
  // "/" cuối → 301 về bản không "/", giữ tham số; "/" gốc giữ nguyên
  for (const [u, to] of [['/en/', '/en'], ['/blog/', '/blog'], ['/en/blog/?a=1', '/en/blog?a=1'], ['/blog/abc/', '/blog/abc']]) {
    const r = await get(u); assert.equal(r.status, 301, u); assert.equal(r.headers.get('location'), 'https://tfolderaudit.tinsoftware.net' + to);
  }
  assert.equal((await get('/')).status, 200);
  assert.equal((await get('/api/v1/status/')).status, 200);
  assert.equal((await get('/', { method: 'POST' })).status, 405);
});

const D = Date.UTC(2026, 11, 1);
const F = [
  { p: 'a/x.docx', s: 100, m: D }, { p: 'a/b/y.mp4', s: 5000, m: D - 400 * 864e5 }, { p: 'a/b/z.mp4', s: 5000, m: D - 10 * 864e5 },
  { p: 'c/big.iso', s: 9000, m: D - 3000 * 864e5 }, { p: 'root.txt', s: 1, m: D },
];

test('cây thư mục cộng dồn đúng', () => {
  const t = buildTree('R', F, ['e/f']);
  assert.equal(t.size, 19101); assert.equal(t.files, 5); assert.equal(t.own, 1); assert.equal(t.dirs, 5);
  assert.deepEqual(t.kids.map((k) => k.name), ['a', 'c', 'e']);
  const a = findNode(t, 'a');
  assert.equal(a.size, 10100); assert.equal(a.own, 100); assert.equal(a.dirs, 1);
  assert.equal(findNode(t, 'e/f').size, 0);
  assert.deepEqual(dirSizes(t), { a: 10100, 'a/b': 10000, c: 9000, e: 0, 'e/f': 0 });
});

test('định dạng số & cỡ theo ngôn ngữ', () => {
  assert.equal(fmtSize(12), '12 B'); assert.equal(fmtSize(1536), '1,5 KB'); assert.equal(fmtSize(1536, 'en'), '1.5 KB');
  assert.equal(fmtSize(5 * 1024 ** 3), '5 GB'); assert.equal(fmtSize(123.4 * 1024 ** 2), '123 MB');
  assert.equal(fmtNum(1250000), '1.250.000'); assert.equal(fmtNum(1250000, 0, 'en'), '1,250,000'); assert.equal(fmtNum(3.6, 1), '3,6');
});

test('loại, tuổi, file lớn, tìm file', () => {
  assert.equal(catOf('A/B.MP4'), 'vid'); assert.equal(catOf('noext'), 'other');
  assert.deepEqual(byCat(F)[0], { key: 'vid', n: 2, size: 10000 });
  const ages = byAge(F, D);
  assert.equal(ages[0].n, 3); assert.equal(ages[3].n, 1); assert.equal(ages[5].n, 1);
  assert.deepEqual(topFiles(F, 2).map((f) => f.s), [9000, 5000]);
  assert.equal(findFiles(F, { ext: '.mp4, iso' }).length, 3);
  assert.deepEqual(findFiles(F, { name: '*.docx' }).map((f) => f.p), ['a/x.docx']);
  assert.equal(findFiles(F, { min: 6000 }).length, 1);
});

test('file trùng, so sánh lần quét, treemap, CSV', () => {
  assert.equal(sameSize(F).length, 1);
  const g = dupGroups(F, new Map([['a/b/y.mp4', 'h1'], ['a/b/z.mp4', 'h1'], ['c/big.iso', 'h1']]));
  assert.equal(g.length, 1); assert.equal(g[0].waste, 5000); assert.equal(g[0].files[0].p, 'a/b/y.mp4');
  const r = compareSnaps({ dirs: { a: 5, b: 5 } }, { dirs: { a: 15, c: 1 } });
  assert.deepEqual(r.map((x) => [x.path, x.d]), [['a', 10], ['b', -5], ['c', 1]]);
  const rects = treemap([6, 6, 4, 3, 2, 2, 1, 0], 0, 0, 600, 400);
  assert.equal(rects.length, 7);
  assert.ok(Math.abs(rects.reduce((s, x) => s + x.w * x.h, 0) - 240000) < 1e-3);
  for (const x of rects) assert.ok(x.x + x.w <= 600.001 && x.y + x.h <= 400.001);
  assert.equal(toCsv(['a', 'b'], [['x,y', 1]]), '﻿a,b\r\n"x,y",1\r\n');
});

test('tìm trùng theo tên: trùng tên · tên gần giống · chuỗi sao lưu (giống bản máy tính)', () => {
  assert.equal(normName('Báo_cáo  Quý-3'), 'bao cao quy 3');
  assert.equal(stripCopyMarks('Bao cao Quy 3 - Copy (1)'), 'bao cao quy 3');
  assert.equal(stripCopyMarks('Copy of Báo cáo final v2'), 'bao cao');
  assert.equal(stripCopyMarks('Quý 3'), 'quy 3');
  assert.equal(nameSimilarity('bao cao', 'bao cao'), 100);
  assert.ok(nameSimilarity('hop dong thue nha', 'hop dong thue xe') < 85);
  assert.deepEqual(splitStamp('ketoan_2026-11-03'), { base: 'ketoan', stamp: new Date(2026, 10, 3).getTime(), ver: -1 });
  assert.equal(splitStamp('site_20261201_2300').stamp, new Date(2026, 11, 1, 23, 0).getTime());
  assert.equal(splitStamp('03-11-2026 ketoan').base, 'ketoan');
  assert.deepEqual(splitStamp('thiet ke_v3'), { base: 'thiet ke', stamp: 0, ver: 3 });
  assert.equal(splitStamp('Báo cáo Quý'), null);
  assert.deepEqual(splitNameExt('db.sql.bak'), { nx: 'db', ext: 'sql.bak', bver: -1 });
  assert.deepEqual(splitNameExt('log.txt.002'), { nx: 'log', ext: 'txt.###', bver: 2 });
  const now = new Date(2026, 11, 12).getTime();
  const files = [{ p: 'A/Báo cáo Quý 3.docx', s: 4, m: 1 }, { p: 'B/bao cao quy 3.docx', s: 6, m: 2 }, { p: 'B/Bao cao Quy 3 - Copy (1).docx', s: 2, m: 3 },
    { p: 'B/Bao cao Quy 3 final.docx', s: 2, m: 4 }, { p: 'A/a.txt', s: 1, m: 1 }, { p: 'A/a (1).txt', s: 1, m: 1 }];
  for (let i = 1; i <= 9; i++) files.push({ p: `bk/ketoan_2026-11-0${i}.bak`, s: i === 9 ? 1000 : 200000, m: now });
  const n = nameGroups(files, 'name');
  assert.equal(n.length, 1); assert.equal(n[0].files.length, 2); assert.equal(n[0].sameSize, false);
  const sim = nameGroups(files, 'similar');
  assert.ok(sim.some((g) => g.files.length === 4 && g.key === 'bao cao quy 3'));
  assert.ok(!sim.some((g) => g.files.some((f) => f.p.includes('ketoan'))), 'chuỗi sao lưu không lẫn vào tên gần giống');
  const ser = nameGroups(files, 'series', { keep: 3, now });
  assert.equal(ser.length, 1); assert.equal(ser[0].key, 'ketoan.bak');
  assert.equal(ser[0].files[0].p, 'bk/ketoan_2026-11-09.bak');
  assert.equal(ser[0].files.filter((f) => !f.keep).length, 6); assert.equal(ser[0].waste, 6 * 200000);
  assert.deepEqual(ser[0].health.map((x) => x.k), ['stale', 'small']);
  assert.equal(nameGroups(files, 'series', { keep: 3, now: new Date(2026, 10, 10).getTime() })[0].health.map((x) => x.k).join(), 'small');
  const two = nameGroups([...files, { p: 'bk2/ketoan_2026-11-01.bak', s: 5, m: 1 }, { p: 'bk2/ketoan_2026-11-02.bak', s: 5, m: 1 }], 'series', { now });
  assert.equal(two.length, 2);
  assert.equal(nameGroups([...files, { p: 'bk2/ketoan_2026-11-01.bak', s: 5, m: 1 }], 'series', { now, across: true }).length, 1);
  assert.deepEqual(sortGroups([{ key: 'b', waste: 1, size: 9, files: [{ m: 1 }] }, { key: 'a', waste: 5, size: 1, files: [{ m: 2 }, { m: 3 }] }], 'name').map((g) => g.key), ['a', 'b']);
});

test('CSV chặn công thức, tìm file lấy đủ rồi cắt, dirSizes giới hạn, nhóm tên chạy async', async () => {
  assert.equal(toCsv(['a'], [['=SUM(A1)'], ['+1+2'], ['-x'], ['@cmd'], ['\tx'], [-5], ['-5'], ['+3,5'], ['ok']]),
    "﻿a\r\n'=SUM(A1)\r\n'+1+2\r\n'-x\r\n'@cmd\r\n'\tx\r\n-5\r\n-5\r\n\"+3,5\"\r\nok\r\n");
  // file lớn nằm sau giới hạn vẫn được tìm thấy (sắp trước rồi mới cắt)
  const many = Array.from({ length: 30 }, (_, i) => ({ p: 'd/f' + i + '.txt', s: i, m: 1 }));
  const r = findFiles(many, {}, 5);
  assert.deepEqual(r.map((f) => f.s), [29, 28, 27, 26, 25]); assert.equal(r.total, 30); assert.equal(r.totalSize, 435);
  const t = buildTree('R', Array.from({ length: 10 }, (_, i) => ({ p: 'd' + i + '/x', s: i + 1, m: 1 })));
  assert.deepEqual(Object.keys(dirSizes(t, 4, 3)).sort(), ['d7', 'd8', 'd9']);
  const files = [{ p: 'A/Báo cáo.docx', s: 1, m: 1 }, { p: 'B/Bao cao - Copy.docx', s: 1, m: 2 }, { p: 'B/Bao cao (1).docx', s: 1, m: 3 }];
  for (let i = 0; i < 3000; i++) files.push({ p: `x/tep so ${i}.txt`, s: i, m: i });
  for (const mode of ['name', 'similar', 'series']) {
    const prog = [], a = await nameGroupsAsync(files, mode, {}, { slice: 0.01, onProgress: (d, n) => prog.push([d, n]) });
    assert.deepEqual(a.map((g) => g.files.map((f) => f.p)), nameGroups(files, mode).map((g) => g.files.map((f) => f.p)), mode);
    assert.ok(prog.length > 0 && prog.every(([d, n]) => d <= n), mode + ' tiến độ');
  }
  assert.equal(await nameGroupsAsync(files, 'similar', {}, { slice: 0.01, stop: () => true }), null);
});

test('bài viết: đủ trường, slug không trùng, rel hợp lệ, độ dài tiêu đề / mô tả', () => {
  const ids = new Set(), slugs = { vi: new Set(), en: new Set() };
  for (const a of ARTICLES) {
    assert.ok(!ids.has(a.id), a.id); ids.add(a.id);
    assert.ok(TOPICS.some((t) => t.id === a.topic), a.id + ' topic');
    for (const r of a.rel || []) assert.ok(articleById(r) && r !== a.id, a.id + ' rel ' + r);
    for (const L of ['vi', 'en']) {
      const c = a[L];
      for (const k of ['slug', 'name', 'title', 'desc', 'lead', 'cta']) assert.ok(c[k], `${a.id}.${L}.${k}`);
      assert.match(c.slug, /^[a-z0-9]+(-[a-z0-9]+)*$/, c.slug);
      assert.ok(!slugs[L].has(c.slug), c.slug); slugs[L].add(c.slug);
      assert.ok(c.desc.length <= 170, `${a.id}.${L}.desc ${c.desc.length}`);
      assert.ok(c.title.length <= 95, `${a.id}.${L}.title ${c.title.length}`);
      assert.ok(c.s.length >= 3 && c.faq.length >= 2, a.id + ' nội dung');
    }
    assert.equal(a.vi.s.length, a.en.s.length, a.id + ' số phần vi / en');
  }
  for (const t of TOPICS) assert.ok(ARTICLES.some((a) => a.topic === t.id), t.id);
});

test('trang Bài viết & từng bài: canonical, hreflang cặp, JSON-LD, 404, 301 slug ngôn ngữ kia, CSP', async () => {
  for (const L of ['vi', 'en']) {
    const r = await get(artPath(L));
    assert.equal(r.status, 200);
    assert.equal(r.headers.get('content-security-policy'), CSP);
    const h = await r.text();
    assert.match(h, new RegExp(`<html lang="${L}"`));
    assert.ok(h.includes(`<link rel="canonical" href="https://tfolderaudit.tinsoftware.net${artPath(L)}">`));
    for (const a of ARTICLES) assert.ok(h.includes(`href="${artPath(L, a)}"`), a.id);
    const ld = JSON.parse(h.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/)[1]);
    assert.deepEqual(ld['@graph'].map((x) => x['@type']), ['Organization', 'CollectionPage', 'BreadcrumbList']);
    assert.doesNotMatch(h, /app\.js/);
    assert.match(h, /src="\/nav\.js"/);
  }
  for (const a of ARTICLES) {
    for (const L of ['vi', 'en']) {
      const r = await get(artPath(L, a));
      assert.equal(r.status, 200, artPath(L, a));
      const h = await r.text();
      assert.ok(h.includes(`hreflang="vi" href="https://tfolderaudit.tinsoftware.net${artPath('vi', a)}"`));
      assert.ok(h.includes(`hreflang="en" href="https://tfolderaudit.tinsoftware.net${artPath('en', a)}"`));
      assert.ok(h.includes('<meta property="og:type" content="article">'));
      const ld = JSON.parse(h.match(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/)[1]);
      assert.deepEqual(ld['@graph'].map((x) => x['@type']), ['Organization', 'TechArticle', 'FAQPage', 'BreadcrumbList']);
      assert.equal(ld['@graph'][2].mainEntity.length, a[L].faq.length);
      assert.equal((h.match(/<section class="asec"/g) || []).length, a[L].s.length);
      assert.ok(h.includes(a.web ? 'href="' + (L === 'en' ? '/en' : '/') + '"' : 'tinsoftware.net'), a.id);
    }
  }
  const a = ARTICLES[0], O = 'https://tfolderaudit.tinsoftware.net';
  assert.equal(artPath('vi', a), '/blog/' + a.vi.slug); assert.equal(artPath('en', a), '/en/blog/' + a.en.slug);
  const loc = async (u) => { const r = await get(u); assert.equal(r.status, 301, u); return r.headers.get('location'); };
  assert.equal(await loc('/blog/' + a.en.slug), O + artPath('vi', a));       // slug tiếng Anh dưới /blog
  assert.equal(await loc('/en/blog/' + a.vi.slug), O + artPath('en', a));
  assert.equal(await loc('/bai-viet'), O + '/blog');                          // đường dẫn cũ
  assert.equal(await loc('/bai-viet/' + a.vi.slug), O + '/blog/' + a.vi.slug);
  assert.equal(await loc('/en/guides/' + a.en.slug), O + '/en/blog/' + a.en.slug);
  assert.equal(await loc('/blog/chuyen-muc'), O + '/blog');
  const tp = TOPICS[2];
  assert.equal(topicPath('vi', tp), '/blog/cat/' + tp.slug.vi); assert.equal(topicPath('en', tp), '/en/blog/cat/' + tp.slug.en);
  assert.equal(await loc('/en/blog/cat/' + tp.slug.vi), O + topicPath('en', tp));       // slug ngôn ngữ kia
  assert.equal(await loc('/blog/cat/' + tp.slug.en), O + topicPath('vi', tp));
  assert.equal(await loc('/blog/chuyen-muc/' + tp.slug.vi), O + topicPath('vi', tp));   // đường dẫn cũ
  assert.equal(await loc('/en/blog/category/' + tp.slug.en), O + topicPath('en', tp));
  assert.equal(await loc('/blog/cat'), O + '/blog');
  assert.equal((await get('/blog/cat/khong-co')).status, 404);
  assert.equal((await get('/blog/khong-co-bai-nay')).status, 404);
  assert.equal((await get('/en/blog/nope')).status, 404);
  assert.equal((await get('/blog/chuyen-muc/khong-co')).status, 404);
  assert.equal((await get('/blog', { method: 'POST' })).status, 405);
  for (const t2 of TOPICS) for (const L of ['vi', 'en']) {
    const r = await get(topicPath(L, t2)); assert.equal(r.status, 200, topicPath(L, t2));
    const h = await r.text();
    for (const a2 of ARTICLES.filter((x) => x.topic === t2.id)) assert.ok(h.includes(`href="${artPath(L, a2)}"`));
    assert.ok(h.includes(`<link rel="canonical" href="${O}${topicPath(L, t2)}">`));
    assert.ok(h.includes(`hreflang="${L === 'vi' ? 'en' : 'vi'}" href="${O}${topicPath(L === 'vi' ? 'en' : 'vi', t2)}"`));
    const m = h.match(/<meta name="description" content="([^"]*)">/); assert.ok(m && m[1].length <= 170);
  }
  const home = await (await get('/')).text();
  for (const a2 of ARTICLES) assert.ok(home.includes(`href="${artPath('vi', a2)}"`), 'trang chính liên kết ' + a2.id);
  const llms = await (await get('/llms.txt')).text();
  assert.ok(llms.includes(artPath('vi', a)) && llms.includes(artPath('en', a)));
  const noi = await get(artPath('vi', a), undefined, { TFA_BASIC: { basic: { noindex: true }, zones: null } });
  assert.equal(noi.headers.get('x-robots-tag'), 'noindex, nofollow');
});
