// tFolderAudit web – Cloudflare Worker (tfolderaudit.tinsoftware.net). Trang vi "/" · en "/en" dựng sẵn; việc quét chạy hết trên
// trình duyệt (public/app.js + public/dirscan.js) – Worker không nhận file hay tên file. API: GET /api/v1/status.
import { renderPage, INTRO_URL, PUBLIC, VERSION, CSP } from './page.js';

// file chính của Worker chỉ được xuất handler (export default) – hằng số để ở page.js

const SEC = {
  'X-Content-Type-Options': 'nosniff',
  'Referrer-Policy': 'strict-origin-when-cross-origin',
  'X-Frame-Options': 'DENY',
  'Permissions-Policy': 'camera=(), microphone=(), geolocation=()',
};

const json = (obj, status = 200) => new Response(JSON.stringify(obj), {
  status,
  headers: { 'Content-Type': 'application/json; charset=utf-8', 'Cache-Control': 'no-store', ...SEC },
});

export default {
  async fetch(req, env = {}) {
    const url = new URL(req.url);
    const p = url.pathname.replace(/\/+$/, '') || '/';
    if (p === '/api/v1/status') return json({ ok: true, version: VERSION, public: PUBLIC });
    if (p.startsWith('/api/')) return json({ ok: false, code: 'notfound' }, 404);
    // chính sách & điều khoản: dùng chung trang của tFolderAudit trên tinsoftware.net
    if (p === '/privacy' || p === '/terms') return Response.redirect(INTRO_URL + p, 302);
    if (p === '/' || p === '/en') {
      if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method not allowed', { status: 405 });
      const h = { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'public, max-age=300', 'Content-Security-Policy': CSP, ...SEC };
      if (!PUBLIC) h['X-Robots-Tag'] = 'noindex';
      return new Response(renderPage(p === '/en' ? 'en' : 'vi'), { headers: h });
    }
    if (p.startsWith('/en/')) return Response.redirect(url.origin + '/en', 301);
    if (env.ASSETS) return env.ASSETS.fetch(req);
    return new Response('Not found', { status: 404 });
  },
};
