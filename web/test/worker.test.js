// Kiểm thử bản web (không cần mạng): node --test test/
import { test } from 'node:test';
import assert from 'node:assert/strict';
import worker from '../src/worker.js';
import { T, CSP } from '../src/page.js';
import {
  buildTree, findNode, dirSizes, fmtSize, fmtNum, catOf, byCat, byAge, topFiles, findFiles, sameSize, dupGroups, compareSnaps, treemap, toCsv,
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
  assert.equal((sm.match(/<url>/g) || []).length, 2); assert.match(sm, /hreflang="en"/);
  assert.match(await (await get('/llms.txt')).text(), /# tFolderAudit/);
});

test('đường dẫn khác: status, chính sách, /en/… , 404 API', async () => {
  const s = await (await get('/api/v1/status')).json();
  assert.equal(s.ok, true); assert.equal(s.index, true);
  assert.equal((await get('/api/x')).status, 404);
  const pr = await get('/privacy');
  assert.equal(pr.status, 302);
  assert.equal(pr.headers.get('location'), 'https://tinsoftware.net/app/tfolderaudit/privacy');
  assert.equal((await get('/en/abc')).headers.get('location'), 'https://tfolderaudit.tinsoftware.net/en');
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
