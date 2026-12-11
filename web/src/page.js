// tFolderAudit web – trang chính (vi: "/", en: "/en"). Dựng sẵn trên Worker; phần quét chạy trên trình duyệt (/app.js + /dirscan.js).
// Chữ giao diện trong T – chữ của app.js nằm ở T[lang].app, truyền qua <script type="application/json" id="cfg">.
import { ic } from './icons.js';

export const INTRO_URL = 'https://tinsoftware.net/app/tfolderaudit';
export const INTRO_URL_EN = 'https://tinsoftware.net/en/app/tfolderaudit';
export const SITE = 'https://tfolderaudit.tinsoftware.net';
export const VERSION = '0.1.0';
// script chỉ từ chính trang (app.js, dirscan.js, theme.js) – báo cáo in mở cửa sổ about:blank nên cho 'unsafe-inline' ở style
export const CSP = "default-src 'self'; img-src 'self' data: blob:; style-src 'self' 'unsafe-inline'; font-src 'self'; script-src 'self'; connect-src 'self'; frame-ancestors 'none'; base-uri 'none'; form-action 'self'; object-src 'none'";

export const T = {
  vi: {
    lang: 'vi',
    title: 'tFolderAudit • Phân tích dung lượng thư mục ngay trên trình duyệt',
    desc: 'Quét thư mục ngay trên trình duyệt: dung lượng từng thư mục, bản đồ dung lượng, file lớn, loại & tuổi file, file trùng, so sánh lần quét – không tải file lên máy chủ. Phân quyền NTFS, quét theo lịch, email: dùng bản máy tính tFolderAudit.',
    sub: 'Bản web',
    h1: 'Phân tích dung lượng thư mục',
    lead: 'Chọn một thư mục trên máy (hoặc ổ mạng đã gắn ký tự ổ) – xem ngay thư mục nào chiếm chỗ, file nào lớn, file nào trùng. Mọi thứ xử lý trên máy bạn.',
    langBtn: 'English',
    theme: 'Sáng / tối',
    about: 'Giới thiệu tFolderAudit',
    deskH: 'Cần nhiều hơn? Dùng bản máy tính',
    desk: [
      'Phân quyền NTFS, chủ sở hữu, Active Directory, thư mục chia sẻ, file đang mở',
      'Quét cả ổ đĩa & ổ mạng hàng triệu file, dung lượng thực trên đĩa, BitLocker / Shadow Copy / hạn mức',
      'Quét theo lịch, cảnh báo & gửi báo cáo qua email theo từng đơn vị, sao chép / sắp xếp / dọn file trùng',
    ],
    deskBtn: 'TẢI BẢN MÁY TÍNH',
    deskNote: 'Windows – dùng thử 30 ngày các tính năng Pro',
    privacy: 'Chính sách riêng tư',
    terms: 'Điều khoản',
    noStore: 'Bản web đọc thư mục ngay trên trình duyệt – không tải file, tên file hay kết quả lên máy chủ. Lần quét chỉ lưu bản tóm tắt trên trình duyệt này để so sánh.',
    app: {
      pick: 'CHỌN THƯ MỤC', rescan: 'Quét lại', stop: 'Dừng',
      noPicker: 'Trình duyệt này chọn thư mục bằng hộp tải lên (chỉ đọc danh sách file, không gửi đi). Chrome / Edge trên máy tính quét nhanh hơn và quét lại được.',
      scanning: 'Đang quét…', files: 'file', empty: 'Chưa quét thư mục nào. Bấm CHỌN THƯ MỤC ở trên.', saved: 'Đã lưu {n} lần quét trước để so sánh.',
      stopped: 'Đã dừng giữa chừng – kết quả chỉ gồm phần đã quét, không lưu để so sánh.',
      tabs: { tong: 'Tổng quan', cay: 'Cây thư mục', map: 'Bản đồ', lon: 'File lớn', loai: 'Loại & tuổi', tim: 'Tìm file', trung: 'File trùng', so: 'So sánh' },
      stFolder: 'Thư mục', stSize: 'Dung lượng', stFiles: 'File', stDirs: 'Thư mục con', stAt: 'Quét lúc', stTime: 'Thời gian quét', sec: 'giây',
      errs: '{n} mục không đọc được (thiếu quyền / đang bị khoá) – bỏ qua.',
      topDirs: 'Thư mục lớn nhất', byType: 'Theo loại file', byAge: 'Theo tuổi (ngày sửa gần nhất)', ageNote: 'File lâu không sửa là ứng viên để lưu trữ (archive) hoặc dọn dẹp.',
      topExt: 'Đuôi file chiếm nhiều nhất', ext: 'Đuôi', noExt: '(không đuôi)', group: 'Nhóm', count: 'Số file',
      csvDirs: 'CSV thư mục', csvFiles: 'CSV mọi file', csv: 'CSV', report: 'Báo cáo / In PDF',
      expand: 'Mở 2 cấp', collapse: 'Thu gọn', colDir: 'Thư mục', colSize: 'Dung lượng', colPct: '% thư mục cha', colFiles: 'File', colNew: 'Sửa gần nhất',
      more: '… còn {n} thư mục nhỏ hơn', own: 'File nằm ngay trong thư mục', noSub: 'Thư mục không có thư mục con.',
      looseFiles: 'File lẻ', mapHint: 'Bấm một ô để đi vào thư mục đó.',
      top200: '200 file lớn nhất · cộng lại {s}', colFile: 'File', colType: 'Loại', colDate: 'Ngày sửa', none: 'Không có file nào.',
      fName: 'Tên chứa / mẫu', fNamePh: 'VD: hop dong hoặc *.bak', fExt: 'Đuôi', fExtPh: 'VD: mp4, mkv', fCat: 'Nhóm', all: 'Tất cả',
      fMin: 'Cỡ từ (MB)', fMax: 'Cỡ tới (MB)', fBefore: 'Không sửa từ', find: 'Tìm', found: '{n} file · {s}', max2000: ' (hiện tối đa 2.000)',
      dupIntro: 'Tìm các file giống hệt nhau (cùng cỡ, cùng mã SHA-256) ở mọi nơi trong thư mục đã quét.', dupMin: 'Bỏ qua file nhỏ hơn',
      dupGo: 'TÌM FILE TRÙNG', dupNote: 'File trên 512 MB so khớp theo 16 đoạn mẫu. Chỉ đọc file, không xoá gì – dọn trùng tự động có ở bản máy tính.',
      dupHead: 'Đọc phần đầu file', dupFull: 'Băm cả file', dupRead: 'Đọc nội dung file để băm SHA-256 – file lớn cần thời gian.',
      dupRes: '{n} nhóm trùng · lãng phí {s}', dupAgain: 'Tìm lại', dupRow: '× {n} file · lãng phí {s}',
      cmpNone: 'Chưa có lần quét trước của thư mục {r}. Mỗi lần quét xong, bản tóm tắt (dung lượng từng thư mục, tới 4 cấp) được lưu trên trình duyệt này – lần sau quét lại sẽ so sánh được.',
      cmpOld: 'Lần cũ', cmpNew: 'Lần mới', cmpNow: 'Lần quét này', cmpGo: 'SO SÁNH', cmpDel: 'Xoá các lần đã lưu', cmpDelQ: 'Xoá mọi lần quét đã lưu của thư mục này?',
      cmpChg: 'Thay đổi', cmpNoChg: 'Không thư mục nào thay đổi.', cmpNew0: 'chưa có', cmpGone: 'đã xoá',
      rTitle: 'Báo cáo dung lượng thư mục', rAt: 'quét lúc', rSum: 'Tổng quan', rMap: 'Bản đồ dung lượng', rDirs: 'Thư mục (2 cấp)', rTop: '50 file lớn nhất', rCopies: 'Số bản',
      rDup: 'File trùng ({n} nhóm, lãng phí {s})', rErr: 'Không đọc được',
      rFoot: 'Tạo bởi tFolderAudit bản web – xử lý trên máy người dùng, không tải file lên máy chủ. Phân quyền NTFS, chủ sở hữu, quét theo lịch: tFolderAudit bản máy tính – F.tinsoftware.net',
    },
  },
  en: {
    lang: 'en',
    title: 'tFolderAudit • Folder size analyzer in your browser',
    desc: 'Scan a folder right in your browser: size per folder, treemap, largest files, file types & ages, duplicate files, compare scans – nothing is uploaded. For NTFS permissions, scheduled scans and e-mail reports use the tFolderAudit desktop app.',
    sub: 'Web',
    h1: 'Folder size analyzer',
    lead: 'Pick a folder on your computer (or a mapped network drive) – see at once which folders take up space, which files are large and which are duplicates. Everything runs on your device.',
    langBtn: 'Tiếng Việt',
    theme: 'Light / dark',
    about: 'About tFolderAudit',
    deskH: 'Need more? Use the desktop app',
    desk: [
      'NTFS permissions, owners, Active Directory, shared folders, open files',
      'Whole drives & network shares with millions of files, size on disk, BitLocker / Shadow Copy / quotas',
      'Scheduled scans, alerts & per-department e-mail reports, copy / organize / clean up duplicates',
    ],
    deskBtn: 'GET THE DESKTOP APP',
    deskNote: 'Windows – 30-day trial of Pro features',
    privacy: 'Privacy policy',
    terms: 'Terms',
    noStore: 'The web version reads the folder inside your browser – no files, file names or results are uploaded. Scans keep only a summary in this browser for comparison.',
    app: {
      pick: 'PICK A FOLDER', rescan: 'Scan again', stop: 'Stop',
      noPicker: 'This browser picks folders through an upload box (only the file list is read, nothing is sent). Chrome / Edge on a computer scan faster and can rescan.',
      scanning: 'Scanning…', files: 'files', empty: 'No folder scanned yet. Press PICK A FOLDER above.', saved: '{n} earlier scans saved for comparison.',
      stopped: 'Stopped part-way – results only cover what was scanned and are not saved for comparison.',
      tabs: { tong: 'Overview', cay: 'Folder tree', map: 'Treemap', lon: 'Largest files', loai: 'Types & ages', tim: 'Find files', trung: 'Duplicates', so: 'Compare' },
      stFolder: 'Folder', stSize: 'Size', stFiles: 'Files', stDirs: 'Subfolders', stAt: 'Scanned at', stTime: 'Scan time', sec: 's',
      errs: '{n} items could not be read (no permission / locked) – skipped.',
      topDirs: 'Largest folders', byType: 'By file type', byAge: 'By age (last modified)', ageNote: 'Files not modified for a long time are candidates for archiving or clean-up.',
      topExt: 'Extensions using the most space', ext: 'Extension', noExt: '(none)', group: 'Group', count: 'Files',
      csvDirs: 'Folders CSV', csvFiles: 'All files CSV', csv: 'CSV', report: 'Report / Print PDF',
      expand: 'Expand 2 levels', collapse: 'Collapse', colDir: 'Folder', colSize: 'Size', colPct: '% of parent', colFiles: 'Files', colNew: 'Last modified',
      more: '… {n} smaller folders', own: 'Files directly in this folder', noSub: 'This folder has no subfolders.',
      looseFiles: 'Loose files', mapHint: 'Click a tile to drill into that folder.',
      top200: '200 largest files · {s} in total', colFile: 'File', colType: 'Type', colDate: 'Modified', none: 'No files.',
      fName: 'Name contains / pattern', fNamePh: 'e.g. contract or *.bak', fExt: 'Extensions', fExtPh: 'e.g. mp4, mkv', fCat: 'Group', all: 'All',
      fMin: 'Size from (MB)', fMax: 'Size to (MB)', fBefore: 'Not modified since', find: 'Find', found: '{n} files · {s}', max2000: ' (showing up to 2,000)',
      dupIntro: 'Find identical files (same size, same SHA-256) anywhere in the scanned folder.', dupMin: 'Skip files smaller than',
      dupGo: 'FIND DUPLICATES', dupNote: 'Files over 512 MB are matched on 16 sample blocks. Files are only read, nothing is deleted – automatic clean-up is in the desktop app.',
      dupHead: 'Reading file starts', dupFull: 'Hashing whole files', dupRead: 'Reading file contents for SHA-256 – large files take time.',
      dupRes: '{n} duplicate groups · {s} wasted', dupAgain: 'Search again', dupRow: '× {n} files · {s} wasted',
      cmpNone: 'No earlier scan of {r} yet. After each scan a summary (size of each folder, up to 4 levels) is saved in this browser – scan again later to compare.',
      cmpOld: 'Older', cmpNew: 'Newer', cmpNow: 'This scan', cmpGo: 'COMPARE', cmpDel: 'Delete saved scans', cmpDelQ: 'Delete all saved scans of this folder?',
      cmpChg: 'Change', cmpNoChg: 'No folder changed.', cmpNew0: 'new', cmpGone: 'removed',
      rTitle: 'Folder size report', rAt: 'scanned', rSum: 'Summary', rMap: 'Treemap', rDirs: 'Folders (2 levels)', rTop: '50 largest files', rCopies: 'Copies',
      rDup: 'Duplicates ({n} groups, {s} wasted)', rErr: 'Unreadable',
      rFoot: 'Created by tFolderAudit web – processed on the user’s device, nothing uploaded. NTFS permissions, owners, scheduled scans: tFolderAudit desktop app – F.tinsoftware.net',
    },
  },
};

