// tFolderAudit web – blog theo chuyên mục (SEO), cùng kiểu đường dẫn blog tinsoftware.net:
// /blog · /blog/<slug> · /blog/cat/<chủ đề> (vi) · /en/blog · /en/blog/<slug> · /en/blog/cat/<topic> (en)
// (cat = category – chữ viết tắt chung mọi site tinsoftware; /chuyen-muc/, /category/ cũ → 301).
// Đường dẫn cũ /bai-viet[/…], /en/guides[/…] → 301 (worker.js).
// NỘI DUNG CÔNG KHAI: chỉ mô tả tính năng thật của tFolderAudit (đối chiếu docs/huong-dan-su-dung.md), không ghi thông tin nội bộ,
// không dùng dữ liệu thật của khách (tên máy chủ, tài khoản – dùng ví dụ giả: \\fs01\Data, CONGTY\lan.nguyen).
// Mỗi bài: id cố định (khoá nội bộ, liên kết `rel`), topic, icon, date (đăng) / upd (sửa), web = làm được ngay ở bản web,
// vi / en: slug riêng từng ngôn ngữ, name (tên ngắn – thẻ, breadcrumb), title (≤ ~70 ký tự), desc (≤ 165 ký tự), lead,
// s = các phần: [tiêu đề, khối…] – khối: chuỗi = đoạn văn · mảng = danh sách · { ol: […] } = các bước · { code } · { tip },
// faq = [[hỏi, đáp]] (JSON-LD FAQPage), cta = câu dẫn tới tính năng của app.
// Thêm bài: thêm một mục ARTICLES (id, slug vi / en chưa dùng) – kiểm thử test/worker.test.js kiểm tra đủ trường, slug, rel, độ dài.

import { ic } from './icons.js';

export const ART_DATE = '2026-12-20';

/** chủ đề (chuyên mục) – thứ tự hiện ở trang Blog và trang chính; id = khoá nội bộ (bài trỏ tới), slug = đường dẫn /blog/cat/<vi> · /en/blog/cat/<en> */
export const TOPICS = [
  { id: 'dung-luong', slug: { vi: 'dung-luong-o-dia', en: 'disk-space' }, icon: 'hard-drive', vi: ['Dung lượng & dọn ổ đĩa', 'Biết thư mục nào chiếm chỗ, ai vừa làm đầy ổ, ổ cứng còn khoẻ không.'], en: ['Disk space & cleanup', 'See which folders use the space, who just filled the drive and whether the disk is healthy.'] },
  { id: 'file-trung', slug: { vi: 'file-trung-sao-luu', en: 'duplicate-files' }, icon: 'files', vi: ['File trùng & bản sao lưu', 'Tìm file trùng nội dung, trùng tên, dọn bản sao lưu cũ đúng chính sách.'], en: ['Duplicates & backups', 'Find duplicate content and names, prune old backup copies by a retention policy.'] },
  { id: 'phan-quyen', slug: { vi: 'phan-quyen-ntfs', en: 'ntfs-permissions' }, icon: 'shield-check', vi: ['Phân quyền NTFS & chia sẻ', 'Ai có quyền gì, vì sao bị từ chối truy cập, sao lưu và sửa quyền an toàn.'], en: ['NTFS permissions & shares', 'Who has which rights, why access is denied, backing up and repairing permissions safely.'] },
  { id: 'bao-mat', slug: { vi: 'bao-mat', en: 'security' }, icon: 'lock-keyhole', vi: ['Bảo mật & tuân thủ', 'Phát hiện mã độc tống tiền sớm, rà soát quyền định kỳ, xử lý USB bị virus.'], en: ['Security & compliance', 'Catch ransomware early, run periodic access reviews, fix USB shortcut viruses.'] },
  { id: 'may-chu-file', slug: { vi: 'quan-tri-may-chu-file', en: 'file-server' }, icon: 'server', vi: ['Quản trị máy chủ file', 'Báo cáo dung lượng theo phòng ban, quét theo lịch, chuyển dữ liệu sang máy chủ mới.'], en: ['File server administration', 'Storage reports per department, scheduled scans, migrating to a new file server.'] },
];

/** chữ giao diện của trang bài viết */
export const ART_UI = {
  vi: {
    hub: 'Blog', hubTitle: 'Blog: hướng dẫn quản lý thư mục, dung lượng, phân quyền NTFS | tFolderAudit',
    hubDesc: 'Hướng dẫn thực tế cho IT và người dùng: tìm thư mục nặng, dọn ổ C, tìm file trùng, kiểm tra phân quyền NTFS, chống mã độc tống tiền, chuyển máy chủ file.',
    hubH1: 'Bài viết & hướng dẫn', hubLead: 'Hướng dẫn thực tế về dung lượng, file trùng, phân quyền NTFS, bảo mật và quản trị máy chủ file – kèm cách làm nhanh bằng tFolderAudit.',
    toc: 'Trong bài', topic: 'Chuyên mục', topicTitle: '{t} – bài viết & hướng dẫn | tFolderAudit', others: 'Chuyên mục khác', upd: 'Cập nhật', related: 'Bài liên quan', more: 'Bài khác cùng chủ đề', all: 'Tất cả bài viết', faq: 'Hỏi đáp',
    doH: 'Làm nhanh với tFolderAudit', tryWeb: 'QUÉT NGAY TRÊN TRÌNH DUYỆT', desk: 'TẢI BẢN MÁY TÍNH', webOk: 'Làm được ngay ở bản web – không cần cài.',
    deskOnly: 'Cần bản máy tính (Windows) – trình duyệt không đọc được phần này.', homeH: 'Bài viết hướng dẫn', homeAll: 'Xem tất cả bài viết',
  },
  en: {
    hub: 'Blog', hubTitle: 'Blog: guides on folder size, disk cleanup, NTFS permissions, file servers | tFolderAudit',
    hubDesc: 'Practical guides for IT and users: find large folders, free up drive C, find duplicates, audit NTFS permissions, catch ransomware, migrate a file server.',
    hubH1: 'Blog & guides', hubLead: 'Practical guides on disk space, duplicate files, NTFS permissions, security and file server administration – with the quick way to do each in tFolderAudit.',
    toc: 'In this guide', topic: 'Category', topicTitle: '{t} – guides & how-tos | tFolderAudit', others: 'Other categories', upd: 'Updated', related: 'Related guides', more: 'More in this topic', all: 'All guides', faq: 'FAQ',
    doH: 'Do it with tFolderAudit', tryWeb: 'SCAN NOW IN YOUR BROWSER', desk: 'GET THE DESKTOP APP', webOk: 'Works right now in the web version – nothing to install.',
    deskOnly: 'Needs the desktop app (Windows) – browsers cannot read this.', homeH: 'Guides', homeAll: 'See all guides',
  },
};

