// tFolderAudit web – trang chính (vi: "/", en: "/en"). Dựng sẵn trên Worker; phần quét chạy trên trình duyệt (/app.js + /dirscan.js).
// Chữ giao diện trong T – chữ của app.js nằm ở T[lang].app, truyền qua <script type="application/json" id="cfg">.
import { ic } from './icons.js';
import { ARTICLES, TOPICS, ART_UI, artPath, topicPath, homeGuidesHtml } from './articles.js';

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
    theme: 'Sáng / tối', guides: 'Blog',
    about: 'Giới thiệu tFolderAudit',
    deskH: 'Cần nhiều hơn? Dùng bản máy tính',
    desk: [
      'Phân quyền NTFS, chủ sở hữu, Active Directory, thư mục chia sẻ, file đang mở',
      'Quét cả ổ đĩa & ổ mạng hàng triệu file, dung lượng thực trên đĩa, BitLocker / Shadow Copy / hạn mức',
      'Quét theo lịch, cảnh báo & gửi báo cáo qua email theo từng đơn vị, sao chép / sắp xếp / dọn file trùng',
    ],
    deskBtn: 'TẢI BẢN MÁY TÍNH',
    deskNote: 'Windows – dùng thử 30 ngày các tính năng Pro',
    keywords: 'phân tích dung lượng thư mục, xem dung lượng thư mục, thư mục nào nặng nhất, tìm file lớn, tìm file trùng, tìm file trùng tên, dọn file sao lưu cũ, treemap dung lượng, dọn ổ đĩa, kiểm tra dung lượng ổ mạng, folder size, tFolderAudit',
    plat: 'Có trên', platNote: 'Bản máy tính Windows · macOS · Linux và bản web',
    faqH: 'Hỏi đáp',
    faq: [
      ['Bản web tFolderAudit có tải file của tôi lên máy chủ không?', 'Không. Thư mục bạn chọn được đọc ngay trên trình duyệt; tên file, cỡ, nội dung và kết quả không gửi đi đâu. Chỉ bản tóm tắt dung lượng từng thư mục (để so sánh lần sau) được lưu trên chính trình duyệt này.'],
      ['Làm sao biết thư mục nào chiếm nhiều dung lượng nhất?', 'Bấm CHỌN THƯ MỤC, chọn thư mục cần xem rồi xem thẻ Tổng quan (thư mục lớn nhất), Cây thư mục (mở từng cấp, % so với thư mục cha) hoặc Bản đồ (mỗi ô là một thư mục, ô càng to càng nặng – bấm để đi vào trong).'],
      ['Tìm file trùng lặp bằng cách nào?', 'Thẻ File trùng so các file cùng cỡ rồi tính mã SHA-256 để chắc chắn giống hệt nhau, cho biết mỗi nhóm lãng phí bao nhiêu. Bản web chỉ đọc, không xoá; dọn trùng tự động có ở bản máy tính.'],
      ['Tìm file trùng tên, tên gần giống hoặc các bản sao lưu cũ được không?', 'Được. Ở thẻ File trùng chọn Kiểu tìm: Trùng tên (cùng tên ở thư mục khác nhau), Tên gần giống ("Báo cáo (1)", "Báo cáo - Copy", "Báo cáo final"…) hoặc Chuỗi bản sao lưu (ketoan_2026-12-01.bak, site_20261201.zip…) – cho biết bản nào ngoài số bản cần giữ, dung lượng giải phóng được và cảnh báo khi sao lưu ngừng chạy, thiếu bản hoặc có bản nhỏ bất thường.'],
      ['Dùng trên trình duyệt nào?', 'Chrome hoặc Edge trên máy tính là tốt nhất (chọn thư mục trực tiếp, quét lại một chạm). Firefox, Safari chọn thư mục qua hộp tải lên – vẫn chỉ đọc trên máy, không gửi đi. Điện thoại hầu như chưa hỗ trợ chọn thư mục.'],
      ['Quét được ổ mạng, thư mục chia sẻ không?', 'Được nếu ổ mạng đã gắn ký tự ổ (VD Z:) và trình duyệt cho chọn; tốc độ phụ thuộc mạng. Ổ hàng triệu file, cả ổ C:\\ hoặc thư mục hệ thống nên dùng bản máy tính.'],
      ['Bản web khác bản máy tính tFolderAudit thế nào?', 'Trình duyệt chỉ đọc được tên, cỡ, ngày sửa của file. Phân quyền NTFS, chủ sở hữu, Active Directory, thư mục chia sẻ, file đang mở, dung lượng thực trên đĩa, quét theo lịch, cảnh báo và gửi báo cáo qua email chỉ có ở bản máy tính.'],
      ['Có mất phí không?', 'Bản web miễn phí. Bản máy tính dùng thử 30 ngày các tính năng Pro, sau đó phần cơ bản vẫn miễn phí.'],
    ],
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
      dupGo: 'TÌM FILE TRÙNG', dupNote: 'File trên 64 MB so khớp theo 16 đoạn mẫu (lấy mẫu – chưa xác minh toàn bộ). Chỉ đọc file, không xoá gì – dọn trùng tự động có ở bản máy tính.',
      dupHead: 'Đọc phần đầu file', dupFull: 'Băm cả file', dupRead: 'Đọc nội dung file để băm SHA-256 – file lớn cần thời gian.',
      dupMode: 'Kiểu tìm', dm_content: 'Trùng nội dung (SHA-256)', dm_name: 'Trùng tên (khác thư mục)', dm_similar: 'Tên gần giống', dm_series: 'Chuỗi bản sao lưu / phiên bản',
      dupSim: 'Giống ≥', dupKeep: 'Giữ mỗi chuỗi', keepN: '{n} bản mới nhất', dupSort: 'Sắp xếp',
      ds_waste: 'Lãng phí nhiều nhất', ds_name: 'Tên', ds_size: 'Cỡ file lớn nhất', ds_date: 'Mới nhất', ds_count: 'Nhiều bản nhất',
      dupIntro_name: 'Tìm file cùng tên nằm ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt).',
      dupIntro_similar: 'Tìm file tên gần giống: bỏ dấu, ký tự ngăn cách và đuôi kiểu bản sao ("Copy", "(1)", "final", "_v2"…) rồi so độ giống tên.',
      dupIntro_series: 'Tìm chuỗi bản sao lưu / phiên bản: cùng gốc tên, khác ngày (2026-12-01, 20261201_2300, 01-12-2026…) hoặc số phiên bản (_v2, (3), .001, .bak); đề xuất bản có thể dọn và kiểm tra sức khoẻ sao lưu.',
      dupNoteName: 'Chỉ dùng tên, cỡ, ngày từ lần quét – không đọc nội dung nên rất nhanh. Bản máy tính (PRO): chính sách GFS / theo tuổi, kiểm tra theo lịch, email cảnh báo, dọn bằng Cách ly / Thùng rác.',
      whyNameSame: 'cùng tên · cùng cỡ (nhiều khả năng trùng)', whyNameDiff: 'cùng tên · khác cỡ (nội dung khác nhau)', whySim: 'tên giống {n}%', whySameSize: ' · cùng cỡ', whySeriesOk: 'đều đặn',
      serRes: '{n} chuỗi · {x} bản ngoài chính sách · giải phóng được {s} · {w} chuỗi cần chú ý', serRow: '× {n} bản · giải phóng được {s}',
      serNote: 'Mỗi thư mục là một chuỗi riêng; mốc lấy từ tên file, không có thì ngày sửa. Bản gạch ngang = ngoài chính sách giữ (có thể dọn).',
      hStale: 'bản mới nhất đã {a} ngày (thường {p} một lần) – lịch sao lưu có thể đã ngừng', hDaily: 'mỗi ngày', hDays: '{n} ngày',
      hGap: 'thiếu khoảng {n} lần sao lưu', hSmall: 'bản {d} nhỏ bất thường ({s} so với thường {m}) – có thể hỏng',
      inName: '(trong tên)', keepTag: 'giữ', outTag: 'ngoài chính sách', copyTag: 'bản trùng',
      hashSampled: 'lấy mẫu 16 đoạn – chưa xác minh toàn bộ nội dung', moreFiles: '… và {n} file khác (CSV có đủ)', dupNameRun: 'Đang so tên file',
      cmpPartial: 'Lần quét này đã dừng giữa chừng nên không đưa vào so sánh – quét lại trọn vẹn để so.', mapAria: 'Bản đồ dung lượng {d} – {s}',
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
    theme: 'Light / dark', guides: 'Blog',
    about: 'About tFolderAudit',
    deskH: 'Need more? Use the desktop app',
    desk: [
      'NTFS permissions, owners, Active Directory, shared folders, open files',
      'Whole drives & network shares with millions of files, size on disk, BitLocker / Shadow Copy / quotas',
      'Scheduled scans, alerts & per-department e-mail reports, copy / organize / clean up duplicates',
    ],
    deskBtn: 'GET THE DESKTOP APP',
    deskNote: 'Windows – 30-day trial of Pro features',
    keywords: 'folder size analyzer, disk usage, find large files, find duplicate files, treemap, disk space, network drive size, tFolderAudit',
    plat: 'Available on', platNote: 'Desktop app for Windows · macOS · Linux and the web version',
    faqH: 'FAQ',
    faq: [
      ['Does the tFolderAudit web version upload my files?', 'No. The folder you pick is read inside your browser; file names, sizes, contents and results are never sent anywhere. Only a per-folder size summary (for comparing later scans) is kept in this browser.'],
      ['How do I see which folders use the most space?', 'Press PICK A FOLDER, choose the folder, then look at Overview (largest folders), Folder tree (expand level by level, % of parent) or Treemap (each tile is a folder – bigger is heavier; click to drill in).'],
      ['How are duplicate files found?', 'The Duplicates tab compares files of the same size, then computes SHA-256 to confirm they are identical, and shows how much space each group wastes. The web version only reads – automatic clean-up is in the desktop app.'],
      ['Can it find files with the same or similar names, or old backup copies?', 'Yes. In the Duplicates tab choose a Mode: Same name (same name in different folders), Similar names ("Report (1)", "Report - Copy", "Report final"…) or Backup series (db_2026-12-01.bak, site_20261201.zip…) – it shows which copies are beyond the number to keep, how much space can be freed, and warns when backups stopped, are missing or a copy is unusually small.'],
      ['Which browsers are supported?', 'Chrome or Edge on a computer work best (direct folder picking, one-click rescan). Firefox and Safari pick folders through an upload box – still read locally, nothing is sent. Most phones cannot pick folders yet.'],
      ['Can it scan network drives and shares?', 'Yes, if the share is mapped to a drive letter (e.g. Z:) and the browser lets you pick it; speed depends on the network. For drives with millions of files, a whole C:\\ drive or system folders, use the desktop app.'],
      ['How is the web version different from the desktop app?', 'A browser can only read file names, sizes and modified dates. NTFS permissions, owners, Active Directory, shares, open files, size on disk, scheduled scans, alerts and e-mail reports are desktop-only.'],
      ['Is it free?', 'The web version is free. The desktop app includes a 30-day trial of Pro features; the basics stay free afterwards.'],
    ],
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
      dupGo: 'FIND DUPLICATES', dupNote: 'Files over 64 MB are matched on 16 sample blocks (sampled – not fully verified). Files are only read, nothing is deleted – automatic clean-up is in the desktop app.',
      dupHead: 'Reading file starts', dupFull: 'Hashing whole files', dupRead: 'Reading file contents for SHA-256 – large files take time.',
      dupMode: 'Mode', dm_content: 'Same content (SHA-256)', dm_name: 'Same name (different folders)', dm_similar: 'Similar names', dm_series: 'Backup / version series',
      dupSim: 'Similar ≥', dupKeep: 'Keep per series', keepN: '{n} newest', dupSort: 'Sort',
      ds_waste: 'Most wasted', ds_name: 'Name', ds_size: 'Largest file', ds_date: 'Newest', ds_count: 'Most copies',
      dupIntro_name: 'Find files with the same name in different folders (ignoring case and Vietnamese accents).',
      dupIntro_similar: 'Find files with similar names: ignores accents, separators and copy suffixes ("Copy", "(1)", "final", "_v2"…) and compares name similarity.',
      dupIntro_series: 'Find backup / version series: same base name, different date (2026-12-01, 20261201_2300, 01-12-2026…) or version number (_v2, (3), .001, .bak); suggests copies that can be cleaned up and checks backup health.',
      dupNoteName: 'Uses only name, size and date from the scan – no content is read, so it is very fast. Desktop app (PRO): GFS / age policies, scheduled checks, email alerts, clean-up via Quarantine / Recycle Bin.',
      whyNameSame: 'same name · same size (likely duplicates)', whyNameDiff: 'same name · different size (content differs)', whySim: 'names {n}% similar', whySameSize: ' · same size', whySeriesOk: 'regular',
      serRes: '{n} series · {x} copies outside policy · {s} can be freed · {w} series need attention', serRow: '× {n} copies · {s} can be freed',
      serNote: 'Each folder is its own series; the timestamp comes from the file name, otherwise the modified date. Struck-through copies are outside the retention policy (can be cleaned up).',
      hStale: 'newest copy is {a} days old (usually {p}) – the backup schedule may have stopped', hDaily: 'daily', hDays: 'every {n} days',
      hGap: 'about {n} backups missing', hSmall: 'copy {d} is unusually small ({s} vs. usual {m}) – may be corrupt',
      inName: '(in name)', keepTag: 'keep', outTag: 'outside policy', copyTag: 'duplicate',
      hashSampled: 'sampled (16 blocks) – not fully verified', moreFiles: '… and {n} more files (all in the CSV)', dupNameRun: 'Comparing file names',
      cmpPartial: 'This scan was stopped part-way, so it is not offered for comparison – run a full scan to compare.', mapAria: 'Treemap of {d} – {s}',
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

