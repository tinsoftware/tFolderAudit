{ sinh tự động bởi scripts/gen_cliguide.py từ docs/huong-dan-dong-lenh.md – không sửa tay }
const
  CLI_GUIDE_HTML_VI: string =
    '<!DOCTYPE html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Hướng dẫn sử dụng dòng lệnh – tFolderAudit</title><st' +
    'yle>' + #10 +
    ':root{--navy:#0F172A;--ink:#1E293B;--muted:#64748B;--line:#E2E8F0;--soft:#F8FAFC;--blue:#2563EB;--gold:#D99A00}' + #10 +
    '*{box-sizing:border-box}' + #10 +
    'body{margin:0;font-family:''Exo 2'',''Segoe UI'',Arial,sans-serif;color:var(--ink);background:#fff;line-height:1.55;font-size:15px}' + #10 +
    'header{background:var(--navy);color:#fff;padding:18px 28px}' + #10 +
    'header b{font-family:''Chakra Petch'',''Segoe UI'',sans-serif;font-size:22px}' + #10 +
    'header b span{color:var(--gold)} header b em{font-style:normal;color:#60A5FA}' + #10 +
    'header div{color:#94A3B8;font-size:13px}' + #10 +
    'nav{position:sticky;top:0;background:var(--soft);border-bottom:1px solid var(--line);padding:8px 28px;font-size:13px}' + #10 +
    'nav a{color:var(--blue);text-decoration:none;margin-right:10px;white-space:nowrap;display:inline-block;line-height:1.9}' + #10 +
    'main{max-width:1100px;margin:0 auto;padding:8px 28px 40px}' + #10 +
    'h1{font-family:''Chakra Petch'',''Segoe UI'',sans-serif;font-size:26px;margin:22px 0 6px}' + #10 +
    'h2{scroll-margin-top:96px;font-family:''Chakra Petch'',''Segoe UI'',sans-serif;font-size:20px;margin:30px 0 8px;padding-top:6px;border-top:2px solid var(--line)}' + #10 +
    'h3{font-size:16px;margin:20px 0 6px}' + #10 +
    'code{font-family:Consolas,''Cascadia Mono'',monospace;font-size:13px;background:#F1F5F9;padding:1px 4px;border-radius:3px}' + #10 +
    'code.s{white-space:nowrap}' + #10 +
    'pre{background:var(--navy);color:#E2E8F0;padding:12px 14px;border-radius:6px;overflow:auto;font-size:13px;line-height:1.45}' + #10 +
    'pre code{background:none;padding:0;color:inherit;white-space:pre}' + #10 +
    'table{border-collapse:collapse;width:100%;margin:8px 0 14px;font-size:14px}' + #10 +
    'th,td{border:1px solid var(--line);padding:6px 8px;text-align:left;vertical-align:top}' + #10 +
    'th{background:var(--soft)}' + #10 +
    'ul{padding-left:22px} li{margin:3px 0}' + #10 +
    'footer{color:var(--muted);font-size:12px;text-align:center;padding:20px}' + #10 +
    '</style></head><body><header><b><span>t</span><em>FolderAudit</em></b><div>Hướng dẫn dòng lệnh · tinsoftware.net</div></header><nav><a href="#m1">1. Bắt đầu</a> <a href="#m2">2. Quét du' +
    'ng lượng &amp; xuất báo cáo</a> <a href="#m3">3. Tìm file theo điều kiện</a> <a href="#m4">4. File trùng lặp</a> <a href="#m5">5. Bảo mật &amp; tuân thủ (chỉ đọc)</a> <a hr' +
    'ef="#m6">6. Ma trận phân quyền (chỉ đọc)</a> <a href="#m7">7. Quét nhiều nguồn (PRO)</a> <a href="#m8">8. Email &amp; cảnh báo theo ngưỡng (PRO)</a> <a href="#m9">9. Nguồn quét' +
    ' từ xa – FTP / SFTP / OneDrive / SharePoint (BẢN THỬ NGHIỆM)</a> <a href="#m10">10. Công cụ thay đổi dữ liệu – luôn chạy thử trước</a> <a href="#m11">11. Chạy theo lị' +
    'ch</a> <a href="#m12">12. Kích hoạt Pro</a> <a href="#m13">13. Cập nhật</a> <a href="#m14">14. Docker</a> <a href="#m15">15. Biến môi trường</a> <a href="#m16">16. Công thức hay dùng<' +
    '/a></nav><main><h1>Hướng dẫn sử dụng dòng lệnh – tFolderAudit</h1>' + #10 +
    '<p>Bản dòng lệnh làm được gần hết việc của giao diện: quét dung lượng, xuất báo cáo, kiểm tra phân quyền, bảo mật, file trùng lặp, gửi email, và các công c' +
    'ụ thư mục. Dùng để <b>chạy theo lịch</b> (Task Scheduler, cron), chạy trên <b>máy chủ / NAS không có màn hình</b>, hoặc gọi từ <b>script</b> (PowerShell, batch, bash).</p>' + #10 +
    '<p>Xem nhanh mọi tham số: <code class="s">tFolderAudit-cli.exe --help</code>. Tài liệu này giải thích theo từng việc, kèm ví dụ.</p>' + #10 +
    '<h2 id="m1">1. Bắt đầu</h2>' + #10 +
    '<h3>Chạy file nào</h3>' + #10 +
    '<table><tr><th>Máy</th><th>Lệnh</th><th>Ghi chú</th></tr><tr><td>Windows</td><td><code class="s">tFolderAudit-cli.exe</code></td><td>nằm cạnh <code class="s">tFolderAudit.exe</code> trong gói' +
    ' portable – <b>nên dùng trong script</b>: chờ chạy xong và trả mã thoát</td></tr><tr><td>Windows</td><td><code class="s">tFolderAudit.exe --scan …</code></td><td>cũng chạy được, ' +
    'nhưng là chương trình giao diện nên script không chờ / không đọc được mã thoát</td></tr><tr><td>Linux / NAS (gói SPK)</td><td><code class="s">tfolderaudit</code></td><td></td></t' +
    'r><tr><td>Docker</td><td><code class="s">docker run --rm … tfolderaudit &lt;tham số&gt;</code></td><td>xem mục 14</td></tr></table>' + #10 +
    '<p>Trên Windows nên <b>chạy với quyền quản trị</b> (<i>Run as administrator</i>) khi quét ổ / chia sẻ của cả công ty: app bật quyền sao lưu (<i>Backup privilege</i>) để ' +
    'đọc được cả thư mục bị chặn quyền – vẫn <b>chỉ đọc</b>, không đổi quyền.</p>' + #10 +
    '<h3>Quy tắc chung</h3>' + #10 +
    '<ul><li>Đường dẫn có khoảng trắng phải đặt trong <b>ngoặc kép</b>: <code class="s">--scan &quot;D:\Du an&quot;</code>.</li><li>Chia sẻ mạng ghi dạng UNC: <code class="s">&quot' +
    ';\\fs01\Data&quot;</code> (không cần ánh xạ ổ đĩa).</li><li><b>Mẫu tên file</b> trong <code class="s">--html</code>, <code class="s">--pdf</code>, <code class="s">--csv</code>…: <code c' +
    'lass="s">{name}</code> tên thư mục quét · <code class="s">{date}</code> ngày (yyyy-mm-dd) · <code class="s">{time}</code> giờ · <code class="s">{host}</code> tên máy. VD <code class="s">-' +
    '-pdf &quot;D:\BaoCao\{name}_{date}.pdf&quot;</code> → <code class="s">Data_2026-12-08.pdf</code>. Thư mục đích chưa có thì tự tạo.</li><li><b>Ngôn ngữ</b> báo cáo &amp; thông báo:' +
    ' <code class="s">--lang vi</code> · <code class="s">--lang en</code> (hoặc biến môi trường <code class="s">TFA_LANG</code>).</li><li><b>Hồ sơ báo cáo</b> tạo trong giao diện (nút <i' +
    '>Hồ sơ báo cáo</i>) dùng được ở dòng lệnh: <code class="s">--profile &quot;&lt;tên&gt;&quot;</code>. Liệt kê: <code class="s">--list-profiles</code>. Tham số ghi trên dòng lện' +
    'h <b>ghi đè</b> hồ sơ.</li><li>Cấu hình (hồ sơ, bộ nguồn, email, kết nối…) dùng chung với giao diện: bản portable (thư mục exe ghi được, không nằm trong Program F' +
    'iles) lưu ngay cạnh exe; bản cài lưu ở <code class="s">%APPDATA%\tinsoftware\tFolderAudit</code> (Windows), <code class="s">~/.config/tFolderAudit</code> (Linux). Đổi bằng biến môi tr' +
    'ường <code class="s">TFA_CONFIG=&lt;thư mục&gt;</code>.</li></ul>' + #10 +
    '<h3>Mã thoát (dùng trong script)</h3>' + #10 +
    '<table><tr><th>Mã</th><th>Ý nghĩa</th></tr><tr><td>0</td><td>xong</td></tr><tr><td>1</td><td>có lỗi (không đọc được thư mục, gửi email lỗi, có file chép lỗi…)</td></tr><tr><' +
    'td>2</td><td>sai tham số / thiếu cấu hình / tính năng đang khoá</td></tr><tr><td>3</td><td>so sánh / kiểm tra danh mục: <b>có khác biệt</b></td></tr><tr><td>10</td><td><code class=' +
    '"s">--check-update</code>: có bản mới</td></tr></table>' + #10 +
    '<p>PowerShell: <code>&amp; .\tFolderAudit-cli.exe --scan … ; if ($LASTEXITCODE -ne 0) { … }</code> · batch: <code class="s">if errorlevel 1 …</code> · bash: <code class="s">$?</code>.</p>' + #10 +
    '<h2 id="m2">2. Quét dung lượng &amp; xuất báo cáo</h2>' + #10 +
    '<p>Lệnh cơ bản: <code class="s">--scan &lt;thư mục&gt;</code> + ít nhất một kiểu xuất (<code class="s">--html</code>, <code class="s">--pdf</code>, <code class="s">--csv</code>, <code' +
    ' class="s">--tree-txt</code>, <code class="s">--find</code>…).</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --pdf &quot;D:\BaoCao\{name}_{date}.pdf&quot;' + #10 +
    'tFolderAudit-cli.exe --scan D:\ --html D:\BaoCao\o-D.html --csv D:\BaoCao\o-D.csv' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --profile &quot;Tóm tắt cho lãnh đạo&quot; --pdf &quot;D:\BaoCao\{name}_{date}.pdf&quot;</code></pre>' + #10 +
    '<table><tr><th>Tham số</th><th>Tác dụng</th></tr><tr><td><code class="s">--html &lt;file&gt;</code> · <code class="s">--pdf &lt;file&gt;</code></td><td>báo cáo trình bày theo hồ sơ</td></' +
    'tr><tr><td><code class="s">--csv &lt;file&gt;</code></td><td>toàn bộ cây thư mục (mở bằng Excel); có nhóm dữ liệu thì thêm <code class="s">&lt;tên&gt;_units.csv</code></td></tr><tr' +
    '><td><code class="s">--tree-txt &lt;file&gt;</code></td><td>sơ đồ cây dạng chữ (như lệnh <code class="s">tree /A</code>); <code class="s">--tree-files</code> gồm cả file · <code class' +
    '="s">--tree-depth &lt;n&gt;</code> · <code class="s">--tree-size</code> · <code class="s">--tree-by-size</code> · <code class="s">--tree-unicode</code></td></tr><tr><td><code class="s">--threads &l' +
    't;n&gt;</code></td><td>số luồng quét (mặc định: ổ mạng 12, ổ trên máy 4)</td></tr><tr><td><code class="s">--exclude &quot;&lt;mẫu;…&gt;&quot;</code></td><td>bỏ qua thư mục, ' +
    'VD <code class="s">&quot;node_modules;.git;$RECYCLE.BIN&quot;</code> (NAS Synology: <code class="s">&quot;#recycle;@eaDir;#snapshot&quot;</code>)</td></tr><tr><td><code class="s">--compare last|&lt;fi' +
    'le .tfs&gt;|none</code></td><td>so với lần quét trước (mặc định <code class="s">last</code>)</td></tr><tr><td><code class="s">--no-history</code></td><td>không lưu lần quét này vào' +
    ' lịch sử</td></tr><tr><td><code class="s">--no-trend</code></td><td>bỏ mục <i>Xu hướng dung lượng &amp; dự báo đầy ổ</i></td></tr><tr><td><code class="s">--owners</code></td><td>' +
    'thêm mục <i>Dung lượng theo chủ sở hữu</i> (đọc chủ sở hữu từng file – chậm)</td></tr><tr><td><code class="s">--with-perm</code></td><td>thêm mục <i>Dung lượng &amp; p' +
    'hân quyền</i> (chỉ đọc) · <code class="s">--perm-depth &lt;n&gt;</code> · <code class="s">--perm-profile &lt;tên&gt;</code></td></tr><tr><td><code class="s">--manifest</code></td><td>xuất' +
    ' kèm danh mục SHA-256 (<code class="s">&lt;tên&gt;_sha256.csv</code> + <code class="s">&lt;tên&gt;.sha256</code>) – đọc nội dung từng file, chậm · PRO</td></tr></table>' + #10 +
    '<h3>Nhóm dữ liệu (phòng ban, dự án…)</h3>' + #10 +
    '<p><code class="s">--units</code> gom thư mục thành nhóm để báo cáo theo phòng ban. Đường dẫn tương đối so với thư mục quét, ngăn cách <code class="s">;</code>:</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --pdf D:\BaoCao\data.pdf ^' + #10 +
    '  --units &quot;Ke toan = Phòng Kế toán | Khối Văn phòng; Kinh doanh\* ; Du an\2026\*&quot;</code></pre>' + #10 +
    '<ul><li><code class="s">*</code> = mỗi thư mục con là một nhóm; <code class="s">= Tên hiển thị</code>; <code class="s">| Khối</code> = gộp nhóm thành khối.</li><li>Nhóm nằm tr' +
    'ong nhóm khác: mặc định <b>trừ</b> dung lượng nhóm con khỏi nhóm cha (mỗi byte tính một lần); <code class="s">--units-gross</code> = không trừ · <code class="s">--units-net<' +
    '/code> = trừ.</li><li><code class="s">--scope units</code> = báo cáo chỉ tính trên các nhóm dữ liệu · <code class="s">--scope all</code> = toàn bộ thư mục.</li></ul>' + #10 +
    '<h3>Tách báo cáo</h3>' + #10 +
    '<table><tr><th>Tham số</th><th>Tác dụng</th></tr><tr><td><code class="s">--split unit</code></td><td>mỗi nhóm dữ liệu một báo cáo (<code class="s">{unit}</code> trong tên file), kèm ' +
    'báo cáo tổng</td></tr><tr><td><code class="s">--split group</code></td><td>mỗi khối một báo cáo</td></tr><tr><td><code class="s">--split none</code></td><td>không tách</td></tr><tr><td><' +
    'code class="s">--no-summary</code></td><td>khi tách: bỏ báo cáo tổng</td></tr><tr><td><code class="s">--one-file</code></td><td>khi tách: gộp một file – tổng quan trước, từng nhó' +
    'm ở các trang sau (<code class="s">--separate-files</code> = nhiều file)</td></tr></table>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --profile &quot;Theo phòng ban&quot; --split unit --pdf &quot;D:\BaoCao\{unit}_{date}.pdf&quot;</code></pre>' + #10 +
    '<h3>Trình bày &amp; thông tin báo cáo</h3>' + #10 +
    '<ul><li>Phông, khổ giấy: <code class="s">--font &quot;Exo 2&quot;</code> (<code class="s">--font-body</code> / <code class="s">--font-head</code> riêng) · <code class="s">--font-size 10</code> ' +
    '· <code class="s">--paper A4|A3|A5|Letter</code> · <code class="s">--landscape</code> · <code class="s">--margin 15</code> · <code class="s">--color #2563EB</code>.</li><li>Ô chữ: <code class="' +
    's">--title</code>, <code class="s">--subtitle</code>, <code class="s">--doc-no &quot;BC-{year}-01/CNTT&quot;</code>, <code class="s">--report-date</code>, <code class="s">--date-style 0|1|2</code>, <c' +
    'ode class="s">--to</code>, <code class="s">--classif &quot;Nội bộ&quot;</code>, <code class="s">--org</code>, <code class="s">--author</code>, <code class="s">--footer</code>. Mẫu dùng được' +
    ': <code>{name} {date} {day} {month} {quarter} {year} {host}</code>.</li><li><code class="s">--hide-tech</code> ẩn thông tin kỹ thuật (máy, tài khoản, thời gian quét) · <code class="s">-' +
    '-clean</code> báo cáo sạch (không ghi tên / logo app).</li></ul>' + #10 +
    '<h2 id="m3">3. Tìm file theo điều kiện</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --find &quot;ext=pst,ost; size&gt;=1GB&quot; --find-csv D:\BaoCao\pst.csv' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --find &quot;age&gt;=365; path=Luu tru&quot; --find-csv D:\BaoCao\cu.csv</code></pre>' + #10 +
    '<p>Điều kiện ngăn cách <code class="s">;</code> (tất cả phải đúng): <code class="s">name=</code> <code class="s">notname=</code> (mặt nạ <code class="s">*</code> <code class="s">?</' +
    'code>) · <code class="s">ext=</code> (nhiều đuôi cách <code class="s">,</code>) · <code class="s">path=</code> · <code class="s">size&gt;=</code> <code class="s">size&lt;</code> (<code class="' +
    's">500KB</code>, <code class="s">1GB</code>) · <code class="s">age&gt;=</code> <code class="s">age&lt;=</code> (số ngày từ lần sửa cuối) · <code class="s">after=</code> <code class="s">be' +
    'fore=</code> (<code class="s">yyyy-mm-dd</code>) · <code class="s">attr=</code> <code class="s">noattr=</code> (<code class="s">R H S A C E O L</code>). Không có <code class="s">--find-csv</code> t' +
    'hì chỉ in tóm tắt.</p>' + #10 +
    '<h2 id="m4">4. File trùng lặp</h2>' + #10 +
    '<p>Chỉ <b>báo cáo</b> – dòng lệnh không xoá / dời file (xử lý trong giao diện, thẻ Tìm file › Trùng lặp).</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --dup-html D:\BaoCao\trung.html --dup-csv D:\BaoCao\trung.csv --dup-min 1MB</code></pre>' + #10 +
    '<p><code class="s">--dup-min &lt;cỡ&gt;</code> (mặc định 500KB) · <code>--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other</code> · <code>--dup-keep oldest|newes' +
    't|shortest|&lt;thư mục ưu tiên&gt;</code> (bản đề xuất giữ lại) · <code class="s">--no-dup-cache</code>.</p>' + #10 +
    '<h2 id="m5">5. Bảo mật &amp; tuân thủ (chỉ đọc)</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --sec-html D:\BaoCao\baomat.html --sec-csv D:\BaoCao\baomat.csv' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --sec-html D:\BaoCao\baomat.html --sec-deep' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --open-csv D:\BaoCao\dang-mo.csv</code></pre>' + #10 +
    '<p>Kiểm tra: dấu hiệu mã độc tống tiền, file mã hoá EFS, CLSID, file ẩn, đường dẫn quá dài, tên lỗi; ổ đĩa (BitLocker, Shadow Copy, hạn mức) và chia sẻ SMB. <co' +
    'de class="s">--sec-deep</code> đọc thêm luồng dữ liệu phụ (ADS), người dùng EFS, <code class="s">desktop.ini</code>, chủ sở hữu – chậm hơn. <code class="s">--no-volume</code' +
    '> bỏ phần ổ đĩa &amp; chia sẻ. <code class="s">--open-csv</code> liệt kê file đang mở (ai mở, đọc / ghi) – <b>không</b> đóng file.</p>' + #10 +
    '<h2 id="m6">6. Ma trận phân quyền (chỉ đọc)</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --perm &quot;\\fs01\Data&quot; --depth 3 --html D:\BaoCao\quyen.html --xlsx D:\BaoCao\quyen.xlsx' + #10 +
    'tFolderAudit-cli.exe --perm &quot;\\fs01\Data&quot; --perm-profile &quot;Kiểm tra quý&quot; --html &quot;D:\BaoCao\quyen_{date}.html&quot;</code></pre>' + #10 +
    '<table><tr><th>Tham số</th><th>Tác dụng</th></tr><tr><td><code class="s">--depth &lt;n&gt;</code></td><td>số level (thư mục gốc = 1, mặc định 3) · <code class="s">--depth-at &quot;Ke' +
    ' toan=4;Du an\2026=5&quot;</code> sâu riêng từng nhánh</td></tr><tr><td><code class="s">--skip-dirs</code> · <code class="s">--skip-users</code></td><td>loại thư mục (cả nhánh) / tài kh' +
    'oản khỏi phạm vi kiểm tra</td></tr><tr><td><code class="s">--hide-dirs</code> · <code class="s">--hide-users</code></td><td>ẩn khỏi bảng (vẫn kiểm tra) · <code class="s">--hide-col' +
    's name;dept;note</code></td></tr><tr><td><code class="s">--usermap &lt;file.csv&gt;</code></td><td><code class="s">tài khoản;họ tên;phòng ban</code> – thay tên hiển thị</td></tr><tr><td>' +
    '<code>--codes icacls|custom|&quot;R1=R/RX:Chỉ đọc;RW=M/F:Đọc ghi&quot;</code></td><td>mã quyền trên bảng</td></tr><tr><td><code class="s">--show-admins</code></td><td>hiện cả SYSTEM,' +
    ' Administrators, CREATOR OWNER…</td></tr><tr><td><code class="s">--no-ldap</code></td><td>không tra Active Directory</td></tr><tr><td><code class="s">--with-size</code></td><td>ghi dung lượng d' +
    'ưới tên từng thư mục</td></tr><tr><td><code class="s">--user-sort account|name</code> · <code class="s">--folder-sort az|za</code></td><td>sắp xếp</td></tr><tr><td><code>--omit legend;in' +
    'cludes;groups;changes;risks;details;data</code></td><td>bỏ phần trong báo cáo</td></tr><tr><td><code class="s">--compare last|&lt;file .tps&gt;|none</code> · <code class="s">--no-history</code>' +
    '</td><td>so với lần kiểm tra trước</td></tr></table>' + #10 +
    '<h2 id="m7">7. Quét nhiều nguồn (PRO)</h2>' + #10 +
    '<p>Gộp nhiều ổ / thư mục / chia sẻ thành <b>một cây</b> – mỗi nguồn một nhánh. Mặc định xuất báo cáo tổng + mỗi nguồn một báo cáo.</p>' + #10 +
    '<pre><code>rem bộ nguồn đã lưu trong giao diện (nút Nguồn quét ▾ › Bộ nguồn quét…)' + #10 +
    'tFolderAudit-cli.exe --sources &quot;Máy chủ file&quot; --pdf &quot;D:\BaoCao\{unit}_{date}.pdf&quot;' + #10 +
    '' + #10 +
    'rem hoặc ghi thẳng, ngăn cách |' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data|\\fs02\Projects|E:\Archive&quot; --set-name &quot;Máy chủ file&quot; --html D:\BaoCao\tong.html</code></pre>' + #10 +
    '<p><code class="s">--split none</code> = chỉ báo cáo tổng. Nguồn không mở được thì vẫn quét các nguồn còn lại và ghi cảnh báo. Xu hướng &amp; so sánh lần quét theo ' +
    'tên bộ (<code class="s">--set-name</code>).</p>' + #10 +
    '<h2 id="m8">8. Email &amp; cảnh báo theo ngưỡng (PRO)</h2>' + #10 +
    '<p>Cấu hình máy chủ SMTP, người nhận và ngưỡng một lần ở giao diện: <b>Cài đặt › Email &amp; cảnh báo</b> (bản máy chủ: trang Cài đặt).</p>' + #10 +
    '<pre><code>rem thử cấu hình email' + #10 +
    'tFolderAudit-cli.exe --mail-test --mail-to it@congty.vn' + #10 +
    '' + #10 +
    'rem quét, luôn gửi báo cáo (đính kèm PDF)' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --pdf &quot;D:\BaoCao\{name}_{date}.pdf&quot; --mail always' + #10 +
    '' + #10 +
    'rem chỉ gửi khi có cảnh báo (ổ sắp đầy, tăng đột biến, vượt hạn mức, mã độc tống tiền)' + #10 +
    'tFolderAudit-cli.exe --sources &quot;Máy chủ file&quot; --pdf &quot;D:\BaoCao\{unit}_{date}.pdf&quot; --mail alert --mail-to &quot;it@congty.vn;sep@congty.vn&quot;' + #10 +
    '' + #10 +
    'rem chỉ kiểm tra ngưỡng, in ra màn hình' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --alerts</code></pre>' + #10 +
    '<p><code class="s">--mail always|alert|never</code> · <code class="s">--mail-to &quot;&lt;địa chỉ;…&gt;&quot;</code> thay người nhận đã lưu. Thư có cảnh báo ở đầu, báo cáo ' +
    'đính kèm (quá giới hạn dung lượng thì chỉ ghi đường dẫn). Dấu hiệu mã độc tống tiền được đánh dấu <b>KHẨN</b> ở tiêu đề. Biến môi trường ghi đè ' +
    'cấu hình (tiện cho Docker): <code class="s">TFA_SMTP_HOST</code>, <code class="s">TFA_SMTP_PORT</code>, <code class="s">TFA_SMTP_SECURITY</code> (0 không mã hoá · 1 STARTTLS · 2 SSL), <code ' +
    'class="s">TFA_SMTP_USER</code>, <code class="s">TFA_SMTP_PASSWORD</code>, <code class="s">TFA_SMTP_FROM</code>, <code class="s">TFA_SMTP_TO</code>.</p>' + #10 +
    '<h2 id="m9">9. Nguồn quét từ xa – FTP / SFTP / OneDrive / SharePoint (BẢN THỬ NGHIỆM)</h2>' + #10 +
    '<p>Đang <b>khoá</b> mặc định. Bật cho một lần chạy bằng <code class="s">--experimental</code>, hoặc bật hẳn ở <b>Cài đặt › Tính năng thử nghiệm</b> (hay biến mô' +
    'i trường <code class="s">TFA_EXPERIMENTAL=1</code>). Chỉ đọc danh sách thư mục &amp; file (tên, dung lượng, ngày sửa) – không tải nội dung file, không sửa gì trên máy c' +
    'hủ. OneDrive / SharePoint là PRO.</p>' + #10 +
    '<pre><code>rem tạo kết nối (mật khẩu qua biến môi trường để không lộ trên dòng lệnh)' + #10 +
    'set TFA_REMOTE_PASSWORD=mat-khau' + #10 +
    'tFolderAudit-cli.exe --remote-save NAS01 --kind ftps --host nas01.congty.local --user baocao --root /data --insecure' + #10 +
    'set TFA_REMOTE_PASSWORD=' + #10 +
    '' + #10 +
    'tFolderAudit-cli.exe --remote-list' + #10 +
    'tFolderAudit-cli.exe --experimental --remote-test NAS01' + #10 +
    'tFolderAudit-cli.exe --experimental --scan &quot;ftp://NAS01/Ke toan&quot; --html D:\BaoCao\nas01.html' + #10 +
    'tFolderAudit-cli.exe --experimental --scan &quot;sftp://baocao@10.0.0.5/srv/data&quot; --csv D:\BaoCao\srv.csv</code></pre>' + #10 +
    '<ul><li>Đường dẫn: <code>&lt;loại&gt;://&lt;tên kết nối hoặc máy&gt;/&lt;thư mục&gt;</code> – loại: <code class="s">ftp</code>, <code class="s">ftps</code>, <code class="s">sftp' +
    '</code>, <code class="s">onedrive</code>, <code class="s">sharepoint</code>. Ghi thẳng máy chủ (không tạo kết nối) thì không có mật khẩu: FTP ẩn danh, SFTP dùng khoá SSH của m' +
    'áy.</li><li><code class="s">--remote-save &lt;tên&gt; --kind …</code> tạo / sửa: <code class="s">--host</code>, <code class="s">--port</code>, <code class="s">--user</code>, <code class="s">--' +
    'password</code> (nên dùng <code class="s">TFA_REMOTE_PASSWORD</code>), <code class="s">--root</code>, <code class="s">--insecure</code> (FTPS chứng chỉ tự ký), <code class="s">--hostkey &lt;S' +
    'HA256&gt;</code> (SFTP), <code class="s">--site</code>, <code class="s">--library</code>, <code class="s">--tenant</code>, <code class="s">--client-id</code> (OneDrive / SharePoint). Xoá: <code class' +
    '="s">--remote-delete &lt;tên&gt;</code>.</li><li>OneDrive / SharePoint đăng nhập bằng <b>mã thiết bị</b> trong giao diện (nút <i>Đăng nhập Microsoft…</i> ở hộp thoại kết n' +
    'ối); cần Client ID ứng dụng đăng ký trong Microsoft Entra ID (ứng dụng dùng chung của tinsoftware sẽ có sau).</li><li>Windows: <code class="s">curl.exe</code> đi kèm Windows kh' +
    'ông có SFTP – SFTP hiện chỉ chạy trên Linux / NAS.</li><li>Dùng được trong bộ nguồn quét: <code>--scan &quot;\\fs01\Data|ftp://NAS01/data&quot; --set-name &quot;Tất cả&quot; -' +
    '-experimental</code>.</li></ul>' + #10 +
    '<h2 id="m10">10. Công cụ thay đổi dữ liệu – luôn chạy thử trước</h2>' + #10 +
    '<p>Các lệnh dưới đây <b>có thay đổi dữ liệu</b>. Luôn chạy với <code class="s">--dry-run</code> (chỉ lập kế hoạch, kèm <code class="s">--plan-csv &lt;file&gt;</code> đ' +
    'ể xem danh sách) trước khi chạy thật. Mọi lần chạy thật ghi <b>nhật ký CSV</b> và hoàn tác được.</p>' + #10 +
    '<h3>Tạo thư mục hàng loạt</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --mkdirs &quot;Phòng ban&quot; --root &quot;\\fs01\Data&quot; --data D:\ds-phong-ban.csv --dry-run' + #10 +
    'tFolderAudit-cli.exe --mkdirs &quot;Phòng ban&quot; --root &quot;\\fs01\Data&quot; --data D:\ds-phong-ban.csv</code></pre>' + #10 +
    '<p>Chỉ tạo thư mục mới – không xoá, đổi tên hay động tới file / phân quyền. <code class="s">--no-accent</code> bỏ dấu · <code class="s">--no-header</code>.</p>' + #10 +
    '<h3>Sao chép &amp; di chuyển hàng loạt</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --copy &quot;D:\Data&quot; --dest &quot;\\nas01\Backup\Data&quot; --conflict newer --dry-run --plan-csv D:\kehoach.csv' + #10 +
    'tFolderAudit-cli.exe --copy &quot;D:\Data&quot; --dest &quot;\\nas01\Backup\Data&quot; --conflict newer --acl --verify' + #10 +
    'tFolderAudit-cli.exe --copy &quot;D:\Scan&quot; --dest &quot;\\fs01\Data\Scan&quot; --move --filter &quot;ext=pdf; age&gt;=1&quot;' + #10 +
    'tFolderAudit-cli.exe --copy-job &quot;Sao lưu tối&quot;' + #10 +
    'tFolderAudit-cli.exe --undo-copy &quot;&lt;nhật ký .csv in ra ở dòng Log:&gt;&quot;</code></pre>' + #10 +
    '<p><code class="s">--move</code> di chuyển · <code class="s">--mirror</code> đồng bộ một chiều (PRO – file thừa ở đích chỉ dời đi khi thêm <code class="s">--confirm-extras</c' +
    'ode>; <code class="s">--extras quarantine|recycle|keep</code>) · <code class="s">--conflict skip|newer|diff|always|rename</code> · <code class="s">--filter &quot;&lt;điều kiện như --find&gt;&q' +
    'uot;</code> · <code class="s">--exclude</code> · <code class="s">--acl</code> giữ quyền NTFS · <code class="s">--verify</code> xác minh SHA-256 (PRO) · <code class="s">--no-backup</code> · <' +
    'code class="s">--subdir</code> · <code class="s">--engine auto|builtin|robocopy</code>.</p>' + #10 +
    '<h3>Sắp xếp file theo quy tắc</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --organize-folder &quot;%USERPROFILE%\Downloads&quot; --preset bytype --dry-run' + #10 +
    'tFolderAudit-cli.exe --organize-folder &quot;%USERPROFILE%\Downloads&quot; --preset bytype' + #10 +
    'tFolderAudit-cli.exe --organize &quot;Dọn thư mục Scan&quot; --plan-csv D:\kehoach.csv --dry-run' + #10 +
    'tFolderAudit-cli.exe --undo-organize &quot;&lt;nhật ký .csv in ra ở dòng Log:&gt;&quot;</code></pre>' + #10 +
    '<p>Mẫu dựng sẵn: <code class="s">bytype</code> (xếp theo loại) · <code class="s">photos</code> (ảnh &amp; video theo năm/tháng) · <code class="s">archive</code> (file cũ → Lưu tr' +
    'ữ) · <code class="s">cleanup</code> (file tạm cũ → Thùng rác); <code class="s">--recurse</code> gồm thư mục con. <code class="s">--organize-watch &lt;bộ quy tắc&gt;</code> theo dõi' +
    ' thư mục, tự sắp xếp khi có file mới (PRO, chạy tới khi bấm Ctrl+C).</p>' + #10 +
    '<h3>So sánh thư mục (chỉ đọc)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\Backup\Data&quot; --cmp-html D:\BaoCao\so-sanh.html' + #10 +
    'tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\Backup\Data&quot; --content --cmp-csv D:\BaoCao\khac.csv' + #10 +
    'tFolderAudit-cli.exe --verify &quot;E:\Archive\danhmuc_sha256.csv&quot;</code></pre>' + #10 +
    '<p><code class="s">--content</code> so nội dung (PRO) · <code class="s">--acl</code> so quyền NTFS (PRO) · <code class="s">--list-same</code> · <code class="s">--against &lt;danh mục .csv/.sh' +
    'a256&gt;</code> = kiểm tra theo danh mục · <code>--verify &lt;danh mục&gt; [--root &lt;thư mục&gt;] [--quick]</code> (PRO). Mã thoát <b>3</b> = có khác biệt.</p>' + #10 +
    '<h2 id="m11">11. Chạy theo lịch</h2>' + #10 +
    '<h3>Windows – Task Scheduler</h3>' + #10 +
    '<p>Cách dễ nhất: trong giao diện <b>Xuất báo cáo › Lịch quét &amp; gửi báo cáo qua email…</b> (tự tạo lịch, có ô xem trước lệnh). Tự tạo bằng <code class="s">s' +
    'chtasks</code> (chạy cửa sổ lệnh với quyền quản trị):</p>' + #10 +
    '<pre><code>schtasks /Create /TN &quot;tFolderAudit\Quét Data&quot; /SC WEEKLY /D MON /ST 07:00 /RL HIGHEST /F ^' + #10 +
    '  /TR &quot;\&quot;C:\Tools\tFolderAudit\tFolderAudit-cli.exe\&quot; --scan \&quot;\\fs01\Data\&quot; --pdf \&quot;D:\BaoCao\{name}_{date}.pdf\&quot; --mail alert&quot;</code></pre>' + #10 +
    '<p>Tài khoản chạy lịch phải đọc được chia sẻ mạng (thường dùng tài khoản dịch vụ, chọn <i>Run whether user is logged on or not</i>).</p>' + #10 +
    '<h3>Linux / NAS – cron</h3>' + #10 +
    '<pre><code># 7:00 thứ Hai hằng tuần' + #10 +
    '0 7 * * 1 /usr/local/bin/tfolderaudit --scan /volume1/data --pdf &quot;/volume1/baocao/{name}_{date}.pdf&quot; --mail alert</code></pre>' + #10 +
    '<h3>Bản máy chủ có giao diện web (NAS / Docker / Windows Server)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --serve --port 8080 --data &quot;D:\Shares&quot; --reports &quot;E:\BaoCao&quot;</code></pre>' + #10 +
    '<p>Đặt lịch, chọn thư mục, email trên trình duyệt. Biến môi trường: <code class="s">TFA_PORT</code>, <code class="s">TFA_DATA</code> (nhiều vùng cách <code class="s">;</code>),' +
    ' <code class="s">TFA_REPORTS</code>, <code class="s">TFA_CONFIG</code>, <code class="s">TFA_PASSWORD</code> (mật khẩu quản trị ban đầu). Chi tiết: <code class="s">docs/gd6-nas.md</code>.<' +
    '/p>' + #10 +
    '<h2 id="m12">12. Kích hoạt Pro</h2>' + #10 +
    '<p>Các tính năng <b>PRO</b> (email &amp; cảnh báo, quét nhiều nguồn, danh mục SHA-256, OneDrive / SharePoint, lập lịch / đồng bộ / xác minh khi sao chép, theo dõi thư mục, ' +
    'so sánh theo nội dung / quyền) được <b>dùng thử 30 ngày</b> từ lần chạy đầu. Sau đó cần mã kích hoạt; phần miễn phí vẫn dùng bình thường. Khi tính năng PRO ' +
    'đang khoá, lệnh trả mã thoát <b>2</b>.</p>' + #10 +
    '<pre><code>rem xem tình trạng + mã máy (mã thoát 0 = Pro đang mở, 2 = đang khoá)' + #10 +
    'tFolderAudit-cli.exe --license' + #10 +
    '' + #10 +
    'rem kích hoạt online bằng mã ngắn (cần Internet – máy chủ đếm số máy)' + #10 +
    'tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR' + #10 +
    '' + #10 +
    'rem kích hoạt offline bằng mã dài / file .lic (máy không ra Internet)' + #10 +
    'tFolderAudit-cli.exe --activate &quot;D:	FolderAudit.lic&quot;' + #10 +
    '' + #10 +
    'rem gỡ mã khỏi máy này (mã online: trả lại 1 chỗ máy để dùng ở máy khác)' + #10 +
    'tFolderAudit-cli.exe --deactivate</code></pre>' + #10 +
    '<ul><li>Mã <b>vĩnh viễn</b>: dùng mãi; được cập nhật bản mới tới <i>hạn cập nhật</i> – bản phát hành sau hạn đó khoá PRO (bản cũ vẫn dùng).</li><li>Mã <b>th' +
    'eo năm</b>: hết hạn thì tính năng PRO khoá lại cho tới khi gia hạn.</li><li>Docker / NAS: đặt <code class="s">TFA_LICENSE</code> = mã dài hoặc đường dẫn file <code class="s' +
    '">.lic</code> (gắn file vào container), hoặc nhập ở giao diện web › Cài đặt › Kích hoạt Pro.</li><li>Kích hoạt online gửi lên máy chủ tinsoftware: mã ngắn, <b>mã má' +
    'y</b> (mã băm, không lộ thông tin phần cứng), tên máy, số phiên bản – không gửi gì về dữ liệu đã quét.</li></ul>' + #10 +
    '<h2 id="m13">13. Cập nhật</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --check-update' + #10 +
    'tFolderAudit-cli.exe --update</code></pre>' + #10 +
    '<p><code class="s">--check-update</code> trả mã thoát <b>10</b> khi có bản mới · <code class="s">--update</code> (Windows) tải, kiểm tra SHA-256 và thay file cạnh exe · <code class="' +
    's">--force</code> cài lại · <code class="s">--source 1|2|3</code> chỉ hỏi một nguồn.</p>' + #10 +
    '<h2 id="m14">14. Docker</h2>' + #10 +
    '<pre><code># một lần quét, báo cáo ghi vào ./reports' + #10 +
    'docker run --rm -v /srv/congty:/data:ro -v ./reports:/reports -v ./config:/config tfolderaudit \' + #10 +
    '  --scan /data --html /reports/data.html --csv /reports/data.csv' + #10 +
    '' + #10 +
    '# gửi email kèm báo cáo (cấu hình SMTP bằng biến môi trường)' + #10 +
    'docker run --rm -v /srv/congty:/data:ro -v ./reports:/reports \' + #10 +
    '  -e TFA_SMTP_HOST=smtp.office365.com -e TFA_SMTP_PORT=587 -e TFA_SMTP_SECURITY=1 \' + #10 +
    '  -e TFA_SMTP_USER=baocao@congty.vn -e TFA_SMTP_PASSWORD=... -e TFA_SMTP_TO=it@congty.vn \' + #10 +
    '  tfolderaudit --scan /data --pdf /reports/data.pdf --mail always</code></pre>' + #10 +
    '<p>Gắn thư mục dữ liệu ở chế độ chỉ đọc (<code class="s">:ro</code>) khi chỉ kiểm kê.</p>' + #10 +
    '<h2 id="m15">15. Biến môi trường</h2>' + #10 +
    '<table><tr><th>Biến</th><th>Tác dụng</th></tr><tr><td><code class="s">TFA_LANG</code></td><td><code class="s">vi</code> / <code class="s">en</code></td></tr><tr><td><code class="s">TFA_CONFIG</co' +
    'de></td><td>thư mục cấu hình cố định</td></tr><tr><td><code class="s">TFA_PORT</code>, <code class="s">TFA_DATA</code>, <code class="s">TFA_REPORTS</code>, <code class="s">TFA_PASSWORD</cod' +
    'e></td><td>bản máy chủ</td></tr><tr><td><code class="s">TFA_SMTP_HOST</code> … <code class="s">TFA_SMTP_TO</code></td><td>ghi đè cấu hình email (mục 8)</td></tr><tr><td><code class="s">T' +
    'FA_EXPERIMENTAL=1</code></td><td>bật tính năng thử nghiệm (nguồn quét từ xa)</td></tr><tr><td><code class="s">TFA_REMOTE_PASSWORD</code></td><td>mật khẩu cho <code class="s">--remote-' +
    'save</code></td></tr><tr><td><code class="s">TFA_LICENSE</code></td><td>mã kích hoạt Pro (mã dài hoặc đường dẫn file <code class="s">.lic</code>) – tiện cho Docker / NAS</td></tr></t' +
    'able>' + #10 +
    '<h2 id="m16">16. Công thức hay dùng</h2>' + #10 +
    '<table><tr><th>Việc</th><th>Lệnh</th></tr><tr><td>Báo cáo dung lượng hằng tuần cho lãnh đạo, gửi email</td><td><code>--scan &quot;\\fs01\Data&quot; --profile &quot;Tóm tắt cho l' +
    'ãnh đạo&quot; --pdf &quot;D:\BaoCao\{name}_{date}.pdf&quot; --mail always</code></td></tr><tr><td>Mỗi phòng ban một báo cáo</td><td><code>--scan &quot;\\fs01\Data&quot; --units &quot;*&quot' +
    '; --split unit --pdf &quot;D:\BaoCao\{unit}_{date}.pdf&quot;</code></td></tr><tr><td>Tìm file Outlook (.pst) lớn</td><td><code>--scan &quot;\\fs01\Users&quot; --find &quot;ext=pst; size&gt;=2GB&quo' +
    't; --find-csv D:\BaoCao\pst.csv</code></td></tr><tr><td>File không ai sửa hơn 3 năm</td><td><code>--scan &quot;\\fs01\Data&quot; --find &quot;age&gt;=1095&quot; --find-csv D:\BaoCao\cu.csv</code>' +
    '</td></tr><tr><td>Cảnh báo mã độc tống tiền mỗi giờ</td><td>lịch mỗi giờ: <code>--scan &quot;\\fs01\Data&quot; --alerts --mail alert --no-history</code></td></tr><tr><td>Kiểm tr' +
    'a quyền thư mục mỗi quý</td><td><code>--perm &quot;\\fs01\Data&quot; --perm-profile &quot;Kiểm tra quý&quot; --xlsx &quot;D:\BaoCao\quyen_{date}.xlsx&quot;</code></td></tr><tr><td>Kiểm tr' +
    'a bản sao lưu còn nguyên</td><td><code class="s">--verify &quot;E:\Backup\danhmuc_sha256.csv&quot;</code> (mã 3 = có khác biệt)</td></tr><tr><td>Sơ đồ thư mục dán vào tài liệu</t' +
    'd><td><code>--scan &quot;\\fs01\Data&quot; --tree-txt D:\cay.txt --tree-depth 3 --tree-unicode</code></td></tr></table></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;