export const ARTICLES = [
  /* ───── Dung lượng & dọn ổ đĩa ───── */
  {
    id: 'big-folders', topic: 'dung-luong', icon: 'folder-open', web: true, rel: ['c-full', 'dups', 'growth'],
    vi: {
      slug: 'thu-muc-nao-chiem-nhieu-dung-luong', name: 'Thư mục nào chiếm nhiều dung lượng?',
      title: 'Cách tìm thư mục chiếm nhiều dung lượng nhất trên máy tính, ổ mạng',
      desc: 'Windows không hiện dung lượng thư mục trong Explorer. Cách xem nhanh thư mục nào nặng nhất bằng cây dung lượng, bản đồ treemap, file lớn – kể cả ổ mạng.',
      lead: 'Explorer chỉ hiện dung lượng file, còn thư mục thì phải bấm Properties từng cái. Bài này chỉ cách nhìn cả ổ đĩa trong một lần quét: thư mục nào nặng nhất, nặng vì file gì, và nên dọn ở đâu trước.',
      s: [
        ['Vì sao Explorer không cho biết thư mục nào nặng?', 'Windows không lưu sẵn tổng dung lượng của thư mục – muốn biết phải cộng mọi file bên trong, kể cả thư mục con. Properties làm việc đó cho một thư mục mỗi lần, rất chậm khi cần so sánh hàng chục thư mục. Công cụ phân tích dung lượng quét một lần rồi cộng dồn cho cả cây.'],
        ['Các bước xem nhanh', { ol: ['Mở tFolderAudit bản web, bấm chọn thư mục (thư mục dữ liệu, Documents, ổ mạng đã gắn ký tự ổ như Z:).', 'Đợi quét xong – thanh tiến độ hiện số file đã đọc.', 'Thẻ Cây thư mục: thư mục xếp từ nặng nhất, kèm % so với thư mục cha – bấm để đi sâu từng cấp.', 'Thẻ Bản đồ (treemap): ô càng to càng nặng – nhìn một lần là thấy "cục" lớn bất thường.', 'Thẻ File lớn và Loại & tuổi: biết thư mục nặng vì video, file cài đặt, bản sao lưu hay file cũ nhiều năm không ai mở.'] }],
        ['Đọc kết quả thế nào cho đúng', ['Một thư mục chiếm > 30% ổ mà ít người dùng: thường là bản sao lưu cũ, ảnh máy ảo, video thô – xem thẻ File lớn.', 'Nhiều file > 3 năm không sửa: ứng viên chuyển sang ổ lưu trữ thay vì xoá.', 'Cùng một file nằm nhiều nơi: chạy Tìm file trùng (bài liên quan).', 'Lần sau quét lại cùng thư mục rồi mở thẻ So sánh – thấy thư mục nào vừa tăng (bản tóm tắt lưu trên trình duyệt của bạn).']],
        ['Khi nào cần bản máy tính', 'Bản web đọc được mọi thư mục bạn chọn, nhưng trình duyệt không cho chọn một số thư mục hệ thống và không đọc dung lượng thật trên đĩa (nén NTFS, cụm), quyền NTFS, chủ sở hữu. Bản máy tính quét cả ổ C: hoặc \\\\máy chủ\\chia sẻ hàng triệu file, chạy quyền quản trị để đọc cả thư mục bị chặn, xuất báo cáo HTML / PDF / CSV và quét theo lịch.'],
      ],
      faq: [['Xem dung lượng thư mục trên Windows mà không cài phần mềm được không?', 'Được: bấm chuột phải thư mục › Properties (từng thư mục), hoặc PowerShell: Get-ChildItem -Recurse -File | Measure-Object Length -Sum. Muốn so sánh cả cây thì dùng bản web tFolderAudit – chạy trên trình duyệt, không cài, không tải file lên máy chủ.'], ['Quét ổ mạng có chậm không?', 'Tốc độ phụ thuộc mạng và số file: ổ mạng vài trăm nghìn file thường mất vài phút. Bản máy tính quét \\\\máy chủ\\chia sẻ trực tiếp và có thể chạy ngay trên máy chủ để nhanh hơn nhiều.']],
      cta: 'Thẻ Cây thư mục, Bản đồ, File lớn, Loại & tuổi, So sánh.',
    },
    en: {
      slug: 'find-what-is-taking-disk-space', name: 'Which folders take the most space?',
      title: 'How to find the folders taking up the most disk space (PC & network drives)',
      desc: 'Windows Explorer does not show folder sizes. See which folders are largest with a size tree, a treemap and a largest-files list – network drives included.',
      lead: 'Explorer shows file sizes but not folder sizes – you have to open Properties one folder at a time. Here is how to see a whole drive in one scan: which folders are biggest, what fills them, and where to clean first.',
      s: [
        ['Why Explorer cannot tell you', 'Windows does not store a folder\'s total size; it has to add up every file inside, subfolders included. Properties does that for one folder at a time, which is slow when you compare dozens. A disk usage analyzer scans once and rolls the sizes up the whole tree.'],
        ['Quick steps', { ol: ['Open the tFolderAudit web version and pick a folder (a data folder, Documents, or a network drive mapped to a letter such as Z:).', 'Wait for the scan – the progress bar shows files read.', 'Folder tree tab: folders sorted largest first with % of the parent – click to drill down.', 'Treemap: the bigger the tile, the bigger the folder – unusual blocks stand out at a glance.', 'Largest files and Types & ages tabs: is it video, installers, backups or files nobody opened for years?'] }],
        ['Reading the results', ['One folder using > 30% of the drive but rarely used: often old backups, VM images or raw video – check Largest files.', 'Many files untouched for > 3 years: candidates for an archive drive rather than deletion.', 'The same file in several places: run a duplicate search (related guide).', 'Scan the same folder again later and open the Compare tab to see what grew (the summary stays in your browser).']],
        ['When you need the desktop app', 'The web version reads any folder you pick, but browsers block some system folders and cannot read size on disk (NTFS compression, clusters), NTFS permissions or owners. The desktop app scans all of C: or \\\\server\\share with millions of files, runs elevated to read blocked folders, exports HTML / PDF / CSV reports and scans on a schedule.'],
      ],
      faq: [['Can I see folder sizes on Windows without installing anything?', 'Yes: right-click › Properties (one folder at a time) or PowerShell: Get-ChildItem -Recurse -File | Measure-Object Length -Sum. To compare a whole tree, use the tFolderAudit web version – it runs in the browser, installs nothing and uploads no files.'], ['Is scanning a network drive slow?', 'It depends on the network and file count: a share with a few hundred thousand files usually takes minutes. The desktop app scans \\\\server\\share directly and can run on the server itself, which is much faster.']],
      cta: 'Folder tree, Treemap, Largest files, Types & ages and Compare tabs.',
    },
  },
  {
    id: 'c-full', topic: 'dung-luong', icon: 'hard-drive', web: true, rel: ['big-folders', 'growth', 'smart'],
    vi: {
      slug: 'o-c-bi-day', name: 'Ổ C bị đầy: dọn an toàn',
      title: 'Ổ C bị đầy: tìm nguyên nhân và dọn dẹp an toàn trên Windows 10, 11',
      desc: 'Ổ C đầy đỏ làm máy chậm, không cập nhật được. Cách tìm thứ đang chiếm chỗ, những gì xoá được an toàn, những gì không nên đụng vào.',
      lead: 'Ổ C đầy làm Windows chậm, không cài được bản cập nhật, ứng dụng báo lỗi. Đừng xoá bừa thư mục lạ – làm theo thứ tự dưới đây để lấy lại dung lượng an toàn.',
      s: [
        ['1. Tìm xem cái gì đang chiếm chỗ', 'Quét thư mục người dùng (C:\\Users\\<tên>) bằng bản web để thấy Downloads, Videos, Desktop, thư mục đồng bộ OneDrive / Google Drive, dữ liệu Zalo… cái nào nặng. Muốn thấy cả ổ C: (kể cả Windows, ProgramData, file ẩn) thì dùng bản máy tính với nút Chạy quyền quản trị.'],
        ['2. Dọn những thứ chắc chắn an toàn', ['Thùng rác: nhiều máy giữ hàng chục GB trong Thùng rác – thẻ Ổ đĩa › Thùng rác của tFolderAudit cho biết từng ổ chứa bao nhiêu, mục nào đã nằm đó lâu.', 'Downloads: file cài đặt (.exe, .msi, .iso) đã cài xong.', 'File tạm, cache trình duyệt, bản cập nhật Windows cũ: Cài đặt › Hệ thống › Lưu trữ › File tạm, hoặc Disk Cleanup (cleanmgr) › Clean up system files.', 'Video / ảnh trùng: Tìm file trùng rồi chỉ giữ một bản.']],
        ['3. Chuyển thay vì xoá', 'Ảnh, video, tài liệu cũ nên chuyển sang ổ D:, ổ ngoài hoặc NAS. Với thư mục Documents / Pictures: chuột phải › Properties › Location › Move để Windows tự chuyển chỗ lưu mà ứng dụng vẫn tìm thấy.'],
        ['4. Đừng xoá tay những thư mục này', ['C:\\Windows\\WinSxS – dọn bằng lệnh Dism /Online /Cleanup-Image /StartComponentCleanup.', 'pagefile.sys, hiberfil.sys – chỉnh trong cài đặt bộ nhớ ảo / powercfg /h off nếu không dùng ngủ đông.', 'C:\\ProgramData, AppData của ứng dụng đang dùng – xoá nhầm làm hỏng phần mềm.', 'System Volume Information (điểm khôi phục) – giảm dung lượng trong System Protection.']],
        ['5. Giữ cho ổ không đầy lại', 'Quét lại sau vài tuần và mở thẻ So sánh để thấy thư mục nào tăng nhanh. Trên máy chủ, tFolderAudit bản máy tính có Tăng trưởng gần đây (ai vừa làm đầy ổ trong 1 giờ / 24 giờ / 7 ngày) và cảnh báo qua email khi ổ sắp đầy.'],
      ],
      faq: [['Xoá thư mục Temp có an toàn không?', 'File trong %TEMP% thường xoá được; file đang dùng sẽ bị khoá và Windows bỏ qua. Nên dùng Disk Cleanup hoặc Storage Sense thay vì xoá tay thư mục hệ thống.'], ['Vì sao dọn rồi ổ C vẫn đầy?', 'Có thể do Thùng rác, điểm khôi phục hệ thống, file ngủ đông, hoặc thư mục của người dùng khác trên cùng máy. Quét cả ổ bằng bản máy tính chạy quyền quản trị để thấy hết.']],
      cta: 'Quét thư mục người dùng ngay trên trình duyệt; bản máy tính quét cả ổ C:, Thùng rác mọi ổ, Tăng trưởng gần đây.',
    },
    en: {
      slug: 'c-drive-full', name: 'Drive C full: safe cleanup',
      title: 'Drive C is full: find the cause and clean up safely on Windows 10 and 11',
      desc: 'A full C: drive slows Windows and blocks updates. How to find what is using the space, what is safe to delete and what you should never touch.',
      lead: 'A full C: drive makes Windows slow, blocks updates and breaks apps. Do not delete unknown folders at random – follow this order to win space back safely.',
      s: [
        ['1. Find what is using the space', 'Scan your user folder (C:\\Users\\<name>) with the web version to see whether Downloads, Videos, Desktop, OneDrive / Google Drive sync folders or chat apps are the problem. To see all of C: (Windows, ProgramData, hidden files) use the desktop app with Run as administrator.'],
        ['2. Clean what is definitely safe', ['Recycle Bin: many PCs keep tens of GB there – tFolderAudit Drives › Recycle Bin shows each drive\'s bin and how long items have been there.', 'Downloads: installers (.exe, .msi, .iso) you already installed.', 'Temp files, browser cache, old Windows updates: Settings › System › Storage › Temporary files, or Disk Cleanup (cleanmgr) › Clean up system files.', 'Duplicate videos / photos: find duplicates and keep one copy.']],
        ['3. Move instead of delete', 'Move photos, videos and old documents to D:, an external drive or a NAS. For Documents / Pictures use right-click › Properties › Location › Move so apps still find them.'],
        ['4. Never delete these by hand', ['C:\\Windows\\WinSxS – clean with Dism /Online /Cleanup-Image /StartComponentCleanup.', 'pagefile.sys, hiberfil.sys – change virtual memory settings or powercfg /h off if you never hibernate.', 'C:\\ProgramData and AppData of apps in use – deleting breaks software.', 'System Volume Information (restore points) – shrink it in System Protection.']],
        ['5. Keep it from filling again', 'Rescan in a few weeks and open the Compare tab to see what grows. On servers the tFolderAudit desktop app adds Recent growth (who filled the drive in the last hour / 24 hours / 7 days) and email alerts before the drive is full.'],
      ],
      faq: [['Is deleting the Temp folder safe?', 'Files in %TEMP% are usually safe to delete; files in use are locked and skipped. Prefer Disk Cleanup or Storage Sense over deleting system folders by hand.'], ['Why is C: still full after cleaning?', 'Check the Recycle Bin, restore points, the hibernation file and other users\' profiles. Scan the whole drive with the desktop app running as administrator to see everything.']],
      cta: 'Scan your user folder in the browser now; the desktop app scans all of C:, every Recycle Bin and Recent growth.',
    },
  },
  {
    id: 'growth', topic: 'dung-luong', icon: 'calendar', web: false, rel: ['c-full', 'dept-report', 'smart'],
    vi: {
      slug: 'ai-vua-lam-day-o-dia', name: 'Ai vừa làm đầy ổ đĩa?',
      title: 'Ổ máy chủ đột nhiên đầy: tìm ai vừa thêm dữ liệu trong 24 giờ qua',
      desc: 'Máy chủ file đầy bất ngờ? Cách tìm file mới hoặc to lên trong 1 giờ, 24 giờ, 7 ngày qua, gom theo người tạo và thư mục – không cần quét lại cả ổ.',
      lead: 'Sáng nay ổ dữ liệu còn 300 GB, chiều đã báo đỏ. Quét lại cả ổ hàng triệu file mất cả giờ – trong khi bạn chỉ cần biết thứ gì mới xuất hiện gần đây và ai tạo ra nó.',
      s: [
        ['Cách nhanh nhất: nhật ký thay đổi USN', 'Ổ NTFS ghi lại mọi lần tạo / sửa file vào nhật ký USN (Update Sequence Number journal). Đọc nhật ký này chỉ mất vài giây, không phải duyệt lại cả cây thư mục. tFolderAudit › Ổ đĩa › Tăng trưởng gần đây dùng cách này khi chạy quyền quản trị trên ổ NTFS.'],
        ['Các bước', { ol: ['Chọn ổ, thư mục hoặc \\\\fs01\\Data.', 'Chọn khoảng thời gian: 1 giờ, 24 giờ hoặc 7 ngày qua, bấm Xem.', 'Đọc bảng theo chủ sở hữu (thường là người tạo file) và theo thư mục, cùng danh sách file lớn nhất mới thêm.', 'Bấm đúp một file để mở vị trí trong Explorer, liên hệ người tạo hoặc chuyển dữ liệu đi.'] }],
        ['Thủ phạm hay gặp', ['Phần mềm sao lưu ghi nhầm đích vào ổ dữ liệu chung.', 'Người dùng chép cả ổ USB, thư mục ảnh điện thoại, video họp lên ổ chung.', 'File nhật ký, file tạm của ứng dụng (SQL, phần mềm kế toán) phình to.', 'Thư mục đồng bộ (OneDrive, Google Drive) trỏ vào ổ chung.']],
        ['Phòng trước khi ổ đầy', 'Đặt lịch Cảnh báo theo lịch (bản Pro) để nhận email khi một người thêm quá N GB trong ngày, kết hợp ngưỡng ổ sắp đầy và dự báo ngày đầy ở thẻ Nhóm dữ liệu › Xu hướng dung lượng. Nếu có hạn mức FSRM / NTFS, thẻ Ổ đĩa › Tổng quan cho biết hạn mức đang đặt.'],
      ],
      faq: [['Không có quyền quản trị thì sao?', 'tFolderAudit chuyển sang duyệt thư mục theo ngày sửa file – chậm hơn nhưng vẫn cho kết quả. Ổ mạng, Linux / NAS cũng dùng cách này.'], ['Nhật ký USN giữ được bao lâu?', 'Tuỳ dung lượng nhật ký Windows cấp cho ổ – ổ bận có thể chỉ giữ vài ngày. Nên xem ngay khi phát hiện ổ đầy bất thường.']],
      cta: 'Ổ đĩa › Tăng trưởng gần đây (xem miễn phí); cảnh báo theo lịch và xuất HTML là Pro.',
    },
    en: {
      slug: 'who-filled-the-drive', name: 'Who just filled the drive?',
      title: 'File server suddenly full: find who added data in the last 24 hours',
      desc: 'File server filling up out of nowhere? Find files created or grown in the last hour, 24 hours or 7 days, grouped by owner and folder – without rescanning the drive.',
      lead: 'The data drive had 300 GB free this morning and is red by afternoon. Rescanning millions of files takes an hour, when all you need is what appeared recently and who created it.',
      s: [
        ['Fastest way: the USN change journal', 'NTFS records every file creation and change in the USN (Update Sequence Number) journal. Reading it takes seconds instead of walking the whole tree. tFolderAudit › Drives › Recent growth uses it when running as administrator on an NTFS volume.'],
        ['Steps', { ol: ['Pick a drive, folder or \\\\fs01\\Data.', 'Choose a period: last hour, 24 hours or 7 days, then click Show.', 'Read the tables by owner (usually the creator) and by folder, plus the largest new files.', 'Double-click a file to open its location in Explorer, then contact the owner or move the data.'] }],
        ['Usual suspects', ['Backup software writing to the shared data drive by mistake.', 'Users copying whole USB drives, phone photo folders or meeting recordings to the share.', 'Application logs and temp files (SQL, accounting software) ballooning.', 'Sync folders (OneDrive, Google Drive) pointed at the share.']],
        ['Prevent it next time', 'Schedule growth alerts (Pro) to get an email when one person adds more than N GB a day, together with low-space thresholds and the predicted full date in Data groups › Storage trend. If FSRM / NTFS quotas exist, Drives › Overview shows them.'],
      ],
      faq: [['What if I am not an administrator?', 'tFolderAudit falls back to walking folders by modified date – slower, but it still works. Network shares and Linux / NAS use the same method.'], ['How long does the USN journal keep changes?', 'It depends on the journal size Windows gives the volume – a busy drive may only keep a few days. Check as soon as you notice unusual growth.']],
      cta: 'Drives › Recent growth (free to view); scheduled alerts and HTML export are Pro.',
    },
  },
  {
    id: 'smart', topic: 'dung-luong', icon: 'hard-drive', web: false, rel: ['c-full', 'growth', 'migrate'],
    vi: {
      slug: 'kiem-tra-suc-khoe-o-cung', name: 'Kiểm tra sức khoẻ ổ cứng (S.M.A.R.T.)',
      title: 'Kiểm tra sức khoẻ ổ cứng HDD, SSD, NVMe bằng S.M.A.R.T. – đọc chỉ số thế nào',
      desc: 'Ổ cứng sắp hỏng thường báo trước qua S.M.A.R.T. Cách đọc sector thay thế, lỗi không sửa được, tuổi thọ SSD, TBW, nhiệt độ – và khi nào nên thay ổ.',
      lead: 'Phần lớn ổ cứng không hỏng đột ngột: chúng báo trước bằng các chỉ số S.M.A.R.T. Biết đọc vài chỉ số quan trọng là đủ để thay ổ kịp lúc, trước khi mất dữ liệu.',
      s: [
        ['Những chỉ số cần nhìn', ['Reallocated Sectors (ID 5): sector hỏng đã bị thay – khác 0 và tăng dần là dấu hiệu xấu.', 'Current Pending Sectors (ID 197) và Uncorrectable (ID 198): sector đọc không được – cần sao lưu ngay.', 'UDMA CRC Errors (ID 199): thường do cáp SATA / cổng lỏng, không phải ổ hỏng.', 'SSD / NVMe: Percentage Used (tuổi thọ đã dùng), dữ liệu đã ghi so với TBW bảo hành, Critical Warning.', 'Nhiệt độ: HDD nên dưới 45 – 50°C, NVMe nóng quá sẽ tự giảm tốc.']],
        ['Đọc bằng tFolderAudit', { ol: ['Mở bản máy tính bằng quyền quản trị › Ổ đĩa › Sức khoẻ ổ đĩa.', 'Bảng trên: mỗi ổ vật lý một dòng – Tốt / Cần chú ý / Nguy hiểm, tuổi thọ còn lại, nhiệt độ, dữ liệu đã ghi / TBW và kết luận bằng lời.', 'Chọn ổ để xem các phát hiện và bảng thuộc tính đầy đủ (giá trị thô đã giải mã, ý nghĩa từng dòng).'] }, 'tFolderAudit chỉ đọc: không chạy self-test, không ghi gì lên ổ. Linux / NAS dùng smartctl (gói smartmontools).'],
        ['Khi nào nên thay ổ', ['Có sector chờ thay / không sửa được: sao lưu ngay, thay sớm.', 'Sector thay thế tăng sau mỗi lần đọc: lên kế hoạch thay trong vài tuần.', 'SSD đã dùng > 80 – 90% tuổi thọ hoặc gần TBW: thay trong 6 – 12 tháng.', 'Ổ trong máy chủ / NAS chạy RAID: thay ổ có dấu hiệu xấu trước khi ổ thứ hai hỏng.']],
        ['Theo dõi lâu dài', 'Một lần đọc chỉ là ảnh chụp. Bản Pro lưu lịch sử, tính xu hướng ghi (TB / tháng), dự báo ngày chạm mức bảo hành và gửi email khi có lỗi mới – lịch "Sức khoẻ ổ cứng" đọc mỗi ngày.'],
      ],
      faq: [['Ổ sau card RAID có đọc được không?', 'Ổ sau bộ điều khiển RAID cứng, ổ ảo trong máy ảo, hoặc hộp USB không hỗ trợ thường không đọc được S.M.A.R.T. – dùng công cụ của hãng RAID / máy chủ.'], ['"Tốt" có nghĩa là ổ không bao giờ hỏng?', 'Không. S.M.A.R.T. bắt được phần lớn hỏng hóc cơ học / hao mòn, nhưng ổ vẫn có thể hỏng đột ngột (bo mạch, nguồn). Luôn có bản sao lưu.']],
      cta: 'Ổ đĩa › Sức khoẻ ổ đĩa (xem miễn phí); lịch sử, dự báo, email là Pro.',
    },
    en: {
      slug: 'check-hard-drive-health-smart', name: 'Check drive health (S.M.A.R.T.)',
      title: 'Check HDD, SSD and NVMe health with S.M.A.R.T. – what the numbers mean',
      desc: 'Failing drives usually warn you through S.M.A.R.T. How to read reallocated and pending sectors, SSD wear, TBW and temperature – and when to replace the drive.',
      lead: 'Most drives do not die without warning: they report it through S.M.A.R.T. attributes. Knowing a handful of them is enough to replace a drive in time, before data is lost.',
      s: [
        ['The attributes that matter', ['Reallocated Sectors (ID 5): bad sectors already remapped – non-zero and growing is bad.', 'Current Pending Sectors (ID 197) and Uncorrectable (ID 198): unreadable sectors – back up now.', 'UDMA CRC Errors (ID 199): usually a loose SATA cable or port, not the drive.', 'SSD / NVMe: Percentage Used (wear), data written vs. warranty TBW, Critical Warning.', 'Temperature: keep HDDs under about 45 – 50°C; hot NVMe drives throttle.']],
        ['Reading it in tFolderAudit', { ol: ['Run the desktop app as administrator › Drives › Disk health.', 'Top table: one row per physical drive – Good / Attention / Danger, remaining life, temperature, data written / TBW and a plain-language verdict.', 'Select a drive for its findings and the full attribute table (decoded raw values, meaning of each row).'] }, 'tFolderAudit is read-only: no self-tests, nothing written to the drive. Linux / NAS uses smartctl (smartmontools).'],
        ['When to replace a drive', ['Pending / uncorrectable sectors: back up immediately, replace soon.', 'Reallocated sectors rising between readings: plan a replacement within weeks.', 'SSD past 80 – 90% wear or near its TBW: replace within 6 – 12 months.', 'Servers / NAS with RAID: swap the failing disk before a second one goes.']],
        ['Long-term monitoring', 'One reading is a snapshot. Pro keeps the history, computes write trends (TB per month), predicts when the warranty TBW is reached and emails you on new errors – the "Disk health" schedule reads drives daily.'],
      ],
      faq: [['Can it read drives behind a RAID card?', 'Drives behind a hardware RAID controller, virtual disks and some USB enclosures usually do not expose S.M.A.R.T. – use the RAID / server vendor tools.'], ['Does "Good" mean the drive will never fail?', 'No. S.M.A.R.T. catches most wear and mechanical failures, but drives can still die suddenly (controller board, power). Always keep backups.']],
      cta: 'Drives › Disk health (free to view); history, forecasts and email are Pro.',
    },
  },

  {
    id: 'recycle', topic: 'dung-luong', icon: 'trash-2', web: false, date: '2026-12-21', rel: ['c-full', 'big-folders', 'growth'],
    vi: {
      slug: 'thung-rac-chiem-dung-luong', name: 'Thùng rác chiếm bao nhiêu dung lượng?',
      title: 'Thùng rác chiếm hàng chục GB: xem và dọn Thùng rác mọi ổ, mọi người dùng, NAS',
      desc: 'File đã xoá vẫn nằm trong Thùng rác của từng ổ, từng người dùng và thư mục #recycle trên NAS. Cách xem chiếm bao nhiêu, khôi phục và dọn mục cũ an toàn.',
      lead: 'Xoá file chưa chắc đã lấy lại dung lượng: Windows giữ file trong Thùng rác của từng ổ và từng tài khoản, NAS giữ trong #recycle của từng thư mục chia sẻ. Trên máy dùng chung hay máy chủ, Thùng rác có thể chiếm hàng chục GB mà không ai để ý.',
      s: [
        ['Thùng rác nằm ở đâu', ['Windows: mỗi ổ có thư mục ẩn $Recycle.Bin, bên trong chia theo tài khoản (SID) – Thùng rác trên màn hình chỉ hiện phần của bạn.', 'Mặc định Thùng rác mỗi ổ được dùng tới khoảng 5 – 10% dung lượng ổ (chỉnh trong Properties của Thùng rác).', 'NAS Synology / QNAP: thư mục #recycle hoặc @Recycle trong từng thư mục chia sẻ khi bật Thùng rác mạng.', 'Xoá qua mạng (SMB) từ máy trạm không vào Thùng rác của máy trạm – chỉ vào #recycle nếu NAS bật tính năng này.']],
        ['Cách có sẵn của Windows', ['Chuột phải Thùng rác › Empty Recycle Bin – chỉ của tài khoản đang đăng nhập.', 'PowerShell: Clear-RecycleBin -DriveLetter D (cũng chỉ của bạn).', 'Cài đặt › Hệ thống › Lưu trữ › Storage Sense: tự xoá mục nằm trong Thùng rác quá N ngày.'], 'Không có cách nào có sẵn để xem Thùng rác của người dùng khác hay của máy chủ từ xa chiếm bao nhiêu.'],
        ['Xem và dọn bằng tFolderAudit', { ol: ['Ổ đĩa › Thùng rác: mỗi ổ một dòng – dung lượng, số mục, mục cũ nhất. Thanh thông tin ổ ở đầu cửa sổ cũng hiện "Thùng rác 12,4 GB".', 'Danh sách mục: tên, chỗ cũ, ngày xoá, dung lượng – Khôi phục trả về chỗ cũ, Xoá vĩnh viễn mục đang chọn.', 'Làm trống Thùng rác…: hỏi xác nhận rõ ổ nào, của ai, bao nhiêu mục / GB; chọn lọc tuổi để chỉ xoá mục cũ.', 'Mọi lần làm trống / khôi phục ghi nhật ký recycle-log.csv.'] }],
        ['Máy chủ và nhiều người dùng (Pro)', ['Mọi người dùng: Thùng rác của mọi tài khoản trên máy (cần quyền quản trị); mặc định chỉ hiện số mục và dung lượng của người khác, không hiện tên file – vì riêng tư.', 'Máy chủ / NAS: nhập \\\\fs01\\Data để đọc Thùng rác cục bộ của máy chủ.', 'Lọc mục đã nằm trong Thùng rác hơn 7 / 14 / 30 / 60 / 90 ngày, Đặt lịch làm trống mỗi tuần, cảnh báo khi Thùng rác một ổ quá lớn.']],
      ],
      faq: [['Làm trống Thùng rác có khôi phục lại được không?', 'Không bằng cách thông thường. tFolderAudit hỏi xác nhận kèm số mục và dung lượng trước khi làm trống; nên dùng lọc tuổi để chỉ xoá mục cũ.'], ['Dọn file tạm, cache thì sao?', 'Nút Dọn rác khác… mở tCleanKit (app dọn rác của tinsoftware) để dọn file tạm, cache trình duyệt, Windows Update – có xem trước và hoàn tác.']],
      cta: 'Ổ đĩa › Thùng rác: xem, khôi phục, làm trống (miễn phí); mọi người dùng, máy chủ / NAS, lọc tuổi, lịch là Pro.',
    },
    en: {
      slug: 'recycle-bin-taking-space', name: 'How much space is the Recycle Bin using?',
      title: 'Recycle Bin using tens of GB: see and empty it on every drive, user and NAS',
      desc: 'Deleted files still sit in each drive\'s and each user\'s Recycle Bin and in #recycle folders on a NAS. See how much they use, restore items and clear old ones safely.',
      lead: 'Deleting a file does not always free space: Windows keeps it in a Recycle Bin per drive and per account, and a NAS keeps it in #recycle per share. On shared PCs and servers the bins can quietly hold tens of GB.',
      s: [
        ['Where the bins live', ['Windows: every drive has a hidden $Recycle.Bin folder split by account (SID) – the desktop Recycle Bin only shows yours.', 'By default each drive\'s bin may use about 5 – 10% of the drive (set in the Recycle Bin properties).', 'Synology / QNAP: #recycle or @Recycle inside each share when the network recycle bin is on.', 'Deleting over the network (SMB) never goes to the workstation\'s bin – only to #recycle if the NAS has it enabled.']],
        ['Built-in Windows options', ['Right-click Recycle Bin › Empty Recycle Bin – only the signed-in account.', 'PowerShell: Clear-RecycleBin -DriveLetter D (also only yours).', 'Settings › System › Storage › Storage Sense: deletes items older than N days.'], 'There is no built-in way to see how much other users\' bins, or a remote server\'s bins, are using.'],
        ['See and clean them in tFolderAudit', { ol: ['Drives › Recycle Bin: one row per drive – size, item count, oldest item. The drive bar at the top also shows "Recycle Bin 12.4 GB".', 'Item list: name, original location, deleted date, size – Restore puts items back, Delete permanently removes the selected ones.', 'Empty Recycle Bin…: confirms which drive, whose bin, how many items / GB; pick an age filter to delete only old items.', 'Every empty / restore is logged in recycle-log.csv.'] }],
        ['Servers and many users (Pro)', ['All users: every account\'s bin on the machine (needs admin); other people\'s file names are hidden by default, only counts and sizes – for privacy.', 'Servers / NAS: enter \\\\fs01\\Data to read the server\'s local bins.', 'Filter items older than 7 / 14 / 30 / 60 / 90 days, schedule a weekly cleanup, alert when one drive\'s bin grows too large.']],
      ],
      faq: [['Can I undo emptying the Recycle Bin?', 'Not by normal means. tFolderAudit asks for confirmation with the item count and size first; use the age filter to remove only old items.'], ['What about temp files and caches?', 'Clean other junk… opens tCleanKit (the tinsoftware cleaner) for temp files, browser caches and Windows Update leftovers – with preview and undo.']],
      cta: 'Drives › Recycle Bin: view, restore, empty (free); all users, servers / NAS, age filters and schedules are Pro.',
    },
  },

  /* ───── File trùng & bản sao lưu ───── */
  {
    id: 'dups', topic: 'file-trung', icon: 'files', web: true, rel: ['backups', 'big-folders', 'c-full'],
    vi: {
      slug: 'tim-file-trung-lap', name: 'Tìm file trùng lặp',
      title: 'Tìm và xoá file trùng lặp an toàn: trùng nội dung, trùng tên, tên gần giống',
      desc: 'Cách tìm file trùng lặp chính xác bằng mã băm, tìm file trùng tên, tên gần giống ("Copy", "(1)", "final") và dọn bản thừa mà không xoá nhầm.',
      lead: 'Cùng một video, một bộ hồ sơ được chép đi chép lại ở nhiều thư mục là nguyên nhân phổ biến làm đầy ổ. Nhưng "trùng" có nhiều nghĩa – và xoá nhầm bản đang dùng còn tệ hơn để ổ đầy.',
      s: [
        ['Trùng nội dung khác trùng tên', ['Trùng nội dung: giống từng byte – chắc chắn là bản sao, dù tên khác nhau. Phát hiện bằng mã băm (SHA-256, xxHash).', 'Trùng tên: cùng tên ở thư mục khác – có thể là hai phiên bản khác nhau của cùng tài liệu.', 'Tên gần giống: "Bao cao (1).docx", "Bao cao - Copy.docx", "Bao cao final_v2.docx" – thường là các phiên bản nháp.']],
        ['Tìm trên trình duyệt', { ol: ['Bản web tFolderAudit: chọn thư mục, đợi quét xong.', 'Thẻ File trùng › Kiểu tìm: Trùng nội dung (SHA-256) – app chỉ băm các file cùng kích thước (file > 512 MB so 16 đoạn mẫu) nên nhanh.', 'Đổi Kiểu tìm sang Trùng tên hoặc Tên gần giống để gom các bản nháp.', 'Sắp xếp theo lãng phí nhiều nhất, xem từng nhóm rồi xuất CSV.'] }, 'File không rời khỏi máy bạn – mọi việc chạy trên trình duyệt.'],
        ['Dọn bản thừa mà không xoá nhầm', ['Bản máy tính chọn bản giữ lại theo quy tắc: cũ nhất (bản gốc), mới nhất, đường dẫn ngắn nhất, hoặc thư mục ưu tiên.', 'Không xoá thẳng: cách ly hoặc vào Thùng rác trước, kiểm tra vài ngày rồi mới xoá hẳn.', 'Nhóm theo tên không chắc trùng nội dung – chỉ dọn sau khi đã mở xem.', 'Bản máy tính băm lại ngay trước khi xử lý (file đã đổi bị bỏ qua), có thay bằng hard link và nhật ký hoàn tác.']],
      ],
      faq: [['Hai file cùng tên, cùng dung lượng có chắc trùng không?', 'Không chắc. Chỉ khi mã băm nội dung giống nhau mới là bản sao. tFolderAudit ghi rõ "cùng cỡ" hay "khác cỡ" ở kiểu tìm theo tên.'], ['Có tìm trùng trên ổ mạng được không?', 'Được – chọn ổ mạng đã gắn ký tự ổ ở bản web, hoặc \\\\máy chủ\\chia sẻ ở bản máy tính. Bản máy tính có bộ nhớ đệm mã băm nên lần sau chỉ băm file đã đổi.']],
      cta: 'Thẻ File trùng: trùng nội dung, trùng tên, tên gần giống, chuỗi sao lưu.',
    },
    en: {
      slug: 'find-duplicate-files', name: 'Find duplicate files',
      title: 'Find and remove duplicate files safely: same content, same name, similar names',
      desc: 'Find exact duplicates by hash, files with the same name and near-duplicate names ("Copy", "(1)", "final") – and clear the extra copies without deleting the wrong one.',
      lead: 'The same video or document set copied into many folders is a classic reason drives fill up. But "duplicate" means several things – and deleting the copy someone uses is worse than a full drive.',
      s: [
        ['Same content vs. same name', ['Same content: identical byte for byte – a true copy even with a different name. Found by hashing (SHA-256, xxHash).', 'Same name: the same file name in different folders – may be two different versions.', 'Similar names: "Report (1).docx", "Report - Copy.docx", "Report final_v2.docx" – usually drafts.']],
        ['Find them in your browser', { ol: ['tFolderAudit web: pick a folder and let the scan finish.', 'Duplicates tab, mode Same content – only files of equal size are hashed (files > 512 MB compare 16 samples), so it is fast.', 'Switch the mode to Same name or Similar names to group drafts.', 'Sort by most wasted space, review each group and export CSV.'] }, 'Your files never leave your computer – everything runs in the browser.'],
        ['Remove extra copies without mistakes', ['The desktop app picks the copy to keep by rule: oldest (the original), newest, shortest path or a preferred folder.', 'Do not delete outright: quarantine or recycle first, wait a few days, then delete.', 'Name-based groups are not guaranteed identical – open them before cleaning.', 'The desktop app re-hashes right before acting (changed files are skipped), can replace copies with hard links and keeps an undo log.']],
      ],
      faq: [['Same name and size – definitely a duplicate?', 'No. Only identical content hashes prove a copy. tFolderAudit marks name matches as "same size" or "different size".'], ['Does it work on network drives?', 'Yes – pick a mapped network drive in the web version, or \\\\server\\share in the desktop app. The desktop app caches hashes so later runs only hash changed files.']],
      cta: 'Duplicates tab: same content, same name, similar names, backup chains.',
    },
  },
  {
    id: 'backups', topic: 'file-trung', icon: 'calendar', web: true, rel: ['dups', 'big-folders', 'dept-report'],
    vi: {
      slug: 'don-file-sao-luu-cu', name: 'Dọn file sao lưu cũ theo chính sách',
      title: 'Dọn file sao lưu cũ (.bak, .zip theo ngày) theo chính sách giữ N bản, GFS',
      desc: 'Thư mục sao lưu đầy bản .bak, .zip theo ngày? Cách nhận ra chuỗi bản sao lưu, giữ N bản mới nhất hoặc GFS, và phát hiện lịch sao lưu đã ngừng chạy.',
      lead: 'Phần mềm kế toán, cơ sở dữ liệu, website… mỗi đêm tạo một bản sao lưu mới, nhưng hiếm khi tự xoá bản cũ. Vài năm sau thư mục sao lưu chiếm nửa ổ – và không ai dám xoá vì sợ mất bản cần.',
      s: [
        ['Nhận ra một "chuỗi sao lưu"', 'Các bản cùng gốc tên, khác mốc thời gian hoặc số phiên bản: ketoan_2026-12-01.bak, ketoan_2026-12-02.bak…; site_20261201_2300.zip; baocao_v2, (3), .001. tFolderAudit lấy mốc từ tên file, không có thì dùng ngày sửa.'],
        ['Chọn chính sách giữ', 'Bản web giữ N bản mới nhất; bản máy tính (Pro) có thêm hai chính sách còn lại và gõ được chính sách riêng.', ['N bản mới nhất: đơn giản, hợp sao lưu hằng ngày (VD giữ 14 bản).', 'Bản trong N ngày, tối thiểu M bản: không bao giờ xoá hết khi lịch sao lưu ngừng.', 'GFS (ông – cha – con): bản mới nhất mỗi ngày trong 7 ngày, mỗi tuần trong 4 tuần, mỗi tháng trong 12 tháng, mỗi năm – giữ được lịch sử dài với ít bản.']],
        ['Làm trên bản web', { ol: ['Chọn thư mục chứa bản sao lưu, quét.', 'Thẻ File trùng › Kiểu tìm: Chuỗi bản sao lưu / phiên bản.', 'Đặt Giữ mỗi chuỗi (số bản mới nhất) – đổi lúc nào cũng được, không cần tìm lại.', 'Bản không được giữ là bản có thể dọn – xuất CSV để duyệt trước khi xoá.'] }],
        ['Sức khoẻ sao lưu: lịch đã ngừng chưa?', 'Cùng lúc đó app cảnh báo khi bản mới nhất đã quá cũ so với nhịp thường ngày ("bản mới nhất cách đây 9 ngày, thường mỗi ngày – lịch sao lưu có thể đã ngừng"), thiếu lần sao lưu, hoặc bản nhỏ bất thường (sao lưu lỗi). Bản máy tính có lịch Kiểm tra chuỗi sao lưu gửi email cảnh báo.'],
      ],
      faq: [['Xoá bản sao lưu cũ có rủi ro gì?', 'Nếu bản mới nhất bị lỗi mà bản cũ đã xoá thì không còn gì để khôi phục. Luôn giữ tối thiểu vài bản và kiểm tra khôi phục thử định kỳ – chính sách "trong N ngày, tối thiểu M bản" tránh được việc xoá hết.'], ['GFS là gì?', 'Grandfather-Father-Son: giữ bản hằng ngày (con), hằng tuần (cha), hằng tháng / năm (ông). Ít bản nhưng vẫn quay lại được nhiều mốc thời gian.']],
      cta: 'Thẻ File trùng › Chuỗi bản sao lưu / phiên bản, Sức khoẻ sao lưu; GFS và lịch kiểm tra ở bản máy tính.',
    },
    en: {
      slug: 'clean-up-old-backup-files', name: 'Prune old backups by policy',
      title: 'Clean up old backup files (.bak, dated .zip) with keep-N or GFS retention',
      desc: 'Backup folder full of dated .bak and .zip files? Spot backup chains, keep the newest N or a GFS set, and detect a backup schedule that silently stopped.',
      lead: 'Accounting software, databases and websites create a new backup every night but rarely delete old ones. A few years later the backup folder fills half the drive – and nobody dares to delete anything.',
      s: [
        ['Spotting a "backup chain"', 'Copies sharing a base name with different timestamps or version numbers: ledger_2026-12-01.bak, ledger_2026-12-02.bak…; site_20261201_2300.zip; report_v2, (3), .001. tFolderAudit reads the timestamp from the name, or the modified date when there is none.'],
        ['Choose a retention policy', 'The web version keeps the newest N; the desktop app (Pro) adds the other two and custom policies.', ['Keep the newest N: simple, fits daily backups (e.g. keep 14).', 'Keep N days, at least M copies: never wipes everything when backups stop.', 'GFS (grandfather-father-son): newest per day for 7 days, per week for 4 weeks, per month for 12 months, per year – long history with few copies.']],
        ['In the web version', { ol: ['Pick the backup folder and scan.', 'Duplicates tab › Mode: Backup / version series.', 'Set Keep per series (newest copies) – change it any time without searching again.', 'Copies not kept can go – export CSV to review before deleting.'] }],
        ['Backup health: did the schedule stop?', 'The same view warns when the newest copy is older than the usual rhythm ("newest copy is 9 days old, usually daily – the backup schedule may have stopped"), copies are missing, or a copy is unusually small (failed backup). The desktop app can run a Backup chain check schedule with email alerts.'],
      ],
      faq: [['What is the risk of deleting old backups?', 'If the newest backup is broken and older ones are gone, nothing is left to restore. Keep a minimum count and test restores – "N days, at least M copies" prevents deleting everything.'], ['What is GFS?', 'Grandfather-Father-Son: keep daily (son), weekly (father) and monthly / yearly (grandfather) copies – few files, many restore points.']],
      cta: 'Duplicates tab › Backup / version series, Backup health; GFS and scheduled checks in the desktop app.',
    },
  },

  {
    id: 'compare', topic: 'file-trung', icon: 'git-compare', web: false, date: '2026-12-21', rel: ['backups', 'dups', 'migrate'],
    vi: {
      slug: 'so-sanh-hai-thu-muc', name: 'So sánh hai thư mục, kiểm tra bản sao đủ chưa',
      title: 'So sánh hai thư mục: tìm file thiếu, file khác, kiểm tra bản sao lưu bằng SHA-256',
      desc: 'Chép dữ liệu sang ổ khác xong, làm sao biết đủ và đúng? Cách so sánh hai thư mục theo tên, dung lượng, ngày sửa, nội dung, và kiểm tra bằng danh mục SHA-256.',
      lead: 'Sau khi chép dữ liệu sang ổ ngoài, NAS hay máy chủ mới, số file và tổng dung lượng giống nhau chưa chắc là đủ: có thể thiếu vài file bị khoá, vài file chép hỏng. So sánh hai thư mục trả lời chính xác phần nào thiếu, phần nào khác.',
      s: [
        ['Ba mức so sánh', ['Theo tên + dung lượng + ngày sửa: nhanh, đủ cho phần lớn trường hợp.', 'Theo nội dung từng byte: chắc chắn nhất, chậm hơn vì phải đọc cả hai bên.', 'Theo danh mục SHA-256 đã xuất trước: so một thư mục với "dấu vân tay" của chính nó ở thời điểm trước – phát hiện file bị sửa, thiếu, mới mà không cần bản gốc.']],
        ['Cách có sẵn của Windows', [{ code: 'robocopy "D:\\Data" "E:\\SaoLuu\\Data" /L /E /NJH /NP /FP' }, '/L chỉ liệt kê, không chép: các dòng New File / Newer / Extra là khác biệt. Kiểm tra từng file bằng PowerShell Get-FileHash. Đọc kết quả khá vất vả với hàng nghìn file.']],
        ['So sánh bằng tFolderAudit', { ol: ['Công cụ › So sánh thư mục: chọn A (nguồn) và B (bản sao) – chỉ đọc, không sửa gì.', 'Chọn cách so: tên + dung lượng + ngày sửa; theo nội dung hoặc theo quyền NTFS (Pro).', 'Lọc theo trạng thái (chỉ ở A, chỉ ở B, khác), sắp xếp, xuất HTML / CSV.', 'Chép phần thiếu… mở Sao chép & di chuyển với đúng các mục chỉ có ở A.'] }],
        ['Danh mục SHA-256: kiểm tra định kỳ', 'Khi xuất báo cáo, tích Kèm danh mục SHA-256 (Pro) để lưu mã băm từng file. Sau này So sánh thư mục › theo danh mục cho kết quả khớp / đã sửa / thiếu / mới – hữu ích cho kho lưu trữ hồ sơ không được phép thay đổi. Lịch Kiểm tra SHA-256 chạy việc này định kỳ và gửi email khi có khác biệt.'],
      ],
      faq: [['Ngày sửa khác nhau có nghĩa là file khác không?', 'Không chắc: một số cách chép (qua mạng, FAT32 / exFAT) làm lệch ngày sửa vài giây. Khi nghi ngờ, so theo nội dung để biết chắc.'], ['So sánh có sửa hay xoá gì không?', 'Không. So sánh thư mục chỉ đọc; muốn chép phần thiếu thì dùng nút Chép phần thiếu… (có chạy thử và hoàn tác).']],
      cta: 'Công cụ › So sánh thư mục; danh mục SHA-256 và lịch Kiểm tra SHA-256 (Pro).',
    },
    en: {
      slug: 'compare-two-folders', name: 'Compare two folders, verify a copy',
      title: 'Compare two folders: find missing or changed files, verify backups with SHA-256',
      desc: 'Copied data to another drive – is it complete and intact? Compare two folders by name, size, modified date or content, and verify against a SHA-256 manifest.',
      lead: 'After copying data to an external drive, a NAS or a new server, matching file counts and totals do not prove much: a few locked files may be missing, a few may be corrupt. Comparing the two folders tells you exactly what is missing or different.',
      s: [
        ['Three levels of comparison', ['Name + size + modified date: fast, enough for most cases.', 'Byte-by-byte content: the most certain, slower because both sides are read.', 'Against an earlier SHA-256 manifest: compare a folder with its own past "fingerprint" – find modified, missing and new files without the original.']],
        ['The built-in Windows way', [{ code: 'robocopy "D:\\Data" "E:\\Backup\\Data" /L /E /NJH /NP /FP' }, '/L only lists, nothing is copied: New File / Newer / Extra lines are the differences. Check single files with PowerShell Get-FileHash. Reading this for thousands of files is tedious.']],
        ['Compare with tFolderAudit', { ol: ['Tools › Compare folders: pick A (source) and B (copy) – read-only.', 'Choose the method: name + size + modified date; by content or by NTFS permissions (Pro).', 'Filter by status (only in A, only in B, different), sort, export HTML / CSV.', 'Copy missing… opens Copy & move with exactly the items found only in A.'] }],
        ['SHA-256 manifests for regular checks', 'When exporting a report, tick Include SHA-256 manifest (Pro) to store a hash per file. Later, Compare folders › against a manifest reports match / modified / missing / new – useful for records archives that must not change. The SHA-256 check schedule runs this regularly and emails differences.'],
      ],
      faq: [['Different modified dates – different files?', 'Not necessarily: some copies (over the network, FAT32 / exFAT) shift timestamps by a few seconds. When in doubt, compare by content.'], ['Does comparing change or delete anything?', 'No. Compare folders is read-only; to copy what is missing use Copy missing… (with dry run and undo).']],
      cta: 'Tools › Compare folders; SHA-256 manifests and scheduled SHA-256 checks (Pro).',
    },
  },

  /* ───── Phân quyền NTFS & chia sẻ ───── */
  {
    id: 'perm-audit', topic: 'phan-quyen', icon: 'shield-check', web: false, rel: ['access-denied', 'review', 'perm-backup'],
    vi: {
      slug: 'kiem-tra-phan-quyen-ntfs', name: 'Kiểm tra phân quyền NTFS',
      title: 'Kiểm tra phân quyền thư mục NTFS: ai có quyền gì, xuất báo cáo Excel',
      desc: 'Cách lập ma trận quyền tài khoản × thư mục từ quyền NTFS và Active Directory, tìm quyền rủi ro (Everyone ghi, cấp trực tiếp, tài khoản đã xoá) và xuất Excel.',
      lead: 'Sếp hỏi "ai đang xem được thư mục Kế toán?" – mở Properties › Security từng thư mục rồi tra từng nhóm AD có thể mất cả ngày. Ma trận quyền trả lời câu đó trong vài phút và thành báo cáo luôn.',
      s: [
        ['Đọc mã quyền theo chuẩn icacls', ['F – Toàn quyền · M – Sửa · RX – Đọc & thực thi · R – Đọc · W – Ghi.', 'Quyền có thể đặt thẳng ở thư mục (explicit) hoặc kế thừa từ thư mục cha (inherited).', 'Deny (Từ chối) đặt trực tiếp thắng Allow; nhưng Allow đặt trực tiếp lại thắng Deny kế thừa.']],
        ['Lập ma trận quyền', { ol: ['tFolderAudit bản máy tính › Phân quyền › Ma trận quyền.', 'Chọn thư mục gốc (VD \\\\fs01\\Data) và độ sâu (2 – 3 cấp là đủ cho báo cáo).', 'Bật Tra Active Directory để mở nhóm thành từng người (kể cả nhóm lồng nhau), lấy họ tên, phòng ban.', 'Bấm Lập ma trận: mỗi hàng một tài khoản, mỗi cột một thư mục, ô ghi mã quyền và tô màu theo nơi đặt quyền.'] }],
        ['Tìm quyền rủi ro', 'Chế độ xem Ngoại lệ & rủi ro liệt kê: nhóm chung (Everyone, Authenticated Users, Domain Users) có quyền ghi, cấp quyền trực tiếp cho từng người thay vì nhóm, Toàn quyền cho tài khoản thường, tài khoản không xác định (S-1-5-21-…) hoặc đã vô hiệu hoá, Deny, thư mục tắt kế thừa – kèm khuyến nghị sửa.'],
        ['Xuất báo cáo & theo dõi thay đổi', ['Xuất Excel (.xlsx) có màu, HTML, CSV – đầy đủ hoặc như đang hiển thị, đặt tiêu đề, số hiệu, mức độ mật.', 'Chế độ xem Thay đổi so với lần kiểm tra trước: quyền mới cấp, bị thu hồi, tài khoản mới / không còn.', 'Đặt lịch Kiểm tra quyền định kỳ và gửi email báo cáo.']],
      ],
      faq: [['Có cần quyền Domain Admin không?', 'Không. Đọc quyền NTFS chỉ cần quyền đọc thư mục; tra AD dùng tài khoản miền thường. Thư mục bị chặn đọc thì chạy app bằng quyền quản trị.'], ['Có xem được quyền trên NAS Synology / Linux không?', 'Có: bản máy tính đọc ACL POSIX, NFSv4 và ACL Synology qua chia sẻ / bản dòng lệnh chạy trên NAS.']],
      cta: 'Phân quyền › Ma trận quyền, Ngoại lệ & rủi ro, Thay đổi, xuất Excel.',
    },
    en: {
      slug: 'audit-ntfs-permissions', name: 'Audit NTFS permissions',
      title: 'Audit NTFS folder permissions: who has access to what, export to Excel',
      desc: 'Build an account × folder permission matrix from NTFS and Active Directory, find risky grants (Everyone write, direct grants, deleted accounts) and export to Excel.',
      lead: 'Your manager asks "who can open the Finance folder?". Opening Properties › Security on every folder and expanding every AD group can take a day. A permission matrix answers it in minutes and becomes the report.',
      s: [
        ['Reading icacls-style rights', ['F – Full control · M – Modify · RX – Read & execute · R – Read · W – Write.', 'Rights are set on the folder itself (explicit) or inherited from a parent.', 'An explicit Deny beats Allow; but an explicit Allow beats an inherited Deny.']],
        ['Build the matrix', { ol: ['tFolderAudit desktop › Permissions › Permission matrix.', 'Pick the root (e.g. \\\\fs01\\Data) and a depth (2 – 3 levels is enough for reports).', 'Enable Active Directory lookup to expand groups into people (nested groups included) with names and departments.', 'Click Build: one row per account, one column per folder, each cell shows the right and is colored by where it was set.'] }],
        ['Find risky grants', 'The Exceptions & risks view lists broad groups (Everyone, Authenticated Users, Domain Users) with write access, rights granted directly to people instead of groups, Full control for normal accounts, unknown (S-1-5-21-…) or disabled accounts, Deny entries and folders with inheritance turned off – with recommended fixes.'],
        ['Export and track changes', ['Export colored Excel (.xlsx), HTML or CSV – full or as displayed, with title, reference number and classification.', 'The Changes view compares with the previous audit: new grants, revoked rights, new / removed accounts.', 'Schedule periodic permission audits with emailed reports.']],
      ],
      faq: [['Do I need Domain Admin?', 'No. Reading NTFS permissions only needs read access to the folders; AD lookups work with a normal domain account. Run elevated for folders you cannot read.'], ['Can it read Synology / Linux NAS permissions?', 'Yes: the desktop app reads POSIX ACLs, NFSv4 and Synology ACLs over the share or via the command-line build running on the NAS.']],
      cta: 'Permissions › Permission matrix, Exceptions & risks, Changes, Excel export.',
    },
  },
  {
    id: 'access-denied', topic: 'phan-quyen', icon: 'lock-keyhole', web: false, rel: ['perm-audit', 'perm-backup', 'review'],
    vi: {
      slug: 'vi-sao-bi-tu-choi-truy-cap-thu-muc', name: 'Vì sao bị từ chối truy cập thư mục?',
      title: 'Vì sao người dùng bị "Access denied" thư mục chia sẻ? Cách tìm chỗ đang chặn',
      desc: 'Người dùng không mở được thư mục chia sẻ dù đã cấp quyền? Cách tính quyền hiệu lực từ quyền chia sẻ, NTFS, nhóm AD lồng nhau, Deny, kế thừa – và sửa đúng chỗ.',
      lead: '"Em không vào được thư mục Dự án" – trong khi nhóm của người đó rõ ràng có quyền Sửa. Nguyên nhân thường nằm ở một lớp khác: quyền chia sẻ, một mục Deny kế thừa, hay thư mục chặn kế thừa.',
      s: [
        ['Quyền thật = phần chung của hai lớp', 'Khi mở qua mạng (\\\\máy chủ\\chia sẻ), Windows áp cả quyền chia sẻ (Share permissions) và quyền NTFS, lấy cái chặt hơn. Chia sẻ để Everyone – Read thì dù NTFS cho Sửa, người dùng vẫn chỉ đọc được. Mở trực tiếp trên máy chủ thì chỉ áp NTFS.'],
        ['Những chỗ hay chặn', ['Mục Deny của một nhóm người đó thuộc về (kể cả nhóm lồng nhau, Everyone).', 'Thư mục tắt kế thừa nên quyền của thư mục cha không xuống tới.', 'Không có mục quyền nào khớp với người hoặc nhóm của họ.', 'Người dùng vừa được thêm vào nhóm nhưng chưa đăng xuất / đăng nhập lại (vé Kerberos còn nhóm cũ).']],
        ['Tìm đúng chỗ trong một bước', { ol: ['tFolderAudit › Phân quyền › Kiểm tra truy cập (hoặc chuột phải thư mục › Kiểm tra truy cập…).', 'Chọn tài khoản (VD CONGTY\\lan.nguyen – gõ 2 chữ để tìm trong AD) và thư mục.', 'Bấm Vì sao bị từ chối?: kết luận Toàn quyền / Sửa / Chỉ đọc / Không vào được và chỗ đang chặn.', 'Bảng dưới liệt kê từng mục quyền khớp với người đó: lớp chia sẻ hay NTFS, cho phép / từ chối, kế thừa từ thư mục nào.'] }, 'Cách tính giống thẻ Effective Access của Windows nhưng gộp cả quyền chia sẻ.'],
        ['Sửa cho đúng', ['Cấp cho nhóm phòng ban thay vì từng người – dễ quản lý, dễ rà soát.', 'Cần gấp: Cấp quyền Đọc / Sửa ngay trong thẻ (thêm đúng một mục, ghi nhật ký).', 'Chỉ cần vài ngày (kiểm toán, người làm thay): Quyền tạm thời – tự thu hồi khi hết hạn.']],
      ],
      faq: [['Đã thêm vào nhóm mà vẫn bị từ chối?', 'Người dùng cần đăng xuất / đăng nhập lại (hoặc klist purge) để nhận nhóm mới. Kiểm tra truy cập tính theo nhóm hiện tại trong AD nên sẽ báo "Sửa" – đó là dấu hiệu cần đăng nhập lại.'], ['Có làm được trên Linux / NAS không?', 'Có: tính theo uid và các nhóm (lệnh id) với ACL POSIX hoặc quyền chủ – nhóm – người khác. Tính năng này miễn phí.']],
      cta: 'Phân quyền › Kiểm tra truy cập (miễn phí), Quyền tạm thời (Pro).',
    },
    en: {
      slug: 'why-access-denied-shared-folder', name: 'Why is access to a folder denied?',
      title: 'Why does a user get "Access denied" on a shared folder? Find what blocks it',
      desc: 'A user cannot open a share although their group has rights? Work out effective access from share and NTFS permissions, nested AD groups, Deny and inheritance.',
      lead: '"I can\'t open the Projects folder" – yet their group clearly has Modify. The cause usually sits in another layer: share permissions, an inherited Deny, or a folder that blocks inheritance.',
      s: [
        ['Real access = the overlap of two layers', 'Over the network (\\\\server\\share) Windows applies both share permissions and NTFS permissions and uses the stricter one. If the share says Everyone – Read, NTFS Modify still only gives read. Opening the folder locally on the server applies NTFS only.'],
        ['Common blockers', ['A Deny entry for a group the user belongs to (nested groups and Everyone included).', 'Inheritance disabled, so parent rights never reach the folder.', 'No entry matching the user or any of their groups.', 'The user was just added to a group but has not signed out and in again (Kerberos ticket still has the old groups).']],
        ['Find it in one step', { ol: ['tFolderAudit › Permissions › Access check (or right-click a folder › Access check…).', 'Choose the account (e.g. CONTOSO\\lan.nguyen – type two letters to search AD) and the folder.', 'Click Why is access denied?: verdict Full / Modify / Read only / No access and what blocks it.', 'The table lists every matching entry: share or NTFS layer, allow / deny, and the folder it is inherited from.'] }, 'It works like Windows\' Effective Access tab, with share permissions included.'],
        ['Fix it properly', ['Grant to a department group instead of individuals – easier to manage and review.', 'Urgent: Grant Read / Modify right from the tab (adds one entry, logged).', 'Only for a few days (auditors, stand-ins): Temporary access – revoked automatically on expiry.']],
      ],
      faq: [['Added to the group but still denied?', 'The user must sign out and in (or run klist purge) to get the new group. Access check uses current AD membership, so it will say "Modify" – a sign the user needs to log on again.'], ['Does it work on Linux / NAS?', 'Yes: it uses the uid and groups (the id command) with POSIX ACLs or owner / group / other modes. This feature is free.']],
      cta: 'Permissions › Access check (free), Temporary access (Pro).',
    },
  },
  {
    id: 'perm-backup', topic: 'phan-quyen', icon: 'rotate-ccw', web: false, rel: ['perm-audit', 'access-denied', 'migrate'],
    vi: {
      slug: 'sao-luu-khoi-phuc-quyen-ntfs', name: 'Sao lưu & khôi phục quyền NTFS',
      title: 'Sao lưu và khôi phục quyền NTFS (icacls /save, /restore) – sửa quyền bị hỏng',
      desc: 'Lỡ tay đặt lại quyền cả cây thư mục? Cách sao lưu quyền NTFS trước khi sửa, so sánh và khôi phục, bật lại kế thừa, xoá tài khoản không xác định, nhận quyền sở hữu.',
      lead: 'Một lần "Replace all child object permissions" nhầm chỗ có thể khoá cả phòng ban ngoài thư mục của họ. Sao lưu quyền chỉ mất vài giây – và là thứ đầu tiên nên làm trước khi sửa quyền hay chuyển dữ liệu.',
      s: [
        ['Cách có sẵn của Windows', [{ code: 'icacls "D:\\Data" /save quyen.txt /t /c' }, 'Khôi phục chạy ở thư mục cha (đường dẫn trong tệp là tương đối):', { code: 'icacls "D:\\" /restore quyen.txt' }, 'Nhược điểm: không xem được tệp sao lưu khác gì hiện tại, khôi phục ghi đè mọi mục.']],
        ['Sao lưu & khôi phục bằng tFolderAudit', { ol: ['Phân quyền › Sao lưu & sửa quyền › Sao lưu quyền: chọn thư mục gốc – lưu chủ sở hữu + ACL cả cây thành .tfaacl và .icacls (khôi phục được bằng icacls trên máy không có app).', 'Khôi phục quyền: chọn bản sao lưu › So sánh với hiện tại để thấy mục nào đã khác.', 'Khôi phục quyền…: chỉ ghi lại các mục khác, cha trước con; Khôi phục vào thư mục khác khi dữ liệu đã chuyển sang ổ / máy mới.'] }],
        ['Sửa các lỗi quyền hay gặp', ['Bật kế thừa cho thư mục đang chặn kế thừa.', 'Đặt lại quyền mọi mục con theo thư mục cha (như icacls /reset /t).', 'Xoá tài khoản không xác định – quyền của tài khoản đã bị xoá, hiện dạng S-1-5-21-….', 'Nhận quyền sở hữu khi Administrators bị khoá ngoài (như takeown + icacls /grant).'], 'Mọi lần sửa đều Chạy thử trước, tự sao lưu quyền hiện tại và có Hoàn tác lần sửa trước. App không cho sửa cả cây ở thư mục hệ thống và gốc ổ.'],
        ['Thói quen tốt', 'Đặt lịch Sao lưu quyền hằng ngày (Pro) cho thư mục dữ liệu chung, giữ nhiều bản: khi có sự cố – kể cả mã độc đổi quyền – bạn biết chính xác quyền hôm qua là gì.'],
      ],
      faq: [['Khôi phục quyền có đụng tới nội dung file không?', 'Không. Chỉ ghi lại chủ sở hữu và danh sách quyền (ACL); nội dung, ngày sửa giữ nguyên.'], ['Phần nào miễn phí?', 'Sao lưu, khôi phục và sửa riêng một thư mục là miễn phí. Áp cả thư mục con, đặt lại quyền, lịch sao lưu quyền là Pro.']],
      cta: 'Phân quyền › Sao lưu & sửa quyền: Sao lưu · Khôi phục · Sửa quyền, có Hoàn tác.',
    },
    en: {
      slug: 'backup-restore-ntfs-permissions', name: 'Back up & restore NTFS permissions',
      title: 'Back up and restore NTFS permissions (icacls /save, /restore) – repair broken ACLs',
      desc: 'Reset permissions on the wrong tree? Back up NTFS permissions before changes, compare and restore, re-enable inheritance, remove unknown accounts, take ownership.',
      lead: 'One "Replace all child object permissions" in the wrong place can lock a whole department out. Backing up permissions takes seconds – and is the first thing to do before changing rights or moving data.',
      s: [
        ['The built-in Windows way', [{ code: 'icacls "D:\\Data" /save acl.txt /t /c' }, 'Restore from the parent folder (paths in the file are relative):', { code: 'icacls "D:\\" /restore acl.txt' }, 'Downside: you cannot see how the backup differs from now, and restore rewrites every entry.']],
        ['With tFolderAudit', { ol: ['Permissions › Back up & repair permissions › Back up: pick the root – owner + ACL of the whole tree saved as .tfaacl and .icacls (restorable with icacls on machines without the app).', 'Restore: pick a backup › Compare with current to see what changed.', 'Restore permissions…: rewrites only the differing entries, parents first; Restore into another folder after data moved to a new drive / server.'] }],
        ['Repair common problems', ['Enable inheritance on folders that block it.', 'Reset all child permissions to the parent (like icacls /reset /t).', 'Remove unknown accounts – rights of deleted accounts shown as S-1-5-21-….', 'Take ownership when Administrators are locked out (like takeown + icacls /grant).'], 'Every repair has a dry run, automatically backs up current permissions and can Undo the last repair. System folders and drive roots are protected from tree-wide changes.'],
        ['Good habit', 'Schedule a daily permission backup (Pro) for shared data and keep several copies: after an incident – even ransomware changing ACLs – you know exactly what the rights were yesterday.'],
      ],
      faq: [['Does restoring permissions touch file contents?', 'No. Only the owner and access control list are rewritten; content and dates stay the same.'], ['What is free?', 'Backing up, restoring and repairing a single folder are free. Applying to subfolders, resetting permissions and scheduled backups are Pro.']],
      cta: 'Permissions › Back up & repair permissions: Back up · Restore · Repair, with Undo.',
    },
  },

  {
    id: 'open-files', topic: 'phan-quyen', icon: 'folder-open', web: false, date: '2026-12-21', rel: ['access-denied', 'perm-audit', 'canary'],
    vi: {
      slug: 'ai-dang-mo-file-tren-may-chu', name: 'Ai đang mở file trên máy chủ?',
      title: 'File đang được mở bởi người khác: tìm ai đang mở file trên thư mục chia sẻ',
      desc: 'Không sửa, đổi tên hay xoá được file vì "đang được mở bởi người khác"? Cách tìm ai đang mở file qua mạng, phiên SMB, tiến trình đang khoá file trên máy chủ.',
      lead: '"The action can\'t be completed because the file is open in another program" – trên thư mục chia sẻ, người giữ file thường đang ngồi ở máy khác. Biết đúng tên người và máy thì chỉ cần nhắn họ đóng file, không phải khởi động lại máy chủ.',
      s: [
        ['Cách có sẵn của Windows (trên máy chủ)', ['Computer Management › System Tools › Shared Folders › Open Files: danh sách file đang mở qua mạng và người mở.', { code: 'Get-SmbOpenFile | Where-Object Path -like "*BaoCao*" | Select ClientUserName, ClientComputerName, Path' }, 'Close-SmbOpenFile đóng cưỡng bức – người đang sửa có thể mất phần chưa lưu, chỉ dùng khi đã báo trước.', 'File bị khoá bởi chính máy chủ (dịch vụ sao lưu, phần mềm diệt virus) không hiện ở đây – cần Resource Monitor › CPU › Associated Handles.']],
        ['Tìm nhanh bằng tFolderAudit', { ol: ['Thư mục chia sẻ › File đang mở: file đang mở qua mạng gom theo thư mục, ai mở, chế độ (đọc / ghi), có khoá hay không.', 'Phiên SMB: máy nào, người dùng nào, mở bao nhiêu file, kết nối / không hoạt động bao lâu.', 'Tiến trình khoá file: ứng dụng / dịch vụ đang giữ file trên chính máy này.', 'Từ Explorer: chuột phải thư mục › t F o l d e r A u d i t › Ai đang mở thư mục này – mở thẳng đúng thư mục.'] }, 'tFolderAudit chỉ liệt kê, không tự đóng file của người khác – tránh làm mất dữ liệu đang sửa.'],
        ['Khi cần đóng file', ['Nhắn người đang mở lưu và đóng file – cách an toàn nhất.', 'Người đã về, máy vẫn bật: dùng Close-SmbOpenFile hoặc Computer Management › Close Open File, chấp nhận mất phần chưa lưu.', 'File Excel mở chung thường xuyên: cân nhắc đưa lên SharePoint / OneDrive để nhiều người sửa cùng lúc.']],
        ['Trước khi bảo trì máy chủ', 'Xem danh sách phiên SMB và file đang mở trước khi khởi động lại hay chuyển dữ liệu: bước Kiểm tra trước của Chuyển máy chủ file cũng liệt kê file đang mở qua mạng.'],
      ],
      faq: [['Cần quyền gì để xem file đang mở?', 'Quyền quản trị trên máy chủ chứa thư mục chia sẻ. Chạy tFolderAudit bằng quyền quản trị trên máy chủ, hoặc tài khoản có quyền quản trị máy chủ đó.'], ['NAS Synology có xem được không?', 'Tính năng này đọc phiên SMB của máy chủ Windows. Với NAS, dùng trang quản trị của NAS (Synology: Resource Monitor › Connections).']],
      cta: 'Thư mục chia sẻ › File đang mở, Phiên SMB, Tiến trình khoá file; menu Explorer Ai đang mở thư mục này.',
    },
    en: {
      slug: 'who-has-a-file-open-on-the-server', name: 'Who has a file open on the server?',
      title: 'File is open by another user: find who has a file open on a shared folder',
      desc: 'Can\'t edit, rename or delete a file because it is "open in another program"? Find who has it open over the network, the SMB sessions and processes locking files.',
      lead: '"The action can\'t be completed because the file is open in another program" – on a shared folder the person holding it is usually at another PC. Knowing the user and computer means you just ask them to close it instead of rebooting the server.',
      s: [
        ['The built-in Windows way (on the server)', ['Computer Management › System Tools › Shared Folders › Open Files: files open over the network and who opened them.', { code: 'Get-SmbOpenFile | Where-Object Path -like "*Report*" | Select ClientUserName, ClientComputerName, Path' }, 'Close-SmbOpenFile forces it closed – unsaved work can be lost, warn the user first.', 'Files locked by the server itself (backup service, antivirus) do not appear here – use Resource Monitor › CPU › Associated Handles.']],
        ['Find it fast in tFolderAudit', { ol: ['Shared folders › Open files: files open over the network grouped by folder, who opened them, mode (read / write), locks.', 'SMB sessions: which computer, which user, how many open files, connected / idle time.', 'File locks: apps / services holding files on this computer.', 'From Explorer: right-click a folder › t F o l d e r A u d i t › Who has this folder open – opens the right folder directly.'] }, 'tFolderAudit only lists; it never closes other people\'s files – so nobody loses unsaved work.'],
        ['When the file must be closed', ['Ask the user to save and close – the safest way.', 'User gone, PC still on: Close-SmbOpenFile or Computer Management › Close Open File, accepting unsaved changes are lost.', 'Excel files shared all day: consider SharePoint / OneDrive for real co-authoring.']],
        ['Before server maintenance', 'Check SMB sessions and open files before rebooting or moving data: the pre-check step of File server migration also lists files open over the network.'],
      ],
      faq: [['What rights do I need?', 'Administrator rights on the server hosting the share. Run tFolderAudit elevated on the server, or with an account that administers it.'], ['Does it work for a Synology NAS?', 'This reads SMB sessions of Windows servers. For a NAS use its admin console (Synology: Resource Monitor › Connections).']],
      cta: 'Shared folders › Open files, SMB sessions, File locks; Explorer menu Who has this folder open.',
    },
  },

  /* ───── Bảo mật & tuân thủ ───── */
  {
    id: 'canary', topic: 'bao-mat', icon: 'triangle-alert', web: false, rel: ['review', 'perm-backup', 'usb'],
    vi: {
      slug: 'phat-hien-ma-doc-tong-tien-bang-file-moi', name: 'Phát hiện mã độc tống tiền bằng file mồi',
      title: 'Phát hiện mã độc tống tiền (ransomware) sớm bằng file mồi trên máy chủ file',
      desc: 'File mồi (canary / honeyfile) báo động ngay khi ransomware bắt đầu mã hoá thư mục chia sẻ. Cách đặt, cách theo dõi và việc cần làm khi báo động.',
      lead: 'Ransomware mã hoá hàng nghìn file mỗi phút. Phát hiện sớm vài phút có thể là khác biệt giữa mất một thư mục và mất cả máy chủ. File mồi là cách đơn giản, ít báo nhầm để có những phút đó.',
      s: [
        ['File mồi hoạt động thế nào', 'Đặt vào mỗi thư mục chia sẻ quan trọng 2 file trông như dữ liệu thật, tên đứng đầu và cuối danh sách (mã độc thường mã hoá theo thứ tự tên). Người dùng thật không có lý do mở chúng. Khi file mồi bị sửa, xoá hoặc đổi tên (thêm đuôi lạ) – gần như chắc chắn có thứ gì đó đang mã hoá hàng loạt.'],
        ['Đặt và theo dõi', { ol: ['tFolderAudit › Bảo mật › Bẫy mã độc tống tiền › Đặt file mồi vào các thư mục chia sẻ.', 'Khi app mở: kiểm tra mỗi 15 giây, báo động hiện cửa sổ cảnh báo + nhật ký (miễn phí).', 'Theo dõi cả khi app đóng (Pro): lịch chạy nền mỗi giờ, kiểm tra mỗi 30 giây.', 'Gửi email khẩn tới người trực (Pro).'] }],
        ['Chặn lan tiếp', 'Trên máy chủ Windows, tFolderAudit (Pro, quyền quản trị) có thể tự ngắt phiên SMB của người đang mở file mồi / ghi nhiều file nhất – máy bị nhiễm mất kết nối tới chia sẻ, việc mã hoá dừng lại. Có nút Ngắt phiên người nghi ngờ để làm tay.'],
        ['Khi có báo động', ['Ngắt mạng máy nghi nhiễm (theo tên máy / người dùng trong cảnh báo).', 'Tạm dừng chia sẻ bị ảnh hưởng.', 'Kiểm tra Shadow Copy và bản sao lưu ngoài – thẻ Ổ đĩa › Tổng quan cho biết số bản Shadow Copy.', 'Xử lý xong mới Đặt lại file mồi.']],
        ['Kết hợp với dấu hiệu bất thường', 'Thẻ Bảo mật › Dấu hiệu bất thường tự soát kết quả quét: đuôi file của họ ransomware đã biết, file "hướng dẫn chuộc dữ liệu", nhiều tài liệu cùng bị thêm một đuôi lạ, nhiều file bị sửa trong cùng một giờ.'],
      ],
      faq: [['File mồi có thay được phần mềm diệt virus không?', 'Không. Đây là lớp phát hiện bổ sung trên máy chủ file – vẫn cần phần mềm bảo mật trên máy trạm, cập nhật hệ thống và bản sao lưu ngoại tuyến.'], ['Người dùng mở nhầm file mồi thì sao?', 'Chỉ mở để xem không làm báo động; sửa / xoá / đổi tên mới báo. Tên file ghi rõ là file kiểm soát an ninh, không nên xoá.']],
      cta: 'Bảo mật › Bẫy mã độc tống tiền; dòng lệnh --canary-place, --canary-check.',
    },
    en: {
      slug: 'detect-ransomware-with-canary-files', name: 'Detect ransomware with canary files',
      title: 'Detect ransomware early with canary files on a Windows file server',
      desc: 'Canary files (honeyfiles) raise the alarm the moment ransomware starts encrypting a share. How to place them, how they are watched and what to do on an alert.',
      lead: 'Ransomware encrypts thousands of files a minute. Catching it a few minutes earlier can mean losing one folder instead of the whole server. Canary files are a simple, low-noise way to win those minutes.',
      s: [
        ['How canary files work', 'Put two realistic-looking files in each important share, named to sort first and last (ransomware often encrypts in name order). Real users have no reason to touch them. When a canary is modified, deleted or renamed (a strange extension added), something is almost certainly encrypting in bulk.'],
        ['Place and watch', { ol: ['tFolderAudit › Security › Ransomware canaries › Place canaries in your shares.', 'While the app is open: checked every 15 seconds, alerts pop up with a log (free).', 'Watch even when the app is closed (Pro): an hourly background schedule checking every 30 seconds.', 'Send urgent email to whoever is on call (Pro).'] }],
        ['Stop the spread', 'On a Windows server tFolderAudit (Pro, admin rights) can close the SMB sessions of whoever has the canaries open / writes the most files – the infected PC loses the share and encryption stops. A Disconnect suspect button does it manually.'],
        ['When the alarm goes off', ['Disconnect the suspected computer (name / user is in the alert).', 'Pause the affected shares.', 'Check Shadow Copies and offline backups – Drives › Overview shows the shadow copy count.', 'Re-arm the canaries once cleaned up.']],
        ['Pair it with anomaly checks', 'Security › Anomalies reviews scan results for known ransomware extensions, ransom notes, many documents sharing one new extension and many files modified within the same hour.'],
      ],
      faq: [['Do canaries replace antivirus?', 'No. They are an extra detection layer on the file server – you still need endpoint protection, patching and offline backups.'], ['What if a user opens a canary?', 'Just opening it does not alert; modifying, deleting or renaming does. The file name says it is a security control file that must not be deleted.']],
      cta: 'Security › Ransomware canaries; CLI --canary-place, --canary-check.',
    },
  },
  {
    id: 'review', topic: 'bao-mat', icon: 'list', web: false, rel: ['perm-audit', 'access-denied', 'dept-report'],
    vi: {
      slug: 'ra-soat-quyen-truy-cap-dinh-ky', name: 'Rà soát quyền truy cập định kỳ',
      title: 'Rà soát quyền truy cập thư mục định kỳ (ISO 27001 A.5.18) – có biên bản',
      desc: 'Quy trình rà soát quyền thư mục mỗi quý theo ISO/IEC 27001: người phụ trách xác nhận GIỮ / THU HỒI, thu hồi có sao lưu, lập biên bản ký – không cần Excel thủ công.',
      lead: 'Nhân viên chuyển phòng, nghỉ việc, cộng tác viên hết hợp đồng – quyền vào thư mục cũ thì vẫn còn. Rà soát quyền định kỳ là yêu cầu của ISO/IEC 27001 (A.5.18) và hầu hết quy định an toàn thông tin.',
      s: [
        ['Ai làm gì', ['IT: lập danh sách quyền hiện tại, gửi đi, thực hiện thu hồi, lưu biên bản.', 'Người phụ trách dữ liệu (trưởng phòng): quyết định từng người GIỮ hay THU HỒI – vì họ biết ai cần.', 'Tần suất: mỗi quý với dữ liệu nhạy cảm, 6 – 12 tháng với dữ liệu thường.']],
        ['Quy trình với tFolderAudit', { ol: ['Phân quyền › Rà soát quyền định kỳ › Lập đợt rà soát: mỗi nhóm dữ liệu (phòng ban) một danh sách – tài khoản, quyền cao nhất, cấp trực tiếp hay kế thừa. Tài khoản không xác định / đã vô hiệu hoá được gợi ý sẵn THU HỒI.', 'Gửi người phụ trách… (Pro): mỗi trưởng phòng nhận file CSV của phòng mình, điền cột Quyết định rồi gửi lại.', 'Nhập file đã điền (chọn nhiều file một lần), hoặc quyết định ngay trong app.', 'Thu hồi các mục THU HỒI… (Pro): tự sao lưu quyền trước, gỡ quyền trực tiếp; quyền kế thừa được ghi rõ để thu hồi ở thư mục cha.', 'Biên bản: HTML in / lưu PDF – từng nhóm, quyết định, người quyết định, thời điểm, kết quả, chỗ ký.'] }],
        ['Tự động mỗi quý', 'Lịch rà soát (Pro) tự lập đợt mới và gửi cho người phụ trách mỗi 3 / 6 / 12 tháng. Kiểm toán viên hỏi bằng chứng thì in biên bản các đợt đã làm.'],
      ],
      faq: [['Khác gì xuất ma trận quyền ra Excel?', 'Ma trận quyền cho biết hiện trạng. Rà soát thêm phần quyết định của người phụ trách, thực hiện thu hồi có sao lưu và biên bản làm bằng chứng tuân thủ.'], ['Người phụ trách có cần cài tFolderAudit không?', 'Không – họ chỉ mở file CSV (Excel), điền GIỮ / THU HỒI và gửi lại qua email.']],
      cta: 'Phân quyền › Rà soát quyền định kỳ; dòng lệnh --access-review.',
    },
    en: {
      slug: 'user-access-review', name: 'Periodic access review',
      title: 'Periodic user access review for shared folders (ISO 27001 A.5.18) with minutes',
      desc: 'Run quarterly folder access reviews per ISO/IEC 27001: data owners mark KEEP / REVOKE, revocations are backed up, signed minutes are produced – no manual spreadsheets.',
      lead: 'People change departments, leave, contracts end – their access to old folders stays. Periodic access review is required by ISO/IEC 27001 (A.5.18) and most security frameworks.',
      s: [
        ['Who does what', ['IT: collects current access, sends it out, carries out revocations and files the minutes.', 'Data owners (department heads): decide KEEP or REVOKE per person – they know who needs it.', 'Frequency: quarterly for sensitive data, every 6 – 12 months otherwise.']],
        ['The workflow in tFolderAudit', { ol: ['Permissions › Access review › New review: one list per data group (department) – account, highest right, direct or inherited. Unknown / disabled accounts are pre-marked REVOKE.', 'Send to owners… (Pro): each head receives their department\'s CSV, fills in the Decision column and replies.', 'Import completed files (several at once), or decide inside the app.', 'Revoke REVOKE items… (Pro): backs up permissions first, removes direct grants; inherited grants are flagged for revocation at the parent.', 'Minutes: printable HTML / PDF – per group, decision, decided by, when, result, signature lines.'] }],
        ['Automate it', 'The review schedule (Pro) creates a new round and mails owners every 3 / 6 / 12 months. When auditors ask for evidence, print the minutes of past rounds.'],
      ],
      faq: [['How is this different from exporting the permission matrix?', 'The matrix shows the current state. A review adds the owners\' decisions, backed-up revocations and minutes as compliance evidence.'], ['Do data owners need tFolderAudit?', 'No – they open a CSV in Excel, mark KEEP / REVOKE and email it back.']],
      cta: 'Permissions › Access review; CLI --access-review.',
    },
  },
  {
    id: 'usb', topic: 'bao-mat', icon: 'folder', web: false, rel: ['canary', 'big-folders', 'dups'],
    vi: {
      slug: 'usb-bi-an-file-chi-con-shortcut', name: 'USB bị ẩn file, chỉ còn shortcut',
      title: 'USB bị virus ẩn hết thư mục, chỉ còn shortcut: cách lấy lại file an toàn',
      desc: 'Cắm USB chỉ thấy shortcut, thư mục thật biến mất? File vẫn còn – chỉ bị ẩn. Cách hiện lại file, cách ly shortcut độc hại, không mất dữ liệu.',
      lead: 'Cắm USB vào thấy các thư mục biến thành shortcut, bấm vào thì không mở ra gì (mà đang chạy virus). Tin tốt: dữ liệu gần như luôn còn nguyên, chỉ bị đặt thuộc tính Ẩn + Hệ thống.',
      s: [
        ['Chuyện gì đã xảy ra', '"Virus shortcut" bật thuộc tính Ẩn + Hệ thống cho thư mục thật, rồi tạo shortcut cùng tên chạy script độc (cmd, wscript, .vbs, .js…). Bấm shortcut = chạy virus và lây sang máy đang dùng. Đừng bấm vào shortcut.'],
        ['Cách tay bằng lệnh Windows', [{ code: 'attrib -h -s -r /s /d E:\\*.*' }, 'Thay E: bằng ký tự ổ USB. Lệnh hiện lại file nhưng không xoá shortcut và script độc – bạn phải tự tìm và xoá đúng file.']],
        ['Bằng tFolderAudit (miễn phí)', { ol: ['Công cụ › Khôi phục file ẩn (USB): chọn ổ USB (app tự liệt kê ổ rời) › Kiểm tra – chỉ đọc.', 'Danh sách: thư mục / file bị ẩn, shortcut giả, autorun.inf, script ở gốc ổ – mục nên cách ly được tích sẵn.', 'Khôi phục file bị ẩn: bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc.', 'Cách ly mục đã chọn: chuyển shortcut giả, script vào thư mục cách ly và đổi đuôi .quarantine – không xoá thẳng, có Hoàn tác.'] }],
        ['Sau khi lấy lại file', ['Quét USB và máy tính bằng Windows Security (nút Mở Windows Security trong app).', 'Chép dữ liệu quan trọng ra chỗ khác, cân nhắc định dạng lại USB.', 'Tắt AutoPlay cho ổ rời trên máy dùng chung.']],
      ],
      faq: [['Dữ liệu có bị mất không?', 'Hầu hết trường hợp không – file chỉ bị ẩn. Nếu sau khi hiện lại vẫn không thấy, có thể là loại mã độc khác (mã hoá / xoá) – ngừng ghi thêm vào USB và dùng phần mềm khôi phục dữ liệu.'], ['tFolderAudit có diệt virus không?', 'Không – tFolderAudit hiện lại file và cách ly shortcut / script đáng ngờ. Vẫn cần quét bằng phần mềm diệt virus sau đó.']],
      cta: 'Công cụ › Khôi phục file ẩn (USB) – miễn phí, có Hoàn tác.',
    },
    en: {
      slug: 'usb-shortcut-virus-recover-hidden-files', name: 'USB shows only shortcuts',
      title: 'USB shortcut virus hid all folders: how to recover your files safely',
      desc: 'USB drive shows only shortcuts and your folders are gone? The files are still there – just hidden. Unhide them, quarantine the malicious shortcuts and lose nothing.',
      lead: 'You plug in a USB drive and every folder has become a shortcut that opens nothing (while running malware). Good news: the data is almost always intact, just marked Hidden + System.',
      s: [
        ['What happened', 'A "shortcut virus" sets the Hidden + System attributes on the real folders and creates same-named shortcuts that run a script (cmd, wscript, .vbs, .js…). Clicking one runs the malware and infects the PC. Do not click the shortcuts.'],
        ['The manual Windows way', [{ code: 'attrib -h -s -r /s /d E:\\*.*' }, 'Replace E: with the USB drive letter. This unhides files but leaves the shortcuts and scripts – you must find and delete the right ones yourself.']],
        ['With tFolderAudit (free)', { ol: ['Tools › Recover hidden files (USB): pick the USB drive (removable drives are listed) › Check – read-only.', 'The list shows hidden folders / files, fake shortcuts, autorun.inf and scripts in the drive root – items to quarantine are pre-ticked.', 'Recover hidden files: clears Hidden / System / Read-only.', 'Quarantine selected: moves fake shortcuts and scripts to a quarantine folder renamed .quarantine – never deleted outright, with Undo.'] }],
        ['Afterwards', ['Scan the USB drive and PC with Windows Security (Open Windows Security button in the app).', 'Copy important data elsewhere and consider reformatting the drive.', 'Turn off AutoPlay for removable drives on shared PCs.']],
      ],
      faq: [['Is my data lost?', 'Usually not – it is only hidden. If nothing appears after unhiding, it may be different malware (encrypting / deleting) – stop writing to the drive and use data recovery software.'], ['Is tFolderAudit an antivirus?', 'No – it unhides files and quarantines suspicious shortcuts / scripts. Scan with an antivirus afterwards.']],
      cta: 'Tools › Recover hidden files (USB) – free, with Undo.',
    },
  },

  {
    id: 'bitlocker-vss', topic: 'bao-mat', icon: 'shield-check', web: false, date: '2026-12-21', rel: ['canary', 'smart', 'migrate'],
    vi: {
      slug: 'kiem-tra-bitlocker-shadow-copy', name: 'Kiểm tra BitLocker & Shadow Copy',
      title: 'Kiểm tra BitLocker và Shadow Copy trên máy chủ file: ổ đã mã hoá, có bản khôi phục?',
      desc: 'Ổ dữ liệu đã mã hoá BitLocker chưa, có mật khẩu khôi phục không, Shadow Copy còn bao nhiêu bản? Cách kiểm tra nhanh và đọc các cảnh báo cần chú ý.',
      lead: 'Hai câu hỏi kiểm toán hay gặp với máy chủ file: "mất ổ cứng thì dữ liệu có bị đọc trộm không?" (BitLocker) và "xoá nhầm, bị mã độc thì lấy lại bản hôm qua thế nào?" (Shadow Copy). Cả hai kiểm tra được trong một lần.',
      s: [
        ['Cách có sẵn của Windows', [{ code: 'manage-bde -status' }, 'Liệt kê từng ổ: trạng thái mã hoá, thuật toán, các khoá bảo vệ (TPM, mật khẩu khôi phục…).', { code: 'vssadmin list shadows' }, 'Liệt kê các bản Shadow Copy theo ổ và thời điểm. Cả hai lệnh cần cửa sổ quản trị và phải chạy trên từng máy chủ.']],
        ['Kiểm tra bằng tFolderAudit', { ol: ['Ổ đĩa › Tổng quan ổ đĩa (Windows, quyền quản trị) › Kiểm tra – thư mục \\\\máy\\chia sẻ thì hỏi chính máy chủ đó.', 'BitLocker: trạng thái, thuật toán, khoá bảo vệ của từng ổ.', 'Shadow Copy / VSS: số bản, bản cũ nhất / mới nhất; kèm hạn mức NTFS và FSRM.', 'Phần Cần chú ý ở trên: mức, mục, phát hiện, khuyến nghị – gồm cả các chia sẻ.'] }],
        ['Những cảnh báo cần xử lý', ['Ổ dữ liệu không mã hoá: máy chủ đặt ở văn phòng, ổ tháo mang đi được – nên bật BitLocker.', 'Không có mật khẩu khôi phục: hỏng TPM / bo mạch là mất dữ liệu – sao lưu khoá khôi phục vào AD / Entra ID hoặc in cất két.', 'Không có Shadow Copy, hoặc bản mới nhất đã quá cũ: lịch chụp đã ngừng.', 'Shadow Copy không thay được sao lưu: mã độc tống tiền thường xoá Shadow Copy trước khi mã hoá – vẫn cần bản sao lưu ngoại tuyến.']],
        ['Đưa vào hồ sơ bàn giao', 'Tài liệu bàn giao máy chủ file (Xuất báo cáo ›) ghi sẵn BitLocker, Shadow Copy, hạn mức, chia sẻ của từng ổ – một trang HTML in được cho người tiếp nhận hoặc kiểm toán.'],
      ],
      faq: [['Bật Shadow Copy ở đâu?', 'Chuột phải ổ › Properties › Shadow Copies › Enable, chỉnh Settings để đặt lịch (mặc định 7:00 và 12:00 ngày làm việc) và giới hạn dung lượng.'], ['Có xem được trên NAS không?', 'Phần này đọc BitLocker / VSS của Windows. NAS có cơ chế riêng (Synology: mã hoá thư mục chia sẻ, Snapshot Replication) – xem trong trang quản trị NAS.']],
      cta: 'Ổ đĩa › Tổng quan ổ đĩa (BitLocker, Shadow Copy, hạn mức), Tài liệu bàn giao máy chủ file.',
    },
    en: {
      slug: 'check-bitlocker-shadow-copies', name: 'Check BitLocker & Shadow Copies',
      title: 'Check BitLocker and Shadow Copies on a file server: encrypted, recoverable?',
      desc: 'Is the data drive BitLocker-encrypted, is there a recovery password, how many Shadow Copies exist? Check quickly and understand the warnings that matter.',
      lead: 'Two audit questions every file server gets: "if a disk is stolen, can the data be read?" (BitLocker) and "after a mistake or ransomware, how do we get yesterday\'s version?" (Shadow Copies). Both can be checked in one go.',
      s: [
        ['The built-in Windows way', [{ code: 'manage-bde -status' }, 'Lists each volume: encryption state, algorithm and protectors (TPM, recovery password…).', { code: 'vssadmin list shadows' }, 'Lists shadow copies per volume and time. Both need an elevated prompt on each server.']],
        ['Check with tFolderAudit', { ol: ['Drives › Overview (Windows, admin) › Check – for \\\\server\\share it asks that server.', 'BitLocker: state, algorithm and protectors of each volume.', 'Shadow Copies / VSS: count, oldest / newest; plus NTFS and FSRM quotas.', 'The Needs attention section on top: level, item, finding, recommendation – shares included.'] }],
        ['Warnings to act on', ['Unencrypted data volume: a server in an office has removable disks – turn BitLocker on.', 'No recovery password: a failed TPM / motherboard means lost data – escrow keys to AD / Entra ID or print and lock them away.', 'No shadow copies, or the newest is old: the schedule has stopped.', 'Shadow copies are not backups: ransomware usually deletes them before encrypting – keep offline backups.']],
        ['Put it in the handover file', 'The File server handover document (Export ›) includes BitLocker, shadow copies, quotas and shares per volume – one printable HTML page for the next admin or the auditor.'],
      ],
      faq: [['Where do I enable Shadow Copies?', 'Right-click the volume › Properties › Shadow Copies › Enable, then Settings for the schedule (default 7:00 and 12:00 on weekdays) and size limit.'], ['Does it work on a NAS?', 'This reads Windows BitLocker / VSS. A NAS has its own features (Synology: shared folder encryption, Snapshot Replication) – check its admin console.']],
      cta: 'Drives › Overview (BitLocker, Shadow Copies, quotas), File server handover document.',
    },
  },

  /* ───── Quản trị máy chủ file ───── */
  {
    id: 'dept-report', topic: 'may-chu-file', icon: 'printer', web: false, rel: ['growth', 'big-folders', 'review'],
    vi: {
      slug: 'bao-cao-dung-luong-theo-phong-ban', name: 'Báo cáo dung lượng theo phòng ban',
      title: 'Báo cáo dung lượng máy chủ file theo phòng ban, gửi email tự động hằng tháng',
      desc: 'Lập báo cáo dung lượng theo phòng ban / dự án từ máy chủ file: xu hướng tăng, dự báo ngày đầy, chi phí lưu trữ, gửi riêng từng trưởng phòng theo lịch.',
      lead: '"Phòng nào dùng nhiều nhất, tăng bao nhiêu mỗi tháng, bao giờ phải mua ổ mới?" – câu hỏi IT nào cũng gặp khi xin ngân sách. Báo cáo theo phòng ban trả lời bằng số liệu thay vì cảm giác.',
      s: [
        ['Khai báo phòng ban một lần', { ol: ['Quét thư mục dữ liệu chung (VD \\\\fs01\\Data).', 'Chuột phải thư mục › Đặt các thư mục con làm nhóm dữ liệu – hoặc Sửa nhóm dữ liệu… để đặt tên hiển thị (Ke toan → Phòng Kế toán) và gom thành khối.', 'Thư mục con của một nhóm cũng là nhóm (Ke toan\\Hoa don)? Bật Trừ nhóm con khỏi nhóm cha để mỗi byte chỉ tính một lần, tổng = 100%.'] }],
        ['Báo cáo có gì', ['Dung lượng, số file, % từng phòng ban, cột So với lần trước.', 'Xu hướng dung lượng tối đa 180 ngày, tốc độ tăng / tháng, ngày ổ dự kiến đầy.', 'Chi phí lưu trữ ước tính mỗi năm (nhập đơn giá mỗi TB / tháng và số bản sao lưu).', 'Tuỳ chọn kèm phân quyền, dung lượng theo chủ sở hữu, file lớn, file cũ – theo hồ sơ báo cáo (Chi tiết cho IT, Tóm tắt cho lãnh đạo…).']],
        ['Gửi tự động', 'Cài đặt › Lịch & tác vụ › Lịch mới › Quét dung lượng (Pro): hằng tuần / ngày cuối tháng, email bản tổng hợp cho IT và Gửi riêng báo cáo từng nhóm dữ liệu cho trưởng phòng (người nhận theo nhóm dữ liệu). Windows chạy bằng Task Scheduler, máy tắt đúng giờ thì chạy bù khi bật lại.'],
        ['Xuất định dạng nào', 'HTML (mở trên trình duyệt), PDF nhúng phông tiếng Việt, CSV cho Excel. Điền tiêu đề, kỳ báo cáo, số hiệu, kính gửi, logo đơn vị – báo cáo dùng được như văn bản nội bộ.'],
      ],
      faq: [['Có cần cài trên máy chủ không?', 'Không bắt buộc: chạy trên máy IT và quét \\\\máy chủ\\chia sẻ. Cài (portable) trên máy chủ thì quét nhanh hơn và đọc được thêm thông tin ổ (BitLocker, Shadow Copy, hạn mức).'], ['NAS Synology / QNAP thì sao?', 'Quét qua chia sẻ SMB từ máy Windows, hoặc chạy bản dòng lệnh / Docker / gói SPK trên NAS theo lịch.']],
      cta: 'Nhóm dữ liệu, Xu hướng dung lượng, Chi phí lưu trữ, Lịch & tác vụ, Người nhận theo nhóm dữ liệu.',
    },
    en: {
      slug: 'storage-report-by-department', name: 'Storage report by department',
      title: 'File server storage report by department, emailed automatically every month',
      desc: 'Build storage reports per department or project from a file server: growth trend, predicted full date, storage cost, separate reports to each head on a schedule.',
      lead: '"Which department uses the most, how fast is it growing, when do we buy disks?" – every IT team hears this at budget time. A per-department report answers with numbers instead of guesses.',
      s: [
        ['Define departments once', { ol: ['Scan the shared data folder (e.g. \\\\fs01\\Data).', 'Right-click › Set subfolders as data groups – or Edit data groups… to set display names (Finance → Finance Department) and roll them into divisions.', 'Groups inside groups (Finance\\Invoices)? Keep Subtract child groups from parent on so each byte counts once and totals 100%.'] }],
        ['What the report contains', ['Size, file count and % per department, plus Change since last scan.', 'Storage trend up to 180 days, growth per month and the predicted full date.', 'Estimated yearly storage cost (enter price per TB / month and number of copies).', 'Optional permissions, size by owner, largest and oldest files – per report profile (Detailed for IT, Executive summary…).']],
        ['Send it automatically', 'Settings › Schedules & jobs › New schedule › Storage scan (Pro): weekly / last day of month, the summary to IT and Send a separate report per data group to each department head. Windows uses Task Scheduler and catches up after missed runs.'],
        ['Formats', 'HTML for the browser, PDF with embedded fonts, CSV for Excel. Add a title, period, reference number, addressee and logo so it works as an internal document.'],
      ],
      faq: [['Do I install it on the server?', 'Not required: run it on an IT PC and scan \\\\server\\share. Running it (portable) on the server is faster and adds volume details (BitLocker, Shadow Copies, quotas).'], ['What about Synology / QNAP NAS?', 'Scan over SMB from Windows, or run the command-line / Docker / SPK build on the NAS on a schedule.']],
      cta: 'Data groups, Storage trend, Storage cost, Schedules & jobs, per-group recipients.',
    },
  },
  {
    id: 'migrate', topic: 'may-chu-file', icon: 'server', web: false, rel: ['perm-backup', 'dept-report', 'smart'],
    vi: {
      slug: 'chuyen-du-lieu-sang-may-chu-file-moi', name: 'Chuyển dữ liệu sang máy chủ file mới',
      title: 'Chuyển dữ liệu sang máy chủ file / NAS mới giữ nguyên quyền: robocopy, 7 bước',
      desc: 'Kế hoạch chuyển máy chủ file không mất quyền NTFS: kiểm tra trước, sao lưu quyền, robocopy giữ quyền, chép bù, xác minh, chuyển chia sẻ và biên bản bàn giao.',
      lead: 'Chuyển máy chủ file hỏng thường không phải vì chép thiếu file, mà vì quyền bị mất, đường dẫn quá dài, chia sẻ quên tạo lại, hay chép xong mới phát hiện thiếu chỗ. Chia việc thành 7 bước để không sót.',
      s: [
        ['Lệnh chép giữ quyền', [{ code: 'robocopy \\\\fs01\\Data \\\\fs02\\Data /E /COPY:DATSO /DCOPY:DAT /MT:16 /R:1 /W:1 /LOG:chep.log' }, 'DATSO = dữ liệu, thuộc tính, thời gian, quyền (Security), chủ sở hữu; thêm U (auditing) và /B khi chạy quyền quản trị. Linux / NAS: rsync -aAXH.']],
        ['7 bước của tFolderAudit › Công cụ › Chuyển máy chủ file', { ol: ['Kiểm tra trước (miễn phí, chỉ đọc): số file, dung lượng, chỗ trống ở đích, đường dẫn > 255 ký tự, tên không hợp lệ, junction, thư mục không đọc được, file đang mở.', 'Sao lưu quyền (.tfaacl) để so sánh / khôi phục ở đích.', 'Chép bằng robocopy (Windows) hoặc rsync – nhật ký riêng.', 'Chép bù ngay trước giờ chuyển (ngoài giờ làm việc) – chỉ phần thay đổi.', 'Xác minh: file thiếu / khác cỡ / thừa ở đích, quyền ở đích so với bản sao lưu.', 'Chuyển chia sẻ: lệnh PowerShell New-SmbShare tạo lại chia sẻ + lưu ý tắt chia sẻ cũ, cập nhật DFS / ánh xạ ổ.', 'Biên bản HTML in được: các bước, kết quả, khác biệt, chỗ ký.'] }, 'Trạng thái từng bước được lưu – làm tiếp hôm sau được. Bước 2 – 7 là Pro.'],
        ['Mẹo để chuyển êm', ['Dùng DFS Namespace để người dùng giữ đường dẫn cũ khi máy chủ đổi.', 'Thông báo giờ chuyển, đặt chia sẻ cũ chỉ đọc trong lúc chép bù.', 'Dọn trước khi chuyển: file trùng, bản sao lưu cũ, dữ liệu không ai dùng nhiều năm – chép ít hơn, nhanh hơn.', 'Lập Tài liệu bàn giao máy chủ file (ổ đĩa, chia sẻ, quyền, hạn mức, lịch) cho người tiếp nhận.']],
      ],
      faq: [['Chép bằng Explorer có giữ quyền không?', 'Chép (copy) sang ổ khác thì file nhận quyền của thư mục đích, không giữ quyền cũ. Muốn giữ quyền phải dùng robocopy /COPY:DATSO (hoặc /SEC), hoặc sao lưu quyền rồi khôi phục.'], ['Đường dẫn quá 255 ký tự có sao không?', 'Nhiều ứng dụng và Explorer cũ không mở được. Bước Kiểm tra trước liệt kê các đường dẫn này để rút gọn tên thư mục trước khi chuyển.']],
      cta: 'Công cụ › Chuyển máy chủ file (7 bước), Sao lưu & sửa quyền, Tài liệu bàn giao máy chủ file.',
    },
    en: {
      slug: 'migrate-file-server-keep-permissions', name: 'Migrate to a new file server',
      title: 'Migrate a file server or NAS and keep NTFS permissions: robocopy in 7 steps',
      desc: 'A file server migration plan that keeps NTFS permissions: pre-checks, ACL backup, robocopy with ACLs, delta copy, verification, recreated shares, handover report.',
      lead: 'File server migrations rarely fail because files were missed. They fail because permissions were lost, paths were too long, shares were forgotten or the target ran out of space. Split the job into 7 steps.',
      s: [
        ['The copy command that keeps permissions', [{ code: 'robocopy \\\\fs01\\Data \\\\fs02\\Data /E /COPY:DATSO /DCOPY:DAT /MT:16 /R:1 /W:1 /LOG:copy.log' }, 'DATSO = data, attributes, timestamps, security (ACLs), owner; add U (auditing) and /B when elevated. Linux / NAS: rsync -aAXH.']],
        ['The 7 steps in tFolderAudit › Tools › File server migration', { ol: ['Pre-check (free, read-only): file count, size, free space at the target, paths > 255 characters, invalid names, junctions, unreadable folders, open files.', 'Back up permissions (.tfaacl) to compare / restore at the target.', 'Copy with robocopy (Windows) or rsync – separate log.', 'Delta copy right before cut-over (out of hours) – changes only.', 'Verify: missing / different-size / extra files at the target, target permissions vs. the backup.', 'Move shares: PowerShell New-SmbShare commands recreate the shares, plus notes on disabling old shares and updating DFS / mapped drives.', 'Printable HTML report: steps, results, differences, signature lines.'] }, 'Each step\'s status is saved – continue the next day. Steps 2 – 7 are Pro.'],
        ['Tips for a smooth cut-over', ['Use a DFS Namespace so users keep the same paths when the server changes.', 'Announce the cut-over time and make old shares read-only during the delta copy.', 'Clean up first: duplicates, old backups, data untouched for years – less to copy, faster.', 'Produce the File server handover document (volumes, shares, permissions, quotas, schedules) for whoever takes over.']],
      ],
      faq: [['Does copying in Explorer keep permissions?', 'Copying to another volume gives files the target folder\'s permissions. To keep them use robocopy /COPY:DATSO (or /SEC), or back up permissions and restore them.'], ['Do paths over 255 characters matter?', 'Many apps and older Explorer versions cannot open them. The pre-check lists them so you can shorten folder names before migrating.']],
      cta: 'Tools › File server migration (7 steps), Back up & repair permissions, File server handover document.',
    },
  },
  {
    id: 'mkdir', topic: 'may-chu-file', icon: 'folder', web: false, date: '2026-12-21', rel: ['dept-report', 'perm-audit', 'migrate'],
    vi: {
      slug: 'tao-thu-muc-hang-loat', name: 'Tạo thư mục hàng loạt theo mẫu',
      title: 'Tạo nhiều thư mục cùng lúc từ danh sách Excel: theo phòng ban, năm, tháng, dự án',
      desc: 'Cần tạo cây thư mục cho 30 phòng ban × 12 tháng, hay mỗi nhân viên một thư mục? Cách tạo thư mục hàng loạt từ mẫu và danh sách Excel, xem trước, hoàn tác.',
      lead: 'Đầu năm IT thường phải dựng lại cây thư mục: mỗi phòng ban một thư mục năm, bên trong 12 tháng; mỗi dự án mới một bộ thư mục chuẩn; mỗi nhân viên một thư mục riêng. Làm tay vừa lâu vừa dễ sai tên.',
      s: [
        ['Cách có sẵn của Windows', [{ code: 'for /L %i in (1,1,12) do md "D:\\Data\\KeToan\\2027\\%i"' }, 'Hoặc PowerShell New-Item với Import-Csv. Được việc nhưng khó cho cấu trúc nhiều cấp có điều kiện, không xem trước, không hoàn tác.']],
        ['Mẫu cấu trúc của tFolderAudit', 'Mỗi dòng mẫu một thư mục, thụt lề là thư mục con; biến lấy từ cột của danh sách hoặc có sẵn ({yyyy}, {mm}, {quy}):', { code: '{phong}\n  {yyyy}\n    {t:00}_{t:thang}   [lặp: t = 1..12]\n  Kho                [nếu: kho = có]' }, ['{phong}: lặp qua từng dòng danh sách (cột "phong").', '[lặp: t = 1..12] tạo 01_Tháng 1 … 12_Tháng 12.', '[nếu: kho = có] chỉ tạo khi cột "kho" là "có".', '{stt:000}_{ho_ten} [sắp: ho_ten] đánh số 001, 002… theo tên A → Z.']],
        ['Các bước', { ol: ['Công cụ › Tạo thư mục: chọn thư mục gốc.', 'Dán danh sách từ Excel (hoặc mở CSV, hoặc lấy từ nhóm dữ liệu) – dòng đầu là tên cột.', 'Gõ mẫu hoặc chọn mẫu ví dụ có sẵn.', 'Xem trước: xanh = sẽ tạo · xám = đã có · đỏ = lỗi (tên cấm, quá dài).', 'Tạo thư mục. Sai thì Hoàn tác lần tạo gần nhất – xoá các thư mục lần đó tạo nếu vẫn còn rỗng.'] }],
        ['An toàn', 'Công cụ chỉ tạo thư mục mới: không xoá, không đổi tên, không động tới file, không sửa phân quyền (thư mục mới kế thừa quyền của thư mục cha). Lưu mẫu để năm sau dùng lại. Muốn phân quyền chuẩn cho cả cây, đặt quyền ở thư mục cha rồi kiểm tra bằng Ma trận quyền.'],
      ],
      faq: [['Tên có dấu tiếng Việt có được không?', 'Được. Có tuỳ chọn bỏ dấu ({ten:khongdau} hoặc ô Bỏ dấu tiếng Việt) và thay ký tự Windows không cho phép trong tên thư mục bằng "_".'], ['Thư mục đã có thì sao?', 'Bỏ qua, không ghi đè – xem trước hiện màu xám. Chạy lại mẫu nhiều lần chỉ tạo phần còn thiếu.']],
      cta: 'Công cụ › Tạo thư mục: mẫu, danh sách Excel / CSV, xem trước, hoàn tác.',
    },
    en: {
      slug: 'create-folders-in-bulk', name: 'Create folders in bulk from a template',
      title: 'Create many folders at once from an Excel list: by department, year, month, project',
      desc: 'Need a folder tree for 30 departments × 12 months, or one folder per employee? Create folders in bulk from a template and an Excel list, with preview and undo.',
      lead: 'At the start of each year IT rebuilds folder trees: a year folder per department with 12 months inside, a standard set for every new project, a personal folder per employee. By hand it is slow and names drift.',
      s: [
        ['The built-in Windows way', [{ code: 'for /L %i in (1,1,12) do md "D:\\Data\\Finance\\2027\\%i"' }, 'Or PowerShell New-Item with Import-Csv. It works, but multi-level trees with conditions are hard, and there is no preview or undo.']],
        ['tFolderAudit templates', 'One folder per template line, indentation = subfolder; variables come from list columns or built-ins ({yyyy}, {mm}, {quy}):', { code: '{dept}\n  {yyyy}\n    {t:00}_{t:month}   [loop: t = 1..12]\n  Warehouse          [if: store = yes]' }, ['{dept}: repeated for each row of the list (column "dept").', '[loop: t = 1..12] creates 01 … 12 month folders.', '[if: store = yes] only when the "store" column is "yes".', '{stt:000}_{name} [sort: name] numbers folders 001, 002… in A → Z order.']],
        ['Steps', { ol: ['Tools › Create folders: pick the root.', 'Paste the list from Excel (or open a CSV, or use data groups) – first row = column names.', 'Type a template or start from a bundled example.', 'Preview: green = will be created · grey = exists · red = error (invalid or too long name).', 'Create. Wrong? Undo the last run – removes the folders it created if they are still empty.'] }],
        ['Safe by design', 'It only creates new folders: no deleting, renaming, touching files or changing permissions (new folders inherit from the parent). Save templates for next year. For consistent permissions across the tree, set them on the parent and verify with the Permission matrix.'],
      ],
      faq: [['Can names contain accents?', 'Yes. You can strip accents ({name:khongdau} or the Strip Vietnamese accents option) and replace characters Windows forbids in folder names with "_".'], ['What if a folder already exists?', 'It is skipped, never overwritten – shown grey in the preview. Running the template again only creates what is missing.']],
      cta: 'Tools › Create folders: templates, Excel / CSV lists, preview, undo.',
    },
  },
  /* ───── Đợt 3 (24/12/2026) ───── */
  {
    id: 'owners', topic: 'dung-luong', icon: 'list', web: false, date: '2026-12-24', rel: ['growth', 'dept-report', 'big-folders'],
    vi: {
      slug: 'ai-chiem-bao-nhieu-dung-luong-may-chu-file', name: 'Ai chiếm bao nhiêu dung lượng?',
      title: 'Ai đang chiếm bao nhiêu dung lượng trên máy chủ file? Thống kê theo chủ sở hữu',
      desc: 'Thư mục chung không cho biết ai bỏ file vào. Cách thống kê dung lượng theo chủ sở hữu (Owner) từng file, tìm tài khoản đã xoá còn giữ dữ liệu, quy ra chi phí.',
      lead: 'Ổ chung đầy mà thư mục nào cũng "của phòng": khó biết ai thật sự bỏ vào 300 GB video. Mỗi file NTFS có một chủ sở hữu (Owner) – thường là người tạo ra nó. Cộng theo chủ sở hữu là ra bảng "ai chiếm bao nhiêu".',
      s: [
        ['Chủ sở hữu file là gì?', 'Khi một người tạo file trên ổ NTFS, Windows ghi tài khoản đó làm Owner (xem ở Properties › Security › Advanced). Owner không đổi khi file được sửa hay chép sang thư mục khác trong cùng ổ, nên khá sát với "ai bỏ file này vào". Ngoại lệ: file do quản trị viên tạo hoặc chép bằng công cụ giữ nguyên chủ sở hữu.'],
        ['Các bước', { ol: ['Quét thư mục chung hoặc \\\\fs01\\Data bằng bản máy tính.', 'Phân loại file › Theo chủ sở hữu › bấm Đọc chủ sở hữu (chạy nền – thư mục lớn / ổ mạng mất vài phút).', 'Bảng xếp theo dung lượng: chủ sở hữu, dung lượng, %, số file.', 'Bật Chi phí lưu trữ (Cài đặt) để có thêm cột chi phí / năm – dễ trình bày với lãnh đạo.', 'Xuất CSV gửi trưởng phòng hoặc ghép vào báo cáo định kỳ.'] }],
        ['Tài khoản không xác định (SID mồ côi)', 'Dòng tô cam là file mà chủ sở hữu là tài khoản đã bị xoá (người đã nghỉ việc) – Windows chỉ còn hiện chuỗi S-1-5-21-…. Đây thường là dữ liệu không ai quản lý: xem lại rồi bàn giao cho người phụ trách, lưu trữ hoặc xoá. Nút Sửa tài khoản không xác định… mở công cụ đổi chủ sở hữu / gỡ mục quyền mồ côi (có sao lưu quyền trước).'],
        ['Dùng kết quả thế nào', ['Nói chuyện bằng số liệu: "anh đang giữ 180 GB, 70% là video > 2 năm" thay vì nhắc chung chung.', 'Kết hợp Theo tuổi file và File lớn để biết phần nào nên chuyển sang lưu trữ.', 'Muốn chia theo phòng ban thay vì từng người: dùng Nhóm dữ liệu (bài Báo cáo dung lượng theo phòng ban).']],
      ],
      faq: [['Bản web có đọc được chủ sở hữu không?', 'Không – trình duyệt không cho đọc thông tin bảo mật của file. Cần bản máy tính trên Windows (hoặc bản NAS: uid / chủ sở hữu file Linux).'], ['Đọc chủ sở hữu có sửa gì trên file không?', 'Không. Chỉ đọc; chỉ khi bạn bấm sửa tài khoản không xác định và xác nhận thì mới đổi chủ sở hữu / quyền, có sao lưu và nhật ký.']],
      cta: 'Phân loại file › Theo chủ sở hữu, Chi phí lưu trữ, xuất CSV.',
    },
    en: {
      slug: 'storage-usage-by-file-owner', name: 'Who uses how much space?',
      title: 'Who is using how much space on the file server? Storage usage by file owner',
      desc: 'Shared folders do not tell you who put files there. Total storage by file owner, find deleted accounts still holding data, and turn gigabytes into yearly cost.',
      lead: 'The shared drive is full and every folder "belongs to the department": hard to tell who actually dropped in 300 GB of video. Every NTFS file has an owner – usually whoever created it. Add sizes up per owner and you get "who uses how much".',
      s: [
        ['What is a file owner?', 'When someone creates a file on NTFS, Windows records that account as Owner (Properties › Security › Advanced). Editing the file or moving it within the same volume keeps the owner, so it is a good proxy for "who put this here". Exceptions: files created by administrators or copied with tools that preserve ownership.'],
        ['Steps', { ol: ['Scan the shared folder or \\\\fs01\\Data with the desktop app.', 'File types › By owner › click Read owners (runs in the background – large folders / network shares take minutes).', 'The table is sorted by size: owner, size, %, file count.', 'Turn on Storage cost (Settings) for a cost-per-year column – handy for management.', 'Export CSV for department heads or attach it to a periodic report.'] }],
        ['Unknown accounts (orphaned SIDs)', 'Orange rows are files owned by deleted accounts (people who left) – Windows only shows S-1-5-21-…. This is usually unmanaged data: review it, hand it over, archive or delete. Fix unknown accounts… opens the tool that changes the owner / removes orphaned entries (permissions are backed up first).'],
        ['Using the results', ['Talk numbers: "you hold 180 GB, 70% video older than 2 years" instead of a vague reminder.', 'Combine with File ages and Largest files to see what should move to archive.', 'Per department instead of per person: use data groups (see Storage report by department).']],
      ],
      faq: [['Can the web version read owners?', 'No – browsers cannot read a file\'s security information. Use the desktop app on Windows (or the NAS version: Linux file owner / uid).'], ['Does reading owners change anything?', 'No. It only reads; ownership or permissions change only if you click fix unknown accounts and confirm, with a backup and a log.']],
      cta: 'File types › By owner, Storage cost, CSV export.',
    },
  },
  {
    id: 'dup-names', topic: 'file-trung', icon: 'copy', web: true, date: '2026-12-24', rel: ['dups', 'backups', 'big-folders'],
    vi: {
      slug: 'tim-file-trung-ten-ten-gan-giong', name: 'Tìm file trùng tên, tên gần giống',
      title: 'Tìm file trùng tên và tên gần giống: "Copy", "(1)", "final", "_v2" khắp ổ đĩa',
      desc: 'Báo cáo (1).docx, Báo cáo - Copy.docx, Bao cao final v2.docx… Cách gom file cùng tên hoặc tên gần giống ở nhiều thư mục để dọn bản cũ mà không cần đọc nội dung.',
      lead: 'Tìm trùng theo nội dung chỉ bắt được file giống từng byte. Còn những bản "Báo cáo (1)", "Báo cáo - Copy", "Báo cáo final v2" đã sửa đôi chút thì nội dung khác nhau – phải tìm theo tên.',
      s: [
        ['Ba kiểu tìm theo tên', ['Trùng tên: cùng tên file ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt) – ghi rõ cùng cỡ (nhiều khả năng là một file) hay khác cỡ (các bản khác nhau).', 'Tên gần giống: bỏ dấu, ký tự ngăn cách và phần đuôi kiểu bản sao (Copy, (1), final, _v2…) rồi so độ giống trong cùng đuôi file; chọn mức Giống ≥ (mặc định 85%).', 'Chuỗi bản sao lưu: cùng gốc tên, khác mốc ngày / số phiên bản (bài Dọn file sao lưu cũ).']],
        ['Các bước', { ol: ['Quét thư mục (bản web: chọn thư mục trên trình duyệt; bản máy tính: cả ổ hoặc ổ mạng).', 'Thẻ Trùng lặp › chọn Kiểu tìm: Trùng tên hoặc Tên gần giống.', 'Sắp xếp nhóm theo lãng phí nhiều nhất, mới nhất hay nhiều bản nhất.', 'Mở từng nhóm, so ngày sửa và cỡ để biết bản nào là bản cuối.', 'Bản máy tính: nhóm không phải trùng thì chuột phải › Không phải trùng – lần sau không hiện.'] }],
        ['Xử lý cẩn thận', 'Tên giống không có nghĩa nội dung giống. Vì vậy với nhóm tìm theo tên, bản máy tính chỉ cho Cách ly (hoàn tác được) hoặc đưa vào Thùng rác, và kiểm tra lại cỡ, ngày sửa ngay trước khi xử lý. Muốn chắc chắn hai file y hệt thì chạy Kiểu tìm Trùng nội dung.'],
      ],
      faq: [['Tìm theo tên có nhanh không?', 'Rất nhanh: chỉ dùng tên, cỡ, ngày từ lần quét, không đọc nội dung file.'], ['Bản web có làm được không?', 'Có – Trùng tên, Tên gần giống và Chuỗi bản sao lưu chạy ngay trên trình duyệt, không tải file lên máy chủ. Bản máy tính thêm xử lý (cách ly, Thùng rác), lịch chạy và báo cáo.']],
      cta: 'Thẻ Trùng lặp › Kiểu tìm: Trùng tên, Tên gần giống.',
    },
    en: {
      slug: 'find-files-with-same-or-similar-names', name: 'Find same-name and similar-name files',
      title: 'Find files with the same or similar names: "Copy", "(1)", "final", "_v2" everywhere',
      desc: 'Report (1).docx, Report - Copy.docx, Report final v2.docx… Group files with the same or similar names across folders to clean up old versions without reading content.',
      lead: 'Content-based duplicate search only catches byte-identical files. The "Report (1)", "Report - Copy" and "Report final v2" copies were edited a little, so their content differs – you have to search by name.',
      s: [
        ['Three name-based modes', ['Same name: identical file names in different folders (case- and accent-insensitive) – marked same size (probably one file) or different size (different versions).', 'Similar names: strips accents, separators and copy suffixes (Copy, (1), final, _v2…) then compares similarity within the same extension; choose Similar ≥ (default 85%).', 'Backup series: same base name, different date stamps / version numbers (see Prune old backups).']],
        ['Steps', { ol: ['Scan a folder (web: pick it in the browser; desktop: a whole drive or a network share).', 'Duplicates tab › Search type: Same name or Similar names.', 'Sort groups by most waste, newest or most copies.', 'Open each group and compare modified dates and sizes to find the final version.', 'Desktop app: for a group that is not a duplicate, right-click › Not duplicates – it stays hidden next time.'] }],
        ['Handle with care', 'Similar names do not mean identical content. So for name-based groups the desktop app only offers Quarantine (undoable) or Recycle Bin, and re-checks size and modified date right before acting. To be sure two files are identical, use the Same content search type.'],
      ],
      faq: [['Is name search fast?', 'Very: it only uses names, sizes and dates from the scan and never reads file content.'], ['Does the web version support it?', 'Yes – Same name, Similar names and Backup series run in the browser and upload nothing. The desktop app adds actions (quarantine, Recycle Bin), schedules and reports.']],
      cta: 'Duplicates tab › Search type: Same name, Similar names.',
    },
  },
  {
    id: 'temp-access', topic: 'phan-quyen', icon: 'calendar', web: false, date: '2026-12-24', rel: ['access-denied', 'review', 'perm-backup'],
    vi: {
      slug: 'cap-quyen-thu-muc-tam-thoi-tu-het-han', name: 'Cấp quyền thư mục tạm thời, tự hết hạn',
      title: 'Cấp quyền thư mục tạm thời, tự thu hồi khi hết hạn (kiểm toán, người làm thay)',
      desc: 'Kiểm toán cần đọc thư mục Kế toán 7 ngày, người làm thay cần quyền 2 tuần – rồi ai nhớ thu hồi? Cách cấp quyền NTFS có ngày hết hạn và tự thu hồi đúng mục đã cấp.',
      lead: 'Quyền "cấp tạm" là nguồn rò rỉ dữ liệu phổ biến: cấp cho kiểm toán, cho người làm thay khi đồng nghiệp nghỉ phép… rồi không ai thu hồi. Một năm sau, rà soát quyền mới thấy hàng chục mục quyền không còn lý do tồn tại.',
      s: [
        ['Windows không có sẵn quyền hết hạn', 'Quyền NTFS không có ngày hết hạn. Cách thường làm là ghi lịch nhắc rồi tự vào gỡ – dễ quên, và dễ gỡ nhầm mục quyền khác. Active Directory có thành viên nhóm có thời hạn (PAM) nhưng cần mức chức năng rừng mới và cấu hình riêng.'],
        ['Cách làm với tFolderAudit', { ol: ['Phân quyền › Quyền tạm thời: chọn thư mục, tài khoản (VD CONGTY\\kiemtoan01), quyền Đọc hoặc Sửa.', 'Chọn thời hạn 1 – 90 ngày, ghi lý do (VD Kiểm toán năm 2026).', 'Bấm Cấp quyền tạm thời – thêm đúng một mục quyền, ghi nhật ký.', 'Hết hạn: lịch Thu hồi quyền tạm thời (chạy mỗi giờ, tự tạo) gỡ đúng mục đã cấp; email nhắc trước 1 ngày nếu đã cài email.'] }],
        ['Quản lý danh sách', ['Bảng hiện thư mục, tài khoản, quyền, từ – hết hạn, còn lại, người cấp, lý do.', 'Thu hồi ngay… khi xong việc sớm; Gia hạn 7 ngày khi cần thêm.', 'Hiện cả mục đã thu hồi để tra lại khi kiểm toán hỏi.', 'Từ thẻ Kiểm tra truy cập cũng có nút Cấp tạm thời… ngay sau khi tìm ra vì sao người đó bị chặn.']],
        ['Nguyên tắc nên giữ', 'Cấp quyền thấp nhất đủ dùng (Đọc thay vì Sửa), thời hạn ngắn nhất, luôn ghi lý do. Với quyền lâu dài, cấp cho nhóm phòng ban thay vì từng người – và rà soát định kỳ (bài Rà soát quyền truy cập định kỳ).'],
      ],
      faq: [['Thu hồi có đụng tới quyền khác của người đó không?', 'Không. tFolderAudit chỉ gỡ đúng mục quyền nó đã thêm; quyền có sẵn từ trước (trực tiếp hoặc qua nhóm) giữ nguyên.'], ['Máy tắt đúng lúc hết hạn thì sao?', 'Lần chạy kế tiếp của lịch (hoặc khi mở thẻ Quyền tạm thời) sẽ thu hồi mục quá hạn. Tính năng này thuộc bản Pro.']],
      cta: 'Phân quyền › Quyền tạm thời (PRO), Kiểm tra truy cập › Cấp tạm thời….',
    },
    en: {
      slug: 'temporary-folder-access-auto-expire', name: 'Temporary folder access that expires',
      title: 'Grant temporary folder access that is revoked automatically (auditors, stand-ins)',
      desc: 'Auditors need read access to Finance for 7 days, a stand-in needs two weeks – and who remembers to revoke it? Grant NTFS access with an expiry date and auto-revoke.',
      lead: 'Temporary grants are a classic data leak: access for auditors, for a stand-in while a colleague is on leave… and nobody takes it back. A year later an access review finds dozens of entries with no reason to exist.',
      s: [
        ['Windows has no expiring permissions', 'NTFS permissions have no expiry date. The usual approach is a calendar reminder and manual removal – easy to forget, and easy to remove the wrong entry. Active Directory offers time-bound group membership (PAM) but it needs a newer forest functional level and extra setup.'],
        ['How to do it in tFolderAudit', { ol: ['Permissions › Temporary access: pick the folder, the account (e.g. CONGTY\\auditor01), Read or Modify.', 'Choose a duration of 1 – 90 days and a reason (e.g. 2026 audit).', 'Click Grant temporary access – exactly one entry is added and logged.', 'On expiry the Revoke temporary access schedule (hourly, created automatically) removes exactly that entry; an email reminder goes out a day before if email is set up.'] }],
        ['Managing the list', ['The table shows folder, account, right, from – until, time left, granted by and reason.', 'Revoke now… when work ends early; Extend 7 days when more time is needed.', 'Show revoked entries too, for when auditors ask.', 'The Access check tab also has Grant temporarily… right after it explains why someone is blocked.']],
        ['Good practice', 'Grant the lowest right that works (Read rather than Modify), the shortest period, always with a reason. For long-term access, grant to a department group instead of individuals – and review regularly (see Periodic access review).'],
      ],
      faq: [['Does revoking touch the person\'s other permissions?', 'No. tFolderAudit removes only the entry it added; existing rights (direct or via groups) stay as they were.'], ['What if the PC is off at expiry time?', 'The next run of the schedule (or opening the Temporary access tab) revokes overdue entries. This is a Pro feature.']],
      cta: 'Permissions › Temporary access (PRO), Access check › Grant temporarily….',
    },
  },
  {
    id: 'wrong-ext', topic: 'bao-mat', icon: 'triangle-alert', web: false, date: '2026-12-24', rel: ['canary', 'usb', 'big-folders'],
    vi: {
      slug: 'tim-file-doi-duoi-gia-dang', name: 'Tìm file đổi đuôi, giả dạng',
      title: 'Tìm file bị đổi đuôi, giả dạng (hoadon.pdf.exe) và file có thể đã bị mã hoá',
      desc: 'Đuôi file nói dối được: phim.dat thật ra là MP4, hoadon.jpg lại là chương trình. Cách nhận diện loại file thật theo nội dung, tìm file giả dạng và file bị mã hoá.',
      lead: 'Windows đoán loại file theo đuôi. Đuôi đổi được tuỳ ý – vô tình (tải về bị đổi tên) hoặc cố ý (mã độc giả làm hoá đơn PDF). Muốn biết file thật sự là gì phải đọc phần đầu nội dung, nơi mỗi định dạng có "chữ ký" riêng.',
      s: [
        ['Bốn trường hợp cần để ý', ['Đuôi sai: phim.dat thật ra là video MP4, baocao.xlsx thật ra là Word – thường vô hại, chỉ mở không được.', 'Không có đuôi: nhận diện được loại nhưng tên không có đuôi.', 'Giả dạng – nguy hiểm: chương trình / script mang đuôi ảnh, tài liệu (hoadon.jpg là exe), tên hai đuôi (hoadon.pdf.exe), tên có ký tự đảo chiều để che đuôi thật. Không mở – kiểm tra bằng phần mềm diệt virus.', 'Nội dung không khớp đuôi: đuôi .docx, .pdf… nhưng nội dung không phải – file hỏng; nếu nội dung toàn dữ liệu ngẫu nhiên thì có thể đã bị mã độc tống tiền mã hoá.']],
        ['Các bước', { ol: ['Quét thư mục bằng bản máy tính.', 'Tìm file › Theo định dạng: chọn Tất cả nhóm – bật Nhận diện loại thật (PRO, đọc 64 KB đầu mỗi file).', 'Ô Hiện để Có vấn đề – chỉ còn các file ở bốn trường hợp trên.', 'File Giả dạng: báo bộ phận an ninh / quét virus, không mở từ đây.', 'File Đuôi sai / Không có đuôi: Sửa đuôi… đổi về đúng loại (chỉ đổi tên, có nhật ký, hoàn tác được).'] }],
        ['Kết hợp với cảnh báo mã độc', 'Nhiều file Nội dung không khớp đuôi xuất hiện cùng lúc trong một thư mục là dấu hiệu xấu. Thẻ Bảo mật kiểm tra thêm đuôi của họ mã độc đã biết, file hướng dẫn chuộc dữ liệu, nhiều file bị sửa trong cùng một giờ; Bẫy mã độc tống tiền báo ngay khi file mồi bị đụng tới (bài liên quan).'],
      ],
      faq: [['Sửa đuôi có thể biến file thành chương trình không?', 'Không. Sửa đuôi không bao giờ đổi sang đuôi chương trình; file giả dạng không được sửa và không mở được từ tFolderAudit.'], ['Bản miễn phí làm được gì?', 'Liệt kê và lọc file theo nhóm dựa trên đuôi (video, ảnh, văn bản, nén, sao lưu…), xuất CSV. Nhận diện theo nội dung và Sửa đuôi thuộc bản Pro.']],
      cta: 'Tìm file › Theo định dạng: Nhận diện loại thật (PRO), Sửa đuôi….',
    },
    en: {
      slug: 'find-renamed-disguised-files', name: 'Find renamed and disguised files',
      title: 'Find files with the wrong extension, disguised files (invoice.pdf.exe) and encrypted files',
      desc: 'Extensions can lie: movie.dat is really an MP4, invoice.jpg is a program. Detect the real file type from content, find disguised and possibly encrypted files.',
      lead: 'Windows guesses a file\'s type from its extension, and extensions can be changed at will – by accident (a download renamed) or on purpose (malware posing as a PDF invoice). To know what a file really is you have to read the start of its content, where each format has its own signature.',
      s: [
        ['Four cases to watch', ['Wrong extension: movie.dat is really an MP4, report.xlsx is really a Word file – usually harmless, it just will not open.', 'No extension: the type is recognised but the name has no extension.', 'Disguised – dangerous: programs / scripts with image or document extensions (invoice.jpg is an exe), double extensions (invoice.pdf.exe), names with right-to-left characters hiding the real extension. Do not open – scan with antivirus.', 'Content does not match: .docx, .pdf… but the content is not – a broken file; if it is all random data it may have been encrypted by ransomware.']],
        ['Steps', { ol: ['Scan the folder with the desktop app.', 'Find files › By format: choose All groups – turn on Detect real type (PRO, reads the first 64 KB of each file).', 'Set Show to Problems – only the four cases above remain.', 'Disguised files: report to security / scan with antivirus, do not open from here.', 'Wrong extension / no extension: Fix extensions… renames to the right type (rename only, logged, undoable).'] }],
        ['Combine with ransomware checks', 'Many content-mismatch files appearing at once in one folder is a bad sign. The Security tab also checks known ransomware extensions, ransom-note files and many files modified in the same hour; ransomware canaries alert the moment a bait file is touched (related guide).'],
      ],
      faq: [['Can Fix extensions turn a file into a program?', 'No. It never renames to a program extension; disguised files are not fixed and cannot be opened from tFolderAudit.'], ['What does the free version do?', 'Lists and filters files by group based on extension (video, images, documents, archives, backups…) with CSV export. Content detection and Fix extensions are Pro.']],
      cta: 'Find files › By format: Detect real type (PRO), Fix extensions….',
    },
  },
  {
    id: 'disk-alert', topic: 'may-chu-file', icon: 'triangle-alert', web: false, date: '2026-12-24', rel: ['growth', 'smart', 'dept-report'],
    vi: {
      slug: 'canh-bao-o-dia-sap-day-qua-email', name: 'Cảnh báo ổ đĩa sắp đầy qua email',
      title: 'Cảnh báo ổ đĩa máy chủ sắp đầy qua email, không bị báo trùng mỗi ngày',
      desc: 'Đừng đợi người dùng báo "không lưu được file". Cách đặt ngưỡng ổ sắp đầy, dự báo ngày đầy, tăng đột biến, vượt hạn mức – gửi email khi có việc mới, không làm phiền.',
      lead: 'Ổ máy chủ file đầy thường được phát hiện theo cách tệ nhất: cả phòng không lưu được file. Cảnh báo sớm qua email giúp IT có vài ngày để dọn hoặc mở rộng ổ – miễn là cảnh báo không lặp lại mỗi sáng đến mức bị bỏ qua.',
      s: [
        ['Nên cảnh báo những gì', ['Ổ sắp đầy theo % đã dùng, hoặc theo dự báo ngày đầy từ tốc độ tăng.', 'Tăng đột biến: một lần quét thấy dung lượng tăng bất thường (thường là ai đó chép cả ổ cứng cá nhân lên).', 'Nhóm dữ liệu / thư mục vượt hạn mức đã đặt cho phòng ban.', 'Dấu hiệu mã độc tống tiền – gửi thêm danh sách KHẨN.']],
        ['Cài đặt', { ol: ['Cài đặt › Email & cảnh báo: chọn máy chủ gửi thư (Gmail, Microsoft 365… – Gmail dùng Mật khẩu ứng dụng 16 ký tự), bấm Lưu & gửi thư thử.', 'Đặt các ngưỡng và người nhận; có thể gửi theo nhóm dữ liệu cho từng trưởng phòng.', 'Cài đặt › Lịch & tác vụ: tạo lịch quét hằng ngày / hằng tuần cho \\\\fs01\\Data.', 'Mỗi lần lịch chạy, cảnh báo được so với lần trước rồi mới gửi.'] }],
        ['Chống làm phiền', 'Cùng một cảnh báo chỉ gửi khi mới xuất hiện, nặng hơn, hoặc tới hạn nhắc lại sau N ngày; cảnh báo đã hết được ghi "đã hết" trong thư sau. tFolderAudit cũng báo khi một lịch chạy lỗi hoặc không chạy đúng hẹn – tránh trường hợp im lặng vì công cụ đã ngừng.'],
      ],
      faq: [['Không có máy chủ thư riêng thì sao?', 'Dùng tài khoản Gmail / Google Workspace với Mật khẩu ứng dụng, hoặc Microsoft 365 (SMTP có xác thực hoặc gửi qua Microsoft Graph).'], ['Có cần cài trên máy chủ file không?', 'Không bắt buộc: máy trạm quét ổ mạng theo lịch cũng được. Chạy ngay trên máy chủ thì quét nhanh hơn. Email & cảnh báo, lịch chạy thuộc bản Pro.']],
      cta: 'Cài đặt › Email & cảnh báo, Lịch & tác vụ (PRO).',
    },
    en: {
      slug: 'low-disk-space-email-alerts', name: 'Low disk space email alerts',
      title: 'Email alerts when a file server drive is filling up – without daily duplicates',
      desc: 'Do not wait for users to report "cannot save". Set thresholds for low space, predicted full date, sudden growth and quotas – emails only when something is new.',
      lead: 'A full file server drive is usually discovered the worst way: a whole department cannot save. An early email gives IT days to clean up or extend the volume – as long as the alert does not repeat every morning until everyone ignores it.',
      s: [
        ['What to alert on', ['Drive almost full by % used, or by the predicted full date from the growth rate.', 'Sudden growth: one scan shows an unusual jump (often someone copying a whole personal drive).', 'A data group / folder over the quota set for a department.', 'Ransomware signs – also sent to an URGENT recipient list.']],
        ['Setup', { ol: ['Settings › Email & alerts: pick the mail server (Gmail, Microsoft 365… – Gmail needs a 16-character App password), click Save & send test.', 'Set thresholds and recipients; you can send per data group to each department head.', 'Settings › Schedules & tasks: create a daily / weekly scan of \\\\fs01\\Data.', 'Each scheduled run compares alerts with the previous one before sending.'] }],
        ['No alert fatigue', 'The same alert is sent only when it is new, worse, or due for a reminder after N days; resolved alerts are marked "resolved" in the next email. tFolderAudit also alerts when a schedule fails or does not run on time – so silence never means the tool has quietly stopped.'],
      ],
      faq: [['No company mail server?', 'Use a Gmail / Google Workspace account with an App password, or Microsoft 365 (authenticated SMTP or sending via Microsoft Graph).'], ['Must it run on the file server?', 'No: a workstation can scan the network share on a schedule. Running on the server is faster. Email & alerts and schedules are Pro.']],
      cta: 'Settings › Email & alerts, Schedules & tasks (PRO).',
    },
  },
  /* ───── Đợt 4 (25/12/2026) ───── */
  {
    id: 'quick-find', topic: 'dung-luong', icon: 'search', web: false, date: '2026-12-25', rel: ['big-folders', 'wrong-ext', 'dups'],
    vi: {
      slug: 'tim-file-nhanh-tren-ca-o-dia', name: 'Tìm file nhanh trên cả ổ đĩa',
      title: 'Tìm file nhanh trên cả ổ đĩa trong vài giây, không cần chờ Windows Search lập chỉ mục',
      desc: 'Ô tìm của Windows chậm và hay thiếu kết quả. Cách tìm file theo tên trên cả ổ, gõ tới đâu ra tới đó, lọc theo đuôi, cỡ, ngày sửa – đọc thẳng bảng MFT của NTFS.',
      lead: 'Tìm "hợp đồng" bằng ô tìm của Explorer thường phải chờ, có lúc không ra file dù biết chắc nó ở đó – vì Windows Search chỉ lập chỉ mục một số thư mục. Tìm theo tên trên cả ổ có cách nhanh hơn nhiều.',
      s: [
        ['Vì sao Windows Search chậm, thiếu', 'Windows Search mặc định chỉ lập chỉ mục thư mục người dùng (Documents, Desktop…) và đọc cả nội dung file. Thư mục ngoài chỉ mục phải duyệt từng thư mục mỗi lần tìm. Trong khi đó ổ NTFS đã có sẵn bảng MFT ghi tên mọi file – đọc thẳng bảng này thì vài giây là có danh sách cả triệu file.'],
        ['Các bước', { ol: ['Mở tFolderAudit bản máy tính, bấm Ctrl+Shift+F (Tìm file › Tìm nhanh) – không cần quét trước.', 'Chọn phạm vi: Mọi ổ cứng hoặc một ổ.', 'Gõ tên – kết quả hiện ngay khi gõ, không phân biệt hoa thường, gõ không dấu cũng được.', 'Chuột phải kết quả: Mở, Mở thư mục chứa, Sao chép đường dẫn, Quét dung lượng thư mục này.'] }],
        ['Cú pháp lọc hay dùng', [{ code: 'hop dong ext:pdf,docx\n"bao cao thang" path:KeToan\n*.bak size:>1gb\nmodified:>2026-01-01 !tam' }, 'Gõ nhiều từ = phải có đủ các từ; "…" = cả cụm; ! = loại trừ; folder: / file: = chỉ thư mục hoặc chỉ file. Bấm nút ? để xem đủ cú pháp.']],
        ['Nhanh nhất khi nào', 'Ổ NTFS và chạy bằng Quyền quản trị: đọc thẳng MFT qua nhật ký thay đổi USN, rồi tự cập nhật file mới tạo / đổi tên / xoá. Ổ FAT, exFAT, ổ mạng, không có quyền quản trị, Linux / NAS: duyệt thư mục một lần rồi giữ chỉ mục trong bộ nhớ (Lập lại chỉ mục để đọc lại). Muốn lọc theo dung lượng thư mục, tuổi file, thuộc tính thì dùng Tìm file › Theo điều kiện sau khi quét.'],
      ],
      faq: [['Tìm nhanh có đọc nội dung file không?', 'Không – chỉ tìm theo tên (và lọc đuôi, cỡ, ngày sửa). Không gửi dữ liệu đi đâu, chỉ mục chỉ nằm trong bộ nhớ của app.'], ['Có mất phí không?', 'Tìm nhanh có trong bản miễn phí của tFolderAudit trên Windows; bản Linux / NAS dùng cách duyệt thư mục.']],
      cta: 'Tìm file › Tìm nhanh (Ctrl+Shift+F), Theo điều kiện.',
    },
    en: {
      slug: 'find-files-fast-whole-drive', name: 'Find files fast on a whole drive',
      title: 'Find files on a whole drive in seconds – no waiting for Windows Search indexing',
      desc: 'Windows search is slow and misses results. Search file names across a whole drive as you type, filter by extension, size and date – reading the NTFS MFT directly.',
      lead: 'Searching for "contract" in Explorer usually means waiting, and sometimes the file never shows up even though you know it is there – Windows Search only indexes some folders. There is a much faster way to search names across a whole drive.',
      s: [
        ['Why Windows Search is slow and incomplete', 'By default Windows Search indexes only user folders (Documents, Desktop…) and also reads file content. Anything outside the index is walked folder by folder on every search. Yet every NTFS volume already has a Master File Table listing every file name – read it directly and you have millions of files in seconds.'],
        ['Steps', { ol: ['Open the tFolderAudit desktop app and press Ctrl+Shift+F (Find files › Quick find) – no scan needed first.', 'Choose the scope: All drives or one drive.', 'Type a name – results appear as you type, case- and accent-insensitive.', 'Right-click a result: Open, Open containing folder, Copy path, Scan this folder\'s size.'] }],
        ['Handy filter syntax', [{ code: 'contract ext:pdf,docx\n"monthly report" path:Finance\n*.bak size:>1gb\nmodified:>2026-01-01 !temp' }, 'Several words = all must match; "…" = exact phrase; ! = exclude; folder: / file: = folders or files only. Click ? for the full syntax.']],
        ['When it is fastest', 'NTFS volumes running elevated: reads the MFT through the USN change journal, then updates itself as files are created / renamed / deleted. FAT, exFAT, network drives, non-elevated, Linux / NAS: walks the folders once and keeps an in-memory index (Rebuild index to refresh). To filter by folder size, file age or attributes, use Find files › By criteria after a scan.'],
      ],
      faq: [['Does Quick find read file content?', 'No – it searches names (plus extension, size and date filters). Nothing is sent anywhere; the index lives only in the app\'s memory.'], ['Is it free?', 'Quick find is included in the free tFolderAudit for Windows; the Linux / NAS versions walk the folders instead.']],
      cta: 'Find files › Quick find (Ctrl+Shift+F), By criteria.',
    },
  },
  {
    id: 'organize', topic: 'dung-luong', icon: 'folder', web: false, date: '2026-12-25', rel: ['c-full', 'dup-names', 'big-folders'],
    vi: {
      slug: 'tu-dong-sap-xep-thu-muc-downloads', name: 'Tự động sắp xếp thư mục Downloads',
      title: 'Tự động sắp xếp thư mục Downloads: xếp file theo loại, ảnh theo năm tháng, dọn file tạm',
      desc: 'Downloads, Desktop đầy hàng nghìn file lẫn lộn? Cách đặt quy tắc NẾU – THÌ để tự xếp file theo loại, ảnh và video theo năm / tháng, chuyển file cũ sang Lưu trữ.',
      lead: 'Thư mục Downloads là nơi mọi thứ dồn vào rồi không ai dọn: file cài đặt, hoá đơn PDF, ảnh, file nén… Sắp xếp bằng tay vài tuần lại đầy. Đặt quy tắc một lần rồi để máy tự làm thì gọn mãi.',
      s: [
        ['Quy tắc NẾU – VÀ / HOẶC – THÌ', ['Điều kiện: tên, đuôi, loại file, dung lượng, ngày sửa / tạo, đường dẫn, thuộc tính.', 'Hành động: dời hoặc chép vào thư mục, đổi tên, cách ly, đưa vào Thùng rác, giữ nguyên.', 'Thư mục đích dùng mẫu như {year}\\{month} hay {category} – VD Ảnh\\2026\\12.', 'Mỗi file theo quy tắc khớp đầu tiên – đặt quy tắc cụ thể lên trên.']],
        ['Bắt đầu từ mẫu dựng sẵn', { ol: ['Công cụ › Sắp xếp theo quy tắc: chọn thư mục (Downloads, Desktop… có thể nhiều thư mục).', 'Chọn mẫu: Xếp theo loại · Ảnh & video theo năm / tháng · File cũ → Lưu trữ · File tạm cũ → Thùng rác.', 'Sửa điều kiện cho hợp (VD file tạm cũ hơn 30 ngày).', 'Bấm chạy – xem danh sách file sẽ được xử lý, rồi xác nhận.'] }],
        ['Chạy tự động', 'Chạy tay là miễn phí. Bản Pro thêm Lịch… (chạy hằng ngày / hằng tuần qua Cài đặt › Lịch & tác vụ) hoặc Theo dõi thư mục – app chạy nền ở khay hệ thống và xếp file ngay khi có file mới.'],
        ['An toàn', 'Nên dùng Cách ly hoặc Thùng rác thay vì xoá hẳn cho tới khi chắc quy tắc đúng. Trước khi xếp ảnh cả năm, chạy thử với một thư mục nhỏ. Kết hợp Tìm file trùng để bỏ bản tải về hai lần.'],
      ],
      faq: [['Có xếp được thư mục trên ổ mạng không?', 'Được, miễn tài khoản chạy app có quyền ghi ở đó. Với thư mục dùng chung nên báo người dùng trước và dùng hành động Chép thay vì Dời lúc đầu.'], ['Đổi tên theo ngày chụp ảnh được không?', 'Mẫu đích và đổi tên dùng được các biến năm / tháng / loại; ngày dựa trên ngày sửa / tạo của file.']],
      cta: 'Công cụ › Sắp xếp theo quy tắc (chạy tay miễn phí; Lịch, Theo dõi thư mục – PRO).',
    },
    en: {
      slug: 'auto-organize-downloads-folder', name: 'Auto-organize the Downloads folder',
      title: 'Auto-organize the Downloads folder: sort by type, photos by year and month, clean temp files',
      desc: 'Downloads and Desktop full of thousands of mixed files? Set IF – THEN rules to sort files by type, photos and videos by year / month, and move old files to an archive.',
      lead: 'Downloads is where everything lands and nobody tidies: installers, PDF invoices, photos, archives… Sort it by hand and it is full again in weeks. Set the rules once and let the computer keep it tidy.',
      s: [
        ['IF – AND / OR – THEN rules', ['Conditions: name, extension, file type, size, modified / created date, path, attributes.', 'Actions: move or copy to a folder, rename, quarantine, Recycle Bin, leave as is.', 'Target folders use templates such as {year}\\{month} or {category} – e.g. Photos\\2026\\12.', 'Each file follows the first matching rule – put specific rules on top.']],
        ['Start from a built-in template', { ol: ['Tools › Organize by rules: pick the folders (Downloads, Desktop… several at once).', 'Choose a template: Sort by type · Photos & videos by year / month · Old files → Archive · Old temp files → Recycle Bin.', 'Adjust conditions (e.g. temp files older than 30 days).', 'Run – review the list of files to be handled, then confirm.'] }],
        ['Run automatically', 'Running by hand is free. Pro adds Schedule… (daily / weekly via Settings › Schedules & tasks) or Watch folder – the app runs in the system tray and sorts new files as they arrive.'],
        ['Stay safe', 'Use Quarantine or Recycle Bin rather than permanent deletion until you trust the rules. Before sorting a year of photos, try a small folder first. Combine with a duplicate search to drop files downloaded twice.'],
      ],
      faq: [['Can it organize folders on a network drive?', 'Yes, if the account running the app can write there. For shared folders, tell users first and start with Copy rather than Move.'], ['Can it rename by date?', 'Target templates and renames can use year / month / category variables; dates come from the file\'s modified / created time.']],
      cta: 'Tools › Organize by rules (manual runs free; Schedule and Watch folder – PRO).',
    },
  },
  {
    id: 'bulk-copy', topic: 'may-chu-file', icon: 'copy', web: false, date: '2026-12-25', rel: ['compare', 'migrate', 'perm-backup'],
    vi: {
      slug: 'sao-chep-hang-loat-kiem-tra-sha256', name: 'Sao chép hàng loạt có kiểm tra',
      title: 'Sao chép, di chuyển dữ liệu hàng loạt có kiểm tra SHA-256, giữ quyền NTFS',
      desc: 'Chép hàng trăm GB sang ổ mới hay NAS mà không chắc đủ file? Cách sao chép, di chuyển, đồng bộ một chiều nhiều thư mục cùng lúc, giữ quyền NTFS, xác minh từng file.',
      lead: 'Kéo thả trong Explorer với vài trăm GB thì hay dừng giữa chừng vì một file đang mở, xong rồi cũng không biết đã đủ chưa. Sao chép dữ liệu quan trọng cần ba thứ: chạy tiếp được khi lỗi, xử lý trùng tên rõ ràng và kiểm tra lại sau khi chép.',
      s: [
        ['Ba chế độ', ['Sao chép: nguồn giữ nguyên.', 'Di chuyển: chép đủ rồi mới xoá nguồn – lỗi giữa chừng không mất file.', 'Đồng bộ một chiều (PRO): đích giống nguồn, dùng cho bản sao định kỳ.']],
        ['Các bước', { ol: ['Công cụ › Sao chép & di chuyển: thêm nhiều thư mục nguồn, chọn một thư mục đích (ổ khác, \\\\nas01\\backup…).', 'Chọn cách xử lý trùng tên: bỏ qua · ghi đè nếu nguồn mới hơn · nếu khác · luôn ghi đè · giữ cả hai.', 'Lọc file bằng cú pháp Tìm file (VD bỏ *.tmp, ~$*) và bỏ qua thư mục không cần.', 'Bật Giữ quyền NTFS khi chuyển sang máy chủ mới; bật Xác minh SHA-256 (PRO) với dữ liệu quan trọng.', 'Lưu tác vụ để chạy lại; chọn nhiều tác vụ để chạy thành hàng đợi.'] }],
        ['Kiểm tra sau khi chép', 'Xác minh SHA-256 đọc lại từng file ở đích và so mã băm với nguồn – phát hiện file hỏng do ổ lỗi hay mạng chập chờn. Bản bị ghi đè được cất lại thay vì mất. Muốn đối chiếu hai thư mục bất cứ lúc nào: Công cụ › So sánh thư mục (bài liên quan).'],
        ['Nhanh trên Windows', 'Khi được, tFolderAudit dùng robocopy của Windows (đa luồng) bên dưới, nên chép qua mạng nhanh như dòng lệnh mà không phải nhớ tham số. Lịch… (PRO) đặt tác vụ chạy định kỳ ở Cài đặt › Lịch & tác vụ.'],
      ],
      faq: [['Khác gì robocopy?', 'Cùng tốc độ (dùng robocopy khi được) nhưng có giao diện chọn nhiều nguồn, lọc file, xem trước, lưu tác vụ, hàng đợi, xác minh SHA-256 và nhật ký dễ đọc.'], ['Chuyển sang máy chủ file mới thì dùng công cụ nào?', 'Sao chép & di chuyển cho việc chép thường ngày. Chuyển cả máy chủ (quyền, chia sẻ, kiểm tra trước – sau) thì xem bài Chuyển dữ liệu sang máy chủ file mới.']],
      cta: 'Công cụ › Sao chép & di chuyển (Đồng bộ, SHA-256, Lịch – PRO).',
    },
    en: {
      slug: 'bulk-copy-with-sha256-verification', name: 'Bulk copy with verification',
      title: 'Copy and move data in bulk with SHA-256 verification, keeping NTFS permissions',
      desc: 'Copying hundreds of GB to a new drive or NAS and not sure every file made it? Copy, move or mirror many folders at once, keep NTFS permissions and verify every file.',
      lead: 'Drag and drop in Explorer with a few hundred GB often stops halfway on a locked file, and afterwards you still do not know if everything arrived. Copying important data needs three things: resume after errors, clear rules for name conflicts, and verification afterwards.',
      s: [
        ['Three modes', ['Copy: the source stays.', 'Move: copies everything first, then deletes the source – an error halfway loses nothing.', 'One-way mirror (PRO): the target matches the source, for periodic copies.']],
        ['Steps', { ol: ['Tools › Copy & move: add several source folders and one target (another drive, \\\\nas01\\backup…).', 'Pick the conflict rule: skip · overwrite if newer · if different · always overwrite · keep both.', 'Filter files with the Find files syntax (e.g. skip *.tmp, ~$*) and exclude folders you do not need.', 'Turn on Keep NTFS permissions when moving to a new server; turn on SHA-256 verification (PRO) for important data.', 'Save the task to rerun it; select several tasks to run them as a queue.'] }],
        ['Verify after copying', 'SHA-256 verification re-reads every file at the target and compares the hash with the source – catching corruption from failing disks or flaky networks. Overwritten files are set aside instead of lost. To compare two folders at any time: Tools › Compare folders (related guide).'],
        ['Fast on Windows', 'Where possible tFolderAudit uses Windows robocopy (multi-threaded) underneath, so network copies are as fast as the command line without memorising switches. Schedule… (PRO) runs saved tasks via Settings › Schedules & tasks.'],
      ],
      faq: [['How is it different from robocopy?', 'Same speed (it uses robocopy where possible) but with a UI for multiple sources, filters, preview, saved tasks, queues, SHA-256 verification and readable logs.'], ['Which tool for moving to a new file server?', 'Copy & move for everyday copying. For a whole-server move (permissions, shares, before / after checks) see Migrate to a new file server.']],
      cta: 'Tools › Copy & move (mirror, SHA-256, schedules – PRO).',
    },
  },
  {
    id: 'nas', topic: 'may-chu-file', icon: 'server', web: false, date: '2026-12-25', rel: ['dept-report', 'disk-alert', 'perm-audit'],
    vi: {
      slug: 'bao-cao-dung-luong-phan-quyen-nas-synology', name: 'Báo cáo dung lượng, phân quyền trên NAS',
      title: 'Báo cáo dung lượng, phân quyền thư mục chia sẻ trên NAS Synology, QNAP, TrueNAS',
      desc: 'NAS chỉ cho biết tổng dung lượng từng thư mục chia sẻ. Cách cài bản máy chủ tFolderAudit ngay trên NAS để quét theo lịch, xem báo cáo trên trình duyệt, gửi email.',
      lead: 'Giao diện NAS cho biết ổ còn bao nhiêu và mỗi thư mục chia sẻ chiếm bao nhiêu, nhưng không cho biết bên trong thư mục nào phình to, file nào trùng, ai có quyền gì. Chạy công cụ phân tích ngay trên NAS thì quét nhanh hơn nhiều so với quét qua mạng từ máy tính.',
      s: [
        ['Cài theo từng loại NAS', ['Synology DSM 7 (x86_64): gói SPK cài bằng Package Center › Manual Install; cấp quyền Chỉ đọc cho tài khoản hệ thống tFolderAudit ở từng thư mục chia sẻ.', 'QNAP: Container Station · TrueNAS SCALE: Apps › Install via YAML · Unraid: Docker template – đều dùng image Docker có sẵn tệp cấu hình mẫu.', 'NAS cần CPU Intel / AMD (x86_64); chưa hỗ trợ NAS chip ARM, TrueNAS CORE – khi đó cài bản Windows trên một máy trong mạng và quét qua SMB.']],
        ['Sau khi cài', { ol: ['Mở http://<NAS>:8090/, đăng nhập bằng mật khẩu ban đầu rồi đổi ngay trong Cài đặt.', 'Công việc › Thêm: chọn thư mục, loại báo cáo (dung lượng, phân quyền, bảo mật, file trùng…), lịch hằng giờ / ngày / tuần / tháng, số lần giữ lại.', 'Bấm Chạy ngay để thử; xem và tải báo cáo HTML / PDF / CSV ở mục Báo cáo.', 'Bật gửi email trong Cài đặt để nhận báo cáo và cảnh báo.'] }],
        ['An toàn', ['tFolderAudit chỉ đọc dữ liệu: không đổi tên, không xoá, không sửa quyền. Gắn dữ liệu ở chế độ chỉ đọc (:ro) với Docker.', 'Truy cập từ ngoài mạng: đặt sau reverse proxy HTTPS của NAS, không mở thẳng cổng ra Internet.', 'Loại thư mục hệ thống khi quét: Synology #recycle;@eaDir;#snapshot · QNAP @Recycle;.@__thumb.', 'Một số mục là tính năng riêng Windows Server (Active Directory, SACL, BitLocker, Shadow Copy, file đang mở) – báo cáo NAS ghi rõ phần không có.']],
      ],
      faq: [['Phân quyền trên NAS có đọc được không?', 'Có: ACL POSIX / NFSv4 / Synology và quyền chủ – nhóm – người khác; báo cáo hiện tên người dùng (gắn /etc/passwd, /etc/group như tệp mẫu) thay vì số uid / gid.'], ['Cập nhật có mất báo cáo cũ không?', 'Không. Gói SPK cài đè bản mới; Docker tạo lại container – cấu hình và báo cáo nằm ở /config, /reports nên được giữ nguyên.']],
      cta: 'Bản máy chủ / NAS: SPK Synology, Docker cho QNAP, TrueNAS SCALE, Unraid.',
    },
    en: {
      slug: 'storage-permission-reports-synology-nas', name: 'Storage & permission reports on a NAS',
      title: 'Storage and permission reports for shared folders on Synology, QNAP and TrueNAS NAS',
      desc: 'A NAS only shows the total size of each share. Install the tFolderAudit server edition on the NAS to scan on a schedule, view reports in the browser and get emails.',
      lead: 'The NAS dashboard tells you how full the volume is and how big each share is, but not which folder inside is ballooning, which files are duplicates or who has which rights. Running the analysis on the NAS itself is also much faster than scanning over the network from a PC.',
      s: [
        ['Install by NAS type', ['Synology DSM 7 (x86_64): SPK package via Package Center › Manual Install; give the tFolderAudit system account Read only on each share.', 'QNAP: Container Station · TrueNAS SCALE: Apps › Install via YAML · Unraid: Docker template – all use the provided Docker image and sample configs.', 'The NAS needs an Intel / AMD (x86_64) CPU; ARM models and TrueNAS CORE are not supported yet – install the Windows edition on a PC and scan over SMB instead.']],
        ['After installing', { ol: ['Open http://<NAS>:8090/, sign in with the initial password and change it in Settings right away.', 'Jobs › Add: choose the folder, report types (storage, permissions, security, duplicates…), an hourly / daily / weekly / monthly schedule and how many runs to keep.', 'Click Run now to try it; view and download HTML / PDF / CSV under Reports.', 'Turn on email in Settings to receive reports and alerts.'] }],
        ['Safety', ['tFolderAudit only reads: no renaming, deleting or permission changes. Mount data read-only (:ro) with Docker.', 'Remote access: put it behind the NAS HTTPS reverse proxy; never expose the port directly to the Internet.', 'Exclude NAS system folders: Synology #recycle;@eaDir;#snapshot · QNAP @Recycle;.@__thumb.', 'Some items are Windows Server features (Active Directory, SACL, BitLocker, Shadow Copy, open files) – NAS reports state clearly what is not available.']],
      ],
      faq: [['Can it read permissions on a NAS?', 'Yes: POSIX / NFSv4 / Synology ACLs and owner – group – other modes; reports show user names (mount /etc/passwd and /etc/group as in the samples) instead of uid / gid numbers.'], ['Does updating lose old reports?', 'No. Install the new SPK over the old one; with Docker recreate the container – settings and reports live in /config and /reports.']],
      cta: 'Server / NAS edition: Synology SPK, Docker for QNAP, TrueNAS SCALE, Unraid.',
    },
  },
  /* ───── Đợt 5 (25/12/2026) ───── */
  {
    id: 'cost', topic: 'dung-luong', icon: 'list', web: false, date: '2026-12-25', rel: ['dept-report', 'owners', 'dups'],
    vi: {
      slug: 'chi-phi-luu-tru-du-lieu', name: 'Quy dung lượng lưu trữ ra tiền',
      title: 'Tính chi phí lưu trữ dữ liệu: quy GB, TB ra tiền mỗi năm để báo cáo lãnh đạo',
      desc: '"Ổ đầy, cần mua thêm" khó thuyết phục bằng con số GB. Cách quy dung lượng từng phòng ban, file trùng, phần tăng mới ra tiền mỗi năm, tính cả các bản sao lưu.',
      lead: 'Lãnh đạo ít quan tâm "thư mục Kế toán 2,3 TB", nhưng rất quan tâm "mỗi năm tốn khoảng 18 triệu để giữ dữ liệu Kế toán, 4 triệu trong đó là file trùng". Đổi dung lượng ra tiền giúp việc dọn dẹp và xin ngân sách dễ hơn nhiều.',
      s: [
        ['Một TB thật ra tốn bao nhiêu?', ['Không chỉ giá ổ cứng: tính cả NAS / máy chủ, RAID, điện, bảo trì, thay ổ định kỳ – hoặc giá dịch vụ đám mây mỗi tháng.', 'Mỗi dữ liệu thường có nhiều bản: bản chính + bản sao lưu tại chỗ + bản sao lưu ngoài – 1 TB dữ liệu có thể chiếm 3 TB thực.', 'Vì vậy nên đặt một đơn giá mỗi TB mỗi tháng (tự ước tính hoặc lấy giá dịch vụ đang thuê) và số bản lưu.']],
        ['Cài đặt trong tFolderAudit', { ol: ['Cài đặt › Chi phí lưu trữ: nhập đơn giá mỗi TB mỗi tháng (₫, USD…) và số bản lưu (1 bản chính + số bản sao lưu).', 'Quét thư mục dữ liệu như thường lệ.', 'Thanh tổng hiện chi phí ước tính mỗi năm; Nhóm dữ liệu có cột Chi phí/năm theo phòng ban.', 'Trùng lặp hiện "tốn ≈ …" cho phần lãng phí; Tăng trưởng gần đây cho biết phần mới tăng tốn thêm bao nhiêu.'] }],
        ['Đưa vào báo cáo', ['Xuất báo cáo HTML / PDF theo nhóm dữ liệu – mỗi phòng ban thấy phần của mình và chi phí tương ứng.', 'Theo chủ sở hữu cũng có cột chi phí / năm – hữu ích khi bàn với người giữ nhiều dữ liệu cũ.', 'Tài liệu bàn giao máy chủ file có mục chi phí ước tính.', 'Đây là ước tính để so sánh và ra quyết định, không thay cho số liệu kế toán.']],
      ],
      faq: [['Không nhập đơn giá thì sao?', 'Để trống thì app không hiện tiền ở đâu cả – mọi báo cáo vẫn như cũ.'], ['Dòng lệnh có đặt được không?', 'Có: tFolderAudit-cli --cost-set <đơn giá> [--copies N] [--currency ₫] – tiện khi triển khai nhiều máy chủ.']],
      cta: 'Cài đặt › Chi phí lưu trữ; Nhóm dữ liệu, Trùng lặp, Tăng trưởng gần đây.',
    },
    en: {
      slug: 'storage-cost-per-year', name: 'Turn storage into money',
      title: 'Calculate data storage cost: turn GB and TB into yearly cost for management',
      desc: '"The drive is full, we need more" is hard to sell in gigabytes. Turn storage per department, duplicates and new growth into yearly cost, including backup copies.',
      lead: 'Management rarely cares that "Finance uses 2.3 TB", but they care a lot that "keeping Finance data costs about 700 USD a year, 150 of it duplicates". Turning storage into money makes cleanup and budget requests much easier.',
      s: [
        ['What does a terabyte really cost?', ['Not just the disk price: include the NAS / server, RAID, power, maintenance and periodic disk replacement – or the monthly cloud price.', 'Data usually exists in several copies: primary + local backup + offsite backup – 1 TB of data may occupy 3 TB.', 'So set one price per TB per month (your own estimate or what you pay a provider) and the number of copies.']],
        ['Setting it up in tFolderAudit', { ol: ['Settings › Storage cost: enter the price per TB per month (any currency) and the number of copies (1 primary + backups).', 'Scan the data folders as usual.', 'The totals bar shows the estimated yearly cost; Data groups gets a Cost/year column per department.', 'Duplicates shows "costs ≈ …" for the waste; Recent growth shows what the new data adds.'] }],
        ['Put it in reports', ['Export HTML / PDF reports split by data group – each department sees its share and its cost.', 'By owner also has a cost-per-year column – useful when talking to people holding lots of old data.', 'The file server handover document includes an estimated cost section.', 'It is an estimate for comparison and decisions, not accounting figures.']],
      ],
      faq: [['What if I leave the price empty?', 'Then no money appears anywhere – all reports stay as they were.'], ['Can I set it from the command line?', 'Yes: tFolderAudit-cli --cost-set <price> [--copies N] [--currency USD] – handy when deploying to many servers.']],
      cta: 'Settings › Storage cost; Data groups, Duplicates, Recent growth.',
    },
  },
  {
    id: 'sha-catalog', topic: 'file-trung', icon: 'git-compare', web: false, date: '2026-12-25', rel: ['compare', 'bulk-copy', 'canary'],
    vi: {
      slug: 'kiem-tra-du-lieu-bi-sua-bang-sha256', name: 'Kiểm tra dữ liệu bị sửa bằng SHA-256',
      title: 'Kiểm tra dữ liệu lưu trữ có bị sửa, hỏng hay mất file bằng danh mục SHA-256',
      desc: 'Hồ sơ đã lưu trữ có còn nguyên vẹn sau một năm? Cách lập danh mục mã băm SHA-256 cho cả thư mục rồi đối chiếu định kỳ: file khớp, đã sửa, bị thiếu hay mới thêm.',
      lead: 'Dữ liệu lưu trữ (hồ sơ năm cũ, bản vẽ đã duyệt, ảnh gốc) lẽ ra không ai đụng tới. Nhưng ổ cứng hỏng dần, người dùng lỡ tay sửa, mã độc mã hoá âm thầm – và thường chỉ phát hiện khi cần mở lại. Danh mục SHA-256 giúp kiểm tra điều đó trong vài phút.',
      s: [
        ['Mã băm SHA-256 là gì?', 'Mỗi file cho ra một chuỗi 64 ký tự, gọi là mã băm. Chỉ cần đổi một byte, mã băm khác hoàn toàn. Lưu danh sách mã băm của mọi file lúc dữ liệu còn chuẩn, sau này tính lại và so sánh là biết file nào đã khác – không cần giữ thêm một bản sao để đối chiếu.'],
        ['Lập và đối chiếu danh mục', { ol: ['Xuất báo cáo: bật Kèm danh mục SHA-256 (PRO) – app đọc từng file và ghi mã băm vào báo cáo.', 'Cất danh mục ở nơi an toàn (ổ khác, email cho chính mình).', 'Định kỳ: Công cụ › So sánh thư mục › kiểm tra theo danh mục SHA-256 đã xuất.', 'Kết quả từng file: khớp · đã sửa · thiếu · mới – lọc theo trạng thái, xuất HTML / CSV.'] }],
        ['Chạy tự động', ['Cài đặt › Lịch & tác vụ có loại lịch Kiểm tra SHA-256 – chạy hằng tuần / hằng tháng cho thư mục lưu trữ.', 'Kết hợp Email & cảnh báo để nhận thư khi có file đã sửa hoặc bị thiếu.', 'Nhiều file "đã sửa" cùng lúc ở thư mục không ai dùng là dấu hiệu cần kiểm tra ngay (có thể là mã độc tống tiền).']],
        ['Kiểm một file lẻ', 'Chuột phải một file trong cây › Mã băm SHA-256… để xem / so mã băm – tiện khi kiểm tra file tải về có đúng như nhà phát hành công bố.'],
      ],
      faq: [['Khác gì so sánh hai thư mục?', 'So sánh thư mục cần cả bản gốc lẫn bản sao cùng lúc. Danh mục SHA-256 chỉ là một tệp nhỏ – đối chiếu được nhiều năm sau mà không cần giữ bản gốc thứ hai.'], ['Đọc mã băm có chậm không?', 'Phải đọc toàn bộ nội dung file nên phụ thuộc dung lượng và tốc độ ổ; nên chạy theo lịch ngoài giờ làm việc.']],
      cta: 'Xuất báo cáo › Kèm danh mục SHA-256 (PRO), Công cụ › So sánh thư mục, lịch Kiểm tra SHA-256.',
    },
    en: {
      slug: 'verify-archive-integrity-sha256', name: 'Verify data integrity with SHA-256',
      title: 'Check whether archived data was changed, corrupted or lost with a SHA-256 catalog',
      desc: 'Are archived records still intact a year later? Build a SHA-256 hash catalog of a whole folder and check it regularly: files that match, changed, missing or new.',
      lead: 'Archived data (old-year records, approved drawings, original photos) should never be touched. But disks degrade, users edit by mistake, ransomware encrypts quietly – and it is usually noticed only when someone opens the file again. A SHA-256 catalog checks this in minutes.',
      s: [
        ['What is a SHA-256 hash?', 'Each file produces a 64-character string called a hash. Change a single byte and the hash is completely different. Save the hashes of every file while the data is known good, recompute later and compare – you see exactly which files changed, without keeping a second copy to compare against.'],
        ['Build and check a catalog', { ol: ['Export report: tick Include SHA-256 catalog (PRO) – the app reads every file and writes its hash into the report.', 'Store the catalog somewhere safe (another drive, email it to yourself).', 'Regularly: Tools › Compare folders › check against the exported SHA-256 catalog.', 'Each file is: match · changed · missing · new – filter by status, export HTML / CSV.'] }],
        ['Automate it', ['Settings › Schedules & tasks has a SHA-256 check schedule type – run it weekly / monthly on archive folders.', 'Combine with Email & alerts to get a message when files changed or went missing.', 'Many "changed" files at once in a folder nobody uses is a reason to check immediately (possibly ransomware).']],
        ['Check a single file', 'Right-click a file in the tree › SHA-256 hash… to view or compare its hash – handy for checking a download against the publisher\'s published hash.'],
      ],
      faq: [['How is it different from comparing two folders?', 'Folder compare needs the original and the copy at the same time. A SHA-256 catalog is a small file – you can check against it years later without keeping a second original.'], ['Is hashing slow?', 'It reads all file content, so it depends on size and disk speed; schedule it outside working hours.']],
      cta: 'Export › Include SHA-256 catalog (PRO), Tools › Compare folders, SHA-256 check schedule.',
    },
  },
  {
    id: 'orphan-sid', topic: 'phan-quyen', icon: 'shield-check', web: false, date: '2026-12-25', rel: ['perm-backup', 'perm-audit', 'owners'],
    vi: {
      slug: 'xoa-tai-khoan-khong-xac-dinh-s-1-5-21', name: 'Xoá tài khoản không xác định (S-1-5-21…)',
      title: 'Tài khoản không xác định S-1-5-21-… trong phân quyền thư mục: vì sao có và cách dọn an toàn',
      desc: 'Tab Security hiện "Account Unknown" với chuỗi S-1-5-21-…? Đó là quyền của tài khoản đã bị xoá. Cách tìm khắp cây thư mục, sao lưu quyền rồi dọn, hoàn tác được.',
      lead: 'Nhân viên nghỉ việc, tài khoản bị xoá khỏi Active Directory – nhưng quyền đã cấp cho họ vẫn nằm lại trên hàng nghìn thư mục, hiện dạng S-1-5-21-…. Chúng làm danh sách quyền rối, báo cáo kiểm toán khó đọc, và đôi khi là file mà chủ sở hữu không còn tồn tại.',
      s: [
        ['Vì sao lại có?', ['Windows lưu quyền theo SID (mã định danh tài khoản), không theo tên. Tài khoản bị xoá thì SID không còn tên để hiện.', 'Tạo lại tài khoản cùng tên cũng không khớp – tài khoản mới có SID khác.', 'Hay gặp sau khi xoá người nghỉ việc, chuyển dữ liệu giữa hai miền (domain), cài lại máy chủ mà giữ ổ dữ liệu.']],
        ['Tìm và dọn bằng tFolderAudit', { ol: ['Phân quyền: quét quyền thư mục – mục quyền của tài khoản không xác định được đánh dấu riêng.', 'Phân quyền › Sao lưu & sửa quyền › thẻ Sửa quyền: chọn Xoá tài khoản không xác định.', 'Bấm Chạy thử – xem danh sách mục quyền sẽ bị gỡ.', 'Sửa quyền… – app tự sao lưu quyền hiện tại trước, rồi gỡ đúng các mục đó; mỗi thay đổi ghi perm-fix-log.csv.', 'Nếu có vấn đề: Hoàn tác lần sửa trước (khôi phục bản sao lưu vừa tạo).'] }],
        ['Còn file thuộc về tài khoản đã xoá', 'Phân loại file › Theo chủ sở hữu tô cam các file có chủ sở hữu là tài khoản không xác định – thường là dữ liệu không ai quản lý. Xem lại rồi bàn giao, lưu trữ hoặc xoá; Nhận quyền sở hữu (thẻ Sửa quyền) chuyển chủ sở hữu về Administrators khi cần.'],
      ],
      faq: [['Có trường hợp nào không nên xoá?', 'Có: SID của miền tin cậy (trust) đang tạm mất kết nối cũng hiện như không xác định. Kiểm tra kết nối miền trước khi dọn trên máy chủ dùng nhiều miền.'], ['Miễn phí không?', 'Sửa riêng một thư mục là miễn phí; áp cho cả thư mục con, đặt lại quyền và lịch sao lưu quyền thuộc bản Pro.']],
      cta: 'Phân quyền › Sao lưu & sửa quyền › Sửa quyền: Xoá tài khoản không xác định.',
    },
    en: {
      slug: 'remove-unknown-account-sid-permissions', name: 'Remove unknown accounts (S-1-5-21…)',
      title: 'Unknown account S-1-5-21-… in folder permissions: why it appears and how to clean it up safely',
      desc: 'Security tab shows "Account Unknown" with S-1-5-21-…? Those are rights of deleted accounts. Find them across a tree, back up permissions, clean up – undoable.',
      lead: 'People leave, their accounts are deleted from Active Directory – but the rights granted to them stay on thousands of folders, shown as S-1-5-21-…. They clutter permission lists, make audit reports hard to read, and sometimes mark files whose owner no longer exists.',
      s: [
        ['Why do they appear?', ['Windows stores permissions by SID (account identifier), not by name. Once the account is deleted, the SID has no name to show.', 'Re-creating an account with the same name does not help – the new account has a different SID.', 'Common after removing leavers, migrating data between domains, or reinstalling a server while keeping the data disks.']],
        ['Find and clean up with tFolderAudit', { ol: ['Permissions: scan folder permissions – entries for unknown accounts are flagged.', 'Permissions › Back up & repair › Repair tab: choose Remove unknown accounts.', 'Click Dry run – review the entries that will be removed.', 'Repair… – the app backs up the current permissions first, then removes exactly those entries; every change goes to perm-fix-log.csv.', 'If anything goes wrong: Undo last repair (restores the backup just taken).'] }],
        ['Files still owned by deleted accounts', 'File types › By owner highlights files owned by unknown accounts in orange – usually unmanaged data. Review it, hand it over, archive or delete; Take ownership (Repair tab) moves ownership to Administrators when needed.'],
      ],
      faq: [['Should some never be removed?', 'Yes: SIDs from a trusted domain that is temporarily unreachable also show as unknown. Check domain connectivity before cleaning up on multi-domain servers.'], ['Is it free?', 'Repairing a single folder is free; applying to all subfolders, resetting permissions and scheduled permission backups are Pro.']],
      cta: 'Permissions › Back up & repair › Repair: Remove unknown accounts.',
    },
  },
  {
    id: 'sec-signs', topic: 'bao-mat', icon: 'triangle-alert', web: false, date: '2026-12-25', rel: ['wrong-ext', 'canary', 'bitlocker-vss'],
    vi: {
      slug: 'dau-hieu-bat-thuong-thu-muc-ads-efs-clsid', name: 'Dấu hiệu bất thường trong thư mục',
      title: 'Kiểm tra dấu hiệu bất thường trên ổ dữ liệu: thư mục ngụy trang, luồng ẩn ADS, mã hoá EFS',
      desc: 'Thư mục ngụy trang CLSID, dữ liệu giấu trong luồng phụ ADS, file mã hoá EFS không khôi phục được… Cách rà nhanh các dấu hiệu bất thường trên ổ dữ liệu, chỉ đọc.',
      lead: 'Những thứ đáng lo trên máy chủ file thường không nằm ở chỗ dễ thấy: một thư mục đổi tên thành dạng {…} để Explorer hiện như Control Panel, dữ liệu giấu trong luồng phụ của file, file bị mã hoá EFS bằng tài khoản đã xoá. Rà một lượt giúp phát hiện sớm.',
      s: [
        ['Những dấu hiệu nên rà', ['Thư mục ngụy trang CLSID: tên kết thúc bằng {mã CLSID} khiến Explorer mở ra thứ khác – hay dùng để giấu dữ liệu.', 'Luồng dữ liệu phụ (ADS): NTFS cho phép giấu nội dung "sau" một file – Explorer không hiện, dung lượng file trông vẫn nhỏ.', 'Mã hoá EFS: mất chứng chỉ hoặc không có tác nhân khôi phục thì không ai mở được file – mức cao.', 'Chủ sở hữu là tài khoản đã xoá, file / thư mục ẩn, đường dẫn quá dài, tên lỗi, liên kết, file trên mây chưa tải về.', 'Dấu hiệu mã độc tống tiền: đuôi của họ mã độc đã biết, file hướng dẫn chuộc dữ liệu, nhiều file bị sửa trong cùng một giờ.']],
        ['Cách rà', { ol: ['Quét ổ / thư mục bằng bản máy tính.', 'Mở thẻ Bảo mật › Dấu hiệu bất thường – kiểm tra nhanh tự chạy từ kết quả quét, không đọc thêm đĩa.', 'Bấm Kiểm tra sâu để đọc thêm (luồng ADS, EFS, kiểm toán truy cập SACL – một số việc cần Quyền quản trị).', 'Chọn từng nhóm / dòng để xem ý nghĩa và khuyến nghị; xuất HTML / CSV.'] }],
        ['Đọc kết quả bình tĩnh', 'Mọi dấu hiệu chỉ là gợi ý để kiểm tra – có thể báo nhầm (VD ADS Zone.Identifier là dấu "tải từ Internet" bình thường). tFolderAudit chỉ đọc: không đổi tên, không xoá, không đổi thuộc tính hay quyền. Thấy dấu hiệu mã độc thì ngắt máy khỏi mạng và báo bộ phận an ninh trước.'],
      ],
      faq: [['Kiểm toán truy cập (SACL) là gì?', 'Là cấu hình ghi nhật ký ai mở / sửa / xoá thư mục. Kiểm tra sâu đọc mục kiểm toán của thư mục và đối chiếu chính sách Audit File System của máy, để biết sự cố xảy ra có lần ra dấu vết được không.'], ['Có chạy trên NAS được không?', 'Phần chung (file ẩn, tên lỗi, đường dẫn dài, dấu hiệu mã độc) có; ADS, EFS, CLSID, SACL là tính năng riêng Windows / NTFS.']],
      cta: 'Thẻ Bảo mật › Dấu hiệu bất thường, Kiểm tra sâu.',
    },
    en: {
      slug: 'suspicious-signs-ads-efs-clsid-folders', name: 'Suspicious signs in folders',
      title: 'Check a data drive for suspicious signs: disguised folders, hidden ADS streams, EFS encryption',
      desc: 'CLSID-disguised folders, data hidden in alternate data streams, EFS-encrypted files nobody can recover… Quickly review a data drive for suspicious signs, read-only.',
      lead: 'The worrying things on a file server are rarely in plain sight: a folder renamed with a {…} suffix so Explorer shows it as Control Panel, data hidden in a file\'s alternate stream, files EFS-encrypted by a deleted account. One review pass catches them early.',
      s: [
        ['Signs worth reviewing', ['CLSID-disguised folders: a name ending in {CLSID} makes Explorer open something else – a classic way to hide data.', 'Alternate data streams (ADS): NTFS can hide content "behind" a file – Explorer does not show it and the file still looks small.', 'EFS encryption: without the certificate or a recovery agent nobody can open the file – high severity.', 'Owners that are deleted accounts, hidden files / folders, overly long paths, invalid names, links, cloud-only files.', 'Ransomware signs: known ransomware extensions, ransom notes, many files modified in the same hour.']],
        ['How to review', { ol: ['Scan the drive / folder with the desktop app.', 'Open Security › Suspicious signs – quick checks run from the scan results, no extra disk reads.', 'Click Deep check to read more (ADS, EFS, SACL auditing – some parts need administrator rights).', 'Select each group / row to see what it means and what to do; export HTML / CSV.'] }],
        ['Read the results calmly', 'Every sign is a hint to check, not a verdict – false positives happen (e.g. the Zone.Identifier ADS is the normal "downloaded from the Internet" marker). tFolderAudit only reads: no renaming, deleting, attribute or permission changes. If you see ransomware signs, disconnect the machine and alert security first.'],
      ],
      faq: [['What is access auditing (SACL)?', 'It is the setting that logs who opens / changes / deletes a folder. Deep check reads a folder\'s audit entries and compares them with the machine\'s Audit File System policy, so you know whether an incident would leave a trail.'], ['Does it work on a NAS?', 'The general checks (hidden files, invalid names, long paths, ransomware signs) do; ADS, EFS, CLSID and SACL are Windows / NTFS features.']],
      cta: 'Security › Suspicious signs, Deep check.',
    },
  },
  {
    id: 'mcp', topic: 'may-chu-file', icon: 'laptop', web: false, date: '2026-12-25', rel: ['dept-report', 'perm-audit', 'disk-alert'],
    vi: {
      slug: 'hoi-ai-ve-may-chu-file-mcp', name: 'Hỏi AI về máy chủ file (MCP)',
      title: 'Hỏi trợ lý AI về ổ đĩa, máy chủ file bằng lời: "ổ D đầy vì đâu?" – kết nối MCP',
      desc: 'Kết nối Claude, Cursor, VS Code với tFolderAudit qua MCP để hỏi bằng lời về dung lượng, file trùng, phân quyền – AI trả lời bằng số liệu thật trên máy, mặc định chỉ đọc.',
      lead: 'Thay vì mở từng thẻ báo cáo, bạn hỏi thẳng: "ổ D đầy vì đâu?", "ai ghi được thư mục Kế toán?", "dọn được bao nhiêu?". Trợ lý AI tự gọi tFolderAudit để lấy số liệu thật rồi trả lời – nhờ chuẩn MCP (Model Context Protocol).',
      s: [
        ['MCP là gì, vì sao an toàn?', ['MCP là chuẩn để trợ lý AI gọi công cụ trên máy bạn. tFolderAudit chạy như một "máy chủ MCP" (tFolderAudit-cli --mcp): AI hỏi, app quét và trả số liệu.', 'Mặc định chỉ đọc – không xoá, không đổi quyền. Các công cụ ghi (VD cách ly file trùng) chỉ bật khi bạn cho phép rõ ràng và vẫn phải xác nhận.', 'Giới hạn thư mục AI được xem bằng danh sách thư mục cho phép (VD D:\\Data; \\\\fs01\\share); mọi lệnh ghi nhật ký mcp-log.csv.']],
        ['Kết nối trong một bước', { ol: ['Mở tFolderAudit › Cài đặt › Trợ lý AI (MCP).', 'Bấm Thêm vào mọi trợ lý AI có trên máy – app tự ghi đúng tệp cấu hình của Claude Desktop, Claude Code, Cursor, Windsurf, VS Code, Gemini CLI, Codex, LM Studio…', 'Thoát hẳn trợ lý AI rồi mở lại.', 'Hỏi thử bằng câu mẫu trên trang đó, VD "Thư mục nào trong D:\\Data chiếm nhiều nhất và vì sao?".'] }],
        ['Câu hỏi hay dùng', ['Ổ đầy vì đâu, thư mục nào tăng nhanh nhất tháng này?', 'Có bao nhiêu file trùng, dọn được bao nhiêu GB?', 'Ai có quyền ghi thư mục Kế toán, có ai ngoài phòng không?', 'Bản sao lưu SQL có đều không, bản mới nhất bao giờ?', 'Ổ cứng nào sắp hỏng?']],
        ['Cho cả nhóm IT', 'Bản máy chủ / NAS mở MCP qua HTTP có mã truy cập (token) – nhiều người trong nhóm cùng hỏi một máy chủ mà không cần cài app trên từng máy.'],
      ],
      faq: [['Dữ liệu có bị gửi lên AI không?', 'Chỉ phần số liệu tFolderAudit trả lời cho câu hỏi (tên thư mục, dung lượng, quyền…) được gửi tới trợ lý AI bạn đang dùng – theo chính sách của dịch vụ AI đó. Nội dung file không bị đọc hay gửi đi. Giới hạn thư mục cho phép nếu dữ liệu nhạy cảm.'], ['Cần bản nào?', 'Trợ lý AI (MCP) thuộc bản Pro (dùng được trong thời gian dùng thử). Claude Desktop gói miễn phí cũng kết nối được.']],
      cta: 'Cài đặt › Trợ lý AI (MCP) (PRO) – Thêm vào mọi trợ lý AI có trên máy.',
    },
    en: {
      slug: 'ask-ai-about-your-file-server-mcp', name: 'Ask AI about your file server (MCP)',
      title: 'Ask an AI assistant about drives and file servers in plain words – "why is D: full?" via MCP',
      desc: 'Connect Claude, Cursor or VS Code to tFolderAudit via MCP and ask about storage, duplicates and permissions in plain words – answers use real data, read-only by default.',
      lead: 'Instead of opening report tab after tab, just ask: "why is D: full?", "who can write to Finance?", "how much can we clean up?". The AI assistant calls tFolderAudit for real numbers and answers – thanks to MCP (Model Context Protocol).',
      s: [
        ['What MCP is and why it is safe', ['MCP is a standard that lets AI assistants call tools on your machine. tFolderAudit runs as an "MCP server" (tFolderAudit-cli --mcp): the AI asks, the app scans and returns numbers.', 'Read-only by default – no deleting, no permission changes. Write tools (e.g. quarantining duplicates) are enabled only when you explicitly allow them, and still ask for confirmation.', 'Limit which folders the AI may see with allowed roots (e.g. D:\\Data; \\\\fs01\\share); every call is logged to mcp-log.csv.']],
        ['Connect in one step', { ol: ['Open tFolderAudit › Settings › AI assistant (MCP).', 'Click Add to every AI assistant on this computer – the app writes the right config file for Claude Desktop, Claude Code, Cursor, Windsurf, VS Code, Gemini CLI, Codex, LM Studio…', 'Fully quit the AI assistant and reopen it.', 'Try a sample question from that page, e.g. "Which folder in D:\\Data is largest and why?".'] }],
        ['Handy questions', ['Why is the drive full, which folder grew fastest this month?', 'How many duplicates are there, how many GB can we free?', 'Who can write to Finance, anyone outside the department?', 'Are the SQL backups regular, when was the latest?', 'Which disk is about to fail?']],
        ['For the whole IT team', 'The server / NAS edition exposes MCP over HTTP with an access token – several people can query one server without installing the app on every PC.'],
      ],
      faq: [['Is my data sent to the AI?', 'Only the figures tFolderAudit returns for a question (folder names, sizes, permissions…) go to the AI assistant you use – under that AI service\'s policy. File content is never read or sent. Restrict allowed folders if data is sensitive.'], ['Which edition do I need?', 'The AI assistant (MCP) is a Pro feature (available during the trial). Claude Desktop on the free plan can connect too.']],
      cta: 'Settings › AI assistant (MCP) (PRO) – Add to every AI assistant on this computer.',
    },
  },
  /* ───── Đợt 6 (26/12/2026) ───── */
  {
    id: 'archive-plan', topic: 'dung-luong', icon: 'calendar', web: true, date: '2026-12-26', rel: ['big-folders', 'cost', 'organize'],
    vi: {
      slug: 'ke-hoach-luu-tru-du-lieu-cu', name: 'Lên kế hoạch lưu trữ dữ liệu cũ',
      title: 'Lên kế hoạch lưu trữ dữ liệu cũ theo tuổi file: chuyển gì sang ổ lưu trữ, giữ gì lại',
      desc: 'Ổ nhanh đắt tiền đang chứa hàng trăm GB file 5 năm không ai mở? Cách xem dung lượng theo tuổi file, chọn ngưỡng "file cũ" và lập kế hoạch chuyển sang lưu trữ.',
      lead: 'Phần lớn dữ liệu trên máy chủ file là dữ liệu "lạnh": tạo ra, dùng vài tháng rồi không ai mở lại. Giữ chúng trên ổ nhanh, sao lưu mỗi đêm là tốn tiền vô ích. Biết chính xác bao nhiêu dữ liệu đã cũ là bước đầu của kế hoạch lưu trữ.',
      s: [
        ['Dữ liệu cũ đang chiếm bao nhiêu?', { ol: ['Quét thư mục dữ liệu (bản web làm được ngay trên trình duyệt; bản máy tính cho ổ mạng lớn).', 'Phân loại file › Theo tuổi file: dung lượng theo ngày sửa cuối – dưới 30 ngày, 1–6 tháng, 6–12 tháng, 1–2 năm, 2–5 năm, trên 5 năm.', 'Bản đồ theo tuổi cho thấy ngay khối nào toàn file cũ.', 'Kết hợp cây thư mục và Bộ lọc nâng cao (có sẵn bộ "file cũ hơn 1 năm") để biết dữ liệu cũ nằm ở thư mục nào.'] }],
        ['Đặt ngưỡng "file cũ" hợp lý', ['Tài liệu văn phòng: 2–3 năm không sửa thường là ứng viên lưu trữ.', 'Hồ sơ kế toán, hợp đồng: giữ theo thời hạn lưu trữ bắt buộc, chuyển sang ổ lưu trữ chứ không xoá.', 'Ảnh, video dự án đã kết thúc: chuyển cả thư mục dự án.', 'Ngưỡng "file cũ" đặt trong hồ sơ báo cáo – báo cáo dùng đúng ngưỡng của bạn.']],
        ['Biến số liệu thành kế hoạch', ['Bật Chi phí lưu trữ để thấy phần dữ liệu cũ tốn bao nhiêu mỗi năm – dễ thuyết phục lãnh đạo.', 'Chuyển bằng Công cụ › Sao chép & di chuyển (giữ quyền NTFS) hoặc quy tắc "File cũ → Lưu trữ" ở Sắp xếp theo quy tắc.', 'Quét lại sau khi chuyển, so sánh với lần trước để báo cáo dung lượng đã giải phóng.']],
      ],
      faq: [['Ngày sửa có đáng tin không?', 'Ngày sửa là chỉ số tốt nhất có sẵn trên mọi hệ thống file. Ngày truy cập (last access) thường bị Windows tắt cập nhật để đỡ chậm nên không dùng làm căn cứ.'], ['Lưu trữ khác xoá thế nào?', 'Lưu trữ là chuyển sang ổ rẻ hơn, vẫn mở được khi cần; xoá là mất. Với dữ liệu có thời hạn lưu trữ bắt buộc, chỉ lưu trữ.']],
      cta: 'Phân loại file › Theo tuổi file, Chi phí lưu trữ, Sao chép & di chuyển.',
    },
    en: {
      slug: 'plan-archiving-old-data-by-file-age', name: 'Plan archiving of old data',
      title: 'Plan archiving of old data by file age: what to move to archive storage, what to keep',
      desc: 'Is fast, expensive storage holding hundreds of GB nobody opened in 5 years? See storage by file age, pick an "old file" threshold and plan the move to archive.',
      lead: 'Most file server data is "cold": created, used for a few months, then never opened again. Keeping it on fast storage and backing it up nightly wastes money. Knowing exactly how much data is old is the first step of an archiving plan.',
      s: [
        ['How much old data is there?', { ol: ['Scan the data folder (the web version works right in the browser; the desktop app handles large network shares).', 'File types › By file age: storage by last modified date – under 30 days, 1–6 months, 6–12 months, 1–2 years, 2–5 years, over 5 years.', 'The age map shows instantly which blocks are all old files.', 'Combine the folder tree with Advanced filters (built-in "files older than 1 year" preset) to see which folders hold the old data.'] }],
        ['Pick a sensible "old file" threshold', ['Office documents: 2–3 years untouched is usually an archive candidate.', 'Accounting records and contracts: keep for the mandatory retention period – archive, do not delete.', 'Photos and video of finished projects: move the whole project folder.', 'The "old file" threshold lives in the report profile – reports use your threshold.']],
        ['Turn numbers into a plan', ['Turn on Storage cost to see what the old data costs per year – easy to sell to management.', 'Move with Tools › Copy & move (keeps NTFS permissions) or the "Old files → Archive" rule in Organize by rules.', 'Scan again afterwards and compare with the previous scan to report the space freed.']],
      ],
      faq: [['Is the modified date reliable?', 'It is the best indicator available on every file system. Last access time is often not updated by Windows for performance, so it is not used.'], ['How is archiving different from deleting?', 'Archiving moves data to cheaper storage where it can still be opened; deleting loses it. For data with mandatory retention, only archive.']],
      cta: 'File types › By file age, Storage cost, Copy & move.',
    },
  },
  {
    id: 'hardlink', topic: 'file-trung', icon: 'files', web: false, date: '2026-12-26', rel: ['dups', 'dup-names', 'backups'],
    vi: {
      slug: 'thay-file-trung-bang-hard-link', name: 'Thay file trùng bằng hard link',
      title: 'Thay file trùng bằng hard link: giải phóng dung lượng mà mọi đường dẫn vẫn mở được',
      desc: 'Cùng một file nằm ở 5 thư mục, không dám xoá vì người dùng quen đường dẫn? Thay bản thừa bằng hard link trên NTFS: chỉ tốn chỗ một lần, mọi nơi vẫn mở bình thường.',
      lead: 'Xoá file trùng là cách tiết kiệm nhất nhưng dễ gây phiền: người dùng mở thư mục quen thuộc và thấy file biến mất. Trên ổ NTFS có cách nhẹ nhàng hơn: giữ mọi đường dẫn, nhưng dữ liệu chỉ lưu một lần.',
      s: [
        ['Hard link là gì?', 'Hard link là thêm một tên (đường dẫn) cho cùng một dữ liệu trên đĩa. Năm hard link của một file 4 GB chỉ chiếm 4 GB, không phải 20 GB. Mở, sao chép từ bất kỳ đường dẫn nào cũng như file thường. Điều kiện: các bản phải cùng một ổ NTFS.'],
        ['Các bước trong tFolderAudit', { ol: ['Quét ổ dữ liệu bằng bản máy tính, mở Tìm file › Trùng lặp, Kiểu tìm Trùng nội dung (giống từng byte).', 'Chọn quy tắc Bản giữ lại (cũ nhất, mới nhất, đường dẫn ngắn nhất, thư mục ưu tiên) hoặc chuột phải › Giữ lại bản này.', 'Tích các bản thừa cần xử lý, bấm Xử lý… › Thay bằng hard link.', 'Ngay trước khi thay, app băm lại từng file – file vừa đổi hoặc đang khoá được bỏ qua; mọi thao tác ghi nhật ký dup-log.'] }],
        ['Khi nào nên, khi nào không', ['Nên: tài liệu mẫu, bộ cài, ảnh / video dùng chung, bản sao lưu cùng nội dung – những file chỉ đọc.', 'Không nên: file người dùng sẽ sửa riêng từng bản – sửa ở một đường dẫn thì mọi đường dẫn đều thay đổi theo.', 'Không áp dụng giữa hai ổ khác nhau hoặc chia sẻ mạng khác máy.', 'Muốn chắc hơn nữa: chọn bậc Cách ly (hoàn tác được) thay cho xoá.']],
      ],
      faq: [['Phần mềm sao lưu có sao lưu hard link không?', 'Hầu hết phần mềm sao lưu hiện đại nhận ra hard link; một số công cụ cũ sao chép thành nhiều bản. Kiểm tra với phần mềm sao lưu của bạn trước khi áp dụng diện rộng.'], ['tFolderAudit có tính hard link là file trùng không?', 'Không. Các tên hard link của cùng một file không bị tính là trùng và không bị tính dung lượng hai lần.']],
      cta: 'Tìm file › Trùng lặp › Xử lý… › Thay bằng hard link.',
    },
    en: {
      slug: 'replace-duplicates-with-hard-links', name: 'Replace duplicates with hard links',
      title: 'Replace duplicate files with hard links: free space while every path still opens',
      desc: 'The same file in 5 folders, and you cannot delete because users rely on the paths? Replace extra copies with NTFS hard links: stored once, every path still works.',
      lead: 'Deleting duplicates saves the most space but annoys people: they open a familiar folder and the file is gone. On NTFS there is a gentler way: keep every path, but store the data only once.',
      s: [
        ['What is a hard link?', 'A hard link is an extra name (path) for the same data on disk. Five hard links to a 4 GB file use 4 GB, not 20 GB. Opening or copying from any path works like a normal file. Requirement: all copies must be on the same NTFS volume.'],
        ['Steps in tFolderAudit', { ol: ['Scan the data volume with the desktop app, open Find files › Duplicates, search type Same content (byte-identical).', 'Pick a Keep rule (oldest, newest, shortest path, preferred folder) or right-click › Keep this copy.', 'Tick the extra copies to handle and click Process… › Replace with hard link.', 'Right before replacing, the app re-hashes each file – changed or locked files are skipped; every action is logged in dup-log.'] }],
        ['When to use it, and when not', ['Good for: templates, installers, shared photos / video, identical backups – files people only read.', 'Not for: files users will edit separately – editing one path changes them all.', 'Not possible across different volumes or shares on other servers.', 'To be extra safe: choose Quarantine (undoable) instead of deletion.']],
      ],
      faq: [['Do backup tools back up hard links correctly?', 'Most modern backup software understands hard links; some older tools copy them as separate files. Check with your backup software before using this widely.'], ['Does tFolderAudit count hard links as duplicates?', 'No. Hard-linked names of the same file are not counted as duplicates and their size is not counted twice.']],
      cta: 'Find files › Duplicates › Process… › Replace with hard link.',
    },
  },
  {
    id: 'perm-changes', topic: 'phan-quyen', icon: 'git-compare', web: false, date: '2026-12-26', rel: ['perm-audit', 'review', 'temp-access'],
    vi: {
      slug: 'ai-vua-duoc-cap-them-quyen-thu-muc', name: 'Ai vừa được cấp thêm quyền?',
      title: 'Ai vừa được cấp thêm quyền thư mục? So sánh phân quyền giữa hai lần kiểm tra',
      desc: 'Phân quyền thay đổi âm thầm: cấp tạm rồi quên, thêm người vào nhóm sai. Cách so sánh ma trận quyền với lần kiểm tra trước, xuất Excel có màu cho kiểm toán.',
      lead: 'Phân quyền thư mục hiếm khi bị phá trong một lần – nó trôi dần: cấp tạm cho người làm thay, thêm ai đó vào nhóm "cho nhanh", chặn kế thừa để sửa một lỗi. So sánh định kỳ là cách duy nhất thấy được sự trôi đó.',
      s: [
        ['So sánh với lần trước', { ol: ['Phân quyền › Ma trận quyền: chọn thư mục gốc, độ sâu, bấm Lập ma trận (lưu hồ sơ để lần sau dùng đúng phạm vi).', 'Lần kiểm tra sau, mở chế độ xem Thay đổi.', 'App liệt kê: quyền mới được cấp, quyền bị thu hồi, tài khoản mới xuất hiện, tài khoản không còn.', 'Kết hợp chế độ Ngoại lệ & rủi ro để thấy thay đổi nào nguy hiểm (nhóm chung có quyền ghi, cấp trực tiếp cho người dùng, Toàn quyền…).'] }],
        ['Báo cáo cho kiểm toán', ['Xuất… Excel (.xlsx) có màu, HTML hoặc CSV – như đang hiển thị hoặc đầy đủ, chọn cột / tài khoản / thư mục, có xem trước.', 'Thông tin báo cáo…: tiêu đề, số hiệu, kính gửi, mức độ mật.', 'Ghi rõ phạm vi: thư mục / tài khoản ngoài phạm vi (VD tài khoản sao lưu) được liệt kê trong báo cáo.', 'Tra Active Directory để báo cáo có họ tên, phòng ban thay cho tên đăng nhập.']],
        ['Chạy định kỳ', 'Cài đặt › Lịch & tác vụ có lịch Kiểm tra quyền – chạy định kỳ, gửi kết quả qua email (luôn hoặc chỉ khi có cảnh báo mới). Với rà soát hằng quý theo ISO 27001, dùng thêm Rà soát quyền định kỳ để chủ dữ liệu xác nhận từng quyền (bài liên quan).'],
      ],
      faq: [['Kiểm tra quyền có sửa gì không?', 'Không. Ma trận quyền chỉ đọc ACL; mọi thay đổi quyền chỉ làm ở thẻ Sao lưu & sửa quyền, có sao lưu trước.'], ['Có chạy trên NAS không?', 'Có: ACL POSIX / NFSv4 / Synology và quyền chủ – nhóm – người khác; tên người dùng lấy từ tài khoản của NAS.']],
      cta: 'Phân quyền › Ma trận quyền › Thay đổi, Xuất… Excel.',
    },
    en: {
      slug: 'who-got-new-folder-permissions', name: 'Who just got new permissions?',
      title: 'Who just got new folder permissions? Compare NTFS permissions between two audits',
      desc: 'Permissions drift quietly: forgotten temporary grants, wrong group members. Compare the permission matrix with the last audit and export a colored Excel for auditors.',
      lead: 'Folder permissions rarely break in one go – they drift: access for a stand-in, someone added to a group "just to be quick", inheritance blocked to fix one issue. Regular comparison is the only way to see that drift.',
      s: [
        ['Compare with last time', { ol: ['Permissions › Permission matrix: pick the root, depth, click Build matrix (save a profile so next time uses the same scope).', 'At the next audit, open the Changes view.', 'The app lists newly granted rights, revoked rights, new accounts and accounts that disappeared.', 'Combine with the Exceptions & risks view to see which changes are dangerous (broad groups with write access, direct user grants, Full control…).'] }],
        ['Reports for auditors', ['Export… to colored Excel (.xlsx), HTML or CSV – as shown or complete, choose columns / accounts / folders, with preview.', 'Report details…: title, reference number, recipient, confidentiality level.', 'Scope is explicit: folders / accounts out of scope (e.g. backup accounts) are listed in the report.', 'Query Active Directory so reports show full names and departments instead of logon names.']],
        ['Run it regularly', 'Settings › Schedules & tasks has a Permission audit schedule – runs on a schedule and emails the result (always, or only on new warnings). For quarterly ISO 27001 reviews, add a periodic access review so data owners confirm each right (related guide).'],
      ],
      faq: [['Does the permission audit change anything?', 'No. The matrix only reads ACLs; permission changes happen only in the Back up & repair tab, with a backup first.'], ['Does it work on a NAS?', 'Yes: POSIX / NFSv4 / Synology ACLs and owner – group – other modes; user names come from the NAS accounts.']],
      cta: 'Permissions › Permission matrix › Changes, Export… Excel.',
    },
  },
  {
    id: 'sacl', topic: 'bao-mat', icon: 'lock-keyhole', web: false, date: '2026-12-26', rel: ['sec-signs', 'canary', 'open-files'],
    vi: {
      slug: 'ai-da-xoa-file-tren-may-chu-kiem-toan-truy-cap', name: 'Ai đã xoá file trên máy chủ?',
      title: 'Ai đã xoá file trên máy chủ? Kiểm tra kiểm toán truy cập (Auditing – SACL) đã bật chưa',
      desc: 'File quan trọng biến mất và không ai nhận đã xoá? Windows chỉ ghi lại nếu kiểm toán truy cập được bật trước. Cách kiểm tra SACL thư mục và chính sách Audit File System.',
      lead: 'Câu hỏi "ai đã xoá file?" chỉ trả lời được nếu Windows đã ghi nhật ký từ trước khi sự cố xảy ra. Mặc định Windows không ghi thao tác trên file. Nên kiểm tra ngay hôm nay, đừng đợi tới lúc cần.',
      s: [
        ['Hai điều kiện để có nhật ký', ['Chính sách Audit File System của máy (Group Policy / auditpol) phải bật ghi Success (và Failure nếu cần).', 'Bản thân thư mục phải có mục kiểm toán (SACL) – Properties › Security › Advanced › Auditing – cho đúng thao tác: xoá, ghi, đổi quyền.', 'Thiếu một trong hai là không có sự kiện nào trong Event Viewer (Security, mã 4663 / 4660).']],
        ['Kiểm tra bằng tFolderAudit', { ol: ['Chạy tFolderAudit bản máy tính bằng Quyền quản trị, quét thư mục dữ liệu.', 'Thẻ Bảo mật › Dấu hiệu bất thường › bấm Kiểm tra sâu.', 'Mục Kiểm toán truy cập (Auditing – SACL) liệt kê mục kiểm toán của thư mục và đối chiếu với chính sách Audit File System của máy.', 'Thiếu ở đâu thì bổ sung ở đó; xuất HTML / CSV làm bằng chứng đã kiểm tra.'] }],
        ['Bật sao cho vừa đủ', 'Chỉ bật kiểm toán thao tác quan trọng (xoá, ghi, đổi quyền) trên thư mục dữ liệu quan trọng, cho nhóm người dùng phù hợp – bật hết mọi thao tác trên cả ổ sẽ làm nhật ký Security đầy rất nhanh. Tăng dung lượng nhật ký Security hoặc chuyển về hệ thống thu nhật ký tập trung (SIEM) nếu có. tFolderAudit chỉ đọc cấu hình – không tự sửa SACL hay chính sách.'],
      ],
      faq: [['tFolderAudit có đọc được nhật ký sự kiện không?', 'tFolderAudit kiểm tra cấu hình kiểm toán (đã bật đúng chưa) chứ không thay công cụ đọc nhật ký sự kiện. Xem sự kiện cụ thể trong Event Viewer hoặc SIEM của bạn.'], ['NAS có tương tự không?', 'NAS có nhật ký truy cập riêng (VD Synology Log Center). SACL là tính năng của Windows / NTFS nên phần này chỉ có trên Windows.']],
      cta: 'Bảo mật › Dấu hiệu bất thường › Kiểm tra sâu › Kiểm toán truy cập (SACL).',
    },
    en: {
      slug: 'who-deleted-files-check-auditing-sacl', name: 'Who deleted files on the server?',
      title: 'Who deleted files on the server? Check whether access auditing (SACL) is enabled',
      desc: 'A key file vanished and nobody admits deleting it? Windows only logs it if access auditing was on beforehand. Check folder SACLs and the Audit File System policy.',
      lead: '"Who deleted that file?" can only be answered if Windows was logging before the incident. By default Windows does not log file operations. Check it today, not when you need it.',
      s: [
        ['Two conditions for a log trail', ['The machine\'s Audit File System policy (Group Policy / auditpol) must log Success (and Failure if needed).', 'The folder itself must have audit entries (SACL) – Properties › Security › Advanced › Auditing – for the right operations: delete, write, change permissions.', 'Missing either one means no events in Event Viewer (Security, IDs 4663 / 4660).']],
        ['Check with tFolderAudit', { ol: ['Run the tFolderAudit desktop app as administrator and scan the data folder.', 'Security › Suspicious signs › click Deep check.', 'The Access auditing (SACL) section lists the folder\'s audit entries and compares them with the machine\'s Audit File System policy.', 'Fill whatever is missing; export HTML / CSV as evidence of the check.'] }],
        ['Enable just enough', 'Audit only important operations (delete, write, change permissions) on important data folders for the right groups – auditing everything on a whole volume fills the Security log very quickly. Increase the Security log size or forward to a central log system (SIEM) if you have one. tFolderAudit only reads the configuration – it never changes SACLs or policies.'],
      ],
      faq: [['Does tFolderAudit read the event log?', 'It checks the auditing configuration (is it set up correctly) rather than replacing an event log viewer. Look at specific events in Event Viewer or your SIEM.'], ['Is there something similar on a NAS?', 'NAS devices have their own access logs (e.g. Synology Log Center). SACL is a Windows / NTFS feature, so this check is Windows-only.']],
      cta: 'Security › Suspicious signs › Deep check › Access auditing (SACL).',
    },
  },
  {
    id: 'handover', topic: 'may-chu-file', icon: 'printer', web: false, date: '2026-12-26', rel: ['migrate', 'dept-report', 'temp-access'],
    vi: {
      slug: 'tai-lieu-ban-giao-may-chu-file', name: 'Tài liệu bàn giao máy chủ file',
      title: 'Tài liệu bàn giao máy chủ file khi đổi người phụ trách IT: những gì cần ghi lại',
      desc: 'IT cũ nghỉ việc, người mới không biết chia sẻ nào cho ai, hạn mức ra sao, lịch sao lưu ở đâu? Cách tạo tài liệu bàn giao máy chủ file một trang, in được, từ dữ liệu thật.',
      lead: 'Bàn giao máy chủ file thường chỉ là vài dòng mật khẩu và "hỏi anh A nhé". Vài tháng sau, không ai nhớ vì sao thư mục Kế toán chặn kế thừa hay quyền tạm thời nào còn hiệu lực. Một tài liệu bàn giao dựng từ dữ liệu thật giải quyết chuyện đó.',
      s: [
        ['Tài liệu bàn giao gồm gì', ['Ổ đĩa: dung lượng, BitLocker, Shadow Copy, hạn mức.', 'Chia sẻ & quyền chia sẻ, hạn mức FSRM.', 'Các thư mục chính: dung lượng, chủ sở hữu, quyền ghi trực tiếp, chặn kế thừa, cột Người phụ trách để điền tay.', 'Lịch & tác vụ của tFolderAudit, quyền tạm thời đang hiệu lực, chi phí lưu trữ ước tính, phần ghi chú bàn giao.']],
        ['Tạo trong vài phút', { ol: ['Quét máy chủ file bằng bản máy tính (nên chạy Quyền quản trị để đọc đủ).', 'Nút Xuất báo cáo › mũi tên ▸ › Tài liệu bàn giao máy chủ file….', 'Một trang HTML in được (hoặc lưu PDF) – điền cột Người phụ trách, ghi chú việc đang dở.', 'Hai bên ký nhận; lưu bản này cùng hồ sơ hệ thống.'] }],
        ['Nên kèm theo', 'Bản sao lưu quyền NTFS của các thư mục chính (Phân quyền › Sao lưu & sửa quyền – khôi phục được bằng icacls kể cả khi không có tFolderAudit), báo cáo phân quyền Excel và báo cáo dung lượng theo phòng ban mới nhất. Người tiếp nhận có ngay "ảnh chụp" hiện trạng để so sánh về sau.'],
      ],
      faq: [['Có cần cài tFolderAudit trên máy chủ không?', 'Không bắt buộc: bản portable chạy từ USB hoặc thư mục bất kỳ, quét được máy chủ qua mạng. Chạy ngay trên máy chủ thì đọc được thêm BitLocker, Shadow Copy, FSRM nhanh và đủ hơn.'], ['Dùng khi chuyển máy chủ mới được không?', 'Được – làm tài liệu cho máy chủ cũ trước khi chuyển và cho máy chủ mới sau khi chuyển để đối chiếu (bài Chuyển dữ liệu sang máy chủ file mới).']],
      cta: 'Xuất báo cáo › ▸ › Tài liệu bàn giao máy chủ file….',
    },
    en: {
      slug: 'file-server-handover-document', name: 'File server handover document',
      title: 'File server handover document when IT staff change: what to record',
      desc: 'The old admin left and the new one has no idea which share is for whom, what quotas or schedules exist? Create a one-page, printable handover document from real data.',
      lead: 'A file server handover is often a few passwords and "ask John". Months later nobody remembers why Finance blocks inheritance or which temporary grants are still active. A handover document built from real data fixes that.',
      s: [
        ['What the handover document contains', ['Drives: capacity, BitLocker, Shadow Copy, quotas.', 'Shares and share permissions, FSRM quotas.', 'Main folders: size, owner, direct write access, blocked inheritance, plus an Owner-in-charge column to fill in.', 'tFolderAudit schedules & tasks, active temporary access, estimated storage cost and a handover notes section.']],
        ['Create it in minutes', { ol: ['Scan the file server with the desktop app (run as administrator to read everything).', 'Export report button › arrow ▸ › File server handover document….', 'A printable HTML page (or save as PDF) – fill in owners-in-charge and pending work.', 'Both sides sign; keep it with the system documentation.'] }],
        ['Worth attaching', 'An NTFS permission backup of the main folders (Permissions › Back up & repair – restorable with icacls even without tFolderAudit), the Excel permission report and the latest storage report by department. The new admin gets a snapshot of the current state to compare against later.'],
      ],
      faq: [['Must tFolderAudit be installed on the server?', 'No: the portable app runs from a USB stick or any folder and scans the server over the network. Running on the server reads BitLocker, Shadow Copy and FSRM faster and more completely.'], ['Can I use it for a server migration?', 'Yes – document the old server before migrating and the new one afterwards to compare (see Migrate to a new file server).']],
      cta: 'Export report › ▸ › File server handover document….',
    },
  },
  /* ───── Đợt 7 (26/12/2026) ───── */
  {
    id: 'remote-src', topic: 'dung-luong', icon: 'hard-drive', web: false, date: '2026-12-26', rel: ['big-folders', 'nas', 'growth'],
    vi: {
      slug: 'quet-dung-luong-onedrive-sharepoint-ftp', name: 'Quét dung lượng OneDrive, SharePoint, FTP',
      title: 'Quét dung lượng OneDrive, SharePoint và FTP / SFTP: xem thư mục nào chiếm chỗ trên mây',
      desc: 'Dung lượng OneDrive, thư viện SharePoint hay máy chủ FTP sắp hết? Quét chỉ đọc (không tải nội dung file) để thấy thư mục lớn, file cũ – nguồn quét từ xa (thử nghiệm).',
      lead: 'Dữ liệu công ty giờ không chỉ nằm trên máy chủ file: thư viện SharePoint, OneDrive của từng người, NAS mở FTP / SFTP. Khi hạn mức sắp hết, câu hỏi vẫn như cũ – thư mục nào lớn, file nào cũ – nhưng Explorer không trả lời được.',
      s: [
        ['Bật và tạo kết nối', { ol: ['Cài đặt › Tính năng thử nghiệm: bật nguồn quét từ xa (đang là bản thử nghiệm).', 'Nguồn quét ▾ › FTP / SFTP · OneDrive / SharePoint…: tạo kết nối (máy, cổng, tài khoản, thư mục gốc; SharePoint thêm site, thư viện).', 'OneDrive / SharePoint đăng nhập bằng mã thiết bị (nút Đăng nhập Microsoft…), cần Client ID ứng dụng đăng ký trong Microsoft Entra ID của tổ chức.', 'Bấm QUÉT như với ổ đĩa thường – cây thư mục, bản đồ dung lượng, file lớn nhất, theo tuổi file đều dùng được.'] }],
        ['An toàn với dữ liệu', ['Chỉ đọc danh sách thư mục & file (tên, dung lượng, ngày sửa) – không tải nội dung file, không sửa gì trên máy chủ.', 'SFTP nên ghi vân tay khoá máy chủ (SHA256) để chắc đang nối đúng máy; FTPS dùng được chứng chỉ tự ký.', 'Mật khẩu dòng lệnh truyền qua biến môi trường TFA_REMOTE_PASSWORD để không lộ trong lịch sử lệnh.']],
        ['Gộp với máy chủ nội bộ', 'Nguồn từ xa dùng được trong Bộ nguồn quét (PRO): quét chung \\\\fs01\\Data và ftp://NAS01/data thành một cây để so sánh. OneDrive / SharePoint là tính năng PRO; FTP / SFTP dùng miễn phí. Vì không đọc nội dung file, các tính năng cần nội dung (trùng nội dung, SHA-256, nhận diện loại thật) không áp cho nguồn từ xa.'],
      ],
      faq: [['Có cần quyền quản trị Microsoft 365 không?', 'Cần một ứng dụng (Client ID) được tổ chức cho phép đọc; quản trị Microsoft 365 đăng ký một lần trong Microsoft Entra ID. Ứng dụng dùng chung của tinsoftware sẽ có sau.'], ['Chạy theo lịch được không?', 'Được: công việc quét nhận đường dẫn ftp://, sftp://, onedrive://, sharepoint:// – cả trên dòng lệnh với --experimental.']],
      cta: 'Nguồn quét ▾ › FTP / SFTP · OneDrive / SharePoint… (thử nghiệm).',
    },
    en: {
      slug: 'scan-onedrive-sharepoint-ftp-storage', name: 'Scan OneDrive, SharePoint, FTP storage',
      title: 'Scan OneDrive, SharePoint and FTP / SFTP storage: see which folders use space in the cloud',
      desc: 'OneDrive, SharePoint or an FTP server running out of space? Read-only scan (no content downloaded) finds big folders and old files – remote sources (experimental).',
      lead: 'Company data no longer lives only on file servers: SharePoint libraries, personal OneDrives, NAS boxes exposing FTP / SFTP. When the quota runs low the questions are the same – which folder is big, which files are old – but Explorer cannot answer them.',
      s: [
        ['Enable and create a connection', { ol: ['Settings › Experimental features: turn on remote scan sources (still experimental).', 'Scan source ▾ › FTP / SFTP · OneDrive / SharePoint…: create a connection (host, port, account, root folder; SharePoint adds site and library).', 'OneDrive / SharePoint sign in with a device code (Sign in to Microsoft… button) and need a Client ID registered in your organization\'s Microsoft Entra ID.', 'Click SCAN as with a local drive – folder tree, treemap, largest files and file ages all work.'] }],
        ['Safe for your data', ['Only the folder and file listing is read (name, size, modified date) – no file content is downloaded and nothing changes on the server.', 'For SFTP, record the server host key fingerprint (SHA256) to be sure you reach the right machine; FTPS accepts self-signed certificates.', 'On the command line, pass passwords via the TFA_REMOTE_PASSWORD environment variable so they do not end up in command history.']],
        ['Combine with on-premises servers', 'Remote sources work inside Scan source sets (PRO): scan \\\\fs01\\Data and ftp://NAS01/data together as one tree to compare. OneDrive / SharePoint are PRO; FTP / SFTP are free. Because file content is not read, content-based features (content duplicates, SHA-256, real file type detection) do not apply to remote sources.'],
      ],
      faq: [['Do I need Microsoft 365 admin rights?', 'You need an application (Client ID) your organization allows to read; a Microsoft 365 admin registers it once in Microsoft Entra ID. A shared tinsoftware application will come later.'], ['Can it run on a schedule?', 'Yes: scan jobs accept ftp://, sftp://, onedrive://, sharepoint:// paths – also on the command line with --experimental.']],
      cta: 'Scan source ▾ › FTP / SFTP · OneDrive / SharePoint… (experimental).',
    },
  },
  {
    id: 'dup-multi', topic: 'file-trung', icon: 'copy', web: false, date: '2026-12-26', rel: ['dups', 'dup-names', 'hardlink'],
    vi: {
      slug: 'tim-file-trung-giua-nhieu-may-chu', name: 'Tìm file trùng giữa nhiều máy chủ',
      title: 'Tìm file trùng giữa nhiều máy chủ và thư mục chia sẻ: cùng tài liệu lưu ở 3 nơi',
      desc: 'Phòng ban nào cũng chép một bản "cho chắc" lên chia sẻ riêng? Quét chung nhiều máy chủ thành một cây, tìm file trùng xuyên nguồn, biết lãng phí bao nhiêu, nằm ở đâu.',
      lead: 'Trùng lặp trong một thư mục thì dễ thấy. Trùng giữa \\\\fs01\\KeToan và \\\\fs02\\BanGiamDoc thì không: mỗi máy chủ trông đều hợp lý, nhưng cộng lại cùng một bộ tài liệu đang chiếm chỗ ba lần, và được sao lưu ba lần.',
      s: [
        ['Quét chung nhiều nguồn', { ol: ['Nguồn quét ▾ › Bộ nguồn quét… (PRO): thêm các chia sẻ, VD \\\\fs01\\Data, \\\\fs02\\Data, \\\\nas01\\Public, đặt tên bộ.', 'Hoặc gõ thẳng vào ô đường dẫn: nguồn 1|nguồn 2, hoặc kéo thả nhiều thư mục vào cửa sổ.', 'Bấm QUÉT: kết quả là một cây, mỗi nguồn một nhánh cấp 1.', 'Tìm file › Trùng lặp › Tìm trùng: nhóm trùng giờ gồm cả bản ở các máy chủ khác nhau.'] }],
        ['Đọc kết quả', ['Sắp xếp theo lãng phí nhiều nhất – (số bản − 1) × kích thước.', 'Xem lãng phí theo nhóm dữ liệu để biết phòng nào đang giữ bản thừa.', 'Bản giữ lại theo thư mục ưu tiên: chọn máy chủ "chính thức" làm nơi giữ bản gốc.', 'Kiểu tìm Trùng tên / Tên gần giống (PRO) bắt được bản đã đổi tên chút ít như "Báo cáo (1).xlsx".']],
        ['Xử lý cẩn thận', 'Bản ở máy chủ khác không thay được bằng hard link (hard link chỉ trong cùng một ổ NTFS) – dùng Cách ly (hoàn tác được) hoặc Thùng rác, và báo phòng ban dùng đường dẫn chính thức. Mặc định app chỉ báo cáo; mọi thao tác băm lại file ngay trước khi xử lý và ghi nhật ký dup-log.'],
      ],
      faq: [['Quét nhiều máy chủ có chậm không?', 'Tìm trùng chỉ băm file cùng kích thước, theo từng bước (đầu / giữa / cuối rồi toàn bộ) và có bộ nhớ đệm, nên lần sau chỉ băm file đã đổi. Qua mạng chậm hơn ổ nội bộ, nên chạy ngoài giờ làm việc.'], ['Có tìm trùng với OneDrive / FTP được không?', 'Nguồn từ xa chỉ có tên, cỡ, ngày (không tải nội dung), nên chỉ dùng được kiểu tìm theo tên, không xác nhận được trùng nội dung.']],
      cta: 'Nguồn quét ▾ › Bộ nguồn quét… + Tìm file › Trùng lặp.',
    },
    en: {
      slug: 'find-duplicate-files-across-servers', name: 'Find duplicates across servers',
      title: 'Find duplicate files across several servers and shares: the same documents stored 3 times',
      desc: 'Every department copies "just in case" to its own share? Scan several servers as one tree, find duplicates across sources and see how much space is wasted and where.',
      lead: 'Duplicates inside one folder are easy to spot. Duplicates between \\\\fs01\\Finance and \\\\fs02\\Management are not: each server looks fine, yet together the same document set uses space three times – and gets backed up three times.',
      s: [
        ['Scan several sources together', { ol: ['Scan source ▾ › Scan source sets… (PRO): add shares such as \\\\fs01\\Data, \\\\fs02\\Data, \\\\nas01\\Public and name the set.', 'Or type source 1|source 2 in the path box, or drag several folders onto the window.', 'Click SCAN: the result is one tree with one top-level branch per source.', 'Find files › Duplicates › Find duplicates: groups now include copies on different servers.'] }],
        ['Reading the results', ['Sort by most wasted – (copies − 1) × size.', 'View waste by data group to see which department keeps extra copies.', 'Keep rule by preferred folder: make the "official" server the place where the original stays.', 'Search types Same name / Similar names (PRO) catch slightly renamed copies like "Report (1).xlsx".']],
        ['Handle with care', 'Copies on another server cannot become hard links (hard links only work within one NTFS volume) – use Quarantine (undoable) or Recycle Bin, and tell departments to use the official path. By default the app only reports; every action re-hashes files right before processing and is logged in dup-log.'],
      ],
      faq: [['Is scanning several servers slow?', 'Duplicate search only hashes files of equal size, in stages (start / middle / end, then full) with a cache, so next time only changed files are hashed. Over the network it is slower than local disks, so run it after hours.'], ['Can it find duplicates on OneDrive / FTP?', 'Remote sources only provide name, size and date (no content download), so only name-based search types apply – content duplicates cannot be confirmed.']],
      cta: 'Scan source ▾ › Scan source sets… + Find files › Duplicates.',
    },
  },
  {
    id: 'offboard', topic: 'phan-quyen', icon: 'lock-keyhole', web: false, date: '2026-12-26', rel: ['orphan-sid', 'perm-backup', 'perm-changes'],
    vi: {
      slug: 'nhan-vien-nghi-viec-thu-hoi-quyen-thu-muc', name: 'Nhân viên nghỉ việc: thu hồi quyền',
      title: 'Nhân viên nghỉ việc: kiểm tra họ còn quyền ở thư mục nào và thu hồi cho sạch',
      desc: 'Khoá tài khoản là chưa đủ: quyền cấp trực tiếp, file họ làm chủ sở hữu, quyền tạm thời còn hạn vẫn nằm đó. Danh sách việc cần làm với thư mục khi một nhân viên nghỉ việc.',
      lead: 'Khi nhân viên nghỉ, IT thường chỉ vô hiệu hoá tài khoản AD. Trên máy chủ file vẫn còn dấu vết: quyền cấp riêng cho người đó, thư mục họ là chủ sở hữu, quyền tạm thời chưa hết hạn. Để lâu, chúng thành tài khoản không xác định khó dọn.',
      s: [
        ['Họ còn quyền ở đâu?', { ol: ['Phân quyền › Ma trận quyền, bật Tra Active Directory (mở nhóm thành thành viên, kể cả nhóm lồng nhau): dòng của người đó cho thấy mọi thư mục họ vào được, qua nhóm nào.', 'Chế độ Ngoại lệ & rủi ro: mục cấp quyền trực tiếp cho người dùng và tài khoản đã vô hiệu hoá được liệt kê riêng.', 'Phân quyền › Kiểm tra truy cập: chọn tài khoản + thư mục quan trọng để xem quyền hiệu lực (chia sẻ + NTFS) và mục quyền nào cho phép.', 'Phân quyền › Quyền tạm thời: thu hồi các quyền còn hạn của người đó.'] }],
        ['Dữ liệu họ để lại', ['Phân loại file › Theo chủ sở hữu › Đọc chủ sở hữu: xem người đó đang làm chủ bao nhiêu GB, bao nhiêu file.', 'Bàn giao cho trưởng phòng quyết định giữ, chuyển hay lưu trữ.', 'Đổi chủ sở hữu sang nhóm / người tiếp nhận trước khi xoá tài khoản – tránh để lại SID mồ côi (bài liên quan).']],
        ['Thu hồi an toàn', 'Phân quyền › Sao lưu & sửa quyền: sao lưu quyền trước (khôi phục được bằng icacls), rồi gỡ các mục cấp trực tiếp. Lần kiểm tra sau, chế độ xem Thay đổi xác nhận quyền đã bị thu hồi – lưu báo cáo Excel làm bằng chứng cho quy trình nghỉ việc.'],
      ],
      faq: [['Chỉ xoá khỏi nhóm AD có đủ không?', 'Đủ nếu mọi quyền đều cấp qua nhóm. Mục cấp trực tiếp cho tên người dùng vẫn còn trên ACL cho tới khi gỡ, và biến thành S-1-5-21-… khi tài khoản bị xoá.'], ['Có làm được trên NAS không?', 'Ma trận quyền và Kiểm tra truy cập chạy được với ACL POSIX / NFSv4 / Synology theo tài khoản của NAS.']],
      cta: 'Ma trận quyền (Tra AD), Ngoại lệ & rủi ro, Theo chủ sở hữu, Sao lưu & sửa quyền.',
    },
    en: {
      slug: 'employee-leaves-revoke-folder-permissions', name: 'Employee leaves: revoke access',
      title: 'Employee offboarding: find which folders they can still access and revoke it cleanly',
      desc: 'Disabling the account is not enough: direct grants, files they own and active temporary access remain. A folder checklist for when an employee leaves the company.',
      lead: 'When someone leaves, IT usually just disables the AD account. The file server keeps the traces: rights granted to that person directly, folders they own, temporary access not yet expired. Left alone, these turn into unknown accounts that are hard to clean up.',
      s: [
        ['Where do they still have access?', { ol: ['Permissions › Permission matrix with Query Active Directory on (groups expanded to members, nested groups included): their row shows every folder they can reach and through which group.', 'Exceptions & risks view: direct grants to users and disabled accounts are listed separately.', 'Permissions › Access check: pick the account + an important folder to see effective access (share + NTFS) and which entry allows it.', 'Permissions › Temporary access: revoke any of their grants that are still active.'] }],
        ['Data they leave behind', ['File types › By owner › Read owners: see how many GB and files they own.', 'Hand it to the department head to decide: keep, move or archive.', 'Change the owner to the receiving group / person before deleting the account – avoid orphaned SIDs (related guide).']],
        ['Revoke safely', 'Permissions › Back up & repair: back up permissions first (restorable with icacls), then remove the direct entries. At the next audit, the Changes view confirms the rights are gone – keep the Excel report as evidence for the offboarding process.'],
      ],
      faq: [['Is removing them from AD groups enough?', 'Yes, if every right is granted through groups. Entries granted directly to the user name stay on the ACL until removed and become S-1-5-21-… once the account is deleted.'], ['Does it work on a NAS?', 'The permission matrix and Access check work with POSIX / NFSv4 / Synology ACLs using the NAS accounts.']],
      cta: 'Permission matrix (AD), Exceptions & risks, By owner, Back up & repair.',
    },
  },
  {
    id: 'share-perm', topic: 'bao-mat', icon: 'shield-check', web: false, date: '2026-12-26', rel: ['access-denied', 'perm-audit', 'open-files'],
    vi: {
      slug: 'quyen-chia-se-everyone-full-control-co-an-toan', name: 'Quyền chia sẻ Everyone – Full Control',
      title: 'Quyền chia sẻ Everyone – Full Control có an toàn không? Quyền chia sẻ và quyền NTFS',
      desc: 'Thư mục chia sẻ để Everyone – Full Control: lỗ hổng hay cách làm chuẩn? Quyền hiệu lực = phần chặt hơn giữa quyền chia sẻ và NTFS – cách rà mọi chia sẻ trên máy chủ.',
      lead: 'Nhiều máy chủ file có chia sẻ đặt Everyone – Full Control, và câu hỏi kiểm toán hay gặp là "vậy ai cũng sửa được à?". Câu trả lời phụ thuộc quyền NTFS bên dưới: truy cập qua mạng luôn bị giới hạn bởi phần chặt hơn của hai lớp quyền.',
      s: [
        ['Hai lớp quyền', ['Quyền chia sẻ (share): áp khi vào qua \\\\máy\\chia-sẻ – chỉ có Đọc, Thay đổi, Toàn quyền.', 'Quyền NTFS: áp cho mọi kiểu truy cập, chi tiết tới từng thư mục con.', 'Quyền hiệu lực qua mạng = phần chặt hơn của hai lớp.', 'Cách làm phổ biến: chia sẻ cho Authenticated Users (hoặc Everyone) quyền Thay đổi / Toàn quyền, còn kiểm soát thật bằng NTFS. An toàn chỉ khi NTFS được đặt chặt.']],
        ['Rà bằng tFolderAudit', { ol: ['Chạy bản máy tính bằng Quyền quản trị trên máy chủ, mở thẻ Thư mục chia sẻ › Chia sẻ & quyền hiệu lực.', 'Mỗi chia sẻ SMB hiện quyền chia sẻ và quyền hiệu lực (kết hợp NTFS ở gốc chia sẻ).', 'Phân quyền › Ma trận quyền ở gốc chia sẻ, chế độ Ngoại lệ & rủi ro: nhóm chung (Everyone, Authenticated Users, Domain Users) có quyền ghi là dấu hiệu cần xem.', 'Nghi một người vào được quá mức: Kiểm tra truy cập tính quyền hiệu lực cho đúng người đó qua đường chia sẻ.'] }],
        ['Khi nào là rủi ro thật', 'Chia sẻ Everyone – Full Control mà NTFS cũng cho Everyone / Users quyền Sửa: ai trong mạng cũng sửa, xoá được – và mã độc tống tiền trên một máy trạm mã hoá được cả chia sẻ. Thu hẹp NTFS về nhóm phòng ban, giữ Toàn quyền cho quản trị; đặt thêm Bẫy mã độc tống tiền ở chia sẻ quan trọng.'],
      ],
      faq: [['Có nên đổi quyền chia sẻ thành Đọc cho chắc?', 'Không cần nếu NTFS đã đúng – quyền chia sẻ chặt quá khiến người được NTFS cho Sửa vẫn bị từ chối qua mạng và khó dò lỗi. Hãy giữ một lớp làm "cổng" rộng, một lớp kiểm soát chi tiết.'], ['tFolderAudit có tự đổi quyền chia sẻ không?', 'Không. Thẻ Thư mục chia sẻ chỉ đọc; quyền NTFS chỉ sửa ở Sao lưu & sửa quyền, có sao lưu trước.']],
      cta: 'Thư mục chia sẻ › Chia sẻ & quyền hiệu lực, Ngoại lệ & rủi ro, Kiểm tra truy cập.',
    },
    en: {
      slug: 'share-permission-everyone-full-control-safe', name: 'Share permission Everyone – Full Control',
      title: 'Is the share permission Everyone – Full Control safe? Share vs NTFS permissions',
      desc: 'A share set to Everyone – Full Control: a security hole or standard practice? Effective access is the stricter of share and NTFS rights – review every share on a server.',
      lead: 'Many file servers have shares set to Everyone – Full Control, and a common audit question is "so anyone can change anything?". The answer depends on the NTFS permissions below: network access is always limited by the stricter of the two layers.',
      s: [
        ['Two permission layers', ['Share permissions: apply when connecting via \\\\server\\share – only Read, Change, Full control.', 'NTFS permissions: apply to every kind of access, down to each subfolder.', 'Effective network access = the stricter of the two.', 'Common practice: give Authenticated Users (or Everyone) Change / Full control on the share and do the real control with NTFS. Safe only when NTFS is strict.']],
        ['Review with tFolderAudit', { ol: ['Run the desktop app as administrator on the server and open Shared folders › Shares & effective access.', 'Each SMB share shows its share permissions and the effective access (combined with NTFS at the share root).', 'Permissions › Permission matrix at the share root, Exceptions & risks view: broad groups (Everyone, Authenticated Users, Domain Users) with write access need a look.', 'Suspect someone has too much access? Access check computes effective access for exactly that person via the share path.'] }],
        ['When it is a real risk', 'Share Everyone – Full Control and NTFS also giving Everyone / Users Modify: anyone on the network can change and delete – and ransomware on one workstation can encrypt the whole share. Narrow NTFS to department groups, keep Full control for admins, and add Ransomware canary files to important shares.'],
      ],
      faq: [['Should I set the share permission to Read to be safe?', 'Not if NTFS is right – an overly strict share permission blocks people NTFS allows to modify, and that is hard to troubleshoot. Keep one layer as a wide "gate" and one for fine control.'], ['Does tFolderAudit change share permissions?', 'No. The Shared folders tab is read-only; NTFS permissions are changed only in Back up & repair, with a backup first.']],
      cta: 'Shared folders › Shares & effective access, Exceptions & risks, Access check.',
    },
  },
  {
    id: 'long-path', topic: 'may-chu-file', icon: 'folder', web: false, date: '2026-12-26', rel: ['migrate', 'bulk-copy', 'sec-signs'],
    vi: {
      slug: 'duong-dan-qua-dai-260-ky-tu-loi-sao-luu', name: 'Đường dẫn quá dài (260 ký tự)',
      title: 'Đường dẫn quá dài (hơn 260 ký tự): vì sao sao lưu, sao chép lỗi và cách tìm, sửa',
      desc: '"The file name is too long", sao lưu bỏ sót file, không xoá được thư mục? Thủ phạm thường là đường dẫn vượt 260 ký tự. Cách tìm hết các đường dẫn quá dài và xử lý.',
      lead: 'Thư mục lồng nhiều cấp, tên file dài kiểu "Bao cao tong hop ket qua kinh doanh quy 3 – ban sua lan cuoi.xlsx", rồi chia sẻ được ánh xạ sâu thêm vài cấp – đến một ngày đường dẫn vượt 260 ký tự và nhiều phần mềm bắt đầu lỗi âm thầm.',
      s: [
        ['Vì sao là 260 ký tự?', ['Nhiều ứng dụng Windows cũ (và Explorer ở nhiều thao tác) vẫn giới hạn đường dẫn ở MAX_PATH = 260 ký tự.', 'Hệ thống file NTFS lưu được đường dẫn dài hơn nhiều, nên file vẫn tạo được – nhưng phần mềm sao lưu, chép, đồng bộ, mở file có thể bỏ qua hoặc báo lỗi.', 'Cùng một file: qua ổ ánh xạ Z:\\ thì ngắn, qua \\\\fs01\\Data\\… hay đường dẫn gốc trên máy chủ thì dài hơn.']],
        ['Tìm bằng tFolderAudit', { ol: ['Quét thư mục dữ liệu bằng bản máy tính (đường dẫn gốc trên máy chủ cho kết quả đầy đủ nhất).', 'Bảo mật › Dấu hiệu bất thường: mục Đường dẫn quá dài liệt kê file / thư mục vượt giới hạn, cùng tên lỗi.', 'Xuất HTML / CSV, sắp theo thư mục để thấy nhánh nào gây ra nhiều nhất.', 'Gửi danh sách cho phòng ban liên quan – thường chỉ vài thư mục lồng quá sâu.'] }],
        ['Cách sửa', ['Rút gọn tên thư mục cấp trên (sửa một tên ngắn đi 30 ký tự là cả nhánh ngắn theo).', 'Đưa nhánh lồng sâu lên cấp cao hơn, hoặc tạo chia sẻ trỏ thẳng vào thư mục sâu.', 'Bật hỗ trợ đường dẫn dài của Windows (LongPathsEnabled) giúp ứng dụng hỗ trợ sẵn, không sửa được ứng dụng cũ.', 'Chép, chuyển dữ liệu bằng công cụ hỗ trợ đường dẫn dài – Sao chép & di chuyển của tFolderAudit dùng robocopy khi có.']],
      ],
      faq: [['Đường dẫn dài có nguy hiểm về bảo mật không?', 'Không trực tiếp, nhưng file bị phần mềm sao lưu bỏ qua nghĩa là không có bản sao lưu – rủi ro mất dữ liệu thật. Vì thế app xếp nó vào nhóm dấu hiệu cần rà.'], ['Nên kiểm tra trước khi chuyển máy chủ không?', 'Nên: đường dẫn đích thường khác đường dẫn nguồn, có thể dài hơn. Xem bài Chuyển dữ liệu sang máy chủ file mới.']],
      cta: 'Bảo mật › Dấu hiệu bất thường › Đường dẫn quá dài.',
    },
    en: {
      slug: 'path-too-long-260-characters-backup-errors', name: 'Path too long (260 characters)',
      title: 'Path too long (over 260 characters): why backups and copies fail, and how to find and fix it',
      desc: '"The file name is too long", backups skipping files, folders that will not delete? Often the path exceeds the 260-character limit. Find every long path and fix it.',
      lead: 'Deeply nested folders, long file names like "Consolidated business results report Q3 – final final version.xlsx", and a share mapped a few levels deeper – one day a path exceeds 260 characters and many tools start failing silently.',
      s: [
        ['Why 260 characters?', ['Many older Windows applications (and Explorer in many operations) still limit paths to MAX_PATH = 260 characters.', 'NTFS can store much longer paths, so the file can be created – but backup, copy, sync and open tools may skip it or fail.', 'The same file is short via a mapped Z:\\ drive and longer via \\\\fs01\\Data\\… or the local path on the server.']],
        ['Find them with tFolderAudit', { ol: ['Scan the data folder with the desktop app (the local path on the server gives the most complete result).', 'Security › Suspicious signs: the Path too long item lists files / folders over the limit, along with invalid names.', 'Export HTML / CSV and sort by folder to see which branch causes most of them.', 'Send the list to the departments involved – usually just a few over-nested folders.'] }],
        ['How to fix', ['Shorten upper-level folder names (cutting 30 characters from one name shortens the whole branch).', 'Move deeply nested branches up a level, or create a share pointing straight at a deep folder.', 'Enabling Windows long path support (LongPathsEnabled) helps apps that support it, but does not fix old apps.', 'Copy and move data with long-path-aware tools – tFolderAudit Copy & move uses robocopy when available.']],
      ],
      faq: [['Are long paths a security issue?', 'Not directly, but a file skipped by backup means no backup copy – a real data loss risk. That is why the app lists it among signs to review.'], ['Should I check before a server migration?', 'Yes: the destination path often differs from the source and may be longer. See Migrate to a new file server.']],
      cta: 'Security › Suspicious signs › Path too long.',
    },
  },
];

