// tFolderAudit web – Cloudflare Worker (tfolderaudit.tinsoftware.net). Trang vi "/" · en "/en" dựng sẵn; việc quét chạy hết trên
// trình duyệt (public/app.js + public/dirscan.js) – Worker không nhận file hay tên file.
// Cấu hình quản trị: tVietCalendar › Quản trị › tFolderAudit › Thiết lập (SEO, index, ads.txt, mã chèn, khu vực chèn) – đọc
// GET https://tvietcalendar.tinsoftware.net/api/site?id=tfa (dùng chung với bản web tVideoAuto ?id=tva) (nhớ đệm 60 giây; lỗi mạng → bản đang có / mặc định).
// Đường dẫn: / · /en · /robots.txt · /sitemap.xml · /ads.txt · /llms.txt · /api/v1/status · /privacy /terms → tinsoftware.net.
// File chính chỉ export default (Workers không cho xuất hằng số) – hằng số ở page.js.
import { renderPage, robotsTxt, sitemapXml, llmsTxt, cspFor, INTRO_URL, VERSION } from './page.js';

const SEC = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'X-Frame-Options': 'DENY',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=()',
};
const BASIC_URL = 'https://tvietcalendar.tinsoftware.net/api/site?id=tfa';
const TTL = 60_000;
let cache = { at: 0, v: null };

const json = (obj, status = 200) => new Response(JSON.stringify(obj), {
  status,
  headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...SEC },
});
const text = (body, type, extra = {}) => new Response(body, { headers: { 'Content-Type': type + '; charset=utf-8', 'Cache-Control': 'public, max-age=300', ...SEC, ...extra } });

/** Cấu hình quản trị { basic, zones } – env.TVIET (service binding, tuỳ chọn) hoặc fetch; env.TFA_BASIC (kiểm thử) = đối tượng sẵn */
async function admin(env) {
  if (env.TFA_BASIC) return env.TFA_BASIC;
  if (cache.v && Date.now() - cache.at < TTL) return cache.v;
  try {
    const req = new Request(BASIC_URL, { headers: { accept: 'application/json' } });
    const r = env.TVIET ? await env.TVIET.fetch(req) : await fetch(req, { cf: { cacheTtl: 60, cacheEverything: true } });
    if (!r.ok) throw new Error('HTTP ' + r.status);
    const j = await r.json();
    cache = { at: Date.now(), v: { basic: j.basic && typeof j.basic === 'object' ? j.basic : {}, zones: j.zones || null } };
  } catch (e) {
    console.log('sitebasic', String(e && e.message));
    if (!cache.v) cache = { at: Date.now() - TTL + 10_000, v: { basic: {}, zones: null } }; // thử lại sau 10 giây
  }
  return cache.v;
}

export default {
  async fetch(req, env = {}) {
    const url = new URL(req.url);
    const p = url.pathname.replace(/\/+$/, '') || '/';
    if (p === '/api/v1/status') { const a = await admin(env); return json({ ok: true, version: VERSION, index: !a.basic.noindex }); }
    if (p.startsWith('/api/')) return json({ ok: false, code: 'notfound' }, 404);
    // chính sách & điều khoản: dùng chung trang của tFolderAudit trên tinsoftware.net
    if (p === '/privacy' || p === '/terms') return Response.redirect(INTRO_URL + p, 302);
    if (p === '/robots.txt') return text(robotsTxt((await admin(env)).basic), 'text/plain');
    if (p === '/sitemap.xml') return text(sitemapXml((await admin(env)).basic), 'application/xml');
    if (p === '/llms.txt') return text(llmsTxt(), 'text/plain');
    if (p === '/ads.txt') { const a = (await admin(env)).basic.adsTxt; return a ? text(String(a).trim() + '\n', 'text/plain') : new Response('Not found', { status: 404 }); }
    if (p === '/' || p === '/en') {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
      const { basic, zones } = await admin(env);
      const h = { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'public, max-age=120', 'Content-Security-Policy': cspFor(basic, zones), ...SEC };
      if (basic.noindex) h['X-Robots-Tag'] = 'noindex, nofollow';
      return new Response(renderPage(p === '/en' ? 'en' : 'vi', basic, zones), { headers: h });
    }
    if (p.startsWith('/en/')) return Response.redirect(url.origin + '/en', 301);
    if (env.ASSETS) return env.ASSETS.fetch(req);
    return new Response('Not found', { status: 404 });
  },
};