export const esc = (x) => String(x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

/** Host https:// xuất hiện trong mã chèn (src/href) – mở CSP đúng các host này (giống src/basic.js bên tinsoftware.net) */
export function codeHosts(code) {
  const out = new Set();
  for (const m of String(code || '').matchAll(/\b(?:src|href)\s*=\s*["']?(https:\/\/[a-z0-9.-]+\.[a-z]{2,})(?:[/:"'\s>]|$)/gi)) out.add(m[1].toLowerCase());
  return [...out].slice(0, 20);
}
/** CSP theo cấu hình quản trị: có mã chèn / khu vực chèn → cho script nội tuyến + đúng các host trong mã (AdSense thêm host phụ) */
export function cspFor(basic = {}, zones = null) {
  const code = [basic.headCode, basic.bodyCode, basic.footCode, zones && zones.top, zones && zones.mid, zones && zones.foot].filter(Boolean).join('\n');
  const inline = !!(basic.headCode || basic.bodyCode || basic.footCode || (zones && zones.js));
  const list = codeHosts(code);
  if (list.some((x) => x.endsWith('googlesyndication.com'))) list.push('https://*.googlesyndication.com', 'https://googleads.g.doubleclick.net', 'https://*.doubleclick.net', 'https://*.adtrafficquality.google', 'https://www.google.com', 'https://*.google.com', 'https://*.google.com.vn', 'https://*.gstatic.com', 'https://*.googleadservices.com', 'https://*.googletagservices.com', 'https://*.googleapis.com');
  const hosts = [...new Set(list)].join(' ');
  if (!hosts && !inline) return CSP;
  const add = { 'script-src': (inline ? " 'unsafe-inline'" : '') + (hosts ? ' ' + hosts : ''), 'img-src': hosts ? ' ' + hosts : '', 'connect-src': hosts ? ' ' + hosts : '' };
  let out = CSP.split(';').map((d) => { const t = d.trim(), n = t.split(/\s+/)[0]; return t + (add[n] || ''); }).join('; ');
  if (hosts) out += '; frame-src ' + hosts;
  return out;
}

/** JSON-LD: WebApplication + FAQPage + Breadcrumb */
function ldJson(t, lang, canon, img) {
  const intro = lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  const org = { '@type': 'Organization', '@id': 'https://www.tinsoftware.net/#org', name: 'tinsoftware', url: 'https://tinsoftware.net' };
  const g = [
    org,
    { '@type': 'WebApplication', '@id': canon + '#app', name: 'tFolderAudit ' + t.sub, url: canon, description: t.desc, inLanguage: t.lang, image: img,
      applicationCategory: 'UtilitiesApplication', operatingSystem: 'Any (Chrome, Edge, Firefox, Safari)', browserRequirements: 'Requires JavaScript',
      isAccessibleForFree: true, offers: { '@type': 'Offer', price: '0', priceCurrency: 'VND' }, publisher: { '@id': org['@id'] }, author: { '@id': org['@id'] },
      isPartOf: { '@type': 'SoftwareApplication', name: 'tFolderAudit', url: intro, applicationCategory: 'UtilitiesApplication', operatingSystem: 'Windows, macOS, Linux' } },
    { '@type': 'FAQPage', '@id': canon + '#faq', mainEntity: t.faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) },
    { '@type': 'BreadcrumbList', itemListElement: [
      { '@type': 'ListItem', position: 1, name: 'tinsoftware', item: lang === 'en' ? 'https://tinsoftware.net/en/' : 'https://tinsoftware.net/' },
      { '@type': 'ListItem', position: 2, name: 'tFolderAudit', item: intro },
      { '@type': 'ListItem', position: 3, name: t.sub, item: canon }] },
  ];
  return JSON.stringify({ '@context': 'https://schema.org', '@graph': g }).replace(/</g, '\\u003c');
}

/**
 * Khung trang dùng chung (trang chính, trang Bài viết, từng bài): head (SEO, og, hreflang, JSON-LD, mã chèn quản trị), thanh đầu, chân trang.
 * o: { t, title, desc, kw, canon, alt: { vi, en }, img, ogType, ld (chuỗi JSON-LD), other (đường dẫn trang ngôn ngữ kia), main, tail, basic, zones }
 */
export function shell(o) {
  const { t, basic = {}, zones = null } = o, vi = t.lang === 'vi';
  const intro = vi ? INTRO_URL : INTRO_URL_EN;
  return `<!doctype html>
<html lang="${t.lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${esc(o.title)}</title><meta name="description" content="${esc(o.desc)}">${o.kw ? `<meta name="keywords" content="${esc(o.kw)}">` : ''}
<meta name="robots" content="${basic.noindex ? 'noindex, nofollow' : 'index, follow, max-image-preview:large'}">
<link rel="canonical" href="${o.canon}"><link rel="alternate" hreflang="vi" href="${o.alt.vi}"><link rel="alternate" hreflang="en" href="${o.alt.en}"><link rel="alternate" hreflang="x-default" href="${o.alt.vi}">
<meta property="og:type" content="${o.ogType || 'website'}"><meta property="og:site_name" content="tFolderAudit"><meta property="og:locale" content="${vi ? 'vi_VN' : 'en_US'}">
<meta property="og:title" content="${esc(o.title)}"><meta property="og:description" content="${esc(o.desc)}"><meta property="og:url" content="${o.canon}">
<meta property="og:image" content="${esc(o.img)}"><meta name="twitter:card" content="summary_large_image"><meta name="theme-color" content="#2563eb">
<link rel="icon" href="/favicon.svg" type="image/svg+xml"><link rel="icon" href="/icon-192.png" sizes="192x192" type="image/png"><link rel="preload" href="/fonts/exo2-lat.woff2" as="font" type="font/woff2" crossorigin><link rel="preload" href="/fonts/exo2-vi.woff2" as="font" type="font/woff2" crossorigin><link rel="stylesheet" href="/fonts/eco.css"><link rel="stylesheet" href="/app.css">
<script type="application/ld+json">${o.ld}</script>
<script src="/theme.js"></script>${zones && zones.css ? `<style>${zones.css}</style>` : ''}${basic.headCode || ''}</head><body>${basic.bodyCode || ''}
<header><a class="brand" href="${vi ? '/' : '/en'}"><img src="/favicon.svg" alt="" width="38" height="38"><span><b>t</b><i>FolderAudit</i><small>${esc(t.sub)}</small></span></a>
<nav class="eco-ics"><a class="eco-ic" href="${o.other}" hreflang="${vi ? 'en' : 'vi'}" title="${esc(t.langBtn)}" aria-label="${esc(t.langBtn)}">${ic('languages')}</a><a class="eco-ic" href="${vi ? '/blog' : '/en/blog'}" title="${esc(t.guides)}" aria-label="${esc(t.guides)}">${ic('book-open')}</a><button class="eco-ic" id="th" type="button" title="${esc(t.theme)}" aria-label="${esc(t.theme)}">${ic('sun')}</button><a class="eco-ic" href="${intro}" title="${esc(t.about)}" aria-label="${esc(t.about)}">${ic('info')}</a></nav></header>
<main${o.mainCls ? ` class="${o.mainCls}"` : ''}>${o.main}</main>
${zoneHtml(zones, 'foot')}<footer><a href="https://tinsoftware.net${vi ? '' : '/en/'}">tinsoftware</a> · <a href="${intro}">tFolderAudit</a> · <a href="${vi ? '/blog' : '/en/blog'}">${esc(t.guides)}</a> · <a href="/privacy">${esc(t.privacy)}</a> · <a href="/terms">${esc(t.terms)}</a></footer>
${o.tail || ''}${zones && zones.js ? `<script>${zones.js}</script>` : ''}${basic.footCode || ''}
</body></html>`;
}
export const zoneHtml = (zones, k) => (zones && zones[k] ? `<div class="zone zone-${k}">${zones[k]}</div>` : '');
/** ảnh chia sẻ: quản trị đặt (ogImage) hoặc og-<lang>.jpg */
export const ogImg = (basic, lang) => (basic.ogImage ? (basic.ogImage.startsWith('/') ? 'https://tvietcalendar.tinsoftware.net' + basic.ogImage : basic.ogImage) : SITE + '/og-' + (lang === 'en' ? 'en' : 'vi') + '.jpg');

/**
 * Trang chính. `basic` = Quản trị › tFolderAudit › Thiết lập (cfg.sites.tfa – GET /api/site?id=tfa bên tVietCalendar):
 * seoTitle / seoDesc (chỉ trang tiếng Việt), keywords, ogImage, noindex, headCode / bodyCode / footCode.
 * `zones` = khu vực chèn đã dựng { top, mid, foot, css, js } – top: dưới phần giới thiệu · mid: giữa ô quét và khối bản máy tính · foot: trước chân trang.
 */
export function renderPage(lang, basic = {}, zones = null) {
  const t = T[lang] || T.vi, vi = t.lang === 'vi';
  const intro = lang === 'en' ? INTRO_URL_EN : INTRO_URL;
  const canon = SITE + (lang === 'en' ? '/en' : '/');
  const title = (vi && basic.seoTitle) || t.title, desc = (vi && basic.seoDesc) || t.desc, kw = (vi && basic.keywords) || t.keywords;
  const img = ogImg(basic, t.lang);
  const cfg = JSON.stringify({ lang: t.lang, ...t.app, intro }).replace(/</g, '\\u003c');
  const z = (k) => zoneHtml(zones, k);
  const main = `<h1>${esc(t.h1)}</h1><p class="lead">${esc(t.lead)}</p>${z('top')}
<section class="box" id="app"><noscript>JavaScript</noscript></section>
<p class="rights">${ic('shield-check')}<span>${esc(t.noStore)}</span></p>${z('mid')}
<section class="box desk"><h2>${ic('laptop')}${esc(t.deskH)}</h2><ul>${t.desk.map((x) => '<li>' + esc(x) + '</li>').join('')}</ul>
<div class="row"><a class="btn pri" href="${intro}">${ic('download')}<span>${esc(t.deskBtn)}</span></a><span class="note">${esc(t.deskNote)}</span></div>
<p class="note plat">${esc(t.plat)}: <a href="${intro}#plat">Windows</a> · <a href="${intro}#plat">macOS</a> · <a href="${intro}#plat">Linux</a> · <a href="${canon}">Web</a></p></section>
${homeGuidesHtml(t.lang)}
<section class="faq" id="hoi-dap"><h2>${esc(t.faqH)}</h2>${t.faq.map(([q, a]) => `<details class="box"><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('')}</section>`;
  return shell({ t, title, desc, kw, canon, alt: { vi: SITE + '/', en: SITE + '/en' }, img, ld: ldJson(t, lang, canon, img), other: lang === 'en' ? '/' : '/en', main, basic, zones,
    tail: `<script type="application/json" id="cfg">${cfg}</script>\n<script type="module" src="/app.js"></script>` });
}

/** robots.txt / sitemap.xml / llms.txt theo cấu hình quản trị */
export function robotsTxt(basic = {}) {
  if (basic.noindex) return 'User-agent: *\nDisallow: /\n';
  const dis = (basic.robots || []).map((p) => 'Disallow: ' + p).join('\n');
  return `User-agent: *\nAllow: /\nDisallow: /api/\n${dis ? dis + '\n' : ''}\nSitemap: ${SITE}/sitemap.xml\n`;
}
export function sitemapXml(basic = {}) {
  if (basic.noindex) return '<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9"></urlset>\n';
  const off = basic.smOff || [], drop = (p) => off.some((o) => p === o || (o.endsWith('*') && p.startsWith(o.slice(0, -1))));
  // mỗi trang có bản vi + en: cặp đường dẫn, hreflang ghi ở cả hai
  const pairs = [['/', '/en', '', 'weekly', ''], [artPath('vi'), artPath('en'), '0.8', 'weekly', ''],
    ...TOPICS.map((tp) => [topicPath('vi', tp), topicPath('en', tp), '0.7', 'weekly', '']),
    ...ARTICLES.map((a) => [artPath('vi', a), artPath('en', a), '0.7', 'monthly', a.upd || a.date || ''])];
  const urls = [];
  for (const [v, e, pr, cf, lm] of pairs) {
    const alt = `<xhtml:link rel="alternate" hreflang="vi" href="${SITE}${v}"/><xhtml:link rel="alternate" hreflang="en" href="${SITE}${e}"/>`;
    for (const p of [v, e]) if (!drop(p)) urls.push(`<url><loc>${SITE}${p}</loc>${alt}${lm ? `<lastmod>${lm}</lastmod>` : ''}<changefreq>${cf}</changefreq><priority>${p === '/' ? '1.0' : p === '/en' ? '0.8' : pr}</priority></url>`);
  }
  for (const p of basic.smAdd || []) urls.push(`<url><loc>${esc(SITE + p)}</loc></url>`);
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n${urls.join('\n')}\n</urlset>\n`;
}
export function llmsTxt() {
  const t = T.vi;
  const arts = ARTICLES.map((a) => `- ${a.vi.name} (${SITE}${artPath('vi', a)}) – ${a.vi.desc}\n  EN: ${a.en.name} (${SITE}${artPath('en', a)})`).join('\n');
  return `# tFolderAudit – bản web\n\n> ${t.desc}\n\n- Trang (tiếng Việt): ${SITE}/\n- Page (English): ${SITE}/en\n- Trang giới thiệu & tải bản máy tính: ${INTRO_URL}\n- ${ART_UI.vi.hub} / ${ART_UI.en.hub}: ${SITE}${artPath('vi')} · ${SITE}${artPath('en')}\n\n## ${ART_UI.vi.hub}\n\n${arts}\n\n## Hỏi đáp\n\n${t.faq.map(([q, a]) => `### ${q}\n${a}`).join('\n\n')}\n`;
}