const BY_ID = new Map(ARTICLES.map((a) => [a.id, a]));
export const articleById = (id) => BY_ID.get(id) || null;
export const articleBySlug = (lang, slug) => ARTICLES.find((a) => a[lang === 'en' ? 'en' : 'vi'].slug === slug) || null;
/** đường dẫn trang bài viết / trang Bài viết theo ngôn ngữ */
export const artPath = (lang, a) => (lang === 'en' ? '/en/blog' : '/blog') + (a ? '/' + a[lang === 'en' ? 'en' : 'vi'].slug : '');
/** trang chuyên mục: /blog/cat/<slug vi> · /en/blog/cat/<slug en> */
export const topicPath = (lang, tp) => (lang === 'en' ? '/en/blog/cat/' : '/blog/cat/') + tp.slug[lang === 'en' ? 'en' : 'vi'];
export const topicById = (id) => TOPICS.find((x) => x.id === id) || null;
export const topicBySlug = (lang, slug) => TOPICS.find((x) => x.slug[lang === 'en' ? 'en' : 'vi'] === slug) || null;

const escH = (x) => String(x).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);

/** khối "Bài viết hướng dẫn" ở trang chính: mỗi chủ đề một cột, liệt kê tên bài */
export function homeGuidesHtml(lang) {
  const L = lang === 'en' ? 'en' : 'vi', u = ART_UI[L];
  const col = (tp) => `<div class="gtopic"><h3>${ic(tp.icon)}<a href="${topicPath(L, tp)}">${escH(tp[L][0])}</a></h3><ul>${ARTICLES.filter((a) => a.topic === tp.id)
    .map((a) => `<li><a href="${artPath(L, a)}">${escH(a[L].name)}</a></li>`).join('')}</ul></div>`;
  return `<section class="guides" id="blog"><h2>${ic('book-open')}${escH(u.homeH)}</h2><div class="gcols">${TOPICS.map(col).join('')}</div>
<p><a class="btn sm" href="${artPath(L)}">${ic('arrow-right')}<span>${escH(u.homeAll)}</span></a></p></section>`;
}