const esc = (x) => String(x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

/** Chưa mở công khai: noindex (robots.txt cũng chặn) – bật khi ra mắt, đồng thời chuyển link ngắn F. sang SHORT_DOMAINS bên tVietCalendar */
export const PUBLIC = false;

export function renderPage(lang) {
  const t = T[lang] || T.vi;
  const other = lang === 'en' ? '/' : '/en';
  const intro = lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  const canon = SITE + (lang === 'en' ? '/en' : '/');
  const cfg = JSON.stringify({ lang: t.lang, ...t.app, intro }).replace(/</g, '\\u003c');
  return `<!doctype html>
<html lang="${t.lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(t.title)}</title><meta name="description" content="${esc(t.desc)}">${PUBLIC ? '' : '<meta name="robots" content="noindex">'}
<link rel="canonical" href="${canon}"><link rel="alternate" hreflang="vi" href="${SITE}/"><link rel="alternate" hreflang="en" href="${SITE}/en">
<meta property="og:title" content="${esc(t.title)}"><meta property="og:description" content="${esc(t.desc)}"><meta property="og:url" content="${canon}">
<link rel="icon" href="/favicon.svg" type="image/svg+xml"><link rel="preload" href="/fonts/exo2-lat.woff2" as="font" type="font/woff2" crossorigin><link rel="preload" href="/fonts/exo2-vi.woff2" as="font" type="font/woff2" crossorigin><link rel="stylesheet" href="/fonts/eco.css"><link rel="stylesheet" href="/app.css">
<script src="/theme.js"></script></head><body>
<header><a class="brand" href="${lang === 'en' ? '/en' : '/'}"><img src="/favicon.svg" alt=""><span><b>t</b><i>FolderAudit</i><small>${esc(t.sub)}</small></span></a>
<nav class="eco-ics"><a class="eco-ic" href="${other}" title="${esc(t.langBtn)}" aria-label="${esc(t.langBtn)}">${ic('languages')}</a><button class="eco-ic" id="th" type="button" title="${esc(t.theme)}" aria-label="${esc(t.theme)}">${ic('sun')}</button><a class="eco-ic" href="${intro}" title="${esc(t.about)}" aria-label="${esc(t.about)}">${ic('info')}</a></nav></header>
<main><h1>${esc(t.h1)}</h1><p class="lead">${esc(t.lead)}</p>
<section class="box" id="app"><noscript>JavaScript</noscript></section>
<p class="rights">${ic('shield-check')}<span>${esc(t.noStore)}</span></p>
<section class="box desk"><h2>${ic('laptop')}${esc(t.deskH)}</h2><ul>${t.desk.map((x) => '<li>' + esc(x) + '</li>').join('')}</ul>
<div class="row"><a class="btn pri" href="${intro}">${ic('download')}<span>${esc(t.deskBtn)}</span></a><span class="note">${esc(t.deskNote)}</span></div></section></main>
<footer><a href="https://tinsoftware.net">tinsoftware</a> · <a href="/privacy">${esc(t.privacy)}</a> · <a href="/terms">${esc(t.terms)}</a></footer>
<script type="application/json" id="cfg">${cfg}</script>
<script type="module" src="/app.js"></script>
</body></html>`;
}
