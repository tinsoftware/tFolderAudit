{ sinh tự động bởi scripts/gen_cliguide.py từ docs/huong-dan-dong-lenh.md + docs/cli-guide.md – không sửa tay }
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
    'figure{margin:10px 0 16px}figure img{max-width:100%;border:1px solid var(--line);border-radius:6px;box-shadow:0 2px 8px rgba(15,23,42,.08)}' + #10 +
    'figcaption{color:var(--muted);font-size:13px;margin-top:4px}' + #10 +
    'ol{padding-left:22px}' + #10 +
    '</style></head><body><header><b><span>t</span><em>FolderAudit</em></b><div>Hướng dẫn dòng lệnh · tinsoftware.net</div></header><nav><a href="#m1">1. Bắt đầu</a> <a href="#m2">2. Quét du' +
    'ng lượng &amp; xuất báo cáo</a> <a href="#m3">3. Tìm file theo điều kiện</a> <a href="#m4">4. File trùng lặp</a> <a href="#m5">5. Bảo mật &amp; tuân thủ (chỉ đọc)</a> <a hr' +
    'ef="#m6">6. Ma trận phân quyền (chỉ đọc)</a> <a href="#m7">7. Quét nhiều nguồn (PRO)</a> <a href="#m8">8. Email &amp; cảnh báo theo ngưỡng (PRO)</a> <a href="#m9">9. Nguồn quét' +
    ' từ xa – FTP / SFTP / OneDrive / SharePoint (BẢN THỬ NGHIỆM)</a> <a href="#m10">10. Công cụ thay đổi dữ liệu – luôn chạy thử trước</a> <a href="#m11">11. Chạy theo lị' +
    'ch</a> <a href="#m12">12. Kích hoạt Pro</a> <a href="#m13">13. Cập nhật</a> <a href="#m14">14. Trợ lý AI – máy chủ MCP (PRO)</a> <a href="#m15">15. Docker</a> <a href="#m16">16. Biến ' +
    'môi trường</a> <a href="#m17">17. Công thức hay dùng</a></nav><main><h1>Hướng dẫn sử dụng dòng lệnh – tFolderAudit</h1>' + #10 +
    '<p>Bản dòng lệnh làm được gần hết việc của giao diện: quét dung lượng, xuất báo cáo, kiểm tra phân quyền, bảo mật, file trùng lặp, gửi email, và các công c' +
    'ụ thư mục. Dùng để <b>chạy theo lịch</b> (Task Scheduler, cron), chạy trên <b>máy chủ / NAS không có màn hình</b>, hoặc gọi từ <b>script</b> (PowerShell, batch, bash).</p>' + #10 +
    '<p>Xem nhanh mọi tham số: <code class="s">tFolderAudit-cli.exe --help</code>. Tài liệu này giải thích theo từng việc, kèm ví dụ.</p>' + #10 +
    '<h2 id="m1">1. Bắt đầu</h2>' + #10 +
    '<h3>Chạy file nào</h3>' + #10 +
    '<table><tr><th>Máy</th><th>Lệnh</th><th>Ghi chú</th></tr><tr><td>Windows</td><td><code class="s">tFolderAudit-cli.exe</code></td><td>nằm cạnh <code class="s">tFolderAudit.exe</code> trong gói' +
    ' portable – <b>nên dùng trong script</b>: chờ chạy xong và trả mã thoát</td></tr><tr><td>Windows</td><td><code class="s">tFolderAudit.exe --scan …</code></td><td>cũng chạy được, ' +
    'nhưng là chương trình giao diện nên script không chờ / không đọc được mã thoát</td></tr><tr><td>Linux / NAS (gói SPK)</td><td><code class="s">tfolderaudit</code></td><td></td></t' +
    'r><tr><td>Docker</td><td><code class="s">docker run --rm … tfolderaudit &lt;tham số&gt;</code></td><td>xem mục 15</td></tr></table>' + #10 +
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
    'td>2</td><td>sai tham số / thiếu cấu hình / tính năng đang khoá</td></tr><tr><td>3</td><td>so sánh / kiểm tra danh mục: <b>có khác biệt</b> · chuỗi sao lưu (<code class="s">--d' +
    'up-mode series</code>): <b>có chuỗi cần chú ý</b> · <code class="s">--type-real</code>: <b>có file đổi đuôi / giả dạng / không khớp</b></td></tr><tr><td>10</td><td><code class="s"' +
    '>--check-update</code>: có bản mới</td></tr></table>' + #10 +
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
    '-clean</code> báo cáo sạch (không ghi tên / logo app – PRO).</li></ul>' + #10 +
    '<h2 id="m3">3. Tìm file theo điều kiện</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --find &quot;ext=pst,ost; size&gt;=1GB&quot; --find-csv D:\BaoCao\pst.csv' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --find &quot;age&gt;=365; path=Luu tru&quot; --find-csv D:\BaoCao\cu.csv</code></pre>' + #10 +
    '<p>Điều kiện ngăn cách <code class="s">;</code> (tất cả phải đúng): <code class="s">name=</code> <code class="s">notname=</code> (mặt nạ <code class="s">*</code> <code class="s">?</' +
    'code>) · <code class="s">ext=</code> (nhiều đuôi cách <code class="s">,</code>) · <code class="s">path=</code> · <code class="s">size&gt;=</code> <code class="s">size&lt;</code> (<code class="' +
    's">500KB</code>, <code class="s">1GB</code>) · <code class="s">age&gt;=</code> <code class="s">age&lt;=</code> (số ngày từ lần sửa cuối) · <code class="s">after=</code> <code class="s">be' +
    'fore=</code> (<code class="s">yyyy-mm-dd</code>) · <code class="s">attr=</code> <code class="s">noattr=</code> (<code class="s">R H S A C E O L</code>). Không có <code class="s">--find-csv</code> t' +
    'hì chỉ in tóm tắt.</p>' + #10 +
    '<h3>Theo loại – video, ảnh, nhạc… và nhận diện loại thật (PRO)</h3>' + #10 +
    '<pre><code>rem mọi video + ảnh (theo đuôi, miễn phí)' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --type video,image --type-csv D:\BaoCao\video-anh.csv' + #10 +
    'rem nhận diện loại thật: chỉ ghi file có vấn đề (đuôi sai, không đuôi, giả dạng, nội dung không khớp)' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --type-real --type-issues --type-csv D:\BaoCao\loai-that.csv</code></pre>' + #10 +
    '<p><code class="s">--type</code> = <code>video image audio doc sheet slide pdf ebook archive disk backup email db exe script code font design other</code> (nhiều nhóm cách <code class="s">,</code>' +
    '; bỏ trống = mọi nhóm) · <code class="s">--type-real</code> (PRO) đọc 64 KB đầu mỗi file · <code class="s">--type-issues</code> chỉ ghi file có vấn đề · có vấn đề → m' +
    'ã thoát <b>3</b>. Trong <code class="s">--find</code> dùng được <code class="s">type=video,image</code> (theo đuôi).</p>' + #10 +
    '<h2 id="m4">4. File trùng lặp</h2>' + #10 +
    '<p>Chỉ <b>báo cáo</b> – dòng lệnh không xoá / dời file (xử lý trong giao diện, thẻ Tìm file › Trùng lặp).</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --dup-html D:\BaoCao\trung.html --dup-csv D:\BaoCao\trung.csv --dup-min 1MB</code></pre>' + #10 +
    '<p><code class="s">--dup-min &lt;cỡ&gt;</code> (mặc định 500KB) · <code>--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other</code> · <code>--dup-keep oldest|newes' +
    't|shortest|&lt;thư mục ưu tiên&gt;</code> (bản đề xuất giữ lại) · <code class="s">--no-dup-cache</code>.</p>' + #10 +
    '<h3>Kiểu tìm – trùng tên, tên gần giống, chuỗi bản sao lưu (PRO)</h3>' + #10 +
    '<pre><code>rem trùng tên ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt)' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --dup-mode name --dup-html D:\BaoCao\trung-ten.html' + #10 +
    'rem tên gần giống: &quot;Báo cáo Q3 (1).docx&quot;, &quot;bao_cao_q3 - Copy.docx&quot;, &quot;Bao cao Q3 final.docx&quot;…' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --dup-mode similar --dup-sim 80 --dup-csv D:\BaoCao\gan-giong.csv' + #10 +
    'rem chuỗi bản sao lưu: giữ 7 bản mới nhất mỗi chuỗi, báo bản ngoài chính sách + sức khoẻ sao lưu' + #10 +
    'tFolderAudit-cli.exe --scan E:\Backup --dup-mode series --dup-policy 7d,4w,12m,2y --dup-html D:\BaoCao\saoluu.html --mail alert</code></pre>' + #10 +
    '<table><tr><th><code class="s">--dup-mode</code></th><th>Tìm gì</th><th>Đọc nội dung</th></tr><tr><td><code class="s">content</code> (mặc định)</td><td>giống từng byte</td><td>có (bă' +
    'm xxHash64)</td></tr><tr><td><code class="s">name</code></td><td>cùng tên file ở <b>thư mục khác nhau</b>; ghi rõ cùng / khác cỡ</td><td>không</td></tr><tr><td><code class="s">similar</c' +
    'ode></td><td>tên gần giống sau khi bỏ dấu, hoa thường, ký tự ngăn cách, đuôi bản sao (<code class="s">Copy</code>, <code class="s">(1)</code>, <code class="s">final</code>, <code ' +
    'class="s">_v2</code>…) – cùng đuôi file</td><td>không</td></tr><tr><td><code class="s">series</code></td><td>cùng gốc tên, khác <b>mốc thời gian</b> (<code class="s">2026-12-01</code>' +
    ', <code class="s">20261201</code>, <code class="s">01-12-2026_2300</code>…) hoặc <b>số phiên bản</b> (<code class="s">_v2</code>, <code class="s">(3)</code>, <code class="s">.001</code>, <cod' +
    'e class="s">.bak</code>)</td><td>không</td></tr></table>' + #10 +
    '<ul><li><code class="s">--dup-sim &lt;50–100&gt;</code> (mặc định 85) – độ giống tên cho <code class="s">similar</code>.</li><li><code class="s">--dup-policy</code> – chính sách gi' +
    'ữ của <code class="s">series</code>: <code class="s">keep:N</code> (N bản mới nhất) · <code class="s">age:&lt;ngày&gt;,&lt;tối thiểu&gt;</code> · GFS <code class="s">7d,4w,12m,2y</cod' +
    'e> (bản mới nhất mỗi ngày / tuần / tháng / năm). Bản <b>ngoài chính sách</b> = bản có thể dọn; dung lượng giải phóng được = tổng cỡ.</li><li><b>Sức khoẻ sao ' +
    'lưu</b> (<code class="s">series</code>): bản mới nhất quá cũ so với nhịp thường lệ (lịch sao lưu có thể đã ngừng), thiếu lần sao lưu, bản nhỏ bất thường (&lt;' +
    ' 50% thường lệ – có thể hỏng) → mã thoát <b>3</b>, kèm <code class="s">--mail</code> thì gửi cảnh báo <i>Sức khoẻ sao lưu</i>.</li><li><code class="s">--dup-across-dirs</co' +
    'de> – gộp chuỗi cùng tên ở mọi thư mục (mặc định mỗi thư mục một chuỗi).</li><li><code>--dup-sort waste|name|size|date|count|path</code> – thứ tự nhóm trong báo c' +
    'áo.</li><li>Kiểu theo tên mặc định không giới hạn cỡ tối thiểu (<code class="s">--dup-min</code> vẫn dùng được). Nhóm đánh dấu <i>Không phải trùng</i> trong giao di' +
    'ện (<code class="s">dup-ignore.txt</code>) được bỏ qua cả ở dòng lệnh.</li><li>Chạy định kỳ: <b>Cài đặt › Lịch &amp; tác vụ › Lịch mới › Kiểm tra chuỗi sao' +
    ' lưu</b>.</li></ul>' + #10 +
    '<h2 id="m5">5. Bảo mật &amp; tuân thủ (chỉ đọc)</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --sec-html D:\BaoCao\baomat.html --sec-csv D:\BaoCao\baomat.csv' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --sec-html D:\BaoCao\baomat.html --sec-deep' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --open-csv D:\BaoCao\dang-mo.csv</code></pre>' + #10 +
    '<p>Kiểm tra: dấu hiệu mã độc tống tiền, file mã hoá EFS, CLSID, file ẩn, đường dẫn quá dài, tên lỗi; ổ đĩa (BitLocker, Shadow Copy, hạn mức) và chia sẻ SMB. <co' +
    'de class="s">--sec-deep</code> đọc thêm luồng dữ liệu phụ (ADS), người dùng EFS, <code class="s">desktop.ini</code>, chủ sở hữu – chậm hơn. <code class="s">--no-volume</code' +
    '> bỏ phần ổ đĩa &amp; chia sẻ. <code class="s">--open-csv</code> liệt kê file đang mở (ai mở, đọc / ghi) – <b>không</b> đóng file.</p>' + #10 +
    '<h3>Sức khoẻ ổ đĩa (S.M.A.R.T.)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --disk-health' + #10 +
    'tFolderAudit-cli.exe --disk-health --json' + #10 +
    'tFolderAudit-cli.exe --disk-health --html D:\BaoCao\o-cung.html --csv D:\BaoCao\o-cung.csv --mail alert</code></pre>' + #10 +
    '<p>Đọc S.M.A.R.T. mọi ổ vật lý (HDD, SSD SATA, NVMe, ổ USB qua cầu SAT) – <b>chỉ đọc</b>, không self-test. Windows: chạy bằng quyền quản trị. Linux / NAS / Docker: cầ' +
    'n <code class="s">smartctl</code> (smartmontools) và root (Docker: <code class="s">--privileged</code> hoặc <code class="s">--device /dev/sda</code>). In trạng thái <b>Tốt / Cần chú ý / Ng' +
    'uy hiểm</b>, tuổi thọ, nhiệt độ, giờ chạy, dữ liệu đã ghi / TBW, các phát hiện và <b>kết luận bằng lời</b>. <code class="s">--json</code> cho script / giám sát. Mã' +
    ' thoát: <code class="s">0</code> mọi ổ tốt · <code class="s">3</code> có ổ cần chú ý / nguy hiểm · <code class="s">1</code> không đọc được ổ nào. PRO: <code class="s">--ht' +
    'ml</code> / <code class="s">--csv</code> báo cáo, xu hướng &amp; dự báo (lịch sử ở <code class="s">&lt;thư mục cấu hình&gt;/disk-health/</code>), <code class="s">--alerts</code> / ' +
    '<code class="s">--mail [always|alert]</code> cảnh báo (ổ nguy hiểm = KHẨN, cần chú ý, lỗi mới phát sinh, đã ghi ≥ 90 % mức bảo hành hoặc dự báo chạm trong 90 ngày). ' +
    'Mức ghi bảo hành tự nhập: <code class="s">disk-health.ini</code>, mục <code class="s">[tbw]</code>, <code class="s">serial=TB</code>. Chạy định kỳ: <b>Lịch &amp; tác vụ › Lị' +
    'ch mới › Sức khoẻ ổ đĩa</b>.</p>' + #10 +
    '<h3>Thùng rác</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --recycle-bin' + #10 +
    'tFolderAudit-cli.exe --recycle-bin --all-users --json' + #10 +
    'tFolderAudit-cli.exe --empty-recycle-bin --older-than 30' + #10 +
    'tFolderAudit-cli.exe --empty-recycle-bin --older-than 30 --all-users --yes --mail alert' + #10 +
    'tFolderAudit-cli.exe --recycle-bin --path &quot;\\fs01\Data&quot; --alerts --max-gb 50 --max-pct 10</code></pre>' + #10 +
    '<p><code class="s">--recycle-bin</code> in dung lượng, số mục, mục cũ nhất của Thùng rác từng ổ (<code class="s">--json</code> cho script). <code class="s">--empty-recycle-bin</cod' +
    'e> <b>xoá vĩnh viễn</b> – thiếu <code class="s">--yes</code> chỉ chạy thử (in sẽ xoá bao nhiêu); <code class="s">--drive D:</code> chỉ một ổ. PRO: <code class="s">--all-users</' +
    'code> (mọi tài khoản – chạy bằng quyền quản trị), <code class="s">--others</code> (liệt kê tên mục của người khác), <code class="s">--path</code> (máy chủ <code class="' +
    's">\\srv\share</code> → Thùng rác cục bộ của máy chủ qua <code class="s">\\srv\X$</code>; NAS <code class="s">#recycle</code> / <code class="s">@Recycle</code> / <code class="s">.recycle<' +
    '/code>), <code class="s">--older-than &lt;ngày&gt;</code>, <code class="s">--alerts</code> (mã thoát 3 khi Thùng rác một ổ ≥ <code class="s">--max-gb</code> hoặc ≥ <code class="s">--max' +
    '-pct</code> % dung lượng ổ), <code class="s">--mail</code>. Mọi lần làm trống ghi <code class="s">recycle-log.csv</code>. Chạy định kỳ: <b>Lịch &amp; tác vụ › Làm trống Th' +
    'ùng rác</b>.</p>' + #10 +
    '<h3>Tìm nhanh theo tên</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --quick-find &quot;hop dong ext:pdf&quot;' + #10 +
    'tFolderAudit-cli.exe --quick-find &quot;*.bak size:&gt;1gb&quot; --drive D: --limit 500 --json' + #10 +
    'tFolderAudit-cli.exe --quick-find &quot;path:KeToan folder: 2026&quot;</code></pre>' + #10 +
    '<p>Tìm file / thư mục theo tên trên cả ổ, không cần quét. Windows + NTFS + chạy bằng quyền quản trị: đọc MFT qua nhật ký USN (vài giây cho cả triệu file); khác: du' +
    'yệt thư mục. Mặc định mọi ổ cố định; <code class="s">--drive</code> một ổ / thư mục. Cú pháp: các từ (phải có đủ, không phân biệt hoa thường, gõ không d' +
    'ấu được) · <code class="s">&quot;cả cụm&quot;</code> · <code class="s">*.bak</code> · <code class="s">ext:pdf,docx</code> · <code class="s">path:&lt;chữ&gt;</code> · <code class="s">f' +
    'older:</code> / <code class="s">file:</code> · <code class="s">size:&gt;1gb</code> / <code class="s">size:&lt;10kb</code> · <code class="s">modified:&gt;2026-01-01</code> · <code class="s">!từ</c' +
    'ode> (loại trừ). Mã thoát <code class="s">0</code> có kết quả · <code class="s">1</code> không có.</p>' + #10 +
    '<h3>Khôi phục file bị ẩn (USB bị virus shortcut)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --usb-check E:\' + #10 +
    'tFolderAudit-cli.exe --usb-fix E:\ --quarantine' + #10 +
    'tFolderAudit-cli.exe --usb-fix E:\ --quarantine --yes' + #10 +
    'tFolderAudit-cli.exe --usb-undo &quot;%APPDATA%\tFolderAudit\usb-fix\unhide-20261215-101500.csv&quot;</code></pre>' + #10 +
    '<p><code class="s">--usb-check</code> (chỉ đọc, <code class="s">--json</code>): thư mục / file bị bật Ẩn + Hệ thống, shortcut giả (trùng tên thư mục bị ẩn hoặc chạy cm' +
    'd / wscript / rundll32 / powershell / script), <code class="s">autorun.inf</code>, script ở gốc ổ – mã thoát <code class="s">3</code> khi có. <code class="s">--usb-fix</code> bỏ thuộc t' +
    'ính Ẩn / Hệ thống / Chỉ đọc, <code class="s">--quarantine</code> cách ly thêm shortcut giả / autorun / script (không xoá thẳng); thiếu <code class="s">--yes</code> chỉ chạy t' +
    'hử. Mỗi lần sửa in tệp nhật ký – <code class="s">--usb-undo &lt;nhật ký&gt;</code> hoàn tác. Không phải phần mềm diệt virus: quét lại USB bằng Windows Security.</p>' + #10 +
    '<h3>Sao lưu, khôi phục &amp; sửa quyền</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --perm-backup &quot;D:\Data&quot; --out &quot;E:\Backup\data-acl.tfaacl&quot;' + #10 +
    'tFolderAudit-cli.exe --perm-restore &quot;E:\Backup\data-acl.tfaacl&quot;' + #10 +
    'tFolderAudit-cli.exe --perm-restore &quot;E:\Backup\data-acl.tfaacl&quot; --root &quot;F:\Data&quot; --owner --yes' + #10 +
    'tFolderAudit-cli.exe --perm-fix &quot;D:\Data\KeToan&quot; --op inherit' + #10 +
    'tFolderAudit-cli.exe --perm-fix &quot;D:\Data\KeToan&quot; --op orphans --tree --yes</code></pre>' + #10 +
    '<p><code class="s">--perm-backup</code> lưu chủ sở hữu + quyền (ACL) cả cây (<code class="s">--files</code> cả file, <code class="s">--sacl</code> nhật ký kiểm soát – quyền qu' +
    'ản trị) vào <code class="s">.tfaacl</code> kèm tệp <code class="s">.icacls</code> – khôi phục được bằng lệnh có sẵn <code>icacls &quot;&lt;thư mục cha&gt;&quot; /restore &lt' +
    ';tệp&gt;.icacls</code> không cần tFolderAudit (Linux: ACL POSIX qua <code class="s">getfacl</code> / <code class="s">setfacl</code>). <code class="s">--perm-restore</code> liệt kê mục khác ' +
    'bản sao lưu (mã thoát <code class="s">3</code>); <code class="s">--yes</code> khôi phục đúng các mục đó (<code class="s">--root</code> sang thư mục khác, <code class="s">--owner</co' +
    'de> cả chủ sở hữu). <code>--perm-fix --op inherit | reset | orphans | takeown</code> (Windows): bật kế thừa · đặt lại mục con chỉ nhận quyền kế thừa (như <code class="' +
    's">icacls /reset /t</code>) · xoá tài khoản không xác định · nhận quyền sở hữu cho Administrators; thiếu <code class="s">--yes</code> chỉ chạy thử; có <code class="s">--yes' +
    '</code> thì <b>tự sao lưu</b> quyền hiện tại trước (in lệnh hoàn tác). PRO: <code class="s">--tree</code>, <code class="s">--op reset</code>. Chạy định kỳ: <b>Lịch &amp; tác' +
    ' vụ › Sao lưu quyền</b> (PRO). Mọi thay đổi ghi <code class="s">perm-fix-log.csv</code>.</p>' + #10 +
    '<h3>Kiểm tra truy cập &amp; quyền tạm thời</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --access-check &quot;\\fs01\Data\Ke toan&quot; --user CONGTY\lan.nguyen' + #10 +
    'tFolderAudit-cli.exe --grant &quot;\\fs01\Data\Kiem toan 2026&quot; --user CONGTY\kiemtoan --level read --days 7 --reason &quot;Kiểm toán 2026&quot; --yes' + #10 +
    'tFolderAudit-cli.exe --temp-access-list' + #10 +
    'tFolderAudit-cli.exe --temp-access-revoke 261215101530123</code></pre>' + #10 +
    '<p><code class="s">--access-check</code> in quyền hiệu lực (chia sẻ + NTFS + mọi nhóm + Từ chối + kế thừa), chỗ đang chặn và các mục quyền khớp (<code class="s">--json<' +
    '/code>; mã thoát <code class="s">3</code> = không vào được). <code class="s">--grant … --level read|modify</code> thêm một mục quyền (ghi nhật ký); thiếu <code class="s">--yes</c' +
    'ode> chỉ chạy thử; có <code class="s">--days N</code> là <b>quyền tạm thời</b> (PRO) – lịch <i>Thu hồi quyền tạm thời</i> (<code class="s">--temp-access-due</code>, mỗi gi' +
    'ờ) tự thu hồi, email nhắc trước 1 ngày.</p>' + #10 +
    '<h3>Rà soát quyền định kỳ (Access review)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --access-review &quot;\\fs01\Data&quot; --days 14 --send' + #10 +
    'tFolderAudit-cli.exe --access-review-list' + #10 +
    'tFolderAudit-cli.exe --access-review-import RaSoatQuyen_KeToan.csv' + #10 +
    'tFolderAudit-cli.exe --access-review-apply --yes' + #10 +
    'tFolderAudit-cli.exe --access-review-minutes --out bien-ban.html</code></pre>' + #10 +
    '<p><code class="s">--access-review &lt;thư mục&gt;</code> lập một đợt: mỗi thư mục con (hoặc <code class="s">--units &quot;A;B\*&quot;</code>) là một nhóm, liệt kê tài khoản' +
    ' / nhóm có quyền. <code class="s">--send</code> (PRO) gửi mỗi nhóm cho người nhận của nhóm kèm CSV để điền <b>GIỮ / THU HỒI</b>; <code class="s">--if-due 3</code> chỉ l' +
    'ập đợt mới khi đợt gần nhất đã quá 3 tháng (lịch <i>Rà soát quyền định kỳ</i> dùng). <code class="s">--access-review-apply</code> (PRO) thu hồi các mục THU HỒI –' +
    ' tự sao lưu quyền trước; thiếu <code class="s">--yes</code> chỉ chạy thử (mã thoát 2). <code class="s">--access-review-minutes</code> ghi biên bản HTML. Không ghi mã đợt = đ' +
    'ợt gần nhất.</p>' + #10 +
    '<h3>Bẫy mã độc tống tiền (file mồi)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --canary-place &quot;\\fs01\Data\Ke toan&quot;' + #10 +
    'tFolderAudit-cli.exe --canary-check' + #10 +
    'tFolderAudit-cli.exe --canary-watch 59' + #10 +
    'tFolderAudit-cli.exe --canary-list --json' + #10 +
    'tFolderAudit-cli.exe --canary-rearm</code></pre>' + #10 +
    '<p><code class="s">--canary-place</code> đặt 2 file mồi (tên đứng đầu / cuối danh sách); <code class="s">--canary-check</code> kiểm tra một lần – mã thoát <code class="s">3</c' +
    'ode> = file mồi bị sửa / xoá / đổi tên (ghi nhật ký <code class="s">canary-log.csv</code>); <code class="s">--canary-watch &lt;phút&gt;</code> (PRO) canh liên tục, kiểm tra mỗi 3' +
    '0 giây, gửi email khẩn và (nếu bật) ngắt phiên SMB người nghi ngờ – lịch <i>Bẫy mã độc tống tiền</i> chạy mỗi giờ. <code class="s">--canary-rearm</code> đặt l' +
    'ại sau sự cố; <code class="s">--canary-remove &lt;thư mục|all&gt;</code>.</p>' + #10 +
    '<h3>Tăng trưởng gần đây (ai vừa làm đầy ổ?)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --recent-growth D:\ --hours 24' + #10 +
    'tFolderAudit-cli.exe --recent-growth &quot;\\fs01\Data&quot; --hours 168 --alert-gb 100 --html tang-truong.html --mail alert</code></pre>' + #10 +
    '<p>File mới / to lên trong N giờ qua theo chủ sở hữu và thư mục + file lớn nhất. Windows NTFS + quyền quản trị: nhật ký USN (vài giây); khác: duyệt theo ngày sửa. <' +
    'code class="s">--alert-gb N</code>: mã thoát <code class="s">3</code> khi một người thêm ≥ N GB. PRO: <code class="s">--html</code>, <code class="s">--mail</code>, lịch <i>Tăng trưởng ' +
    'gần đây</i>.</p>' + #10 +
    '<h3>Tài liệu bàn giao máy chủ file, chuyển máy chủ, chi phí lưu trữ</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --handover D:\Data --html ho-so.html' + #10 +
    'tFolderAudit-cli.exe --migrate-check --src D:\Data --dst &quot;\\fs-moi\E$\Data&quot;' + #10 +
    'tFolderAudit-cli.exe --migrate-verify --src D:\Data --dst &quot;\\fs-moi\E$\Data&quot;' + #10 +
    'tFolderAudit-cli.exe --cost-set 250000 --copies 3 --currency ₫</code></pre>' + #10 +
    '<p><code class="s">--handover</code> tạo tài liệu bàn giao máy chủ file (ổ, chia sẻ &amp; quyền chia sẻ, hạn mức, thư mục chính, lịch, quyền tạm thời, ghi chú bàn gi' +
    'ao). <code class="s">--migrate-check</code> / <code class="s">--migrate-verify</code> chạy bước kiểm tra trước / xác minh của trợ lý chuyển máy chủ (mã thoát <code class="s">3</' +
    'code> = có chặn / khác biệt). <code class="s">--cost-set</code> lưu đơn giá / TB / tháng để tính chi phí ước tính trong báo cáo (0 = tắt).</p>' + #10 +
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
    '<p><b>Nhập danh sách nguồn</b> (VD tNetKit › <i>Xuất chia sẻ cho tFolderAudit</i>, hoặc tự gõ): mỗi dòng một đường dẫn, hoặc CSV lấy cột đầu (<code class="s">;</cod' +
    'e> <code class="s">,</code> tab); dòng tiêu đề, dòng <code class="s">#</code> và đường dẫn trùng tự bỏ. Lưu bộ nguồn không cần PRO – quét nhiều nguồn mới cần.</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --import-sources D:\chia-se.csv --name &quot;Chia sẻ LAN&quot;' + #10 +
    'tFolderAudit-cli.exe --list-sources' + #10 +
    'tFolderAudit-cli.exe --sources &quot;Chia sẻ LAN&quot; --html D:\BaoCao\chia-se.html --with-perm</code></pre>' + #10 +
    '<p>Bản giao diện mở thẳng: <code>tFolderAudit.exe --source-file D:\chia-se.csv --name &quot;Chia sẻ LAN&quot;</code> (lưu rồi quét) hoặc <code>tFolderAudit.exe --source-set &quot;Chia ' +
    'sẻ LAN&quot;</code>; thêm <code>--page perm|files|tree|types|ages|units|dup|security|volume</code> để quét xong mở thẻ đó (VD <code>tFolderAudit.exe &quot;\\NAS01\Public&quot; --page file' +
    's</code>).</p>' + #10 +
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
    '<p><code class="s">--mail always|alert|never</code> · <code class="s">--mail-to &quot;&lt;địa chỉ;…&gt;&quot;</code> thay người nhận đã lưu. Thư có cảnh báo ở đầu, tóm tắt' +
    ' thay đổi so với lần quét trước (5 thư mục tăng nhiều nhất), báo cáo đính kèm (quá giới hạn dung lượng thì chỉ ghi đường dẫn). Dấu hiệu mã độc tống t' +
    'iền được đánh dấu <b>KHẨN</b> ở tiêu đề và gửi thêm danh sách <i>Cảnh báo KHẨN gửi thêm tới</i>.</p>' + #10 +
    '<ul><li><b>Chống gửi lặp</b>: <code class="s">--mail alert</code> chỉ gửi khi có cảnh báo <b>mới</b>, <b>nặng hơn</b> hoặc tới hạn <b>nhắc lại</b> (Cài đặt › Email &' +
    'amp; cảnh báo › Chống làm phiền); cảnh báo đã hết được ghi &quot;đã hết&quot;. Khoá theo thư mục quét, đổi bằng <code class="s">--mail-scope &lt;khoá&gt;</code>.</l' +
    'i><li><code class="s">--mail-attach link</code> chỉ ghi đường dẫn báo cáo (không đính kèm) · <code class="s">--mail-attach none</code> không nhắc tới file.</li><li><code class="s">' +
    '--mail-units</code>: tách báo cáo theo nhóm dữ liệu và gửi mỗi nhóm cho người nhận của nhóm (Cài đặt › Người nhận báo cáo); người nhận chung vẫn nhận bản ' +
    'tổng hợp.</li><li>Kiểm tra quyền (<code class="s">--perm</code>) và kiểm tra SHA-256 (<code class="s">--verify</code>) cũng nhận <code class="s">--alerts</code> / <code class="s">--mail<' +
    '/code>: rủi ro mức cao / trung bình, quyền thay đổi so với lần trước · file bị sửa / thiếu / mới so với danh mục.</li></ul>' + #10 +
    '<p>Biến môi trường ghi đè cấu hình (tiện cho Docker): <code class="s">TFA_SMTP_HOST</code>, <code class="s">TFA_SMTP_PORT</code>, <code class="s">TFA_SMTP_SECURITY</code> (0 không mã ho' +
    'á · 1 STARTTLS · 2 SSL), <code class="s">TFA_SMTP_USER</code>, <code class="s">TFA_SMTP_PASSWORD</code>, <code class="s">TFA_SMTP_FROM</code>, <code class="s">TFA_SMTP_TO</code>.</p>' + #10 +
    '<p>**Gửi qua Microsoft 365 (Microsoft Graph – BẢN THỬ NGHIỆM, cần <code class="s">--experimental</code>):** không cần máy chủ SMTP / mật khẩu – đăng nhập một lần bằng' +
    ' mã thiết bị (quyền <code class="s">Mail.Send</code>), thư gửi từ hộp thư của tài khoản đó. Cần Client ID ứng dụng đăng ký trong Microsoft Entra ID (quyền ủy quyền' +
    ' <code class="s">Mail.Send</code>, bật <i>Allow public client flows</i>). Thư qua Graph tối đa 4 MB nên đính kèm giới hạn 2 MB.</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --experimental --mail-login --client-id &lt;Client ID&gt; --tenant congty.onmicrosoft.com' + #10 +
    'tFolderAudit-cli.exe --experimental --mail-test --mail-to it@congty.vn' + #10 +
    'rem quay lại SMTP' + #10 +
    'tFolderAudit-cli.exe --mail-via smtp</code></pre>' + #10 +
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
    'ối); cần Client ID ứng dụng đăng ký trong Microsoft Entra ID (ứng dụng dùng chung của tinsoftware sẽ có sau).</li><li>SFTP trên Windows dùng <code class="s">curl\curl.exe</code>' +
    ' có sẵn trong gói portable (thư viện SSH libssh2) – giải nén đủ cả thư mục <code class="s">curl</code> cạnh <code class="s">tFolderAudit.exe</code>. Nên ghi vân tay khoá máy ' +
    'chủ <code class="s">--hostkey SHA256:…</code> (lấy bằng <code class="s">ssh-keyscan &lt;máy&gt; | ssh-keygen -lf -</code> trên máy tin cậy); để trống thì không kiểm tra khoá má' +
    'y chủ.</li><li>Dùng được trong bộ nguồn quét: <code>--scan &quot;\\fs01\Data|ftp://NAS01/data&quot; --set-name &quot;Tất cả&quot; --experimental</code>.</li></ul>' + #10 +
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
    'a256&gt;</code> = kiểm tra theo danh mục · <code>--verify &lt;danh mục&gt; [--root &lt;thư mục&gt;] [--quick]</code> (PRO). Mã thoát <b>3</b> = có khác biệt. Luôn in <b>kết luận</' +
    'b> <code class="s">ĐÃ ĐỦ</code> / <code class="s">CHƯA ĐỦ</code> (A đã lưu đủ ở B chưa). <code class="s">--anywhere</code> (PRO): tìm bản trùng nội dung ở bất kỳ đâu tr' +
    'ong B.</p>' + #10 +
    '<p><b>Xoá ở A các file đã có ở B</b> (PRO – chỉ file đã xác minh trùng từng byte, đọc lại cả hai bên ngay trước khi xoá, B không bị đụng tới):</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\LuuTru\Data&quot; --anywhere --delete-verified --dry-run' + #10 +
    'tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\LuuTru\Data&quot; --anywhere --delete-verified quarantine --yes' + #10 +
    'tFolderAudit-cli.exe --undo-quarantine &quot;D:\tFolderAudit-CachLy\20261227-090000&quot;</code></pre>' + #10 +
    '<p><code>--delete-verified quarantine|recycle|delete</code> (mặc định <code class="s">quarantine</code>) · chỉ chạy khi kết luận <b>ĐÃ ĐỦ</b> – thêm <code class="s">--partial</co' +
    'de> để chỉ xử lý phần đã xác minh · <code class="s">--dry-run</code> chạy thử · <code class="s">--yes</code> chạy thật · <code class="s">--quarantine-dir &lt;thư mục&gt;</co' +
    'de> · từ chối khi A và B lồng nhau. <code>--undo-quarantine &lt;nhật ký | thư mục cách ly&gt;</code> trả file về chỗ cũ (dùng cả cho cách ly của Tìm trùng). Mã thoát <b' +
    '>3</b> = có file bỏ qua.</p>' + #10 +
    '<h2 id="m11">11. Chạy theo lịch</h2>' + #10 +
    '<h3>Lịch &amp; tác vụ (khuyên dùng)</h3>' + #10 +
    '<p>Tạo lịch trong giao diện: <b>Cài đặt › Lịch &amp; tác vụ › Lịch mới</b> – quét dung lượng, kiểm tra quyền, dung lượng + phân quyền, kiểm tra SHA-256, sao ch' +
    'ép, sắp xếp. Lịch lưu ở <code class="s">jobs.ini</code> (thư mục cấu hình); Task Scheduler chỉ gọi:</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --list-jobs' + #10 +
    'tFolderAudit-cli.exe --job &lt;mã lịch | tên lịch&gt;</code></pre>' + #10 +
    '<p>Mỗi lần chạy: thư mục <code class="s">&lt;thư mục lưu&gt;\&lt;yyyy-mm-dd_hhnnss&gt;\</code> (báo cáo + <code class="s">run.log</code>), nhật ký <code class="s">job-log\&lt;mã&gt;' +
    '.csv</code>, giữ N lần gần nhất; không chạy chồng (lịch khác đang chạy thì chờ tới 90 phút); lịch lỗi / lịch khác không chạy đúng hẹn → email (Cài đặt › ' +
    'Email &amp; cảnh báo). Tác vụ Windows tạo bằng XML: <b>chạy bù khi lỡ giờ</b> (máy tắt), không chạy chồng, giới hạn 12 giờ; chọn <i>Tài khoản khác</i> để chạy' +
    ' cả khi không đăng nhập (mật khẩu chỉ đưa cho Windows, không lưu).</p>' + #10 +
    '<h3>Windows – Task Scheduler (tự tạo)</h3>' + #10 +
    '<p>Tự tạo bằng <code class="s">schtasks</code> (chạy cửa sổ lệnh với quyền quản trị):</p>' + #10 +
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
    'so sánh theo nội dung / quyền / tìm ở bất kỳ đâu trong B, xoá ở A các file đã có ở B) được <b>dùng thử 30 ngày</b> từ lần chạy đầu. Sau đó cần mã kích ho' +
    'ạt; phần miễn phí vẫn dùng bình thường. Khi tính năng PRO đang khoá, lệnh trả mã thoát <b>2</b>.</p>' + #10 +
    '<pre><code>rem xem tình trạng + mã máy (mã thoát 0 = Pro đang mở, 2 = đang khoá)' + #10 +
    'tFolderAudit-cli.exe --license' + #10 +
    '' + #10 +
    'rem kích hoạt online bằng mã ngắn (cần Internet – máy chủ đếm số máy)' + #10 +
    'tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR' + #10 +
    '' + #10 +
    'rem máy không ra Internet: xem mã máy, lấy mã dài cho đúng máy này ở tbox.tinsoftware.net/activate/tfolderaudit' + #10 +
    'rem (bằng điện thoại / máy khác – nhập mã ngắn + mã máy), rồi kích hoạt bằng mã dài / file .lic' + #10 +
    'tFolderAudit-cli.exe --machine-id' + #10 +
    'tFolderAudit-cli.exe --activate &quot;D:\tFolderAudit.lic&quot;' + #10 +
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
    '<h2 id="m14">14. Trợ lý AI – máy chủ MCP (PRO)</h2>' + #10 +
    '<p>Cho trợ lý AI (Claude Desktop / Claude Code, VS Code Copilot – chế độ Agent, Cursor…) gọi tFolderAudit qua <b>MCP (Model Context Protocol)</b> để trả lời bằng số liệu th' +
    'ật: &quot;ổ D đầy vì đâu?&quot;, &quot;ai ghi được thư mục Kế toán?&quot;, &quot;dọn được bao nhiêu?&quot;, &quot;bản sao lưu SQL có đều không?&quot;. Trợ lý AI t' +
    'ự chạy chương trình – người dùng không gõ lệnh.</p>' + #10 +
    '<p><b>Cách nhanh nhất – tự thêm</b> (khuyên dùng): app › <b>Cài đặt › Trợ lý AI (MCP)</b> › <i>Thêm vào mọi trợ lý AI có trên máy</i> (hoặc <i>Thêm / sửa</i> từ' +
    'ng dòng), hoặc dòng lệnh:</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --mcp-clients' + #10 +
    'tFolderAudit-cli.exe --mcp-install all' + #10 +
    'tFolderAudit-cli.exe --mcp-install claude-desktop --mcp-roots &quot;D:\Data;\\fs01\share&quot;' + #10 +
    'tFolderAudit-cli.exe --mcp-uninstall cursor</code></pre>' + #10 +
    '<p>Hỗ trợ: <code class="s">claude-desktop</code> (cả bản Microsoft Store – app đọc tệp trong <code>%LOCALAPPDATA%\Packages\Claude_…\LocalCache\Roaming\Claude\</code>, không phải <c' +
    'ode class="s">%APPDATA%\Claude\</code>; tFolderAudit ghi vào mọi bản tìm thấy) · <code class="s">claude-code</code> (qua <code class="s">claude mcp add --scope user</code>) · <code class="s"' +
    '>cursor</code> · <code class="s">windsurf</code> · <code class="s">antigravity</code> (<code class="s">~/.gemini/config/mcp_config.json</code>) · <code class="s">gemini-cli</code> · <code class="s' +
    '">vscode</code> (<code class="s">mcp.json</code> cấp người dùng) · <code class="s">cline</code> · <code class="s">codex</code> (<code class="s">~/.codex/config.toml</code>) · <code class="s">' +
    'lmstudio</code>. Mỗi lần ghi: sao lưu <code class="s">&lt;tệp&gt;.bak-tfa-&lt;thời gian&gt;</code>, giữ nguyên mọi mục khác, tự sửa tệp lỗi do dán thêm khối <code class="s' +
    '">{ }</code> hoặc dán <code class="s">mcpServers</code> nhầm vào trong <code class="s">&quot;preferences&quot;</code>. Xong: thoát hẳn trợ lý AI rồi mở lại.</p>' + #10 +
    '<p><b>Trên máy (stdio) – từng bước</b></p>' + #10 +
    '<p>Cần: tFolderAudit đã giải nén (VD <code class="s">D:\tFolderAudit\</code>), bản quyền PRO hoặc đang dùng thử. Lấy đoạn cấu hình đúng đường dẫn máy bạn ở app ' +
    '› <b>Cài đặt › Trợ lý AI (MCP)</b> (nút Sao chép) hoặc <code class="s">tFolderAudit-cli.exe --mcp-config</code>.</p>' + #10 +
    '<p><i>Claude Desktop</i> (app Claude trên máy tính – gói Free cũng dùng được):</p>' + #10 +
    '<ol><li>Mở Claude Desktop › <b>Settings › Developer › Edit Config</b> – mở đúng tệp <code class="s">claude_desktop_config.json</code> mà Claude đang dùng (đừng tự tìm tệp tr' +
    'ong thư mục AppData – có thể có nhiều bản).</li><li>**Tệp trống / chỉ có <code class="s">{}</code>**: thay toàn bộ bằng <code class="s"></code><code>json { &quot;mcpServers&qu' +
    'ot;: { &quot;tfolderaudit&quot;: { &quot;command&quot;: &quot;D:\\tFolderAudit\\tFolderAudit-cli.exe&quot;, &quot;args&quot;: [&quot;--mcp&quot;] } } } </code><code class="s"></code></li><li><b>Tệp ' +
    'đã có nội dung</b> (thường có <code class="s">&quot;preferences&quot;: { … }</code>): <b>KHÔNG</b> dán thêm một khối <code class="s">{ … }</code> thứ hai ở cuối – tệp JSO' +
    'N chỉ có <b>một</b> cặp <code class="s">{ }</code> ngoài cùng. Thêm <code class="s">&quot;mcpServers&quot;</code> vào <b>bên trong</b> cặp ngoài cùng đó, **trước dấu <code class' +
    '="s">}</code> cuối tệp<b>, và thêm </b>dấu phẩy** sau mục đứng trước: <code class="s"></code><code>json { &quot;preferences&quot;: { …giữ nguyên… }, &quot;mcpServers&quot;: { ' +
    '&quot;tfolderaudit&quot;: { &quot;command&quot;: &quot;D:\\tFolderAudit\\tFolderAudit-cli.exe&quot;, &quot;args&quot;: [&quot;--mcp&quot;] } } } </code><code class="s"></code> Đã có <code class="s"' +
    '>&quot;mcpServers&quot;</code> (server khác) thì chỉ thêm khối <code class="s">&quot;tfolderaudit&quot;: { … }</code> vào trong đó (cách server trước bằng dấu phẩy). Đường d' +
    'ẫn trong JSON viết <code class="s">\\</code> (hai gạch chéo).</li><li>Lưu, <b>thoát hẳn</b> Claude (chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại.</li><li>' +
    'Kiểm tra: <b>Settings › Developer</b> thấy <code class="s">tfolderaudit</code> · <i>running</i>. Báo <i>Couldn&#x27;t load app settings … Unexpected non-whitespace character after JSON</i> =' +
    ' tệp có hai khối <code class="s">{ }</code> (làm lại bước 3); <i>Expected &#x27;,&#x27; or &#x27;}&#x27;</i> = thiếu / thừa dấu phẩy. Server báo lỗi: <b>Open Logs Folder</b> › ' +
    '<code class="s">mcp-server-tfolderaudit.log</code>; chạy thử <code>&quot;D:\tFolderAudit\tFolderAudit-cli.exe&quot; --mcp</code> trong cmd – in một dòng JSON rồi chờ là đúng (Ctrl+C th' +
    'oát).</li></ol>' + #10 +
    '<p><i>Claude Code</i> (dòng lệnh – cấu hình riêng, KHÔNG dùng chung với Claude Desktop):</p>' + #10 +
    '<pre><code>claude mcp add --scope user tfolderaudit -- &quot;D:\tFolderAudit\tFolderAudit-cli.exe&quot; --mcp' + #10 +
    'claude mcp list</code></pre>' + #10 +
    '<p><code class="s">claude mcp list</code> hiện <code class="s">tfolderaudit … ✓ Connected</code> là được (<code class="s">--scope user</code> = dùng ở mọi thư mục; bỏ đi = chỉ ' +
    'dự án hiện tại). Trong phiên Claude Code gõ <code class="s">/mcp</code> để xem công cụ. Gỡ: <code class="s">claude mcp remove tfolderaudit</code>.</p>' + #10 +
    '<p><i>VS Code (Copilot – chế độ Agent) / Cursor</i>: tạo <code class="s">.vscode/mcp.json</code> (Cursor: <code class="s">.cursor/mcp.json</code>) theo đoạn mẫu ở trang Cài đặt.</p' +
    '>' + #10 +
    '<p><code class="s">--mcp-roots &quot;D:\Data;\\fs01\share&quot;</code> (thêm vào <code class="s">args</code>) chỉ cho phép các thư mục này · <code class="s">--mcp-allow-write</code> bật c' +
    'ông cụ ghi (xem dưới).</p>' + #10 +
    '<p><b>Kết nối xong dùng thế nào</b> – cứ hỏi bằng lời trong khung chat, <b>nêu rõ thư mục / ổ</b>; trợ lý AI tự gọi tFolderAudit (lần đầu Claude hỏi quyền ch' +
    'ạy công cụ – chọn <i>Allow</i> / <i>Always allow</i>). Lần đầu với một thư mục, trợ lý chạy <code class="s">scan</code> (thư mục lớn mất vài phút), các câu sau dù' +
    'ng lại kết quả trong phiên. Ví dụ:</p>' + #10 +
    '<ul><li><i>&quot;Dùng tfolderaudit quét D:\Data – thư mục nào chiếm nhiều nhất, file nào lớn nhất?&quot;</i></li><li><i>&quot;Trong \\fs01\KeToan có file trùng không, dọn đư' +
    'ợc bao nhiêu GB? Lập kế hoạch dọn an toàn.&quot;</i></li><li><i>&quot;Video, file nén cũ hơn 1 năm trong D:\Data – liệt kê 20 file lớn nhất.&quot;</i></li><li><i>&quot;Ai ghi ' +
    '/ xoá được thư mục D:\Data\KeToan? Có rủi ro phân quyền nào không?&quot;</i></li><li><i>&quot;Ổ D tăng nhanh thế nào, bao giờ đầy?&quot;</i> · <i>&quot;Kiểm tra bảo m' +
    'ật D:\Data (dấu hiệu mã độc tống tiền).&quot;</i></li><li><i>&quot;Sức khoẻ ổ đĩa máy này thế nào, ổ nào sắp phải thay?&quot;</i> (công cụ <code class="s">disk_hea' +
    'lth</code> – cần chạy Claude bằng quyền quản trị)</li><li><i>&quot;Xuất báo cáo dung lượng D:\Data ra HTML.&quot;</i> · Mẫu lệnh sẵn: trong khung chat bấm <b>+</b> › ch' +
    'ọn mẫu của tfolderaudit (<code class="s">storage_audit</code>, <code class="s">cleanup_plan</code>, <code class="s">permission_review</code>, <code class="s">backup_health</code>, <code class="s' +
    '">security_check</code>).</li></ul>' + #10 +
    '<p><b>Máy chủ / NAS (HTTP)</b> – bản <code class="s">--serve</code>: trang web <b>Cài đặt › Trợ lý AI (MCP)</b> › <i>Bật &amp; tạo token</i> (token chỉ hiện một lần; lưu' +
    ' dạng mã băm), hoặc biến môi trường <code class="s">TFA_MCP_TOKEN</code> (Docker). Địa chỉ <code class="s">http://&lt;máy-chủ&gt;:8080/mcp</code> (POST, <code class="s">Authorizati' +
    'on: Bearer &lt;token&gt;</code>), phạm vi = vùng dữ liệu <code class="s">--data</code>. Truy cập từ Internet: đặt sau reverse proxy HTTPS.</p>' + #10 +
    '<pre><code>claude mcp add --transport http tfolderaudit http://nas:8080/mcp --header &quot;Authorization: Bearer tfa_…&quot;</code></pre>' + #10 +
    '<table><tr><th>Công cụ</th><th>Làm gì (mặc định <b>chỉ đọc</b>)</th></tr><tr><td><code class="s">scan</code></td><td>quét thư mục (giữ trong phiên – các công cụ khác dùng' +
    ' lại), tổng dung lượng, 10 thư mục lớn nhất</td></tr><tr><td><code class="s">top_folders</code> · <code class="s">largest_files</code></td><td>thư mục / file lớn nhất (theo thư ' +
    'mục con, nhiều cấp)</td></tr><tr><td><code class="s">find_files</code></td><td>tìm theo điều kiện như <code class="s">--find</code> (<code class="s">type=video; size&gt;=1GB; age&gt;=365<' +
    '/code>…), chia trang</td></tr><tr><td><code class="s">files_by_type</code></td><td>theo nhóm loại file; <code class="s">real_type</code> = nhận diện loại thật (đổi đuôi, giả dạng' +
    ', không khớp)</td></tr><tr><td><code class="s">duplicates</code></td><td>trùng nội dung / tên / tên gần giống / chuỗi sao lưu (chính sách giữ, sức khoẻ)</td></tr><tr><td><code c' +
    'lass="s">permissions</code> · <code class="s">permission_risks</code></td><td>ma trận phân quyền (NTFS / POSIX, AD) · ngoại lệ &amp; rủi ro kèm khuyến nghị</td></tr><tr><td><code cla' +
    'ss="s">security_scan</code></td><td>dấu hiệu mã độc tống tiền, EFS, đường dẫn dài, tên lỗi…</td></tr><tr><td><code class="s">recycle_bin</code> · <code class="s">empty_recycle' +
    '_bin</code></td><td>Thùng rác từng ổ / người dùng · làm trống (công cụ ghi – 2 bước, không hoàn tác)</td></tr><tr><td><code class="s">access_check</code> · <code class="s">gr' +
    'ant_access</code></td><td>Quyền hiệu lực của một tài khoản ở thư mục và chỗ đang chặn · cấp quyền đọc / sửa (công cụ ghi – 2 bước; days &gt; 0 = tạm thời,' +
    ' PRO)</td></tr><tr><td><code class="s">temp_access_list</code></td><td>Danh sách quyền tạm thời (thư mục, tài khoản, hết hạn, trạng thái)</td></tr><tr><td><code class="s">access_re' +
    'view</code></td><td>Các đợt rà soát quyền định kỳ: ai có quyền ở từng nhóm, quyết định GIỮ / THU HỒI, đã thu hồi chưa</td></tr><tr><td><code class="s">ransomware_can' +
    'aries</code></td><td>Bẫy mã độc tống tiền: trạng thái file mồi, kiểm tra ngay (chỉ đọc)</td></tr><tr><td><code class="s">recent_growth</code></td><td>File mới / to lên trong N' +
    ' giờ qua theo chủ sở hữu &amp; thư mục (ai vừa làm đầy ổ)</td></tr><tr><td><code class="s">quick_find</code></td><td>Tìm nhanh theo tên trên cả ổ (NTFS: chỉ mục MFT / USN' +
    ' giữ trong bộ nhớ, tự cập nhật)</td></tr><tr><td><code class="s">usb_check</code> · <code class="s">usb_fix</code></td><td>USB bị virus shortcut: tìm file bị ẩn / shortcut giả ·' +
    ' hiện lại + cách ly (công cụ ghi – 2 bước, hoàn tác được)</td></tr><tr><td><code class="s">perm_backup</code> · <code class="s">perm_fix</code></td><td>Sao lưu quyền thư mục ' +
    '(ACL) · sửa quyền (công cụ ghi – 2 bước, tự sao lưu trước, PRO)</td></tr><tr><td><code class="s">disk_health</code></td><td>sức khoẻ ổ đĩa (S.M.A.R.T.) của máy: trạng t' +
    'hái, kết luận, tuổi thọ, TBW, xu hướng &amp; dự báo</td></tr><tr><td><code class="s">compare_previous</code> · <code class="s">growth_trend</code></td><td>so với lần quét trước' +
    ' · tốc độ tăng, dự báo đầy ổ</td></tr><tr><td><code class="s">export_report</code></td><td>xuất báo cáo HTML / PDF / CSV chuẩn (thư mục <code class="s">mcp-reports</code> trong' +
    ' thư mục cấu hình)</td></tr></table>' + #10 +
    '<p>Kèm <b>tài nguyên</b> (<code class="s">tfa://session</code>, hướng dẫn dòng lệnh, cú pháp tìm) và <b>mẫu lệnh</b>: <code class="s">storage_audit</code>, <code class="s">permissio' +
    'n_review</code>, <code class="s">cleanup_plan</code>, <code class="s">backup_health</code>, <code class="s">security_check</code>.</p>' + #10 +
    '<p><b>Công cụ ghi</b> (chỉ khi <code class="s">--mcp-allow-write</code> / tích ở trang Cài đặt của máy chủ): <code class="s">quarantine_duplicates</code> (dời bản thừa vào thư' +
    ' mục cách ly), <code class="s">fix_extensions</code> (sửa đuôi về đúng loại), <code class="s">undo_quarantine</code>, <code class="s">undo_fix_extensions</code>. Luôn <b>2 bước</b>: g' +
    'ọi lần 1 nhận kế hoạch + <b>mã xác nhận</b> (trợ lý AI phải hỏi người dùng), gọi lần 2 kèm mã mới làm; mọi thao tác hoàn tác được và ghi nhật ký. Không ' +
    'có công cụ xoá vĩnh viễn.</p>' + #10 +
    '<ul><li>Mỗi lần gọi ghi <code class="s">mcp-log.csv</code> (thư mục cấu hình). Kết quả trả cho trợ lý AI (tên thư mục, file, tài khoản, dung lượng) <b>được gửi t' +
    'ới nhà cung cấp AI</b> đó – cân nhắc với dữ liệu nhạy cảm, dùng <code class="s">--mcp-roots</code> để giới hạn.</li><li>Kết quả chia trang (<code class="s">limit</cod' +
    'e> ≤ 500, <code class="s">offset</code>). Kiểm thử: <code>npx @modelcontextprotocol/inspector tFolderAudit-cli.exe --mcp</code>.</li><li>Tính năng PRO: khi chưa kích hoạt / hết dùng th' +
    'ử, công cụ trả thông báo kích hoạt.</li></ul>' + #10 +
    '<h3>Liên kết app tinsoftware (tKit Link)</h3>' + #10 +
    '<p>Các app máy tính của tinsoftware (tFolderAudit, tNetKit, tVideoAuto) tự ghi danh khi mở (<code class="s">HKCU\Software\tinsoftware\Apps\&lt;app&gt;</code>; Linux / macOS <code class="s">~/' +
    '.config/tinsoftware/apps.ini</code>) để tìm thấy nhau – VD tNetKit gửi danh sách thư mục chia sẻ sang <code>tFolderAudit.exe --source-file &lt;csv&gt; --name &lt;tên&gt;</code>.</p>' + #10 +
    '<ul><li><code class="s">tFolderAudit-cli --capabilities</code> – in JSON một dòng: phiên bản, các tham số tFolderAudit nhận (<code class="s">page</code>, <code class="s">source-file</code' +
    '>, <code class="s">source-set</code>, <code class="s">import-sources</code>, <code class="s">list-sources</code>, <code class="s">mcp</code>), đường dẫn exe.</li><li><code class="s">tFolderAudit' +
    '-cli --find-app tnk</code> (<code class="s">tfa</code> / <code class="s">tnk</code> / <code class="s">tva</code>) – app đó ở đâu, phiên bản, tìm thấy từ đâu (<code class="s">manual</' +
    'code> · <code class="s">registry</code> · <code class="s">sibling</code> · <code class="s">installed</code> · <code class="s">known</code>); chưa có → mã thoát 1 và thư mục sẽ cài t' +
    'ự động.</li></ul>' + #10 +
    '<p><b>Extension trình duyệt tKit tinsoftware</b> (Native Messaging – trình duyệt tự chạy <code class="s">tFolderAudit-cli</code>, không mở cổng mạng):</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --browser-status' + #10 +
    'tFolderAudit-cli.exe --browser-install' + #10 +
    'tFolderAudit-cli.exe --browser-install chrome,edge' + #10 +
    'tFolderAudit-cli.exe --browser-uninstall</code></pre>' + #10 +
    '<ul><li><code class="s">--browser-install [ds]</code> đăng ký <code class="s">net.tinsoftware.tfa</code> cho mọi trình duyệt có trên máy (hoặc đúng danh sách <code class="s">chrome</co' +
    'de>, <code class="s">edge</code>, <code class="s">chromium</code>, <code class="s">brave</code>, <code class="s">coccoc</code>, <code class="s">firefox</code>) – chỉ tài khoản đang dùng (HKCU' +
    ' / thư mục home), không cần quyền quản trị; mã thoát 1 khi không thấy trình duyệt nào. <code class="s">--browser-uninstall [ds]</code> gỡ (không danh sách = mọi trình duy' +
    'ệt đã kết nối).</li><li>Lệnh extension gọi: <code class="s">tfa.open</code> (đường dẫn <code class="s">C:\…</code> / <code class="s">\\máy\chia sẻ\…</code> / <code class="s">f' +
    'ile:///…</code> + trang <code>tree|perm|files|types|ages|dup|security|volume|disk</code> → mở <code>tFolderAudit.exe &quot;&lt;thư mục&gt;&quot; --page &lt;trang&gt;</code>; thư mục không' +
    ' có → lỗi <code class="s">not_found</code>) · <code class="s">tfa.downloads</code> (thư mục Tải về, trang <code class="s">files</code>) · <code class="s">tkit.open</code> (trang mở th' +
    'ẳng không quét: <code class="s">access</code>, <code class="s">growth</code>, <code class="s">tempaccess</code>, <code class="s">migrate</code>, <code class="s">canary</code>, <code class="s">revi' +
    'ew</code>, <code class="s">openfiles</code>, <code class="s">permfix</code>, <code class="s">copy</code>) · <code class="s">tkit.status</code> (lần quét gần nhất). Chương trình nhận chỉ' +
    ' mở app – không quét, không đọc tệp.</li></ul>' + #10 +
    '<h2 id="m15">15. Docker</h2>' + #10 +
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
    '<h2 id="m16">16. Biến môi trường</h2>' + #10 +
    '<table><tr><th>Biến</th><th>Tác dụng</th></tr><tr><td><code class="s">TFA_LANG</code></td><td><code class="s">vi</code> / <code class="s">en</code></td></tr><tr><td><code class="s">TFA_CONFIG</co' +
    'de></td><td>thư mục cấu hình cố định</td></tr><tr><td><code class="s">TFA_PORT</code>, <code class="s">TFA_DATA</code>, <code class="s">TFA_REPORTS</code>, <code class="s">TFA_PASSWORD</cod' +
    'e></td><td>bản máy chủ</td></tr><tr><td><code class="s">TFA_MCP_TOKEN</code></td><td>token MCP của bản máy chủ (trợ lý AI – mục 14)</td></tr><tr><td><code class="s">TFA_SMTP_HOST</c' +
    'ode> … <code class="s">TFA_SMTP_TO</code></td><td>ghi đè cấu hình email (mục 8)</td></tr><tr><td><code class="s">TFA_EXPERIMENTAL=1</code></td><td>bật tính năng thử nghiệm (nguồn qu' +
    'ét từ xa)</td></tr><tr><td><code class="s">TFA_REMOTE_PASSWORD</code></td><td>mật khẩu cho <code class="s">--remote-save</code></td></tr><tr><td><code class="s">TFA_LICENSE</code></td><td>mã k' +
    'ích hoạt Pro (mã dài hoặc đường dẫn file <code class="s">.lic</code>) – tiện cho Docker / NAS</td></tr></table>' + #10 +
    '<h2 id="m17">17. Công thức hay dùng</h2>' + #10 +
    '<table><tr><th>Việc</th><th>Lệnh</th></tr><tr><td>Báo cáo dung lượng hằng tuần cho lãnh đạo, gửi email</td><td><code>--scan &quot;\\fs01\Data&quot; --profile &quot;Tóm tắt cho l' +
    'ãnh đạo&quot; --pdf &quot;D:\BaoCao\{name}_{date}.pdf&quot; --mail always</code></td></tr><tr><td>Mỗi phòng ban một báo cáo</td><td><code>--scan &quot;\\fs01\Data&quot; --units &quot;*&quot' +
    '; --split unit --pdf &quot;D:\BaoCao\{unit}_{date}.pdf&quot;</code></td></tr><tr><td>Tìm file Outlook (.pst) lớn</td><td><code>--scan &quot;\\fs01\Users&quot; --find &quot;ext=pst; size&gt;=2GB&quo' +
    't; --find-csv D:\BaoCao\pst.csv</code></td></tr><tr><td>File không ai sửa hơn 3 năm</td><td><code>--scan &quot;\\fs01\Data&quot; --find &quot;age&gt;=1095&quot; --find-csv D:\BaoCao\cu.csv</code>' +
    '</td></tr><tr><td>Cảnh báo mã độc tống tiền mỗi giờ</td><td>lịch mỗi giờ: <code>--scan &quot;\\fs01\Data&quot; --alerts --mail alert --no-history</code></td></tr><tr><td>Kiểm tr' +
    'a quyền thư mục mỗi quý</td><td><code>--perm &quot;\\fs01\Data&quot; --perm-profile &quot;Kiểm tra quý&quot; --xlsx &quot;D:\BaoCao\quyen_{date}.xlsx&quot;</code></td></tr><tr><td>Kiểm tr' +
    'a bản sao lưu còn nguyên</td><td><code class="s">--verify &quot;E:\Backup\danhmuc_sha256.csv&quot;</code> (mã 3 = có khác biệt)</td></tr><tr><td>Sơ đồ thư mục dán vào tài liệu</t' +
    'd><td><code>--scan &quot;\\fs01\Data&quot; --tree-txt D:\cay.txt --tree-depth 3 --tree-unicode</code></td></tr></table></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;

const
  CLI_GUIDE_DOC_VI: string =
    'H1	Hướng dẫn sử dụng dòng lệnh – tFolderAudit' + #10 +
    'P	Bản dòng lệnh làm được gần hết việc của giao diện: quét dung lượng, xuất báo cáo, kiểm tra phân quyền, bảo mật, file trùng lặp, gửi email, và các công c' +
    'ụ thư mục. Dùng để **chạy theo lịch** (Task Scheduler, cron), chạy trên **máy chủ / NAS không có màn hình**, hoặc gọi từ **script** (PowerShell, batch, bash).' + #10 +
    'P	Xem nhanh mọi tham số: `tFolderAudit-cli.exe --help`. Tài liệu này giải thích theo từng việc, kèm ví dụ.' + #10 +
    'H2	m1	1. Bắt đầu' + #10 +
    'H3		Chạy file nào' + #10 +
    'TR	Máy	Lệnh	Ghi chú' + #10 +
    'TR	Windows	`tFolderAudit-cli.exe`	nằm cạnh `tFolderAudit.exe` trong gói portable – **nên dùng trong script**: chờ chạy xong và trả mã thoát' + #10 +
    'TR	Windows	`tFolderAudit.exe --scan …`	cũng chạy được, nhưng là chương trình giao diện nên script không chờ / không đọc được mã thoát' + #10 +
    'TR	Linux / NAS (gói SPK)	`tfolderaudit`	' + #10 +
    'TR	Docker	`docker run --rm … tfolderaudit <tham số>`	xem mục 15' + #10 +
    '/T' + #10 +
    'P	Trên Windows nên **chạy với quyền quản trị** (*Run as administrator*) khi quét ổ / chia sẻ của cả công ty: app bật quyền sao lưu (*Backup privilege*) để đọc được' +
    ' cả thư mục bị chặn quyền – vẫn **chỉ đọc**, không đổi quyền.' + #10 +
    'H3		Quy tắc chung' + #10 +
    'LI	Đường dẫn có khoảng trắng phải đặt trong **ngoặc kép**: `--scan "D:\Du an"`.' + #10 +
    'LI	Chia sẻ mạng ghi dạng UNC: `"\\fs01\Data"` (không cần ánh xạ ổ đĩa).' + #10 +
    'LI	**Mẫu tên file** trong `--html`, `--pdf`, `--csv`…: `{name}` tên thư mục quét · `{date}` ngày (yyyy-mm-dd) · `{time}` giờ · `{host}` tên máy. VD `--pdf "D:\BaoCao\{name}_{date}.pd' +
    'f"` → `Data_2026-12-08.pdf`. Thư mục đích chưa có thì tự tạo.' + #10 +
    'LI	**Ngôn ngữ** báo cáo & thông báo: `--lang vi` · `--lang en` (hoặc biến môi trường `TFA_LANG`).' + #10 +
    'LI	**Hồ sơ báo cáo** tạo trong giao diện (nút *Hồ sơ báo cáo*) dùng được ở dòng lệnh: `--profile "<tên>"`. Liệt kê: `--list-profiles`. Tham số ghi trên dòng lệnh **g' +
    'hi đè** hồ sơ.' + #10 +
    'LI	Cấu hình (hồ sơ, bộ nguồn, email, kết nối…) dùng chung với giao diện: bản portable (thư mục exe ghi được, không nằm trong Program Files) lưu ngay cạnh exe; bản' +
    ' cài lưu ở `%APPDATA%\tinsoftware\tFolderAudit` (Windows), `~/.config/tFolderAudit` (Linux). Đổi bằng biến môi trường `TFA_CONFIG=<thư mục>`.' + #10 +
    'H3		Mã thoát (dùng trong script)' + #10 +
    'TR	Mã	Ý nghĩa' + #10 +
    'TR	0	xong' + #10 +
    'TR	1	có lỗi (không đọc được thư mục, gửi email lỗi, có file chép lỗi…)' + #10 +
    'TR	2	sai tham số / thiếu cấu hình / tính năng đang khoá' + #10 +
    'TR	3	so sánh / kiểm tra danh mục: **có khác biệt** · chuỗi sao lưu (`--dup-mode series`): **có chuỗi cần chú ý** · `--type-real`: **có file đổi đuôi / giả dạng / không ' +
    'khớp**' + #10 +
    'TR	10	`--check-update`: có bản mới' + #10 +
    '/T' + #10 +
    'P	PowerShell: `& .\tFolderAudit-cli.exe --scan … ; if ($LASTEXITCODE -ne 0) { … }` · batch: `if errorlevel 1 …` · bash: `$?`.' + #10 +
    'H2	m2	2. Quét dung lượng & xuất báo cáo' + #10 +
    'P	Lệnh cơ bản: `--scan <thư mục>` + ít nhất một kiểu xuất (`--html`, `--pdf`, `--csv`, `--tree-txt`, `--find`…).' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\BaoCao\{name}_{date}.pdf"' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\ --html D:\BaoCao\o-D.html --csv D:\BaoCao\o-D.csv' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf"' + #10 +
    '/C' + #10 +
    'TR	Tham số	Tác dụng' + #10 +
    'TR	`--html <file>` · `--pdf <file>`	báo cáo trình bày theo hồ sơ' + #10 +
    'TR	`--csv <file>`	toàn bộ cây thư mục (mở bằng Excel); có nhóm dữ liệu thì thêm `<tên>_units.csv`' + #10 +
    'TR	`--tree-txt <file>`	sơ đồ cây dạng chữ (như lệnh `tree /A`); `--tree-files` gồm cả file · `--tree-depth <n>` · `--tree-size` · `--tree-by-size` · `--tree-unicode`' + #10 +
    'TR	`--threads <n>`	số luồng quét (mặc định: ổ mạng 12, ổ trên máy 4)' + #10 +
    'TR	`--exclude "<mẫu;…>"`	bỏ qua thư mục, VD `"node_modules;.git;$RECYCLE.BIN"` (NAS Synology: `"#recycle;@eaDir;#snapshot"`)' + #10 +
    'TR	`--compare last|<file .tfs>|none`	so với lần quét trước (mặc định `last`)' + #10 +
    'TR	`--no-history`	không lưu lần quét này vào lịch sử' + #10 +
    'TR	`--no-trend`	bỏ mục *Xu hướng dung lượng & dự báo đầy ổ*' + #10 +
    'TR	`--owners`	thêm mục *Dung lượng theo chủ sở hữu* (đọc chủ sở hữu từng file – chậm)' + #10 +
    'TR	`--with-perm`	thêm mục *Dung lượng & phân quyền* (chỉ đọc) · `--perm-depth <n>` · `--perm-profile <tên>`' + #10 +
    'TR	`--manifest`	xuất kèm danh mục SHA-256 (`<tên>_sha256.csv` + `<tên>.sha256`) – đọc nội dung từng file, chậm · PRO' + #10 +
    '/T' + #10 +
    'H3		Nhóm dữ liệu (phòng ban, dự án…)' + #10 +
    'P	`--units` gom thư mục thành nhóm để báo cáo theo phòng ban. Đường dẫn tương đối so với thư mục quét, ngăn cách `;`:' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf D:\BaoCao\data.pdf ^' + #10 +
    'C	  --units "Ke toan = Phòng Kế toán | Khối Văn phòng; Kinh doanh\* ; Du an\2026\*"' + #10 +
    '/C' + #10 +
    'LI	`*` = mỗi thư mục con là một nhóm; `= Tên hiển thị`; `| Khối` = gộp nhóm thành khối.' + #10 +
    'LI	Nhóm nằm trong nhóm khác: mặc định **trừ** dung lượng nhóm con khỏi nhóm cha (mỗi byte tính một lần); `--units-gross` = không trừ · `--units-net` = trừ.' + #10 +
    'LI	`--scope units` = báo cáo chỉ tính trên các nhóm dữ liệu · `--scope all` = toàn bộ thư mục.' + #10 +
    'H3		Tách báo cáo' + #10 +
    'TR	Tham số	Tác dụng' + #10 +
    'TR	`--split unit`	mỗi nhóm dữ liệu một báo cáo (`{unit}` trong tên file), kèm báo cáo tổng' + #10 +
    'TR	`--split group`	mỗi khối một báo cáo' + #10 +
    'TR	`--split none`	không tách' + #10 +
    'TR	`--no-summary`	khi tách: bỏ báo cáo tổng' + #10 +
    'TR	`--one-file`	khi tách: gộp một file – tổng quan trước, từng nhóm ở các trang sau (`--separate-files` = nhiều file)' + #10 +
    '/T' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Theo phòng ban" --split unit --pdf "D:\BaoCao\{unit}_{date}.pdf"' + #10 +
    '/C' + #10 +
    'H3		Trình bày & thông tin báo cáo' + #10 +
    'LI	Phông, khổ giấy: `--font "Exo 2"` (`--font-body` / `--font-head` riêng) · `--font-size 10` · `--paper A4|A3|A5|Letter` · `--landscape` · `--margin 15` · `--color #2563EB`.' + #10 +
    'LI	Ô chữ: `--title`, `--subtitle`, `--doc-no "BC-{year}-01/CNTT"`, `--report-date`, `--date-style 0|1|2`, `--to`, `--classif "Nội bộ"`, `--org`, `--author`, `--footer`. Mẫu dùng được: `{' +
    'name} {date} {day} {month} {quarter} {year} {host}`.' + #10 +
    'LI	`--hide-tech` ẩn thông tin kỹ thuật (máy, tài khoản, thời gian quét) · `--clean` báo cáo sạch (không ghi tên / logo app – PRO).' + #10 +
    'H2	m3	3. Tìm file theo điều kiện' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --find "ext=pst,ost; size>=1GB" --find-csv D:\BaoCao\pst.csv' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --find "age>=365; path=Luu tru" --find-csv D:\BaoCao\cu.csv' + #10 +
    '/C' + #10 +
    'P	Điều kiện ngăn cách `;` (tất cả phải đúng): `name=` `notname=` (mặt nạ `*` `?`) · `ext=` (nhiều đuôi cách `,`) · `path=` · `size>=` `size<` (`500KB`, `1GB`) · `age>=` `ag' +
    'e<=` (số ngày từ lần sửa cuối) · `after=` `before=` (`yyyy-mm-dd`) · `attr=` `noattr=` (`R H S A C E O L`). Không có `--find-csv` thì chỉ in tóm tắt.' + #10 +
    'H3		Theo loại – video, ảnh, nhạc… và nhận diện loại thật (PRO)' + #10 +
    'C	rem mọi video + ảnh (theo đuôi, miễn phí)' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --type video,image --type-csv D:\BaoCao\video-anh.csv' + #10 +
    'C	rem nhận diện loại thật: chỉ ghi file có vấn đề (đuôi sai, không đuôi, giả dạng, nội dung không khớp)' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --type-real --type-issues --type-csv D:\BaoCao\loai-that.csv' + #10 +
    '/C' + #10 +
    'P	`--type` = `video image audio doc sheet slide pdf ebook archive disk backup email db exe script code font design other` (nhiều nhóm cách `,`; bỏ trống = mọi nhóm) · `--type-real` (PRO) ' +
    'đọc 64 KB đầu mỗi file · `--type-issues` chỉ ghi file có vấn đề · có vấn đề → mã thoát **3**. Trong `--find` dùng được `type=video,image` (theo đuôi).' + #10 +
    'H2	m4	4. File trùng lặp' + #10 +
    'P	Chỉ **báo cáo** – dòng lệnh không xoá / dời file (xử lý trong giao diện, thẻ Tìm file › Trùng lặp).' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --dup-html D:\BaoCao\trung.html --dup-csv D:\BaoCao\trung.csv --dup-min 1MB' + #10 +
    '/C' + #10 +
    'P	`--dup-min <cỡ>` (mặc định 500KB) · `--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other` · `--dup-keep oldest|newest|shortest|<thư mục ưu tiên>` (bản đ' +
    'ề xuất giữ lại) · `--no-dup-cache`.' + #10 +
    'H3		Kiểu tìm – trùng tên, tên gần giống, chuỗi bản sao lưu (PRO)' + #10 +
    'C	rem trùng tên ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt)' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --dup-mode name --dup-html D:\BaoCao\trung-ten.html' + #10 +
    'C	rem tên gần giống: "Báo cáo Q3 (1).docx", "bao_cao_q3 - Copy.docx", "Bao cao Q3 final.docx"…' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --dup-mode similar --dup-sim 80 --dup-csv D:\BaoCao\gan-giong.csv' + #10 +
    'C	rem chuỗi bản sao lưu: giữ 7 bản mới nhất mỗi chuỗi, báo bản ngoài chính sách + sức khoẻ sao lưu' + #10 +
    'C	tFolderAudit-cli.exe --scan E:\Backup --dup-mode series --dup-policy 7d,4w,12m,2y --dup-html D:\BaoCao\saoluu.html --mail alert' + #10 +
    '/C' + #10 +
    'TR	`--dup-mode`	Tìm gì	Đọc nội dung' + #10 +
    'TR	`content` (mặc định)	giống từng byte	có (băm xxHash64)' + #10 +
    'TR	`name`	cùng tên file ở **thư mục khác nhau**; ghi rõ cùng / khác cỡ	không' + #10 +
    'TR	`similar`	tên gần giống sau khi bỏ dấu, hoa thường, ký tự ngăn cách, đuôi bản sao (`Copy`, `(1)`, `final`, `_v2`…) – cùng đuôi file	không' + #10 +
    'TR	`series`	cùng gốc tên, khác **mốc thời gian** (`2026-12-01`, `20261201`, `01-12-2026_2300`…) hoặc **số phiên bản** (`_v2`, `(3)`, `.001`, `.bak`)	không' + #10 +
    '/T' + #10 +
    'LI	`--dup-sim <50–100>` (mặc định 85) – độ giống tên cho `similar`.' + #10 +
    'LI	`--dup-policy` – chính sách giữ của `series`: `keep:N` (N bản mới nhất) · `age:<ngày>,<tối thiểu>` · GFS `7d,4w,12m,2y` (bản mới nhất mỗi ngày / tuần / tháng / năm' +
    '). Bản **ngoài chính sách** = bản có thể dọn; dung lượng giải phóng được = tổng cỡ.' + #10 +
    'LI	**Sức khoẻ sao lưu** (`series`): bản mới nhất quá cũ so với nhịp thường lệ (lịch sao lưu có thể đã ngừng), thiếu lần sao lưu, bản nhỏ bất thường (< 50%' +
    ' thường lệ – có thể hỏng) → mã thoát **3**, kèm `--mail` thì gửi cảnh báo *Sức khoẻ sao lưu*.' + #10 +
    'LI	`--dup-across-dirs` – gộp chuỗi cùng tên ở mọi thư mục (mặc định mỗi thư mục một chuỗi).' + #10 +
    'LI	`--dup-sort waste|name|size|date|count|path` – thứ tự nhóm trong báo cáo.' + #10 +
    'LI	Kiểu theo tên mặc định không giới hạn cỡ tối thiểu (`--dup-min` vẫn dùng được). Nhóm đánh dấu *Không phải trùng* trong giao diện (`dup-ignore.txt`) được b' +
    'ỏ qua cả ở dòng lệnh.' + #10 +
    'LI	Chạy định kỳ: **Cài đặt › Lịch & tác vụ › Lịch mới › Kiểm tra chuỗi sao lưu**.' + #10 +
    'H2	m5	5. Bảo mật & tuân thủ (chỉ đọc)' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --sec-html D:\BaoCao\baomat.html --sec-csv D:\BaoCao\baomat.csv' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --sec-html D:\BaoCao\baomat.html --sec-deep' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --open-csv D:\BaoCao\dang-mo.csv' + #10 +
    '/C' + #10 +
    'P	Kiểm tra: dấu hiệu mã độc tống tiền, file mã hoá EFS, CLSID, file ẩn, đường dẫn quá dài, tên lỗi; ổ đĩa (BitLocker, Shadow Copy, hạn mức) và chia sẻ SMB. `--s' +
    'ec-deep` đọc thêm luồng dữ liệu phụ (ADS), người dùng EFS, `desktop.ini`, chủ sở hữu – chậm hơn. `--no-volume` bỏ phần ổ đĩa & chia sẻ. `--open-csv` liệt kê fil' +
    'e đang mở (ai mở, đọc / ghi) – **không** đóng file.' + #10 +
    'H3		Sức khoẻ ổ đĩa (S.M.A.R.T.)' + #10 +
    'C	tFolderAudit-cli.exe --disk-health' + #10 +
    'C	tFolderAudit-cli.exe --disk-health --json' + #10 +
    'C	tFolderAudit-cli.exe --disk-health --html D:\BaoCao\o-cung.html --csv D:\BaoCao\o-cung.csv --mail alert' + #10 +
    '/C' + #10 +
    'P	Đọc S.M.A.R.T. mọi ổ vật lý (HDD, SSD SATA, NVMe, ổ USB qua cầu SAT) – **chỉ đọc**, không self-test. Windows: chạy bằng quyền quản trị. Linux / NAS / Docker: cần `s' +
    'martctl` (smartmontools) và root (Docker: `--privileged` hoặc `--device /dev/sda`). In trạng thái **Tốt / Cần chú ý / Nguy hiểm**, tuổi thọ, nhiệt độ, giờ chạy, dữ liệu ' +
    'đã ghi / TBW, các phát hiện và **kết luận bằng lời**. `--json` cho script / giám sát. Mã thoát: `0` mọi ổ tốt · `3` có ổ cần chú ý / nguy hiểm · `1` không đọc ' +
    'được ổ nào. PRO: `--html` / `--csv` báo cáo, xu hướng & dự báo (lịch sử ở `<thư mục cấu hình>/disk-health/`), `--alerts` / `--mail [always|alert]` cảnh báo (ổ nguy hi' +
    'ểm = KHẨN, cần chú ý, lỗi mới phát sinh, đã ghi ≥ 90 % mức bảo hành hoặc dự báo chạm trong 90 ngày). Mức ghi bảo hành tự nhập: `disk-health.ini`, mục `[tbw]`, ' +
    '`serial=TB`. Chạy định kỳ: **Lịch & tác vụ › Lịch mới › Sức khoẻ ổ đĩa**.' + #10 +
    'H3		Thùng rác' + #10 +
    'C	tFolderAudit-cli.exe --recycle-bin' + #10 +
    'C	tFolderAudit-cli.exe --recycle-bin --all-users --json' + #10 +
    'C	tFolderAudit-cli.exe --empty-recycle-bin --older-than 30' + #10 +
    'C	tFolderAudit-cli.exe --empty-recycle-bin --older-than 30 --all-users --yes --mail alert' + #10 +
    'C	tFolderAudit-cli.exe --recycle-bin --path "\\fs01\Data" --alerts --max-gb 50 --max-pct 10' + #10 +
    '/C' + #10 +
    'P	`--recycle-bin` in dung lượng, số mục, mục cũ nhất của Thùng rác từng ổ (`--json` cho script). `--empty-recycle-bin` **xoá vĩnh viễn** – thiếu `--yes` chỉ chạy thử ' +
    '(in sẽ xoá bao nhiêu); `--drive D:` chỉ một ổ. PRO: `--all-users` (mọi tài khoản – chạy bằng quyền quản trị), `--others` (liệt kê tên mục của người khác), `--pat' +
    'h` (máy chủ `\\srv\share` → Thùng rác cục bộ của máy chủ qua `\\srv\X$`; NAS `#recycle` / `@Recycle` / `.recycle`), `--older-than <ngày>`, `--alerts` (mã thoát 3 khi Thùng rác m' +
    'ột ổ ≥ `--max-gb` hoặc ≥ `--max-pct` % dung lượng ổ), `--mail`. Mọi lần làm trống ghi `recycle-log.csv`. Chạy định kỳ: **Lịch & tác vụ › Làm trống Thùng rác**.' + #10 +
    'H3		Tìm nhanh theo tên' + #10 +
    'C	tFolderAudit-cli.exe --quick-find "hop dong ext:pdf"' + #10 +
    'C	tFolderAudit-cli.exe --quick-find "*.bak size:>1gb" --drive D: --limit 500 --json' + #10 +
    'C	tFolderAudit-cli.exe --quick-find "path:KeToan folder: 2026"' + #10 +
    '/C' + #10 +
    'P	Tìm file / thư mục theo tên trên cả ổ, không cần quét. Windows + NTFS + chạy bằng quyền quản trị: đọc MFT qua nhật ký USN (vài giây cho cả triệu file); khác: duy' +
    'ệt thư mục. Mặc định mọi ổ cố định; `--drive` một ổ / thư mục. Cú pháp: các từ (phải có đủ, không phân biệt hoa thường, gõ không dấu được) · `"cả' +
    ' cụm"` · `*.bak` · `ext:pdf,docx` · `path:<chữ>` · `folder:` / `file:` · `size:>1gb` / `size:<10kb` · `modified:>2026-01-01` · `!từ` (loại trừ). Mã thoát `0` có kết quả · `1` ' +
    'không có.' + #10 +
    'H3		Khôi phục file bị ẩn (USB bị virus shortcut)' + #10 +
    'C	tFolderAudit-cli.exe --usb-check E:\' + #10 +
    'C	tFolderAudit-cli.exe --usb-fix E:\ --quarantine' + #10 +
    'C	tFolderAudit-cli.exe --usb-fix E:\ --quarantine --yes' + #10 +
    'C	tFolderAudit-cli.exe --usb-undo "%APPDATA%\tFolderAudit\usb-fix\unhide-20261215-101500.csv"' + #10 +
    '/C' + #10 +
    'P	`--usb-check` (chỉ đọc, `--json`): thư mục / file bị bật Ẩn + Hệ thống, shortcut giả (trùng tên thư mục bị ẩn hoặc chạy cmd / wscript / rundll32 / powershell / scrip' +
    't), `autorun.inf`, script ở gốc ổ – mã thoát `3` khi có. `--usb-fix` bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc, `--quarantine` cách ly thêm shortcut giả / autorun / script (' +
    'không xoá thẳng); thiếu `--yes` chỉ chạy thử. Mỗi lần sửa in tệp nhật ký – `--usb-undo <nhật ký>` hoàn tác. Không phải phần mềm diệt virus: quét lại USB bằn' +
    'g Windows Security.' + #10 +
    'H3		Sao lưu, khôi phục & sửa quyền' + #10 +
    'C	tFolderAudit-cli.exe --perm-backup "D:\Data" --out "E:\Backup\data-acl.tfaacl"' + #10 +
    'C	tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl"' + #10 +
    'C	tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl" --root "F:\Data" --owner --yes' + #10 +
    'C	tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op inherit' + #10 +
    'C	tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op orphans --tree --yes' + #10 +
    '/C' + #10 +
    'P	`--perm-backup` lưu chủ sở hữu + quyền (ACL) cả cây (`--files` cả file, `--sacl` nhật ký kiểm soát – quyền quản trị) vào `.tfaacl` kèm tệp `.icacls` – khôi phục ' +
    'được bằng lệnh có sẵn `icacls "<thư mục cha>" /restore <tệp>.icacls` không cần tFolderAudit (Linux: ACL POSIX qua `getfacl` / `setfacl`). `--perm-restore` liệt kê mục khác b' +
    'ản sao lưu (mã thoát `3`); `--yes` khôi phục đúng các mục đó (`--root` sang thư mục khác, `--owner` cả chủ sở hữu). `--perm-fix --op inherit | reset | orphans | takeown` (Wi' +
    'ndows): bật kế thừa · đặt lại mục con chỉ nhận quyền kế thừa (như `icacls /reset /t`) · xoá tài khoản không xác định · nhận quyền sở hữu cho Administrators;' +
    ' thiếu `--yes` chỉ chạy thử; có `--yes` thì **tự sao lưu** quyền hiện tại trước (in lệnh hoàn tác). PRO: `--tree`, `--op reset`. Chạy định kỳ: **Lịch & tác vụ ›' +
    ' Sao lưu quyền** (PRO). Mọi thay đổi ghi `perm-fix-log.csv`.' + #10 +
    'H3		Kiểm tra truy cập & quyền tạm thời' + #10 +
    'C	tFolderAudit-cli.exe --access-check "\\fs01\Data\Ke toan" --user CONGTY\lan.nguyen' + #10 +
    'C	tFolderAudit-cli.exe --grant "\\fs01\Data\Kiem toan 2026" --user CONGTY\kiemtoan --level read --days 7 --reason "Kiểm toán 2026" --yes' + #10 +
    'C	tFolderAudit-cli.exe --temp-access-list' + #10 +
    'C	tFolderAudit-cli.exe --temp-access-revoke 261215101530123' + #10 +
    '/C' + #10 +
    'P	`--access-check` in quyền hiệu lực (chia sẻ + NTFS + mọi nhóm + Từ chối + kế thừa), chỗ đang chặn và các mục quyền khớp (`--json`; mã thoát `3` = không vào đư' +
    'ợc). `--grant … --level read|modify` thêm một mục quyền (ghi nhật ký); thiếu `--yes` chỉ chạy thử; có `--days N` là **quyền tạm thời** (PRO) – lịch *Thu hồi quyền' +
    ' tạm thời* (`--temp-access-due`, mỗi giờ) tự thu hồi, email nhắc trước 1 ngày.' + #10 +
    'H3		Rà soát quyền định kỳ (Access review)' + #10 +
    'C	tFolderAudit-cli.exe --access-review "\\fs01\Data" --days 14 --send' + #10 +
    'C	tFolderAudit-cli.exe --access-review-list' + #10 +
    'C	tFolderAudit-cli.exe --access-review-import RaSoatQuyen_KeToan.csv' + #10 +
    'C	tFolderAudit-cli.exe --access-review-apply --yes' + #10 +
    'C	tFolderAudit-cli.exe --access-review-minutes --out bien-ban.html' + #10 +
    '/C' + #10 +
    'P	`--access-review <thư mục>` lập một đợt: mỗi thư mục con (hoặc `--units "A;B\*"`) là một nhóm, liệt kê tài khoản / nhóm có quyền. `--send` (PRO) gửi mỗi nhóm cho ' +
    'người nhận của nhóm kèm CSV để điền **GIỮ / THU HỒI**; `--if-due 3` chỉ lập đợt mới khi đợt gần nhất đã quá 3 tháng (lịch *Rà soát quyền định kỳ* dùn' +
    'g). `--access-review-apply` (PRO) thu hồi các mục THU HỒI – tự sao lưu quyền trước; thiếu `--yes` chỉ chạy thử (mã thoát 2). `--access-review-minutes` ghi biên bản HTML. ' +
    'Không ghi mã đợt = đợt gần nhất.' + #10 +
    'H3		Bẫy mã độc tống tiền (file mồi)' + #10 +
    'C	tFolderAudit-cli.exe --canary-place "\\fs01\Data\Ke toan"' + #10 +
    'C	tFolderAudit-cli.exe --canary-check' + #10 +
    'C	tFolderAudit-cli.exe --canary-watch 59' + #10 +
    'C	tFolderAudit-cli.exe --canary-list --json' + #10 +
    'C	tFolderAudit-cli.exe --canary-rearm' + #10 +
    '/C' + #10 +
    'P	`--canary-place` đặt 2 file mồi (tên đứng đầu / cuối danh sách); `--canary-check` kiểm tra một lần – mã thoát `3` = file mồi bị sửa / xoá / đổi tên (ghi nhật k' +
    'ý `canary-log.csv`); `--canary-watch <phút>` (PRO) canh liên tục, kiểm tra mỗi 30 giây, gửi email khẩn và (nếu bật) ngắt phiên SMB người nghi ngờ – lịch *Bẫy mã độ' +
    'c tống tiền* chạy mỗi giờ. `--canary-rearm` đặt lại sau sự cố; `--canary-remove <thư mục|all>`.' + #10 +
    'H3		Tăng trưởng gần đây (ai vừa làm đầy ổ?)' + #10 +
    'C	tFolderAudit-cli.exe --recent-growth D:\ --hours 24' + #10 +
    'C	tFolderAudit-cli.exe --recent-growth "\\fs01\Data" --hours 168 --alert-gb 100 --html tang-truong.html --mail alert' + #10 +
    '/C' + #10 +
    'P	File mới / to lên trong N giờ qua theo chủ sở hữu và thư mục + file lớn nhất. Windows NTFS + quyền quản trị: nhật ký USN (vài giây); khác: duyệt theo ngày sửa. `-' +
    '-alert-gb N`: mã thoát `3` khi một người thêm ≥ N GB. PRO: `--html`, `--mail`, lịch *Tăng trưởng gần đây*.' + #10 +
    'H3		Tài liệu bàn giao máy chủ file, chuyển máy chủ, chi phí lưu trữ' + #10 +
    'C	tFolderAudit-cli.exe --handover D:\Data --html ho-so.html' + #10 +
    'C	tFolderAudit-cli.exe --migrate-check --src D:\Data --dst "\\fs-moi\E$\Data"' + #10 +
    'C	tFolderAudit-cli.exe --migrate-verify --src D:\Data --dst "\\fs-moi\E$\Data"' + #10 +
    'C	tFolderAudit-cli.exe --cost-set 250000 --copies 3 --currency ₫' + #10 +
    '/C' + #10 +
    'P	`--handover` tạo tài liệu bàn giao máy chủ file (ổ, chia sẻ & quyền chia sẻ, hạn mức, thư mục chính, lịch, quyền tạm thời, ghi chú bàn giao). `--migrate-check` / `' +
    '--migrate-verify` chạy bước kiểm tra trước / xác minh của trợ lý chuyển máy chủ (mã thoát `3` = có chặn / khác biệt). `--cost-set` lưu đơn giá / TB / tháng để tín' +
    'h chi phí ước tính trong báo cáo (0 = tắt).' + #10 +
    'H2	m6	6. Ma trận phân quyền (chỉ đọc)' + #10 +
    'C	tFolderAudit-cli.exe --perm "\\fs01\Data" --depth 3 --html D:\BaoCao\quyen.html --xlsx D:\BaoCao\quyen.xlsx' + #10 +
    'C	tFolderAudit-cli.exe --perm "\\fs01\Data" --perm-profile "Kiểm tra quý" --html "D:\BaoCao\quyen_{date}.html"' + #10 +
    '/C' + #10 +
    'TR	Tham số	Tác dụng' + #10 +
    'TR	`--depth <n>`	số level (thư mục gốc = 1, mặc định 3) · `--depth-at "Ke toan=4;Du an\2026=5"` sâu riêng từng nhánh' + #10 +
    'TR	`--skip-dirs` · `--skip-users`	loại thư mục (cả nhánh) / tài khoản khỏi phạm vi kiểm tra' + #10 +
    'TR	`--hide-dirs` · `--hide-users`	ẩn khỏi bảng (vẫn kiểm tra) · `--hide-cols name;dept;note`' + #10 +
    'TR	`--usermap <file.csv>`	`tài khoản;họ tên;phòng ban` – thay tên hiển thị' + #10 +
    'TR	`--codes icacls|custom|"R1=R/RX:Chỉ đọc;RW=M/F:Đọc ghi"`	mã quyền trên bảng' + #10 +
    'TR	`--show-admins`	hiện cả SYSTEM, Administrators, CREATOR OWNER…' + #10 +
    'TR	`--no-ldap`	không tra Active Directory' + #10 +
    'TR	`--with-size`	ghi dung lượng dưới tên từng thư mục' + #10 +
    'TR	`--user-sort account|name` · `--folder-sort az|za`	sắp xếp' + #10 +
    'TR	`--omit legend;includes;groups;changes;risks;details;data`	bỏ phần trong báo cáo' + #10 +
    'TR	`--compare last|<file .tps>|none` · `--no-history`	so với lần kiểm tra trước' + #10 +
    '/T' + #10 +
    'H2	m7	7. Quét nhiều nguồn (PRO)' + #10 +
    'P	Gộp nhiều ổ / thư mục / chia sẻ thành **một cây** – mỗi nguồn một nhánh. Mặc định xuất báo cáo tổng + mỗi nguồn một báo cáo.' + #10 +
    'C	rem bộ nguồn đã lưu trong giao diện (nút Nguồn quét ▾ › Bộ nguồn quét…)' + #10 +
    'C	tFolderAudit-cli.exe --sources "Máy chủ file" --pdf "D:\BaoCao\{unit}_{date}.pdf"' + #10 +
    'C	' + #10 +
    'C	rem hoặc ghi thẳng, ngăn cách |' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data|\\fs02\Projects|E:\Archive" --set-name "Máy chủ file" --html D:\BaoCao\tong.html' + #10 +
    '/C' + #10 +
    'P	`--split none` = chỉ báo cáo tổng. Nguồn không mở được thì vẫn quét các nguồn còn lại và ghi cảnh báo. Xu hướng & so sánh lần quét theo tên bộ (`--set-name`).' + #10 +
    'P	**Nhập danh sách nguồn** (VD tNetKit › *Xuất chia sẻ cho tFolderAudit*, hoặc tự gõ): mỗi dòng một đường dẫn, hoặc CSV lấy cột đầu (`;` `,` tab); dòng tiêu đề' +
    ', dòng `#` và đường dẫn trùng tự bỏ. Lưu bộ nguồn không cần PRO – quét nhiều nguồn mới cần.' + #10 +
    'C	tFolderAudit-cli.exe --import-sources D:\chia-se.csv --name "Chia sẻ LAN"' + #10 +
    'C	tFolderAudit-cli.exe --list-sources' + #10 +
    'C	tFolderAudit-cli.exe --sources "Chia sẻ LAN" --html D:\BaoCao\chia-se.html --with-perm' + #10 +
    '/C' + #10 +
    'P	Bản giao diện mở thẳng: `tFolderAudit.exe --source-file D:\chia-se.csv --name "Chia sẻ LAN"` (lưu rồi quét) hoặc `tFolderAudit.exe --source-set "Chia sẻ LAN"`; thêm `--page perm|f' +
    'iles|tree|types|ages|units|dup|security|volume` để quét xong mở thẻ đó (VD `tFolderAudit.exe "\\NAS01\Public" --page files`).' + #10 +
    'H2	m8	8. Email & cảnh báo theo ngưỡng (PRO)' + #10 +
    'P	Cấu hình máy chủ SMTP, người nhận và ngưỡng một lần ở giao diện: **Cài đặt › Email & cảnh báo** (bản máy chủ: trang Cài đặt).' + #10 +
    'C	rem thử cấu hình email' + #10 +
    'C	tFolderAudit-cli.exe --mail-test --mail-to it@congty.vn' + #10 +
    'C	' + #10 +
    'C	rem quét, luôn gửi báo cáo (đính kèm PDF)' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\BaoCao\{name}_{date}.pdf" --mail always' + #10 +
    'C	' + #10 +
    'C	rem chỉ gửi khi có cảnh báo (ổ sắp đầy, tăng đột biến, vượt hạn mức, mã độc tống tiền)' + #10 +
    'C	tFolderAudit-cli.exe --sources "Máy chủ file" --pdf "D:\BaoCao\{unit}_{date}.pdf" --mail alert --mail-to "it@congty.vn;sep@congty.vn"' + #10 +
    'C	' + #10 +
    'C	rem chỉ kiểm tra ngưỡng, in ra màn hình' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --alerts' + #10 +
    '/C' + #10 +
    'P	`--mail always|alert|never` · `--mail-to "<địa chỉ;…>"` thay người nhận đã lưu. Thư có cảnh báo ở đầu, tóm tắt thay đổi so với lần quét trước (5 thư mục t' +
    'ăng nhiều nhất), báo cáo đính kèm (quá giới hạn dung lượng thì chỉ ghi đường dẫn). Dấu hiệu mã độc tống tiền được đánh dấu **KHẨN** ở tiêu đề và' +
    ' gửi thêm danh sách *Cảnh báo KHẨN gửi thêm tới*.' + #10 +
    'LI	**Chống gửi lặp**: `--mail alert` chỉ gửi khi có cảnh báo **mới**, **nặng hơn** hoặc tới hạn **nhắc lại** (Cài đặt › Email & cảnh báo › Chống làm phiền)' +
    '; cảnh báo đã hết được ghi "đã hết". Khoá theo thư mục quét, đổi bằng `--mail-scope <khoá>`.' + #10 +
    'LI	`--mail-attach link` chỉ ghi đường dẫn báo cáo (không đính kèm) · `--mail-attach none` không nhắc tới file.' + #10 +
    'LI	`--mail-units`: tách báo cáo theo nhóm dữ liệu và gửi mỗi nhóm cho người nhận của nhóm (Cài đặt › Người nhận báo cáo); người nhận chung vẫn nhận bản t' +
    'ổng hợp.' + #10 +
    'LI	Kiểm tra quyền (`--perm`) và kiểm tra SHA-256 (`--verify`) cũng nhận `--alerts` / `--mail`: rủi ro mức cao / trung bình, quyền thay đổi so với lần trước · file bị sử' +
    'a / thiếu / mới so với danh mục.' + #10 +
    'P	Biến môi trường ghi đè cấu hình (tiện cho Docker): `TFA_SMTP_HOST`, `TFA_SMTP_PORT`, `TFA_SMTP_SECURITY` (0 không mã hoá · 1 STARTTLS · 2 SSL), `TFA_SMTP_USER`, `TFA_SMTP_PASSWORD`' +
    ', `TFA_SMTP_FROM`, `TFA_SMTP_TO`.' + #10 +
    'P	**Gửi qua Microsoft 365 (Microsoft Graph – BẢN THỬ NGHIỆM, cần `--experimental`):** không cần máy chủ SMTP / mật khẩu – đăng nhập một lần bằng mã thiết bị (quy' +
    'ền `Mail.Send`), thư gửi từ hộp thư của tài khoản đó. Cần Client ID ứng dụng đăng ký trong Microsoft Entra ID (quyền ủy quyền `Mail.Send`, bật *Allow public client fl' +
    'ows*). Thư qua Graph tối đa 4 MB nên đính kèm giới hạn 2 MB.' + #10 +
    'C	tFolderAudit-cli.exe --experimental --mail-login --client-id <Client ID> --tenant congty.onmicrosoft.com' + #10 +
    'C	tFolderAudit-cli.exe --experimental --mail-test --mail-to it@congty.vn' + #10 +
    'C	rem quay lại SMTP' + #10 +
    'C	tFolderAudit-cli.exe --mail-via smtp' + #10 +
    '/C' + #10 +
    'H2	m9	9. Nguồn quét từ xa – FTP / SFTP / OneDrive / SharePoint (BẢN THỬ NGHIỆM)' + #10 +
    'P	Đang **khoá** mặc định. Bật cho một lần chạy bằng `--experimental`, hoặc bật hẳn ở **Cài đặt › Tính năng thử nghiệm** (hay biến môi trường `TFA_EXPERIMENTA' +
    'L=1`). Chỉ đọc danh sách thư mục & file (tên, dung lượng, ngày sửa) – không tải nội dung file, không sửa gì trên máy chủ. OneDrive / SharePoint là PRO.' + #10 +
    'C	rem tạo kết nối (mật khẩu qua biến môi trường để không lộ trên dòng lệnh)' + #10 +
    'C	set TFA_REMOTE_PASSWORD=mat-khau' + #10 +
    'C	tFolderAudit-cli.exe --remote-save NAS01 --kind ftps --host nas01.congty.local --user baocao --root /data --insecure' + #10 +
    'C	set TFA_REMOTE_PASSWORD=' + #10 +
    'C	' + #10 +
    'C	tFolderAudit-cli.exe --remote-list' + #10 +
    'C	tFolderAudit-cli.exe --experimental --remote-test NAS01' + #10 +
    'C	tFolderAudit-cli.exe --experimental --scan "ftp://NAS01/Ke toan" --html D:\BaoCao\nas01.html' + #10 +
    'C	tFolderAudit-cli.exe --experimental --scan "sftp://baocao@10.0.0.5/srv/data" --csv D:\BaoCao\srv.csv' + #10 +
    '/C' + #10 +
    'LI	Đường dẫn: `<loại>://<tên kết nối hoặc máy>/<thư mục>` – loại: `ftp`, `ftps`, `sftp`, `onedrive`, `sharepoint`. Ghi thẳng máy chủ (không tạo kết nối) thì không ' +
    'có mật khẩu: FTP ẩn danh, SFTP dùng khoá SSH của máy.' + #10 +
    'LI	`--remote-save <tên> --kind …` tạo / sửa: `--host`, `--port`, `--user`, `--password` (nên dùng `TFA_REMOTE_PASSWORD`), `--root`, `--insecure` (FTPS chứng chỉ tự ký), `--hostkey <SHA' +
    '256>` (SFTP), `--site`, `--library`, `--tenant`, `--client-id` (OneDrive / SharePoint). Xoá: `--remote-delete <tên>`.' + #10 +
    'LI	OneDrive / SharePoint đăng nhập bằng **mã thiết bị** trong giao diện (nút *Đăng nhập Microsoft…* ở hộp thoại kết nối); cần Client ID ứng dụng đăng ký trong Mi' +
    'crosoft Entra ID (ứng dụng dùng chung của tinsoftware sẽ có sau).' + #10 +
    'LI	SFTP trên Windows dùng `curl\curl.exe` có sẵn trong gói portable (thư viện SSH libssh2) – giải nén đủ cả thư mục `curl` cạnh `tFolderAudit.exe`. Nên ghi vân tay khoá máy' +
    ' chủ `--hostkey SHA256:…` (lấy bằng `ssh-keyscan <máy> | ssh-keygen -lf -` trên máy tin cậy); để trống thì không kiểm tra khoá máy chủ.' + #10 +
    'LI	Dùng được trong bộ nguồn quét: `--scan "\\fs01\Data|ftp://NAS01/data" --set-name "Tất cả" --experimental`.' + #10 +
    'H2	m10	10. Công cụ thay đổi dữ liệu – luôn chạy thử trước' + #10 +
    'P	Các lệnh dưới đây **có thay đổi dữ liệu**. Luôn chạy với `--dry-run` (chỉ lập kế hoạch, kèm `--plan-csv <file>` để xem danh sách) trước khi chạy thật. Mọi ' +
    'lần chạy thật ghi **nhật ký CSV** và hoàn tác được.' + #10 +
    'H3		Tạo thư mục hàng loạt' + #10 +
    'C	tFolderAudit-cli.exe --mkdirs "Phòng ban" --root "\\fs01\Data" --data D:\ds-phong-ban.csv --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --mkdirs "Phòng ban" --root "\\fs01\Data" --data D:\ds-phong-ban.csv' + #10 +
    '/C' + #10 +
    'P	Chỉ tạo thư mục mới – không xoá, đổi tên hay động tới file / phân quyền. `--no-accent` bỏ dấu · `--no-header`.' + #10 +
    'H3		Sao chép & di chuyển hàng loạt' + #10 +
    'C	tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --dry-run --plan-csv D:\kehoach.csv' + #10 +
    'C	tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --acl --verify' + #10 +
    'C	tFolderAudit-cli.exe --copy "D:\Scan" --dest "\\fs01\Data\Scan" --move --filter "ext=pdf; age>=1"' + #10 +
    'C	tFolderAudit-cli.exe --copy-job "Sao lưu tối"' + #10 +
    'C	tFolderAudit-cli.exe --undo-copy "<nhật ký .csv in ra ở dòng Log:>"' + #10 +
    '/C' + #10 +
    'P	`--move` di chuyển · `--mirror` đồng bộ một chiều (PRO – file thừa ở đích chỉ dời đi khi thêm `--confirm-extras`; `--extras quarantine|recycle|keep`) · `--conflict skip|ne' +
    'wer|diff|always|rename` · `--filter "<điều kiện như --find>"` · `--exclude` · `--acl` giữ quyền NTFS · `--verify` xác minh SHA-256 (PRO) · `--no-backup` · `--subdir` · `--engine auto' +
    '|builtin|robocopy`.' + #10 +
    'H3		Sắp xếp file theo quy tắc' + #10 +
    'C	tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype' + #10 +
    'C	tFolderAudit-cli.exe --organize "Dọn thư mục Scan" --plan-csv D:\kehoach.csv --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --undo-organize "<nhật ký .csv in ra ở dòng Log:>"' + #10 +
    '/C' + #10 +
    'P	Mẫu dựng sẵn: `bytype` (xếp theo loại) · `photos` (ảnh & video theo năm/tháng) · `archive` (file cũ → Lưu trữ) · `cleanup` (file tạm cũ → Thùng rác); `--recurse` gồm ' +
    'thư mục con. `--organize-watch <bộ quy tắc>` theo dõi thư mục, tự sắp xếp khi có file mới (PRO, chạy tới khi bấm Ctrl+C).' + #10 +
    'H3		So sánh thư mục (chỉ đọc)' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --cmp-html D:\BaoCao\so-sanh.html' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --content --cmp-csv D:\BaoCao\khac.csv' + #10 +
    'C	tFolderAudit-cli.exe --verify "E:\Archive\danhmuc_sha256.csv"' + #10 +
    '/C' + #10 +
    'P	`--content` so nội dung (PRO) · `--acl` so quyền NTFS (PRO) · `--list-same` · `--against <danh mục .csv/.sha256>` = kiểm tra theo danh mục · `--verify <danh mục> [--root <thư mục>' +
    '] [--quick]` (PRO). Mã thoát **3** = có khác biệt. Luôn in **kết luận** `ĐÃ ĐỦ` / `CHƯA ĐỦ` (A đã lưu đủ ở B chưa). `--anywhere` (PRO): tìm bản trùng nội dung ở b' +
    'ất kỳ đâu trong B.' + #10 +
    'P	**Xoá ở A các file đã có ở B** (PRO – chỉ file đã xác minh trùng từng byte, đọc lại cả hai bên ngay trước khi xoá, B không bị đụng tới):' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\LuuTru\Data" --anywhere --delete-verified --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\LuuTru\Data" --anywhere --delete-verified quarantine --yes' + #10 +
    'C	tFolderAudit-cli.exe --undo-quarantine "D:\tFolderAudit-CachLy\20261227-090000"' + #10 +
    '/C' + #10 +
    'P	`--delete-verified quarantine|recycle|delete` (mặc định `quarantine`) · chỉ chạy khi kết luận **ĐÃ ĐỦ** – thêm `--partial` để chỉ xử lý phần đã xác minh · `--dry-' +
    'run` chạy thử · `--yes` chạy thật · `--quarantine-dir <thư mục>` · từ chối khi A và B lồng nhau. `--undo-quarantine <nhật ký | thư mục cách ly>` trả file về chỗ cũ (' +
    'dùng cả cho cách ly của Tìm trùng). Mã thoát **3** = có file bỏ qua.' + #10 +
    'H2	m11	11. Chạy theo lịch' + #10 +
    'H3		Lịch & tác vụ (khuyên dùng)' + #10 +
    'P	Tạo lịch trong giao diện: **Cài đặt › Lịch & tác vụ › Lịch mới** – quét dung lượng, kiểm tra quyền, dung lượng + phân quyền, kiểm tra SHA-256, sao chép, s' +
    'ắp xếp. Lịch lưu ở `jobs.ini` (thư mục cấu hình); Task Scheduler chỉ gọi:' + #10 +
    'C	tFolderAudit-cli.exe --list-jobs' + #10 +
    'C	tFolderAudit-cli.exe --job <mã lịch | tên lịch>' + #10 +
    '/C' + #10 +
    'P	Mỗi lần chạy: thư mục `<thư mục lưu>\<yyyy-mm-dd_hhnnss>\` (báo cáo + `run.log`), nhật ký `job-log\<mã>.csv`, giữ N lần gần nhất; không chạy chồng (lịch khác đang' +
    ' chạy thì chờ tới 90 phút); lịch lỗi / lịch khác không chạy đúng hẹn → email (Cài đặt › Email & cảnh báo). Tác vụ Windows tạo bằng XML: **chạy bù khi lỡ gi' +
    'ờ** (máy tắt), không chạy chồng, giới hạn 12 giờ; chọn *Tài khoản khác* để chạy cả khi không đăng nhập (mật khẩu chỉ đưa cho Windows, không lưu).' + #10 +
    'H3		Windows – Task Scheduler (tự tạo)' + #10 +
    'P	Tự tạo bằng `schtasks` (chạy cửa sổ lệnh với quyền quản trị):' + #10 +
    'C	schtasks /Create /TN "tFolderAudit\Quét Data" /SC WEEKLY /D MON /ST 07:00 /RL HIGHEST /F ^' + #10 +
    'C	  /TR "\"C:\Tools\tFolderAudit\tFolderAudit-cli.exe\" --scan \"\\fs01\Data\" --pdf \"D:\BaoCao\{name}_{date}.pdf\" --mail alert"' + #10 +
    '/C' + #10 +
    'P	Tài khoản chạy lịch phải đọc được chia sẻ mạng (thường dùng tài khoản dịch vụ, chọn *Run whether user is logged on or not*).' + #10 +
    'H3		Linux / NAS – cron' + #10 +
    'C	# 7:00 thứ Hai hằng tuần' + #10 +
    'C	0 7 * * 1 /usr/local/bin/tfolderaudit --scan /volume1/data --pdf "/volume1/baocao/{name}_{date}.pdf" --mail alert' + #10 +
    '/C' + #10 +
    'H3		Bản máy chủ có giao diện web (NAS / Docker / Windows Server)' + #10 +
    'C	tFolderAudit-cli.exe --serve --port 8080 --data "D:\Shares" --reports "E:\BaoCao"' + #10 +
    '/C' + #10 +
    'P	Đặt lịch, chọn thư mục, email trên trình duyệt. Biến môi trường: `TFA_PORT`, `TFA_DATA` (nhiều vùng cách `;`), `TFA_REPORTS`, `TFA_CONFIG`, `TFA_PASSWORD` (mật khẩu quả' +
    'n trị ban đầu). Chi tiết: `docs/gd6-nas.md`.' + #10 +
    'H2	m12	12. Kích hoạt Pro' + #10 +
    'P	Các tính năng **PRO** (email & cảnh báo, quét nhiều nguồn, danh mục SHA-256, OneDrive / SharePoint, lập lịch / đồng bộ / xác minh khi sao chép, theo dõi thư mục, so sánh' +
    ' theo nội dung / quyền / tìm ở bất kỳ đâu trong B, xoá ở A các file đã có ở B) được **dùng thử 30 ngày** từ lần chạy đầu. Sau đó cần mã kích hoạt; phần' +
    ' miễn phí vẫn dùng bình thường. Khi tính năng PRO đang khoá, lệnh trả mã thoát **2**.' + #10 +
    'C	rem xem tình trạng + mã máy (mã thoát 0 = Pro đang mở, 2 = đang khoá)' + #10 +
    'C	tFolderAudit-cli.exe --license' + #10 +
    'C	' + #10 +
    'C	rem kích hoạt online bằng mã ngắn (cần Internet – máy chủ đếm số máy)' + #10 +
    'C	tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR' + #10 +
    'C	' + #10 +
    'C	rem máy không ra Internet: xem mã máy, lấy mã dài cho đúng máy này ở tbox.tinsoftware.net/activate/tfolderaudit' + #10 +
    'C	rem (bằng điện thoại / máy khác – nhập mã ngắn + mã máy), rồi kích hoạt bằng mã dài / file .lic' + #10 +
    'C	tFolderAudit-cli.exe --machine-id' + #10 +
    'C	tFolderAudit-cli.exe --activate "D:\tFolderAudit.lic"' + #10 +
    'C	' + #10 +
    'C	rem gỡ mã khỏi máy này (mã online: trả lại 1 chỗ máy để dùng ở máy khác)' + #10 +
    'C	tFolderAudit-cli.exe --deactivate' + #10 +
    '/C' + #10 +
    'LI	Mã **vĩnh viễn**: dùng mãi; được cập nhật bản mới tới *hạn cập nhật* – bản phát hành sau hạn đó khoá PRO (bản cũ vẫn dùng).' + #10 +
    'LI	Mã **theo năm**: hết hạn thì tính năng PRO khoá lại cho tới khi gia hạn.' + #10 +
    'LI	Docker / NAS: đặt `TFA_LICENSE` = mã dài hoặc đường dẫn file `.lic` (gắn file vào container), hoặc nhập ở giao diện web › Cài đặt › Kích hoạt Pro.' + #10 +
    'LI	Kích hoạt online gửi lên máy chủ tinsoftware: mã ngắn, **mã máy** (mã băm, không lộ thông tin phần cứng), tên máy, số phiên bản – không gửi gì về dữ liệu ' +
    'đã quét.' + #10 +
    'H2	m13	13. Cập nhật' + #10 +
    'C	tFolderAudit-cli.exe --check-update' + #10 +
    'C	tFolderAudit-cli.exe --update' + #10 +
    '/C' + #10 +
    'P	`--check-update` trả mã thoát **10** khi có bản mới · `--update` (Windows) tải, kiểm tra SHA-256 và thay file cạnh exe · `--force` cài lại · `--source 1|2|3` chỉ hỏi một ' +
    'nguồn.' + #10 +
    'H2	m14	14. Trợ lý AI – máy chủ MCP (PRO)' + #10 +
    'P	Cho trợ lý AI (Claude Desktop / Claude Code, VS Code Copilot – chế độ Agent, Cursor…) gọi tFolderAudit qua **MCP (Model Context Protocol)** để trả lời bằng số liệu thật:' +
    ' "ổ D đầy vì đâu?", "ai ghi được thư mục Kế toán?", "dọn được bao nhiêu?", "bản sao lưu SQL có đều không?". Trợ lý AI tự chạy chương trình – người dùng' +
    ' không gõ lệnh.' + #10 +
    'P	**Cách nhanh nhất – tự thêm** (khuyên dùng): app › **Cài đặt › Trợ lý AI (MCP)** › *Thêm vào mọi trợ lý AI có trên máy* (hoặc *Thêm / sửa* từng dòng), hoặc' +
    ' dòng lệnh:' + #10 +
    'C	tFolderAudit-cli.exe --mcp-clients' + #10 +
    'C	tFolderAudit-cli.exe --mcp-install all' + #10 +
    'C	tFolderAudit-cli.exe --mcp-install claude-desktop --mcp-roots "D:\Data;\\fs01\share"' + #10 +
    'C	tFolderAudit-cli.exe --mcp-uninstall cursor' + #10 +
    '/C' + #10 +
    'P	Hỗ trợ: `claude-desktop` (cả bản Microsoft Store – app đọc tệp trong `%LOCALAPPDATA%\Packages\Claude_…\LocalCache\Roaming\Claude\`, không phải `%APPDATA%\Claude\`; tFolderAudit g' +
    'hi vào mọi bản tìm thấy) · `claude-code` (qua `claude mcp add --scope user`) · `cursor` · `windsurf` · `antigravity` (`~/.gemini/config/mcp_config.json`) · `gemini-cli` · `vscode` (`mcp.' +
    'json` cấp người dùng) · `cline` · `codex` (`~/.codex/config.toml`) · `lmstudio`. Mỗi lần ghi: sao lưu `<tệp>.bak-tfa-<thời gian>`, giữ nguyên mọi mục khác, tự sửa tệp l' +
    'ỗi do dán thêm khối `{ }` hoặc dán `mcpServers` nhầm vào trong `"preferences"`. Xong: thoát hẳn trợ lý AI rồi mở lại.' + #10 +
    'P	**Trên máy (stdio) – từng bước**' + #10 +
    'P	Cần: tFolderAudit đã giải nén (VD `D:\tFolderAudit\`), bản quyền PRO hoặc đang dùng thử. Lấy đoạn cấu hình đúng đường dẫn máy bạn ở app › **Cài đặt › Tr' +
    'ợ lý AI (MCP)** (nút Sao chép) hoặc `tFolderAudit-cli.exe --mcp-config`.' + #10 +
    'P	*Claude Desktop* (app Claude trên máy tính – gói Free cũng dùng được):' + #10 +
    'OL	1.	Mở Claude Desktop › **Settings › Developer › Edit Config** – mở đúng tệp `claude_desktop_config.json` mà Claude đang dùng (đừng tự tìm tệp trong thư mục AppData –' +
    ' có thể có nhiều bản).' + #10 +
    'OL	2.	**Tệp trống / chỉ có `{}`**: thay toàn bộ bằng ```json { "mcpServers": { "tfolderaudit": { "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe", "args": ["--mcp"] } } } ```' + #10 +
    'OL	3.	**Tệp đã có nội dung** (thường có `"preferences": { … }`): **KHÔNG** dán thêm một khối `{ … }` thứ hai ở cuối – tệp JSON chỉ có **một** cặp `{ }` ngoài c' +
    'ùng. Thêm `"mcpServers"` vào **bên trong** cặp ngoài cùng đó, **trước dấu `}` cuối tệp**, và thêm **dấu phẩy** sau mục đứng trước: ```json { "preferences": { …giữ ' +
    'nguyên… }, "mcpServers": { "tfolderaudit": { "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe", "args": ["--mcp"] } } } ``` Đã có `"mcpServers"` (server khác) thì chỉ thêm khối `"tfolde' +
    'raudit": { … }` vào trong đó (cách server trước bằng dấu phẩy). Đường dẫn trong JSON viết `\\` (hai gạch chéo).' + #10 +
    'OL	4.	Lưu, **thoát hẳn** Claude (chuột phải biểu tượng ở khay hệ thống › Quit) rồi mở lại.' + #10 +
    'OL	5.	Kiểm tra: **Settings › Developer** thấy `tfolderaudit` · *running*. Báo *Couldn''t load app settings … Unexpected non-whitespace character after JSON* = tệp có hai khối `{ }` (làm' +
    ' lại bước 3); *Expected '','' or ''}''* = thiếu / thừa dấu phẩy. Server báo lỗi: **Open Logs Folder** › `mcp-server-tfolderaudit.log`; chạy thử `"D:\tFolderAudit\tFolderAudit-cli.exe' +
    '" --mcp` trong cmd – in một dòng JSON rồi chờ là đúng (Ctrl+C thoát).' + #10 +
    'P	*Claude Code* (dòng lệnh – cấu hình riêng, KHÔNG dùng chung với Claude Desktop):' + #10 +
    'C	claude mcp add --scope user tfolderaudit -- "D:\tFolderAudit\tFolderAudit-cli.exe" --mcp' + #10 +
    'C	claude mcp list' + #10 +
    '/C' + #10 +
    'P	`claude mcp list` hiện `tfolderaudit … ✓ Connected` là được (`--scope user` = dùng ở mọi thư mục; bỏ đi = chỉ dự án hiện tại). Trong phiên Claude Code gõ `/mcp` đ' +
    'ể xem công cụ. Gỡ: `claude mcp remove tfolderaudit`.' + #10 +
    'P	*VS Code (Copilot – chế độ Agent) / Cursor*: tạo `.vscode/mcp.json` (Cursor: `.cursor/mcp.json`) theo đoạn mẫu ở trang Cài đặt.' + #10 +
    'P	`--mcp-roots "D:\Data;\\fs01\share"` (thêm vào `args`) chỉ cho phép các thư mục này · `--mcp-allow-write` bật công cụ ghi (xem dưới).' + #10 +
    'P	**Kết nối xong dùng thế nào** – cứ hỏi bằng lời trong khung chat, **nêu rõ thư mục / ổ**; trợ lý AI tự gọi tFolderAudit (lần đầu Claude hỏi quyền chạy côn' +
    'g cụ – chọn *Allow* / *Always allow*). Lần đầu với một thư mục, trợ lý chạy `scan` (thư mục lớn mất vài phút), các câu sau dùng lại kết quả trong phiên. Ví d' +
    'ụ:' + #10 +
    'LI	*"Dùng tfolderaudit quét D:\Data – thư mục nào chiếm nhiều nhất, file nào lớn nhất?"*' + #10 +
    'LI	*"Trong \\fs01\KeToan có file trùng không, dọn được bao nhiêu GB? Lập kế hoạch dọn an toàn."*' + #10 +
    'LI	*"Video, file nén cũ hơn 1 năm trong D:\Data – liệt kê 20 file lớn nhất."*' + #10 +
    'LI	*"Ai ghi / xoá được thư mục D:\Data\KeToan? Có rủi ro phân quyền nào không?"*' + #10 +
    'LI	*"Ổ D tăng nhanh thế nào, bao giờ đầy?"* · *"Kiểm tra bảo mật D:\Data (dấu hiệu mã độc tống tiền)."*' + #10 +
    'LI	*"Sức khoẻ ổ đĩa máy này thế nào, ổ nào sắp phải thay?"* (công cụ `disk_health` – cần chạy Claude bằng quyền quản trị)' + #10 +
    'LI	*"Xuất báo cáo dung lượng D:\Data ra HTML."* · Mẫu lệnh sẵn: trong khung chat bấm **+** › chọn mẫu của tfolderaudit (`storage_audit`, `cleanup_plan`, `permission_review`, `b' +
    'ackup_health`, `security_check`).' + #10 +
    'P	**Máy chủ / NAS (HTTP)** – bản `--serve`: trang web **Cài đặt › Trợ lý AI (MCP)** › *Bật & tạo token* (token chỉ hiện một lần; lưu dạng mã băm), hoặc biến môi' +
    ' trường `TFA_MCP_TOKEN` (Docker). Địa chỉ `http://<máy-chủ>:8080/mcp` (POST, `Authorization: Bearer <token>`), phạm vi = vùng dữ liệu `--data`. Truy cập từ Internet: đặt sau r' +
    'everse proxy HTTPS.' + #10 +
    'C	claude mcp add --transport http tfolderaudit http://nas:8080/mcp --header "Authorization: Bearer tfa_…"' + #10 +
    '/C' + #10 +
    'TR	Công cụ	Làm gì (mặc định **chỉ đọc**)' + #10 +
    'TR	`scan`	quét thư mục (giữ trong phiên – các công cụ khác dùng lại), tổng dung lượng, 10 thư mục lớn nhất' + #10 +
    'TR	`top_folders` · `largest_files`	thư mục / file lớn nhất (theo thư mục con, nhiều cấp)' + #10 +
    'TR	`find_files`	tìm theo điều kiện như `--find` (`type=video; size>=1GB; age>=365`…), chia trang' + #10 +
    'TR	`files_by_type`	theo nhóm loại file; `real_type` = nhận diện loại thật (đổi đuôi, giả dạng, không khớp)' + #10 +
    'TR	`duplicates`	trùng nội dung / tên / tên gần giống / chuỗi sao lưu (chính sách giữ, sức khoẻ)' + #10 +
    'TR	`permissions` · `permission_risks`	ma trận phân quyền (NTFS / POSIX, AD) · ngoại lệ & rủi ro kèm khuyến nghị' + #10 +
    'TR	`security_scan`	dấu hiệu mã độc tống tiền, EFS, đường dẫn dài, tên lỗi…' + #10 +
    'TR	`recycle_bin` · `empty_recycle_bin`	Thùng rác từng ổ / người dùng · làm trống (công cụ ghi – 2 bước, không hoàn tác)' + #10 +
    'TR	`access_check` · `grant_access`	Quyền hiệu lực của một tài khoản ở thư mục và chỗ đang chặn · cấp quyền đọc / sửa (công cụ ghi – 2 bước; days > 0 = tạm ' +
    'thời, PRO)' + #10 +
    'TR	`temp_access_list`	Danh sách quyền tạm thời (thư mục, tài khoản, hết hạn, trạng thái)' + #10 +
    'TR	`access_review`	Các đợt rà soát quyền định kỳ: ai có quyền ở từng nhóm, quyết định GIỮ / THU HỒI, đã thu hồi chưa' + #10 +
    'TR	`ransomware_canaries`	Bẫy mã độc tống tiền: trạng thái file mồi, kiểm tra ngay (chỉ đọc)' + #10 +
    'TR	`recent_growth`	File mới / to lên trong N giờ qua theo chủ sở hữu & thư mục (ai vừa làm đầy ổ)' + #10 +
    'TR	`quick_find`	Tìm nhanh theo tên trên cả ổ (NTFS: chỉ mục MFT / USN giữ trong bộ nhớ, tự cập nhật)' + #10 +
    'TR	`usb_check` · `usb_fix`	USB bị virus shortcut: tìm file bị ẩn / shortcut giả · hiện lại + cách ly (công cụ ghi – 2 bước, hoàn tác được)' + #10 +
    'TR	`perm_backup` · `perm_fix`	Sao lưu quyền thư mục (ACL) · sửa quyền (công cụ ghi – 2 bước, tự sao lưu trước, PRO)' + #10 +
    'TR	`disk_health`	sức khoẻ ổ đĩa (S.M.A.R.T.) của máy: trạng thái, kết luận, tuổi thọ, TBW, xu hướng & dự báo' + #10 +
    'TR	`compare_previous` · `growth_trend`	so với lần quét trước · tốc độ tăng, dự báo đầy ổ' + #10 +
    'TR	`export_report`	xuất báo cáo HTML / PDF / CSV chuẩn (thư mục `mcp-reports` trong thư mục cấu hình)' + #10 +
    '/T' + #10 +
    'P	Kèm **tài nguyên** (`tfa://session`, hướng dẫn dòng lệnh, cú pháp tìm) và **mẫu lệnh**: `storage_audit`, `permission_review`, `cleanup_plan`, `backup_health`, `security_check`.' + #10 +
    'P	**Công cụ ghi** (chỉ khi `--mcp-allow-write` / tích ở trang Cài đặt của máy chủ): `quarantine_duplicates` (dời bản thừa vào thư mục cách ly), `fix_extensions` (sửa đu' +
    'ôi về đúng loại), `undo_quarantine`, `undo_fix_extensions`. Luôn **2 bước**: gọi lần 1 nhận kế hoạch + **mã xác nhận** (trợ lý AI phải hỏi người dùng), gọi lần ' +
    '2 kèm mã mới làm; mọi thao tác hoàn tác được và ghi nhật ký. Không có công cụ xoá vĩnh viễn.' + #10 +
    'LI	Mỗi lần gọi ghi `mcp-log.csv` (thư mục cấu hình). Kết quả trả cho trợ lý AI (tên thư mục, file, tài khoản, dung lượng) **được gửi tới nhà cung cấp AI** đ' +
    'ó – cân nhắc với dữ liệu nhạy cảm, dùng `--mcp-roots` để giới hạn.' + #10 +
    'LI	Kết quả chia trang (`limit` ≤ 500, `offset`). Kiểm thử: `npx @modelcontextprotocol/inspector tFolderAudit-cli.exe --mcp`.' + #10 +
    'LI	Tính năng PRO: khi chưa kích hoạt / hết dùng thử, công cụ trả thông báo kích hoạt.' + #10 +
    'H3		Liên kết app tinsoftware (tKit Link)' + #10 +
    'P	Các app máy tính của tinsoftware (tFolderAudit, tNetKit, tVideoAuto) tự ghi danh khi mở (`HKCU\Software\tinsoftware\Apps\<app>`; Linux / macOS `~/.config/tinsoftware/apps.ini`) để tìm t' +
    'hấy nhau – VD tNetKit gửi danh sách thư mục chia sẻ sang `tFolderAudit.exe --source-file <csv> --name <tên>`.' + #10 +
    'LI	`tFolderAudit-cli --capabilities` – in JSON một dòng: phiên bản, các tham số tFolderAudit nhận (`page`, `source-file`, `source-set`, `import-sources`, `list-sources`, `mcp`), đường' +
    ' dẫn exe.' + #10 +
    'LI	`tFolderAudit-cli --find-app tnk` (`tfa` / `tnk` / `tva`) – app đó ở đâu, phiên bản, tìm thấy từ đâu (`manual` · `registry` · `sibling` · `installed` · `known`); chưa có →' +
    ' mã thoát 1 và thư mục sẽ cài tự động.' + #10 +
    'P	**Extension trình duyệt tKit tinsoftware** (Native Messaging – trình duyệt tự chạy `tFolderAudit-cli`, không mở cổng mạng):' + #10 +
    'C	tFolderAudit-cli.exe --browser-status' + #10 +
    'C	tFolderAudit-cli.exe --browser-install' + #10 +
    'C	tFolderAudit-cli.exe --browser-install chrome,edge' + #10 +
    'C	tFolderAudit-cli.exe --browser-uninstall' + #10 +
    '/C' + #10 +
    'LI	`--browser-install [ds]` đăng ký `net.tinsoftware.tfa` cho mọi trình duyệt có trên máy (hoặc đúng danh sách `chrome`, `edge`, `chromium`, `brave`, `coccoc`, `firefox`) – chỉ tà' +
    'i khoản đang dùng (HKCU / thư mục home), không cần quyền quản trị; mã thoát 1 khi không thấy trình duyệt nào. `--browser-uninstall [ds]` gỡ (không danh sách = mọi trình' +
    ' duyệt đã kết nối).' + #10 +
    'LI	Lệnh extension gọi: `tfa.open` (đường dẫn `C:\…` / `\\máy\chia sẻ\…` / `file:///…` + trang `tree|perm|files|types|ages|dup|security|volume|disk` → mở `tFolderAudit.exe "<thư' +
    ' mục>" --page <trang>`; thư mục không có → lỗi `not_found`) · `tfa.downloads` (thư mục Tải về, trang `files`) · `tkit.open` (trang mở thẳng không quét: `access`, `growth`, `t' +
    'empaccess`, `migrate`, `canary`, `review`, `openfiles`, `permfix`, `copy`) · `tkit.status` (lần quét gần nhất). Chương trình nhận chỉ mở app – không quét, không đọc tệp.' + #10 +
    'H2	m15	15. Docker' + #10 +
    'C	# một lần quét, báo cáo ghi vào ./reports' + #10 +
    'C	docker run --rm -v /srv/congty:/data:ro -v ./reports:/reports -v ./config:/config tfolderaudit \' + #10 +
    'C	  --scan /data --html /reports/data.html --csv /reports/data.csv' + #10 +
    'C	' + #10 +
    'C	# gửi email kèm báo cáo (cấu hình SMTP bằng biến môi trường)' + #10 +
    'C	docker run --rm -v /srv/congty:/data:ro -v ./reports:/reports \' + #10 +
    'C	  -e TFA_SMTP_HOST=smtp.office365.com -e TFA_SMTP_PORT=587 -e TFA_SMTP_SECURITY=1 \' + #10 +
    'C	  -e TFA_SMTP_USER=baocao@congty.vn -e TFA_SMTP_PASSWORD=... -e TFA_SMTP_TO=it@congty.vn \' + #10 +
    'C	  tfolderaudit --scan /data --pdf /reports/data.pdf --mail always' + #10 +
    '/C' + #10 +
    'P	Gắn thư mục dữ liệu ở chế độ chỉ đọc (`:ro`) khi chỉ kiểm kê.' + #10 +
    'H2	m16	16. Biến môi trường' + #10 +
    'TR	Biến	Tác dụng' + #10 +
    'TR	`TFA_LANG`	`vi` / `en`' + #10 +
    'TR	`TFA_CONFIG`	thư mục cấu hình cố định' + #10 +
    'TR	`TFA_PORT`, `TFA_DATA`, `TFA_REPORTS`, `TFA_PASSWORD`	bản máy chủ' + #10 +
    'TR	`TFA_MCP_TOKEN`	token MCP của bản máy chủ (trợ lý AI – mục 14)' + #10 +
    'TR	`TFA_SMTP_HOST` … `TFA_SMTP_TO`	ghi đè cấu hình email (mục 8)' + #10 +
    'TR	`TFA_EXPERIMENTAL=1`	bật tính năng thử nghiệm (nguồn quét từ xa)' + #10 +
    'TR	`TFA_REMOTE_PASSWORD`	mật khẩu cho `--remote-save`' + #10 +
    'TR	`TFA_LICENSE`	mã kích hoạt Pro (mã dài hoặc đường dẫn file `.lic`) – tiện cho Docker / NAS' + #10 +
    '/T' + #10 +
    'H2	m17	17. Công thức hay dùng' + #10 +
    'TR	Việc	Lệnh' + #10 +
    'TR	Báo cáo dung lượng hằng tuần cho lãnh đạo, gửi email	`--scan "\\fs01\Data" --profile "Tóm tắt cho lãnh đạo" --pdf "D:\BaoCao\{name}_{date}.pdf" --mail always`' + #10 +
    'TR	Mỗi phòng ban một báo cáo	`--scan "\\fs01\Data" --units "*" --split unit --pdf "D:\BaoCao\{unit}_{date}.pdf"`' + #10 +
    'TR	Tìm file Outlook (.pst) lớn	`--scan "\\fs01\Users" --find "ext=pst; size>=2GB" --find-csv D:\BaoCao\pst.csv`' + #10 +
    'TR	File không ai sửa hơn 3 năm	`--scan "\\fs01\Data" --find "age>=1095" --find-csv D:\BaoCao\cu.csv`' + #10 +
    'TR	Cảnh báo mã độc tống tiền mỗi giờ	lịch mỗi giờ: `--scan "\\fs01\Data" --alerts --mail alert --no-history`' + #10 +
    'TR	Kiểm tra quyền thư mục mỗi quý	`--perm "\\fs01\Data" --perm-profile "Kiểm tra quý" --xlsx "D:\BaoCao\quyen_{date}.xlsx"`' + #10 +
    'TR	Kiểm tra bản sao lưu còn nguyên	`--verify "E:\Backup\danhmuc_sha256.csv"` (mã 3 = có khác biệt)' + #10 +
    'TR	Sơ đồ thư mục dán vào tài liệu	`--scan "\\fs01\Data" --tree-txt D:\cay.txt --tree-depth 3 --tree-unicode`' + #10 +
    '/T' + #10;

const
  CLI_GUIDE_HTML_EN: string =
    '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Command-line guide – tFolderAudit</title><style>' + #10 +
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
    'figure{margin:10px 0 16px}figure img{max-width:100%;border:1px solid var(--line);border-radius:6px;box-shadow:0 2px 8px rgba(15,23,42,.08)}' + #10 +
    'figcaption{color:var(--muted);font-size:13px;margin-top:4px}' + #10 +
    'ol{padding-left:22px}' + #10 +
    '</style></head><body><header><b><span>t</span><em>FolderAudit</em></b><div>Command-line guide · tinsoftware.net</div></header><nav><a href="#m1">1. Getting started</a> <a href="#m2">2. Scan disk usag' +
    'e &amp; export reports</a> <a href="#m3">3. Find files by criteria</a> <a href="#m4">4. Duplicate files</a> <a href="#m5">5. Security &amp; compliance (read-only)</a> <a href="#m6">6. Permission matri' +
    'x (read-only)</a> <a href="#m7">7. Multi-source scan (PRO)</a> <a href="#m8">8. Email &amp; threshold alerts (PRO)</a> <a href="#m9">9. Remote sources – FTP / SFTP / OneDrive / SharePoint (EXPERIMEN' +
    'TAL)</a> <a href="#m10">10. Tools that change data – always do a dry run first</a> <a href="#m11">11. Scheduling</a> <a href="#m12">12. Activating Pro</a> <a href="#m13">13. Updates</a> <a href="#m1' +
    '4">14. AI assistants – MCP server (PRO)</a> <a href="#m15">15. Docker</a> <a href="#m16">16. Environment variables</a> <a href="#m17">17. Recipes</a></nav><main><h1>Command-line guide – tFolderAud' +
    'it</h1>' + #10 +
    '<p>The command-line edition does almost everything the GUI does: scan disk usage, export reports, audit permissions and security, find duplicate files, send email, and run the folder tools. Use it to ' +
    '<b>run on a schedule</b> (Task Scheduler, cron), on <b>headless servers / NAS</b>, or from <b>scripts</b> (PowerShell, batch, bash).</p>' + #10 +
    '<p>Quick list of every option: <code class="s">tFolderAudit-cli.exe --help</code>. This guide explains the options by task, with examples.</p>' + #10 +
    '<h2 id="m1">1. Getting started</h2>' + #10 +
    '<h3>Which file to run</h3>' + #10 +
    '<table><tr><th>System</th><th>Command</th><th>Notes</th></tr><tr><td>Windows</td><td><code class="s">tFolderAudit-cli.exe</code></td><td>next to <code class="s">tFolderAudit.exe</code> in the portable' +
    ' package – <b>use this in scripts</b>: waits until done and returns an exit code</td></tr><tr><td>Windows</td><td><code class="s">tFolderAudit.exe --scan …</code></td><td>also works, but it is a G' +
    'UI program, so scripts cannot wait for it or read its exit code</td></tr><tr><td>Linux / NAS (SPK package)</td><td><code class="s">tfolderaudit</code></td><td></td></tr><tr><td>Docker</td><td><code cl' +
    'ass="s">docker run --rm … tfolderaudit &lt;options&gt;</code></td><td>see section 15</td></tr></table>' + #10 +
    '<p>On Windows, <b>run as administrator</b> when scanning company-wide drives / shares: the app enables the <i>Backup privilege</i> to read folders that deny access – still <b>read-only</b>, permissi' +
    'ons are never changed.</p>' + #10 +
    '<h3>General rules</h3>' + #10 +
    '<ul><li>Paths with spaces must be in <b>double quotes</b>: <code class="s">--scan &quot;D:\My Projects&quot;</code>.</li><li>Network shares use UNC paths: <code class="s">&quot;\\fs01\Data&quot;</code' +
    '> (no drive mapping needed).</li><li><b>File name patterns</b> in <code class="s">--html</code>, <code class="s">--pdf</code>, <code class="s">--csv</code>…: <code class="s">{name}</code> scanned fo' +
    'lder name · <code class="s">{date}</code> date (yyyy-mm-dd) · <code class="s">{time}</code> time · <code class="s">{host}</code> computer name. E.g. <code class="s">--pdf &quot;D:\Reports\{name}_{d' +
    'ate}.pdf&quot;</code> → <code class="s">Data_2026-12-08.pdf</code>. Missing target folders are created.</li><li><b>Language</b> of reports &amp; messages: <code class="s">--lang en</code> · <code c' +
    'lass="s">--lang vi</code> (or the <code class="s">TFA_LANG</code> environment variable).</li><li><b>Report profiles</b> created in the GUI (<i>Report profile</i> button) work on the command line: <cod' +
    'e class="s">--profile &quot;&lt;name&gt;&quot;</code>. List them: <code class="s">--list-profiles</code>. Options given on the command line <b>override</b> the profile.</li><li>Settings (profiles, sou' +
    'rce sets, email, connections…) are shared with the GUI: the portable edition (writable exe folder, not under Program Files) keeps them next to the exe; installed editions use <code class="s">%APPDAT' +
    'A%\tinsoftware\tFolderAudit</code> (Windows), <code class="s">~/.config/tFolderAudit</code> (Linux). Override with the environment variable <code class="s">TFA_CONFIG=&lt;folder&gt;</code>.</li></ul>' + #10 +
    '<h3>Exit codes (for scripts)</h3>' + #10 +
    '<table><tr><th>Code</th><th>Meaning</th></tr><tr><td>0</td><td>done</td></tr><tr><td>1</td><td>error (unreadable folder, email failed, some files failed to copy…)</td></tr><tr><td>2</td><td>wrong op' +
    'tions / missing configuration / feature locked</td></tr><tr><td>3</td><td>compare / manifest check: <b>differences found</b> · backup series (<code class="s">--dup-mode series</code>): <b>series need' +
    ' attention</b> · <code class="s">--type-real</code>: <b>renamed / disguised / mismatched files</b></td></tr><tr><td>10</td><td><code class="s">--check-update</code>: a new version is available</td></' +
    'tr></table>' + #10 +
    '<p>PowerShell: <code>&amp; .\tFolderAudit-cli.exe --scan … ; if ($LASTEXITCODE -ne 0) { … }</code> · batch: <code class="s">if errorlevel 1 …</code> · bash: <code class="s">$?</code>.</p>' + #10 +
    '<h2 id="m2">2. Scan disk usage &amp; export reports</h2>' + #10 +
    '<p>Basic command: <code class="s">--scan &lt;folder&gt;</code> + at least one output (<code class="s">--html</code>, <code class="s">--pdf</code>, <code class="s">--csv</code>, <code class="s">--tree-' +
    'txt</code>, <code class="s">--find</code>…).</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --pdf &quot;D:\Reports\{name}_{date}.pdf&quot;' + #10 +
    'tFolderAudit-cli.exe --scan D:\ --html D:\Reports\drive-D.html --csv D:\Reports\drive-D.csv' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --profile &quot;Management summary&quot; --pdf &quot;D:\Reports\{name}_{date}.pdf&quot;</code></pre>' + #10 +
    '<table><tr><th>Option</th><th>Effect</th></tr><tr><td><code class="s">--html &lt;file&gt;</code> · <code class="s">--pdf &lt;file&gt;</code></td><td>formatted report according to the profile</td></tr' +
    '><tr><td><code class="s">--csv &lt;file&gt;</code></td><td>the whole folder tree (opens in Excel); with data groups also <code class="s">&lt;name&gt;_units.csv</code></td></tr><tr><td><code class="s">' +
    '--tree-txt &lt;file&gt;</code></td><td>text tree diagram (like <code class="s">tree /A</code>); <code class="s">--tree-files</code> include files · <code class="s">--tree-depth &lt;n&gt;</code> · <c' +
    'ode class="s">--tree-size</code> · <code class="s">--tree-by-size</code> · <code class="s">--tree-unicode</code></td></tr><tr><td><code class="s">--threads &lt;n&gt;</code></td><td>scan threads (def' +
    'ault: network drives 12, local drives 4)</td></tr><tr><td><code class="s">--exclude &quot;&lt;pattern;…&gt;&quot;</code></td><td>skip folders, e.g. <code class="s">&quot;node_modules;.git;$RECYCLE.B' +
    'IN&quot;</code> (Synology NAS: <code class="s">&quot;#recycle;@eaDir;#snapshot&quot;</code>)</td></tr><tr><td><code class="s">--compare last|&lt;.tfs file&gt;|none</code></td><td>compare with a previo' +
    'us scan (default <code class="s">last</code>)</td></tr><tr><td><code class="s">--no-history</code></td><td>do not save this scan to history</td></tr><tr><td><code class="s">--no-trend</code></td><td>o' +
    'mit the <i>Storage trend &amp; disk-full forecast</i> section</td></tr><tr><td><code class="s">--owners</code></td><td>add the <i>Usage by owner</i> section (reads each file&#x27;s owner – slow)</td' +
    '></tr><tr><td><code class="s">--with-perm</code></td><td>add the <i>Usage &amp; permissions</i> section (read-only) · <code class="s">--perm-depth &lt;n&gt;</code> · <code class="s">--perm-profile &' +
    'lt;name&gt;</code></td></tr><tr><td><code class="s">--manifest</code></td><td>also export a SHA-256 manifest (<code class="s">&lt;name&gt;_sha256.csv</code> + <code class="s">&lt;name&gt;.sha256</code' +
    '>) – reads every file, slow · PRO</td></tr></table>' + #10 +
    '<h3>Data groups (departments, projects…)</h3>' + #10 +
    '<p><code class="s">--units</code> groups folders so the report is broken down by department. Paths are relative to the scanned folder, separated by <code class="s">;</code>:</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --pdf D:\Reports\data.pdf ^' + #10 +
    '  --units &quot;Accounting = Accounting dept | Back office; Sales\* ; Projects\2026\*&quot;</code></pre>' + #10 +
    '<ul><li><code class="s">*</code> = every subfolder is a group; <code class="s">= Display name</code>; <code class="s">| Division</code> = combine groups into a division.</li><li>A group inside another' +
    ' group: by default its size is <b>subtracted</b> from the parent (each byte counted once); <code class="s">--units-gross</code> = do not subtract · <code class="s">--units-net</code> = subtract.</li>' +
    '<li><code class="s">--scope units</code> = report only on the data groups · <code class="s">--scope all</code> = the whole folder.</li></ul>' + #10 +
    '<h3>Splitting reports</h3>' + #10 +
    '<table><tr><th>Option</th><th>Effect</th></tr><tr><td><code class="s">--split unit</code></td><td>one report per data group (<code class="s">{unit}</code> in the file name), plus a summary report</td>' +
    '</tr><tr><td><code class="s">--split group</code></td><td>one report per division</td></tr><tr><td><code class="s">--split none</code></td><td>no splitting</td></tr><tr><td><code class="s">--no-summar' +
    'y</code></td><td>when splitting: omit the summary report</td></tr><tr><td><code class="s">--one-file</code></td><td>when splitting: a single file – overview first, each group on the following pages ' +
    '(<code class="s">--separate-files</code> = several files)</td></tr></table>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --profile &quot;By department&quot; --split unit --pdf &quot;D:\Reports\{unit}_{date}.pdf&quot;</code></pre>' + #10 +
    '<h3>Layout &amp; report details</h3>' + #10 +
    '<ul><li>Fonts, paper: <code class="s">--font &quot;Exo 2&quot;</code> (<code class="s">--font-body</code> / <code class="s">--font-head</code> separately) · <code class="s">--font-size 10</code> · <' +
    'code class="s">--paper A4|A3|A5|Letter</code> · <code class="s">--landscape</code> · <code class="s">--margin 15</code> · <code class="s">--color #2563EB</code>.</li><li>Text fields: <code class="s' +
    '">--title</code>, <code class="s">--subtitle</code>, <code class="s">--doc-no &quot;RPT-{year}-01/IT&quot;</code>, <code class="s">--report-date</code>, <code class="s">--date-style 0|1|2</code>, <cod' +
    'e class="s">--to</code>, <code class="s">--classif &quot;Internal&quot;</code>, <code class="s">--org</code>, <code class="s">--author</code>, <code class="s">--footer</code>. Placeholders: <code>{nam' +
    'e} {date} {day} {month} {quarter} {year} {host}</code>.</li><li><code class="s">--hide-tech</code> hides technical details (computer, account, scan time) · <code class="s">--clean</code> clean report' +
    ' (no app name / logo – PRO).</li></ul>' + #10 +
    '<h2 id="m3">3. Find files by criteria</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --find &quot;ext=pst,ost; size&gt;=1GB&quot; --find-csv D:\Reports\pst.csv' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --find &quot;age&gt;=365; path=Archive&quot; --find-csv D:\Reports\old.csv</code></pre>' + #10 +
    '<p>Criteria separated by <code class="s">;</code> (all must match): <code class="s">name=</code> <code class="s">notname=</code> (masks <code class="s">*</code> <code class="s">?</code>) · <code clas' +
    's="s">ext=</code> (several extensions with <code class="s">,</code>) · <code class="s">path=</code> · <code class="s">size&gt;=</code> <code class="s">size&lt;</code> (<code class="s">500KB</code>, ' +
    '<code class="s">1GB</code>) · <code class="s">age&gt;=</code> <code class="s">age&lt;=</code> (days since last modified) · <code class="s">after=</code> <code class="s">before=</code> (<code class="' +
    's">yyyy-mm-dd</code>) · <code class="s">attr=</code> <code class="s">noattr=</code> (<code class="s">R H S A C E O L</code>). Without <code class="s">--find-csv</code> only a summary is printed.</p>' + #10 +
    '<h3>By type – video, images, music… and real-type detection (PRO)</h3>' + #10 +
    '<pre><code>rem every video + image (by extension, free)' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --type video,image --type-csv D:\Reports\video-images.csv' + #10 +
    'rem detect real type: only write files with issues (wrong / no extension, disguised, content mismatch)' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --type-real --type-issues --type-csv D:\Reports\real-type.csv</code></pre>' + #10 +
    '<p><code class="s">--type</code> = <code>video image audio doc sheet slide pdf ebook archive disk backup email db exe script code font design other</code> (several groups separated by <code class="s">' +
    ',</code>; empty = all) · <code class="s">--type-real</code> (PRO) reads the first 64 KB of each file · <code class="s">--type-issues</code> writes only files with issues · issues found → exit cod' +
    'e <b>3</b>. <code class="s">--find</code> accepts <code class="s">type=video,image</code> (by extension).</p>' + #10 +
    '<h2 id="m4">4. Duplicate files</h2>' + #10 +
    '<p><b>Report only</b> – the command line never deletes / moves files (handle them in the GUI, Find files › Duplicates tab).</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --dup-html D:\Reports\dups.html --dup-csv D:\Reports\dups.csv --dup-min 1MB</code></pre>' + #10 +
    '<p><code class="s">--dup-min &lt;size&gt;</code> (default 500KB) · <code>--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other</code> · <code>--dup-keep oldest|newest|shor' +
    'test|&lt;preferred folder&gt;</code> (suggested copy to keep) · <code class="s">--no-dup-cache</code>.</p>' + #10 +
    '<h3>Modes – same name, similar names, backup series (PRO)</h3>' + #10 +
    '<pre><code>rem same file name in different folders (ignoring case and Vietnamese accents)' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --dup-mode name --dup-html D:\Reports\same-name.html' + #10 +
    'rem similar names: &quot;Report Q3 (1).docx&quot;, &quot;report_q3 - Copy.docx&quot;, &quot;Report Q3 final.docx&quot;…' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --dup-mode similar --dup-sim 80 --dup-csv D:\Reports\similar.csv' + #10 +
    'rem backup series: keep a GFS set per series, report copies outside the policy + backup health' + #10 +
    'tFolderAudit-cli.exe --scan E:\Backup --dup-mode series --dup-policy 7d,4w,12m,2y --dup-html D:\Reports\backups.html --mail alert</code></pre>' + #10 +
    '<table><tr><th><code class="s">--dup-mode</code></th><th>Finds</th><th>Reads content</th></tr><tr><td><code class="s">content</code> (default)</td><td>byte-identical files</td><td>yes (xxHash64)</td><' +
    '/tr><tr><td><code class="s">name</code></td><td>same file name in <b>different folders</b>; flags same / different size</td><td>no</td></tr><tr><td><code class="s">similar</code></td><td>similar names' +
    ' after removing accents, case, separators, copy suffixes (<code class="s">Copy</code>, <code class="s">(1)</code>, <code class="s">final</code>, <code class="s">_v2</code>…) – same extension</td><' +
    'td>no</td></tr><tr><td><code class="s">series</code></td><td>same base name, different <b>timestamp</b> (<code class="s">2026-12-01</code>, <code class="s">20261201</code>, <code class="s">01-12-2026_' +
    '2300</code>…) or <b>version number</b> (<code class="s">_v2</code>, <code class="s">(3)</code>, <code class="s">.001</code>, <code class="s">.bak</code>)</td><td>no</td></tr></table>' + #10 +
    '<ul><li><code class="s">--dup-sim &lt;50–100&gt;</code> (default 85) – name similarity for <code class="s">similar</code>.</li><li><code class="s">--dup-policy</code> – retention policy for <cod' +
    'e class="s">series</code>: <code class="s">keep:N</code> (N newest) · <code class="s">age:&lt;days&gt;,&lt;minimum&gt;</code> · GFS <code class="s">7d,4w,12m,2y</code> (newest copy per day / week / ' +
    'month / year). Copies <b>outside the policy</b> can be cleaned up; the space they use is reported.</li><li><b>Backup health</b> (<code class="s">series</code>): newest copy too old for the usual inter' +
    'val (the backup job may have stopped), missing backups, unusually small copies (&lt; 50% of usual – may be corrupt) → exit code <b>3</b>; with <code class="s">--mail</code> a <i>Backup health</i> ' +
    'alert is sent.</li><li><code class="s">--dup-across-dirs</code> – merge same-named series across folders (default: one series per folder).</li><li><code>--dup-sort waste|name|size|date|count|path</c' +
    'ode> – group order in reports.</li><li>Name-based modes have no minimum size by default (<code class="s">--dup-min</code> still applies if given). Groups marked <i>Not a duplicate</i> in the GUI (<c' +
    'ode class="s">dup-ignore.txt</code>) are skipped on the command line too.</li><li>Scheduled runs: <b>Settings › Schedules &amp; tasks › New schedule › Check backup series</b>.</li></ul>' + #10 +
    '<h2 id="m5">5. Security &amp; compliance (read-only)</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --sec-html D:\Reports\security.html --sec-csv D:\Reports\security.csv' + #10 +
    'tFolderAudit-cli.exe --scan D:\Data --sec-html D:\Reports\security.html --sec-deep' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --open-csv D:\Reports\open-files.csv</code></pre>' + #10 +
    '<p>Checks: ransomware indicators, EFS-encrypted files, CLSID folders, hidden files, over-long paths, invalid names; volumes (BitLocker, Shadow Copies, quotas) and SMB shares. <code class="s">--sec-dee' +
    'p</code> also reads alternate data streams (ADS), EFS users, <code class="s">desktop.ini</code>, owners – slower. <code class="s">--no-volume</code> skips the volume &amp; share part. <code class="s' +
    '">--open-csv</code> lists open files (who has them, read / write) – it <b>never</b> closes files.</p>' + #10 +
    '<h3>Disk health (S.M.A.R.T.)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --disk-health' + #10 +
    'tFolderAudit-cli.exe --disk-health --json' + #10 +
    'tFolderAudit-cli.exe --disk-health --html D:\Reports\disks.html --csv D:\Reports\disks.csv --mail alert</code></pre>' + #10 +
    '<p>Reads S.M.A.R.T. of every physical disk (HDD, SATA SSD, NVMe, USB disks via SAT bridges) – <b>read-only</b>, no self-test. Windows: run as administrator. Linux / NAS / Docker: needs <code class="' +
    's">smartctl</code> (smartmontools) and root (Docker: <code class="s">--privileged</code> or <code class="s">--device /dev/sda</code>). Prints <b>Good / Needs attention / Danger</b>, life left, tempera' +
    'ture, power-on hours, data written / TBW, the findings and a <b>plain-language verdict</b>. <code class="s">--json</code> for scripts / monitoring. Exit codes: <code class="s">0</code> all disks good ' +
    '· <code class="s">3</code> a disk needs attention / is in danger · <code class="s">1</code> no disk could be read. PRO: <code class="s">--html</code> / <code class="s">--csv</code> reports, trend &a' +
    'mp; forecast (history in <code class="s">&lt;config folder&gt;/disk-health/</code>), <code class="s">--alerts</code> / <code class="s">--mail [always|alert]</code> alerts (danger = URGENT, needs atten' +
    'tion, new errors, ≥ 90 % of the warranty limit written or forecast within 90 days). Your own warranty limit: <code class="s">disk-health.ini</code>, section <code class="s">[tbw]</code>, <code class' +
    '="s">serial=TB</code>. Scheduled: <b>Schedules › New › Disk health</b>.</p>' + #10 +
    '<h3>Recycle Bin</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --recycle-bin' + #10 +
    'tFolderAudit-cli.exe --recycle-bin --all-users --json' + #10 +
    'tFolderAudit-cli.exe --empty-recycle-bin --older-than 30' + #10 +
    'tFolderAudit-cli.exe --empty-recycle-bin --older-than 30 --all-users --yes --mail alert' + #10 +
    'tFolderAudit-cli.exe --recycle-bin --path &quot;\\fs01\Data&quot; --alerts --max-gb 50 --max-pct 10</code></pre>' + #10 +
    '<p><code class="s">--recycle-bin</code> prints size, item count and oldest item of each drive&#x27;s Recycle Bin (<code class="s">--json</code> for scripts). <code class="s">--empty-recycle-bin</code>' +
    ' <b>deletes permanently</b> – without <code class="s">--yes</code> it is only a dry run (prints what would be deleted); <code class="s">--drive D:</code> for one drive only. PRO: <code class="s">--a' +
    'll-users</code> (every account – run as administrator), <code class="s">--others</code> (list other users&#x27; item names), <code class="s">--path</code> (server <code class="s">\\srv\share</code> ' +
    '→ the server&#x27;s local Recycle Bin via <code class="s">\\srv\X$</code>; NAS <code class="s">#recycle</code> / <code class="s">@Recycle</code> / <code class="s">.recycle</code>), <code class="s">-' +
    '-older-than &lt;days&gt;</code>, <code class="s">--alerts</code> (exit code 3 when a drive&#x27;s Recycle Bin is ≥ <code class="s">--max-gb</code> or ≥ <code class="s">--max-pct</code> % of the dr' +
    'ive), <code class="s">--mail</code>. Every emptying is logged in <code class="s">recycle-log.csv</code>. Scheduled: <b>Schedules › Empty Recycle Bin</b>.</p>' + #10 +
    '<h3>Quick search by name</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --quick-find &quot;contract ext:pdf&quot;' + #10 +
    'tFolderAudit-cli.exe --quick-find &quot;*.bak size:&gt;1gb&quot; --drive D: --limit 500 --json' + #10 +
    'tFolderAudit-cli.exe --quick-find &quot;path:Accounting folder: 2026&quot;</code></pre>' + #10 +
    '<p>Finds files / folders by name on whole drives without a scan. Windows + NTFS + run as administrator: reads the MFT via the USN journal (seconds for a million files); otherwise walks the folders. De' +
    'fault: all fixed drives; <code class="s">--drive</code> for one drive or folder. Syntax: words (all must match, case- and accent-insensitive) · <code class="s">&quot;exact phrase&quot;</code> · <cod' +
    'e class="s">*.bak</code> · <code class="s">ext:pdf,docx</code> · <code class="s">path:&lt;text&gt;</code> · <code class="s">folder:</code> / <code class="s">file:</code> · <code class="s">size:&gt' +
    ';1gb</code> / <code class="s">size:&lt;10kb</code> · <code class="s">modified:&gt;2026-01-01</code> · <code class="s">!word</code> (exclude). Exit code <code class="s">0</code> results found · <cod' +
    'e class="s">1</code> none.</p>' + #10 +
    '<h3>Recover hidden files (USB shortcut virus)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --usb-check E:\' + #10 +
    'tFolderAudit-cli.exe --usb-fix E:\ --quarantine' + #10 +
    'tFolderAudit-cli.exe --usb-fix E:\ --quarantine --yes' + #10 +
    'tFolderAudit-cli.exe --usb-undo &quot;%APPDATA%\tFolderAudit\usb-fix\unhide-20261215-101500.csv&quot;</code></pre>' + #10 +
    '<p><code class="s">--usb-check</code> (read-only, <code class="s">--json</code>): folders / files set Hidden + System, fake shortcuts (named like a hidden folder or running cmd / wscript / rundll32 / ' +
    'powershell / scripts), <code class="s">autorun.inf</code>, scripts at the drive root – exit code <code class="s">3</code> when found. <code class="s">--usb-fix</code> removes the Hidden / System / R' +
    'ead-only attributes, <code class="s">--quarantine</code> also moves fake shortcuts / autorun / scripts into the quarantine folder (never deleted); without <code class="s">--yes</code> it is only a dry' +
    ' run. Each fix prints a log file – <code class="s">--usb-undo &lt;log&gt;</code> reverts it. Not an antivirus: scan the drive with Windows Security afterwards.</p>' + #10 +
    '<h3>Back up, restore &amp; repair permissions</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --perm-backup &quot;D:\Data&quot; --out &quot;E:\Backup\data-acl.tfaacl&quot;' + #10 +
    'tFolderAudit-cli.exe --perm-restore &quot;E:\Backup\data-acl.tfaacl&quot;' + #10 +
    'tFolderAudit-cli.exe --perm-restore &quot;E:\Backup\data-acl.tfaacl&quot; --root &quot;F:\Data&quot; --owner --yes' + #10 +
    'tFolderAudit-cli.exe --perm-fix &quot;D:\Data\KeToan&quot; --op inherit' + #10 +
    'tFolderAudit-cli.exe --perm-fix &quot;D:\Data\KeToan&quot; --op orphans --tree --yes</code></pre>' + #10 +
    '<p><code class="s">--perm-backup</code> saves owner + permissions (ACL) of the whole tree (<code class="s">--files</code> files too, <code class="s">--sacl</code> auditing – admin) into <code class=' +
    '"s">.tfaacl</code> plus an <code class="s">.icacls</code> file that the built-in <code class="s">icacls &quot;&lt;parent&gt;&quot; /restore &lt;file&gt;.icacls</code> can restore without tFolderAudit ' +
    '(Linux: POSIX ACL via <code class="s">getfacl</code> / <code class="s">setfacl</code>). <code class="s">--perm-restore</code> lists the items that differ from the backup (exit code <code class="s">3</' +
    'code>); <code class="s">--yes</code> restores only those (<code class="s">--root</code> into another folder, <code class="s">--owner</code> owners too). <code>--perm-fix --op inherit | reset | orphans' +
    ' | takeown</code> (Windows): re-enable inheritance · reset children to inherit only (like <code class="s">icacls /reset /t</code>) · remove unknown accounts · take ownership for Administrators; wit' +
    'hout <code class="s">--yes</code> it is a dry run; with <code class="s">--yes</code> the current permissions are <b>backed up first</b> (undo command printed). PRO: <code class="s">--tree</code>, <cod' +
    'e class="s">--op reset</code>. Scheduled: <b>Schedules › Permission backup</b> (PRO). Every change is logged in <code class="s">perm-fix-log.csv</code>.</p>' + #10 +
    '<h3>Access check &amp; temporary access</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --access-check &quot;\\fs01\Data\Accounting&quot; --user CONGTY\lan.nguyen' + #10 +
    'tFolderAudit-cli.exe --grant &quot;\\fs01\Data\Audit 2026&quot; --user CONGTY\auditor --level read --days 7 --reason &quot;2026 audit&quot; --yes' + #10 +
    'tFolderAudit-cli.exe --temp-access-list' + #10 +
    'tFolderAudit-cli.exe --temp-access-revoke 261215101530123</code></pre>' + #10 +
    '<p><code class="s">--access-check</code> prints the effective access (share + NTFS + all groups + Deny + inheritance), what blocks it and the matching entries (<code class="s">--json</code>; exit code' +
    ' <code class="s">3</code> = no access). <code class="s">--grant … --level read|modify</code> adds one permission entry (logged); without <code class="s">--yes</code> it is a dry run; with <code clas' +
    's="s">--days N</code> it becomes <b>temporary access</b> (PRO) – revoked automatically by the <i>Revoke temporary access</i> schedule (<code class="s">--temp-access-due</code>, every hour), email re' +
    'minder one day before.</p>' + #10 +
    '<h3>Access review</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --access-review &quot;\\fs01\Data&quot; --days 14 --send' + #10 +
    'tFolderAudit-cli.exe --access-review-list' + #10 +
    'tFolderAudit-cli.exe --access-review-import RaSoatQuyen_KeToan.csv' + #10 +
    'tFolderAudit-cli.exe --access-review-apply --yes' + #10 +
    'tFolderAudit-cli.exe --access-review-minutes --out minutes.html</code></pre>' + #10 +
    '<p><code class="s">--access-review &lt;folder&gt;</code> starts a campaign: each subfolder (or <code class="s">--units &quot;A;B\*&quot;</code>) is a group; lists the accounts / groups with access. <c' +
    'ode class="s">--send</code> (PRO) mails each group to its recipients with a CSV to fill <b>KEEP (GIỮ) / REVOKE (THU HỒI)</b>; <code class="s">--if-due 3</code> only starts a new campaign when the ' +
    'latest is older than 3 months (used by the <i>Access review</i> schedule). <code class="s">--access-review-apply</code> (PRO) revokes the REVOKE rows – backing up permissions first; without <code cl' +
    'ass="s">--yes</code> it is a dry run (exit code 2). <code class="s">--access-review-minutes</code> writes HTML minutes. No campaign id = the latest one.</p>' + #10 +
    '<h3>Ransomware canaries</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --canary-place &quot;\\fs01\Data\Accounting&quot;' + #10 +
    'tFolderAudit-cli.exe --canary-check' + #10 +
    'tFolderAudit-cli.exe --canary-watch 59' + #10 +
    'tFolderAudit-cli.exe --canary-list --json' + #10 +
    'tFolderAudit-cli.exe --canary-rearm</code></pre>' + #10 +
    '<p><code class="s">--canary-place</code> places 2 canary files (sorting first / last); <code class="s">--canary-check</code> checks once – exit code <code class="s">3</code> = a canary was modified ' +
    '/ deleted / renamed (logged to <code class="s">canary-log.csv</code>); <code class="s">--canary-watch &lt;minutes&gt;</code> (PRO) watches continuously, checks every 30 seconds, sends the urgent email' +
    ' and (if enabled) disconnects the suspect&#x27;s SMB sessions – the <i>Ransomware canaries</i> schedule runs it hourly. <code class="s">--canary-rearm</code> re-arms after an incident; <code class="' +
    's">--canary-remove &lt;folder|all&gt;</code>.</p>' + #10 +
    '<h3>Recent growth (who filled the drive?)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --recent-growth D:\ --hours 24' + #10 +
    'tFolderAudit-cli.exe --recent-growth &quot;\\fs01\Data&quot; --hours 168 --alert-gb 100 --html growth.html --mail alert</code></pre>' + #10 +
    '<p>New / grown files in the last N hours grouped by owner and folder + largest files. Windows NTFS + admin: USN journal (seconds); otherwise walks by modified time. <code class="s">--alert-gb N</code>' +
    ': exit code <code class="s">3</code> when one owner added ≥ N GB. PRO: <code class="s">--html</code>, <code class="s">--mail</code>, scheduled job <i>Recent growth</i>.</p>' + #10 +
    '<h3>File server handover document, migration, storage cost</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --handover D:\Data --html handover.html' + #10 +
    'tFolderAudit-cli.exe --migrate-check --src D:\Data --dst &quot;\\new-fs\E$\Data&quot;' + #10 +
    'tFolderAudit-cli.exe --migrate-verify --src D:\Data --dst &quot;\\new-fs\E$\Data&quot;' + #10 +
    'tFolderAudit-cli.exe --cost-set 250000 --copies 3 --currency ₫</code></pre>' + #10 +
    '<p><code class="s">--handover</code> writes the file server handover document (drives, shares &amp; share permissions, quotas, main folders, schedules, temporary access, handover notes). <code class="' +
    's">--migrate-check</code> / <code class="s">--migrate-verify</code> run the pre-check / verify steps of the migration assistant (exit code <code class="s">3</code> = blockers / differences). <code cla' +
    'ss="s">--cost-set</code> stores the price per TB per month used for the estimated cost in reports (0 = off).</p>' + #10 +
    '<h2 id="m6">6. Permission matrix (read-only)</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --perm &quot;\\fs01\Data&quot; --depth 3 --html D:\Reports\permissions.html --xlsx D:\Reports\permissions.xlsx' + #10 +
    'tFolderAudit-cli.exe --perm &quot;\\fs01\Data&quot; --perm-profile &quot;Quarterly review&quot; --html &quot;D:\Reports\permissions_{date}.html&quot;</code></pre>' + #10 +
    '<table><tr><th>Option</th><th>Effect</th></tr><tr><td><code class="s">--depth &lt;n&gt;</code></td><td>number of levels (root = 1, default 3) · <code>--depth-at &quot;Accounting=4;Projects\2026=5&quo' +
    't;</code> per-branch depth</td></tr><tr><td><code class="s">--skip-dirs</code> · <code class="s">--skip-users</code></td><td>exclude folders (whole branch) / accounts from the audit</td></tr><tr><td>' +
    '<code class="s">--hide-dirs</code> · <code class="s">--hide-users</code></td><td>hide from the table (still audited) · <code class="s">--hide-cols name;dept;note</code></td></tr><tr><td><code class=' +
    '"s">--usermap &lt;file.csv&gt;</code></td><td><code class="s">account;full name;department</code> – display names</td></tr><tr><td><code>--codes icacls|custom|&quot;R1=R/RX:Read only;RW=M/F:Read wri' +
    'te&quot;</code></td><td>permission codes in the table</td></tr><tr><td><code class="s">--show-admins</code></td><td>also show SYSTEM, Administrators, CREATOR OWNER…</td></tr><tr><td><code class="s">' +
    '--no-ldap</code></td><td>do not query Active Directory</td></tr><tr><td><code class="s">--with-size</code></td><td>show the size under each folder name</td></tr><tr><td><code class="s">--user-sort acc' +
    'ount|name</code> · <code class="s">--folder-sort az|za</code></td><td>sorting</td></tr><tr><td><code>--omit legend;includes;groups;changes;risks;details;data</code></td><td>omit report parts</td></tr' +
    '><tr><td><code class="s">--compare last|&lt;.tps file&gt;|none</code> · <code class="s">--no-history</code></td><td>compare with the previous audit</td></tr></table>' + #10 +
    '<h2 id="m7">7. Multi-source scan (PRO)</h2>' + #10 +
    '<p>Combines several drives / folders / shares into <b>one tree</b> – one branch per source. By default exports a summary report plus one report per source.</p>' + #10 +
    '<pre><code>rem a source set saved in the GUI (Sources ▾ › Source sets…)' + #10 +
    'tFolderAudit-cli.exe --sources &quot;File servers&quot; --pdf &quot;D:\Reports\{unit}_{date}.pdf&quot;' + #10 +
    '' + #10 +
    'rem or list the sources directly, separated by |' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data|\\fs02\Projects|E:\Archive&quot; --set-name &quot;File servers&quot; --html D:\Reports\all.html</code></pre>' + #10 +
    '<p><code class="s">--split none</code> = summary report only. Sources that cannot be opened are skipped with a warning; the rest are still scanned. Trends &amp; scan comparison use the set name (<code' +
    ' class="s">--set-name</code>).</p>' + #10 +
    '<p><b>Importing a source list</b> (e.g. tNetKit › <i>Export shares for tFolderAudit</i>, or typed by hand): one path per line, or a CSV whose first column is used (<code class="s">;</code> <code cla' +
    'ss="s">,</code> tab); header lines, <code class="s">#</code> lines and duplicates are skipped. Saving a set needs no PRO – scanning several sources does.</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --import-sources D:\shares.csv --name &quot;LAN shares&quot;' + #10 +
    'tFolderAudit-cli.exe --list-sources' + #10 +
    'tFolderAudit-cli.exe --sources &quot;LAN shares&quot; --html D:\Reports\shares.html --with-perm</code></pre>' + #10 +
    '<p>The GUI opens them directly: <code>tFolderAudit.exe --source-file D:\shares.csv --name &quot;LAN shares&quot;</code> (save then scan) or <code>tFolderAudit.exe --source-set &quot;LAN shares&quot;</' +
    'code>; add <code>--page perm|files|tree|types|ages|units|dup|security|volume</code> to open that tab when the scan ends (e.g. <code>tFolderAudit.exe &quot;\\NAS01\Public&quot; --page files</code>).</p' +
    '>' + #10 +
    '<h2 id="m8">8. Email &amp; threshold alerts (PRO)</h2>' + #10 +
    '<p>Configure the SMTP server, recipients and thresholds once in the GUI: <b>Settings › Email &amp; alerts</b> (server edition: the Settings page).</p>' + #10 +
    '<pre><code>rem test the email settings' + #10 +
    'tFolderAudit-cli.exe --mail-test --mail-to it@company.com' + #10 +
    '' + #10 +
    'rem scan and always send the report (PDF attached)' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --pdf &quot;D:\Reports\{name}_{date}.pdf&quot; --mail always' + #10 +
    '' + #10 +
    'rem send only when there is an alert (disk almost full, sudden growth, quota exceeded, ransomware)' + #10 +
    'tFolderAudit-cli.exe --sources &quot;File servers&quot; --pdf &quot;D:\Reports\{unit}_{date}.pdf&quot; --mail alert --mail-to &quot;it@company.com;boss@company.com&quot;' + #10 +
    '' + #10 +
    'rem only check the thresholds and print the result' + #10 +
    'tFolderAudit-cli.exe --scan &quot;\\fs01\Data&quot; --alerts</code></pre>' + #10 +
    '<p><code class="s">--mail always|alert|never</code> · <code class="s">--mail-to &quot;&lt;address;…&gt;&quot;</code> overrides the saved recipients. Alerts appear at the top of the email, followed ' +
    'by a summary of changes since the previous scan (top 5 growing folders); reports are attached (above the size limit only the path is included). Ransomware indicators are flagged <b>URGENT</b> in the s' +
    'ubject and also sent to the <i>Also send URGENT alerts to</i> list.</p>' + #10 +
    '<ul><li><b>No repeated alerts</b>: <code class="s">--mail alert</code> only sends when an alert is <b>new</b>, <b>worse</b> or due for a <b>reminder</b> (Settings › Email &amp; alerts › Noise cont' +
    'rol); cleared alerts are listed as &quot;resolved&quot;. The key is per scanned folder – override with <code class="s">--mail-scope &lt;key&gt;</code>.</li><li><code class="s">--mail-attach link</co' +
    'de> lists report paths instead of attaching · <code class="s">--mail-attach none</code> does not mention files.</li><li><code class="s">--mail-units</code>: split the report by data group and send ea' +
    'ch group to its own recipients (Settings › Report recipients); the general recipients still get the summary.</li><li>Permission audits (<code class="s">--perm</code>) and SHA-256 verification (<code' +
    ' class="s">--verify</code>) also accept <code class="s">--alerts</code> / <code class="s">--mail</code>: high / medium risks, permissions changed since last time · files modified / missing / new comp' +
    'ared with the catalog.</li></ul>' + #10 +
    '<p>Environment variables override the settings (handy for Docker): <code class="s">TFA_SMTP_HOST</code>, <code class="s">TFA_SMTP_PORT</code>, <code class="s">TFA_SMTP_SECURITY</code> (0 none · 1 STA' +
    'RTTLS · 2 SSL), <code class="s">TFA_SMTP_USER</code>, <code class="s">TFA_SMTP_PASSWORD</code>, <code class="s">TFA_SMTP_FROM</code>, <code class="s">TFA_SMTP_TO</code>.</p>' + #10 +
    '<p>**Send via Microsoft 365 (Microsoft Graph – EXPERIMENTAL, needs <code class="s">--experimental</code>):** no SMTP server / password – sign in once with a device code (<code class="s">Mail.Send<' +
    '/code> permission); mail is sent from that account&#x27;s mailbox. Requires the Client ID of an app registered in Microsoft Entra ID (delegated <code class="s">Mail.Send</code>, <i>Allow public client' +
    ' flows</i> on). Graph messages are limited to 4 MB, so attachments are capped at 2 MB.</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --experimental --mail-login --client-id &lt;Client ID&gt; --tenant company.onmicrosoft.com' + #10 +
    'tFolderAudit-cli.exe --experimental --mail-test --mail-to it@company.com' + #10 +
    'rem back to SMTP' + #10 +
    'tFolderAudit-cli.exe --mail-via smtp</code></pre>' + #10 +
    '<h2 id="m9">9. Remote sources – FTP / SFTP / OneDrive / SharePoint (EXPERIMENTAL)</h2>' + #10 +
    '<p><b>Locked</b> by default. Enable for one run with <code class="s">--experimental</code>, or permanently in <b>Settings › Experimental features</b> (or the environment variable <code class="s">TFA' +
    '_EXPERIMENTAL=1</code>). Only folder &amp; file listings are read (name, size, modified date) – file contents are never downloaded and nothing is changed on the server. OneDrive / SharePoint are PRO' +
    '.</p>' + #10 +
    '<pre><code>rem create a connection (password via an environment variable so it does not appear on the command line)' + #10 +
    'set TFA_REMOTE_PASSWORD=secret' + #10 +
    'tFolderAudit-cli.exe --remote-save NAS01 --kind ftps --host nas01.company.local --user report --root /data --insecure' + #10 +
    'set TFA_REMOTE_PASSWORD=' + #10 +
    '' + #10 +
    'tFolderAudit-cli.exe --remote-list' + #10 +
    'tFolderAudit-cli.exe --experimental --remote-test NAS01' + #10 +
    'tFolderAudit-cli.exe --experimental --scan &quot;ftp://NAS01/Accounting&quot; --html D:\Reports\nas01.html' + #10 +
    'tFolderAudit-cli.exe --experimental --scan &quot;sftp://report@10.0.0.5/srv/data&quot; --csv D:\Reports\srv.csv</code></pre>' + #10 +
    '<ul><li>Path: <code>&lt;kind&gt;://&lt;connection name or host&gt;/&lt;folder&gt;</code> – kinds: <code class="s">ftp</code>, <code class="s">ftps</code>, <code class="s">sftp</code>, <code class="s' +
    '">onedrive</code>, <code class="s">sharepoint</code>. A host given directly (no saved connection) has no password: anonymous FTP, SFTP uses this computer&#x27;s SSH keys.</li><li><code class="s">--rem' +
    'ote-save &lt;name&gt; --kind …</code> creates / edits: <code class="s">--host</code>, <code class="s">--port</code>, <code class="s">--user</code>, <code class="s">--password</code> (prefer <code cl' +
    'ass="s">TFA_REMOTE_PASSWORD</code>), <code class="s">--root</code>, <code class="s">--insecure</code> (FTPS self-signed certificate), <code class="s">--hostkey &lt;SHA256&gt;</code> (SFTP), <code clas' +
    's="s">--site</code>, <code class="s">--library</code>, <code class="s">--tenant</code>, <code class="s">--client-id</code> (OneDrive / SharePoint). Delete: <code class="s">--remote-delete &lt;name&gt;' +
    '</code>.</li><li>OneDrive / SharePoint sign in with a <b>device code</b> in the GUI (<i>Sign in to Microsoft…</i> button in the connection dialog); requires the Client ID of an app registered in Mic' +
    'rosoft Entra ID (a shared tinsoftware app will come later).</li><li>SFTP on Windows uses <code class="s">curl\curl.exe</code> bundled in the portable package (libssh2 SSH library) – extract the whol' +
    'e <code class="s">curl</code> folder next to <code class="s">tFolderAudit.exe</code>. Set the server key fingerprint <code class="s">--hostkey SHA256:…</code> (get it with <code class="s">ssh-keysca' +
    'n &lt;host&gt; | ssh-keygen -lf -</code> on a trusted machine); left blank, the server key is not verified.</li><li>Works in source sets: <code>--scan &quot;\\fs01\Data|ftp://NAS01/data&quot; --set-na' +
    'me &quot;Everything&quot; --experimental</code>.</li></ul>' + #10 +
    '<h2 id="m10">10. Tools that change data – always do a dry run first</h2>' + #10 +
    '<p>The commands below <b>change data</b>. Always run them with <code class="s">--dry-run</code> first (plans only; add <code class="s">--plan-csv &lt;file&gt;</code> to see the list) before running fo' +
    'r real. Every real run writes a <b>CSV log</b> and can be undone.</p>' + #10 +
    '<h3>Bulk folder creation</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --mkdirs &quot;Departments&quot; --root &quot;\\fs01\Data&quot; --data D:\departments.csv --dry-run' + #10 +
    'tFolderAudit-cli.exe --mkdirs &quot;Departments&quot; --root &quot;\\fs01\Data&quot; --data D:\departments.csv</code></pre>' + #10 +
    '<p>Only creates new folders – never deletes, renames or touches files / permissions. <code class="s">--no-accent</code> strips diacritics · <code class="s">--no-header</code>.</p>' + #10 +
    '<h3>Bulk copy &amp; move</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --copy &quot;D:\Data&quot; --dest &quot;\\nas01\Backup\Data&quot; --conflict newer --dry-run --plan-csv D:\plan.csv' + #10 +
    'tFolderAudit-cli.exe --copy &quot;D:\Data&quot; --dest &quot;\\nas01\Backup\Data&quot; --conflict newer --acl --verify' + #10 +
    'tFolderAudit-cli.exe --copy &quot;D:\Scan&quot; --dest &quot;\\fs01\Data\Scan&quot; --move --filter &quot;ext=pdf; age&gt;=1&quot;' + #10 +
    'tFolderAudit-cli.exe --copy-job &quot;Nightly backup&quot;' + #10 +
    'tFolderAudit-cli.exe --undo-copy &quot;&lt;.csv log printed on the Log: line&gt;&quot;</code></pre>' + #10 +
    '<p><code class="s">--move</code> move · <code class="s">--mirror</code> one-way sync (PRO – extra files at the target are moved away only with <code class="s">--confirm-extras</code>; <code class="' +
    's">--extras quarantine|recycle|keep</code>) · <code class="s">--conflict skip|newer|diff|always|rename</code> · <code class="s">--filter &quot;&lt;criteria as in --find&gt;&quot;</code> · <code cla' +
    'ss="s">--exclude</code> · <code class="s">--acl</code> keep NTFS permissions · <code class="s">--verify</code> SHA-256 verification (PRO) · <code class="s">--no-backup</code> · <code class="s">--s' +
    'ubdir</code> · <code class="s">--engine auto|builtin|robocopy</code>.</p>' + #10 +
    '<h3>Organize files by rules</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --organize-folder &quot;%USERPROFILE%\Downloads&quot; --preset bytype --dry-run' + #10 +
    'tFolderAudit-cli.exe --organize-folder &quot;%USERPROFILE%\Downloads&quot; --preset bytype' + #10 +
    'tFolderAudit-cli.exe --organize &quot;Tidy scan folder&quot; --plan-csv D:\plan.csv --dry-run' + #10 +
    'tFolderAudit-cli.exe --undo-organize &quot;&lt;.csv log printed on the Log: line&gt;&quot;</code></pre>' + #10 +
    '<p>Built-in presets: <code class="s">bytype</code> (by type) · <code class="s">photos</code> (photos &amp; videos by year/month) · <code class="s">archive</code> (old files → Archive) · <code cla' +
    'ss="s">cleanup</code> (old temp files → Recycle Bin); <code class="s">--recurse</code> includes subfolders. <code class="s">--organize-watch &lt;rule set&gt;</code> watches a folder and organizes ne' +
    'w files automatically (PRO, runs until Ctrl+C).</p>' + #10 +
    '<h3>Compare folders (read-only)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\Backup\Data&quot; --cmp-html D:\Reports\compare.html' + #10 +
    'tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\Backup\Data&quot; --content --cmp-csv D:\Reports\diff.csv' + #10 +
    'tFolderAudit-cli.exe --verify &quot;E:\Archive\manifest_sha256.csv&quot;</code></pre>' + #10 +
    '<p><code class="s">--content</code> compare contents (PRO) · <code class="s">--acl</code> compare NTFS permissions (PRO) · <code class="s">--list-same</code> · <code class="s">--against &lt;.csv/.s' +
    'ha256 manifest&gt;</code> = check against a manifest · <code>--verify &lt;manifest&gt; [--root &lt;folder&gt;] [--quick]</code> (PRO). Exit code <b>3</b> = differences found. Always prints a <b>verdi' +
    'ct</b> <code class="s">COMPLETE</code> / <code class="s">INCOMPLETE</code> (is A fully saved in B). <code class="s">--anywhere</code> (PRO): find content matches anywhere in B.</p>' + #10 +
    '<p><b>Delete from A files already in B</b> (PRO – only files verified byte for byte, both sides re-read right before deleting, B is never touched):</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\Archive\Data&quot; --anywhere --delete-verified --dry-run' + #10 +
    'tFolderAudit-cli.exe --compare-dirs &quot;D:\Data&quot; --against &quot;\\nas01\Archive\Data&quot; --anywhere --delete-verified quarantine --yes' + #10 +
    'tFolderAudit-cli.exe --undo-quarantine &quot;D:\tFolderAudit-CachLy\20261227-090000&quot;</code></pre>' + #10 +
    '<p><code>--delete-verified quarantine|recycle|delete</code> (default <code class="s">quarantine</code>) · runs only with a <b>COMPLETE</b> verdict – add <code class="s">--partial</code> to process ' +
    'just the verified files · <code class="s">--dry-run</code> preview · <code class="s">--yes</code> run for real · <code class="s">--quarantine-dir &lt;folder&gt;</code> · refused when A and B are n' +
    'ested. <code>--undo-quarantine &lt;log | quarantine folder&gt;</code> moves files back (also for duplicate quarantine). Exit code <b>3</b> = files skipped.</p>' + #10 +
    '<h2 id="m11">11. Scheduling</h2>' + #10 +
    '<h3>Schedules &amp; tasks (recommended)</h3>' + #10 +
    '<p>Create schedules in the GUI: <b>Settings › Schedules &amp; tasks › New schedule</b> – storage scan, permission audit, storage + permissions, SHA-256 verification, copy, organize. Schedules ar' +
    'e stored in <code class="s">jobs.ini</code> (config folder); Task Scheduler only calls:</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --list-jobs' + #10 +
    'tFolderAudit-cli.exe --job &lt;schedule ID | name&gt;</code></pre>' + #10 +
    '<p>Each run: folder <code class="s">&lt;output folder&gt;\&lt;yyyy-mm-dd_hhnnss&gt;\</code> (reports + <code class="s">run.log</code>), history <code class="s">job-log\&lt;ID&gt;.csv</code>, the N mos' +
    't recent runs kept; no overlapping runs (another running schedule is waited for up to 90 minutes); failed schedules / schedules that did not run on time → email (Settings › Email &amp; alerts). Th' +
    'e Windows task is created from XML: <b>runs when missed</b> (computer was off), no overlapping instances, 12-hour limit; choose <i>Another account</i> to run whether signed in or not (the password is ' +
    'passed to Windows only, never saved).</p>' + #10 +
    '<h3>Windows – Task Scheduler (by hand)</h3>' + #10 +
    '<p>To create a task yourself with <code class="s">schtasks</code> (from an elevated command prompt):</p>' + #10 +
    '<pre><code>schtasks /Create /TN &quot;tFolderAudit\Scan Data&quot; /SC WEEKLY /D MON /ST 07:00 /RL HIGHEST /F ^' + #10 +
    '  /TR &quot;\&quot;C:\Tools\tFolderAudit\tFolderAudit-cli.exe\&quot; --scan \&quot;\\fs01\Data\&quot; --pdf \&quot;D:\Reports\{name}_{date}.pdf\&quot; --mail alert&quot;</code></pre>' + #10 +
    '<p>The account running the task must be able to read the network shares (usually a service account, with <i>Run whether user is logged on or not</i>).</p>' + #10 +
    '<h3>Linux / NAS – cron</h3>' + #10 +
    '<pre><code># every Monday at 7:00' + #10 +
    '0 7 * * 1 /usr/local/bin/tfolderaudit --scan /volume1/data --pdf &quot;/volume1/reports/{name}_{date}.pdf&quot; --mail alert</code></pre>' + #10 +
    '<h3>Server edition with a web interface (NAS / Docker / Windows Server)</h3>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --serve --port 8080 --data &quot;D:\Shares&quot; --reports &quot;E:\Reports&quot;</code></pre>' + #10 +
    '<p>Schedule jobs, pick folders and configure email in the browser. Environment variables: <code class="s">TFA_PORT</code>, <code class="s">TFA_DATA</code> (several areas separated by <code class="s">;' +
    '</code>), <code class="s">TFA_REPORTS</code>, <code class="s">TFA_CONFIG</code>, <code class="s">TFA_PASSWORD</code> (initial admin password). Details: <code class="s">docs/gd6-nas.md</code>.</p>' + #10 +
    '<h2 id="m12">12. Activating Pro</h2>' + #10 +
    '<p><b>PRO</b> features (email &amp; alerts, multi-source scan, SHA-256 manifest, OneDrive / SharePoint, scheduled / mirror / verified copy, folder watching, compare by content / permissions / anywhere' +
    ' in B, delete from A files already in B) come with a <b>30-day trial</b> from the first run. After that an activation key is required; the free features keep working. When a PRO feature is locked the ' +
    'command returns exit code <b>2</b>.</p>' + #10 +
    '<pre><code>rem status + machine ID (exit code 0 = Pro available, 2 = locked)' + #10 +
    'tFolderAudit-cli.exe --license' + #10 +
    '' + #10 +
    'rem activate online with a short key (needs Internet – the server counts computers)' + #10 +
    'tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR' + #10 +
    '' + #10 +
    'rem computer without Internet: show the machine ID, get a long key for this computer at' + #10 +
    'rem tbox.tinsoftware.net/en/activate/tfolderaudit (from a phone / another computer – short key + machine ID), then activate' + #10 +
    'tFolderAudit-cli.exe --machine-id' + #10 +
    'tFolderAudit-cli.exe --activate &quot;D:\tFolderAudit.lic&quot;' + #10 +
    '' + #10 +
    'rem remove the key from this computer (online key: frees 1 seat for another computer)' + #10 +
    'tFolderAudit-cli.exe --deactivate</code></pre>' + #10 +
    '<ul><li><b>Perpetual</b> key: works forever; includes new versions until the <i>updates-until</i> date – builds released after that date lock PRO (older builds keep working).</li><li><b>Annual</b> k' +
    'ey: PRO features lock when it expires, until renewed.</li><li>Docker / NAS: set <code class="s">TFA_LICENSE</code> = the long key or the path to a <code class="s">.lic</code> file (mounted into the co' +
    'ntainer), or enter it in the web interface › Settings › Activate Pro.</li><li>Online activation sends to the tinsoftware server: the short key, a <b>machine ID</b> (a hash – reveals nothing abou' +
    't the hardware), the computer name and the version number – nothing about scanned data.</li></ul>' + #10 +
    '<h2 id="m13">13. Updates</h2>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --check-update' + #10 +
    'tFolderAudit-cli.exe --update</code></pre>' + #10 +
    '<p><code class="s">--check-update</code> returns exit code <b>10</b> when a new version is available · <code class="s">--update</code> (Windows) downloads, verifies the SHA-256 and replaces the files' +
    ' next to the exe · <code class="s">--force</code> reinstall · <code class="s">--source 1|2|3</code> ask only one source.</p>' + #10 +
    '<h2 id="m14">14. AI assistants – MCP server (PRO)</h2>' + #10 +
    '<p>Let AI assistants (Claude Desktop / Claude Code, VS Code Copilot agent mode, Cursor…) call tFolderAudit through <b>MCP (Model Context Protocol)</b> and answer with real data: &quot;why is drive D' +
    ' full?&quot;, &quot;who can write to the Accounting folder?&quot;, &quot;how much can we clean up?&quot;, &quot;are the SQL backups regular?&quot;. The assistant starts the program itself – nobody t' +
    'ypes commands.</p>' + #10 +
    '<p><b>Quickest – add automatically</b> (recommended): app › <b>Settings › AI assistant (MCP)</b> › <i>Add to every AI assistant on this computer</i> (or <i>Add / fix</i> per row), or the comma' +
    'nd line:</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --mcp-clients' + #10 +
    'tFolderAudit-cli.exe --mcp-install all' + #10 +
    'tFolderAudit-cli.exe --mcp-install claude-desktop --mcp-roots &quot;D:\Data;\\fs01\share&quot;' + #10 +
    'tFolderAudit-cli.exe --mcp-uninstall cursor</code></pre>' + #10 +
    '<p>Supported: <code class="s">claude-desktop</code> (also the Microsoft Store edition – it reads the file in <code>%LOCALAPPDATA%\Packages\Claude_…\LocalCache\Roaming\Claude\</code>, not <code cla' +
    'ss="s">%APPDATA%\Claude\</code>; tFolderAudit writes every copy it finds) · <code class="s">claude-code</code> (via <code class="s">claude mcp add --scope user</code>) · <code class="s">cursor</code' +
    '> · <code class="s">windsurf</code> · <code class="s">antigravity</code> (<code class="s">~/.gemini/config/mcp_config.json</code>) · <code class="s">gemini-cli</code> · <code class="s">vscode</cod' +
    'e> (user-level <code class="s">mcp.json</code>) · <code class="s">cline</code> · <code class="s">codex</code> (<code class="s">~/.codex/config.toml</code>) · <code class="s">lmstudio</code>. Every ' +
    'write backs up <code class="s">&lt;file&gt;.bak-tfa-&lt;time&gt;</code>, keeps all other entries and repairs files broken by a pasted second <code class="s">{ }</code> block or by <code class="s">mcpS' +
    'ervers</code> pasted inside <code class="s">&quot;preferences&quot;</code>. Then quit the assistant completely and reopen it.</p>' + #10 +
    '<p><b>On this computer (stdio) – step by step</b></p>' + #10 +
    '<p>Needs: tFolderAudit unpacked (e.g. <code class="s">D:\tFolderAudit\</code>), a PRO license or the trial. Copy the snippet with your real path from the app › <b>Settings › AI assistant (MCP)</b>' +
    ' (Copy buttons) or <code class="s">tFolderAudit-cli.exe --mcp-config</code>.</p>' + #10 +
    '<p><i>Claude Desktop</i> (the Claude desktop app – also works on the Free plan):</p>' + #10 +
    '<ol><li>Open Claude Desktop › <b>Settings › Developer › Edit Config</b> – it opens the exact <code class="s">claude_desktop_config.json</code> Claude uses (do not hunt for the file in AppData ' +
    '– there may be several copies).</li><li>**Empty file / just <code class="s">{}</code>**: replace everything with <code class="s"></code><code>json { &quot;mcpServers&quot;: { &quot;tfolderaudit&quot' +
    ';: { &quot;command&quot;: &quot;D:\\tFolderAudit\\tFolderAudit-cli.exe&quot;, &quot;args&quot;: [&quot;--mcp&quot;] } } } </code><code class="s"></code></li><li><b>File already has content</b> (usuall' +
    'y <code class="s">&quot;preferences&quot;: { … }</code>): do <b>NOT</b> paste a second <code class="s">{ … }</code> block at the end – a JSON file has <b>one</b> outer <code class="s">{ }</code>' +
    '. Add <code class="s">&quot;mcpServers&quot;</code> <b>inside</b> that outer pair, **before the last <code class="s">}</code><b>, with a </b>comma** after the previous entry: <code class="s"></code><c' +
    'ode>json { &quot;preferences&quot;: { …unchanged… }, &quot;mcpServers&quot;: { &quot;tfolderaudit&quot;: { &quot;command&quot;: &quot;D:\\tFolderAudit\\tFolderAudit-cli.exe&quot;, &quot;args&quot;' +
    ': [&quot;--mcp&quot;] } } } </code><code class="s"></code> Already have <code class="s">&quot;mcpServers&quot;</code> (other servers)? Only add the <code class="s">&quot;tfolderaudit&quot;: { … }</c' +
    'ode> block inside it (comma-separated). Paths in JSON use <code class="s">\\</code> (double backslash).</li><li>Save, <b>quit</b> Claude completely (right-click the tray icon › Quit) and open it aga' +
    'in.</li><li>Check: <b>Settings › Developer</b> shows <code class="s">tfolderaudit</code> · <i>running</i>. <i>Couldn&#x27;t load app settings … Unexpected non-whitespace character after JSON</i> ' +
    '= the file has two <code class="s">{ }</code> blocks (redo step 3); <i>Expected &#x27;,&#x27; or &#x27;}&#x27;</i> = a missing / extra comma. Server error: <b>Open Logs Folder</b> › <code class="s">' +
    'mcp-server-tfolderaudit.log</code>; test <code>&quot;D:\tFolderAudit\tFolderAudit-cli.exe&quot; --mcp</code> in cmd – it prints one JSON line and waits (Ctrl+C to quit).</li></ol>' + #10 +
    '<p><i>Claude Code</i> (command line – separate configuration, NOT shared with Claude Desktop):</p>' + #10 +
    '<pre><code>claude mcp add --scope user tfolderaudit -- &quot;D:\tFolderAudit\tFolderAudit-cli.exe&quot; --mcp' + #10 +
    'claude mcp list</code></pre>' + #10 +
    '<p><code class="s">claude mcp list</code> showing <code class="s">tfolderaudit … ✓ Connected</code> means it works (<code class="s">--scope user</code> = every folder; without it = current project' +
    ' only). In a Claude Code session type <code class="s">/mcp</code> to see the tools. Remove: <code class="s">claude mcp remove tfolderaudit</code>.</p>' + #10 +
    '<p><i>VS Code (Copilot – Agent mode) / Cursor</i>: create <code class="s">.vscode/mcp.json</code> (Cursor: <code class="s">.cursor/mcp.json</code>) from the snippet on the Settings page.</p>' + #10 +
    '<p><code class="s">--mcp-roots &quot;D:\Data;\\fs01\share&quot;</code> (add to <code class="s">args</code>) allows only these folders · <code class="s">--mcp-allow-write</code> enables the write tool' +
    's (below).</p>' + #10 +
    '<p><b>Connected – how to use it</b> – just ask in the chat and <b>name the folder / drive</b>; the assistant calls tFolderAudit by itself (the first time Claude asks to run the tool – choose <i>' +
    'Allow</i> / <i>Always allow</i>). For a new folder it first runs <code class="s">scan</code> (large folders take a few minutes); later questions reuse that result in the session. Examples:</p>' + #10 +
    '<ul><li><i>&quot;Use tfolderaudit to scan D:\Data – which folders take the most space, which files are the largest?&quot;</i></li><li><i>&quot;Any duplicate files in \\fs01\Accounting, how many GB c' +
    'an be freed? Make a safe clean-up plan.&quot;</i></li><li><i>&quot;Videos and archives older than 1 year in D:\Data – list the 20 largest.&quot;</i></li><li><i>&quot;Who can write / delete in D:\Dat' +
    'a\Accounting? Any permission risks?&quot;</i></li><li><i>&quot;How fast is drive D growing, when will it be full?&quot;</i> · <i>&quot;Run a security check on D:\Data (ransomware signs).&quot;</i></l' +
    'i><li><i>&quot;How healthy are the disks of this machine, which one should be replaced?&quot;</i> (<code class="s">disk_health</code> – run Claude as administrator)</li><li><i>&quot;Export a storage' +
    ' report of D:\Data as HTML.&quot;</i> · Ready prompts: in the chat click <b>+</b> › pick a tfolderaudit prompt (<code class="s">storage_audit</code>, <code class="s">cleanup_plan</code>, <code clas' +
    's="s">permission_review</code>, <code class="s">backup_health</code>, <code class="s">security_check</code>).</li></ul>' + #10 +
    '<p><b>Server / NAS (HTTP)</b> – <code class="s">--serve</code>: web page <b>Settings › AI assistant (MCP)</b> › <i>Enable &amp; create token</i> (the token is shown once and stored as a hash), o' +
    'r the <code class="s">TFA_MCP_TOKEN</code> environment variable (Docker). Endpoint <code class="s">http://&lt;server&gt;:8080/mcp</code> (POST, <code class="s">Authorization: Bearer &lt;token&gt;</cod' +
    'e>), scope = the <code class="s">--data</code> areas. From the Internet: put it behind an HTTPS reverse proxy.</p>' + #10 +
    '<pre><code>claude mcp add --transport http tfolderaudit http://nas:8080/mcp --header &quot;Authorization: Bearer tfa_…&quot;</code></pre>' + #10 +
    '<table><tr><th>Tool</th><th>What it does (<b>read-only</b> by default)</th></tr><tr><td><code class="s">scan</code></td><td>scan a folder (cached per session – other tools reuse it), total size, 10 ' +
    'largest folders</td></tr><tr><td><code class="s">top_folders</code> · <code class="s">largest_files</code></td><td>largest folders / files (per sub-folder, several levels)</td></tr><tr><td><code clas' +
    's="s">find_files</code></td><td>criteria like <code class="s">--find</code> (<code class="s">type=video; size&gt;=1GB; age&gt;=365</code>…), paged</td></tr><tr><td><code class="s">files_by_type</cod' +
    'e></td><td>by file-type group; <code class="s">real_type</code> = real-type detection (renamed, disguised, mismatched)</td></tr><tr><td><code class="s">duplicates</code></td><td>same content / name / ' +
    'similar names / backup series (retention policy, health)</td></tr><tr><td><code class="s">permissions</code> · <code class="s">permission_risks</code></td><td>permission matrix (NTFS / POSIX, AD) · ' +
    'exceptions &amp; risks with advice</td></tr><tr><td><code class="s">security_scan</code></td><td>ransomware indicators, EFS, long paths, invalid names…</td></tr><tr><td><code class="s">recycle_bin</' +
    'code> · <code class="s">empty_recycle_bin</code></td><td>Recycle Bin per drive / user · empty it (write tool – 2 steps, cannot be undone)</td></tr><tr><td><code class="s">access_check</code> · <c' +
    'ode class="s">grant_access</code></td><td>Effective access of an account on a folder and what blocks it · grant read / modify (write tool – 2 steps; days &gt; 0 = temporary, PRO)</td></tr><tr><td><' +
    'code class="s">temp_access_list</code></td><td>Temporary access entries (folder, account, expiry, state)</td></tr><tr><td><code class="s">access_review</code></td><td>Access review campaigns: who has ' +
    'access per data group, KEEP / REVOKE decisions, whether revoked</td></tr><tr><td><code class="s">ransomware_canaries</code></td><td>Ransomware canaries: state of the canary files, check now (read-only' +
    ')</td></tr><tr><td><code class="s">recent_growth</code></td><td>New / grown files in the last N hours by owner &amp; folder (who filled the drive)</td></tr><tr><td><code class="s">quick_find</code></t' +
    'd><td>Quick search by name on whole drives (NTFS: MFT / USN index kept in memory, updates itself)</td></tr><tr><td><code class="s">usb_check</code> · <code class="s">usb_fix</code></td><td>USB shortc' +
    'ut virus: find hidden files / fake shortcuts · unhide + quarantine (write tool – 2 steps, reversible)</td></tr><tr><td><code class="s">perm_backup</code> · <code class="s">perm_fix</code></td><td>' +
    'Back up folder permissions (ACL) · repair permissions (write tool – 2 steps, backs up first, PRO)</td></tr><tr><td><code class="s">disk_health</code></td><td>disk health (S.M.A.R.T.) of the machine' +
    ': status, verdict, life left, TBW, trend &amp; forecast</td></tr><tr><td><code class="s">compare_previous</code> · <code class="s">growth_trend</code></td><td>change since the last scan · growth rat' +
    'e, disk-full forecast</td></tr><tr><td><code class="s">export_report</code></td><td>standard HTML / PDF / CSV report (<code class="s">mcp-reports</code> in the config folder)</td></tr></table>' + #10 +
    '<p>Plus <b>resources</b> (<code class="s">tfa://session</code>, CLI guide, find syntax) and <b>prompts</b>: <code class="s">storage_audit</code>, <code class="s">permission_review</code>, <code class=' +
    '"s">cleanup_plan</code>, <code class="s">backup_health</code>, <code class="s">security_check</code>.</p>' + #10 +
    '<p><b>Write tools</b> (only with <code class="s">--mcp-allow-write</code> / the server setting): <code class="s">quarantine_duplicates</code> (move extra copies to a quarantine folder), <code class="s' +
    '">fix_extensions</code> (rename to the real type&#x27;s extension), <code class="s">undo_quarantine</code>, <code class="s">undo_fix_extensions</code>. Always <b>two steps</b>: the first call returns ' +
    'a plan and a <b>confirmation code</b> (the assistant must ask the user), the second call with the code does it; everything is reversible and logged. There is no permanent-delete tool.</p>' + #10 +
    '<ul><li>Every call is logged in <code class="s">mcp-log.csv</code> (config folder). Results returned to the assistant (folder / file / account names, sizes) <b>are sent to that AI provider</b> – con' +
    'sider this for sensitive data and limit the scope with <code class="s">--mcp-roots</code>.</li><li>Results are paged (<code class="s">limit</code> ≤ 500, <code class="s">offset</code>). Test with <c' +
    'ode>npx @modelcontextprotocol/inspector tFolderAudit-cli.exe --mcp</code>.</li><li>PRO feature: when not activated / trial ended, tools return an activation message.</li></ul>' + #10 +
    '<h3>tinsoftware app link (tKit Link)</h3>' + #10 +
    '<p>tinsoftware desktop apps (tFolderAudit, tNetKit, tVideoAuto) register themselves when opened (<code class="s">HKCU\Software\tinsoftware\Apps\&lt;app&gt;</code>; Linux / macOS <code class="s">~/.con' +
    'fig/tinsoftware/apps.ini</code>) so they can find each other – e.g. tNetKit sends a list of shared folders to <code>tFolderAudit.exe --source-file &lt;csv&gt; --name &lt;name&gt;</code>.</p>' + #10 +
    '<ul><li><code class="s">tFolderAudit-cli --capabilities</code> – prints one line of JSON: version, the arguments tFolderAudit accepts (<code class="s">page</code>, <code class="s">source-file</code>' +
    ', <code class="s">source-set</code>, <code class="s">import-sources</code>, <code class="s">list-sources</code>, <code class="s">mcp</code>), exe path.</li><li><code class="s">tFolderAudit-cli --find-' +
    'app tnk</code> (<code class="s">tfa</code> / <code class="s">tnk</code> / <code class="s">tva</code>) – where that app is, its version and where it was found (<code class="s">manual</code> · <code ' +
    'class="s">registry</code> · <code class="s">sibling</code> · <code class="s">installed</code> · <code class="s">known</code>); not found → exit code 1 plus the folder auto-install would use.</li>' +
    '</ul>' + #10 +
    '<p><b>tKit tinsoftware browser extension</b> (Native Messaging – the browser starts <code class="s">tFolderAudit-cli</code> itself, no network port is opened):</p>' + #10 +
    '<pre><code>tFolderAudit-cli.exe --browser-status' + #10 +
    'tFolderAudit-cli.exe --browser-install' + #10 +
    'tFolderAudit-cli.exe --browser-install chrome,edge' + #10 +
    'tFolderAudit-cli.exe --browser-uninstall</code></pre>' + #10 +
    '<ul><li><code class="s">--browser-install [list]</code> registers <code class="s">net.tinsoftware.tfa</code> with every browser on this computer (or exactly <code class="s">chrome</code>, <code class=' +
    '"s">edge</code>, <code class="s">chromium</code>, <code class="s">brave</code>, <code class="s">coccoc</code>, <code class="s">firefox</code>) – current user only (HKCU / home folder), no admin righ' +
    'ts; exit code 1 when no browser is found. <code class="s">--browser-uninstall [list]</code> removes it (no list = every connected browser).</li><li>Commands the extension calls: <code class="s">tfa.op' +
    'en</code> (a <code class="s">C:\…</code> / <code class="s">\\server\share\…</code> / <code class="s">file:///…</code> path + page <code>tree|perm|files|types|ages|dup|security|volume|disk</code>' +
    ' → opens <code>tFolderAudit.exe &quot;&lt;folder&gt;&quot; --page &lt;page&gt;</code>; a missing folder → <code class="s">not_found</code> error) · <code class="s">tfa.downloads</code> (your Down' +
    'loads folder, page <code class="s">files</code>) · <code class="s">tkit.open</code> (pages that open without scanning: <code class="s">access</code>, <code class="s">growth</code>, <code class="s">te' +
    'mpaccess</code>, <code class="s">migrate</code>, <code class="s">canary</code>, <code class="s">review</code>, <code class="s">openfiles</code>, <code class="s">permfix</code>, <code class="s">copy</c' +
    'ode>) · <code class="s">tkit.status</code> (last scan). The native host only opens the app – it never scans or reads files.</li></ul>' + #10 +
    '<h2 id="m15">15. Docker</h2>' + #10 +
    '<pre><code># one-off scan, reports written to ./reports' + #10 +
    'docker run --rm -v /srv/company:/data:ro -v ./reports:/reports -v ./config:/config tfolderaudit \' + #10 +
    '  --scan /data --html /reports/data.html --csv /reports/data.csv' + #10 +
    '' + #10 +
    '# email the report (SMTP configured via environment variables)' + #10 +
    'docker run --rm -v /srv/company:/data:ro -v ./reports:/reports \' + #10 +
    '  -e TFA_SMTP_HOST=smtp.office365.com -e TFA_SMTP_PORT=587 -e TFA_SMTP_SECURITY=1 \' + #10 +
    '  -e TFA_SMTP_USER=reports@company.com -e TFA_SMTP_PASSWORD=... -e TFA_SMTP_TO=it@company.com \' + #10 +
    '  tfolderaudit --scan /data --pdf /reports/data.pdf --mail always</code></pre>' + #10 +
    '<p>Mount data folders read-only (<code class="s">:ro</code>) when you only take inventory.</p>' + #10 +
    '<h2 id="m16">16. Environment variables</h2>' + #10 +
    '<table><tr><th>Variable</th><th>Effect</th></tr><tr><td><code class="s">TFA_LANG</code></td><td><code class="s">en</code> / <code class="s">vi</code></td></tr><tr><td><code class="s">TFA_CONFIG</code>' +
    '</td><td>fixed settings folder</td></tr><tr><td><code class="s">TFA_PORT</code>, <code class="s">TFA_DATA</code>, <code class="s">TFA_REPORTS</code>, <code class="s">TFA_PASSWORD</code></td><td>server' +
    ' edition</td></tr><tr><td><code class="s">TFA_MCP_TOKEN</code></td><td>MCP token of the server edition (AI assistants – section 14)</td></tr><tr><td><code class="s">TFA_SMTP_HOST</code> … <code cl' +
    'ass="s">TFA_SMTP_TO</code></td><td>override email settings (section 8)</td></tr><tr><td><code class="s">TFA_EXPERIMENTAL=1</code></td><td>enable experimental features (remote sources)</td></tr><tr><td' +
    '><code class="s">TFA_REMOTE_PASSWORD</code></td><td>password for <code class="s">--remote-save</code></td></tr><tr><td><code class="s">TFA_LICENSE</code></td><td>Pro activation key (long key or path t' +
    'o a <code class="s">.lic</code> file) – handy for Docker / NAS</td></tr></table>' + #10 +
    '<h2 id="m17">17. Recipes</h2>' + #10 +
    '<table><tr><th>Task</th><th>Command</th></tr><tr><td>Weekly usage report for management, by email</td><td><code>--scan &quot;\\fs01\Data&quot; --profile &quot;Management summary&quot; --pdf &quot;D:\R' +
    'eports\{name}_{date}.pdf&quot; --mail always</code></td></tr><tr><td>One report per department</td><td><code>--scan &quot;\\fs01\Data&quot; --units &quot;*&quot; --split unit --pdf &quot;D:\Reports\{u' +
    'nit}_{date}.pdf&quot;</code></td></tr><tr><td>Find large Outlook (.pst) files</td><td><code>--scan &quot;\\fs01\Users&quot; --find &quot;ext=pst; size&gt;=2GB&quot; --find-csv D:\Reports\pst.csv</code' +
    '></td></tr><tr><td>Files nobody changed for 3+ years</td><td><code>--scan &quot;\\fs01\Data&quot; --find &quot;age&gt;=1095&quot; --find-csv D:\Reports\old.csv</code></td></tr><tr><td>Hourly ransomwar' +
    'e alert</td><td>hourly task: <code>--scan &quot;\\fs01\Data&quot; --alerts --mail alert --no-history</code></td></tr><tr><td>Quarterly permission review</td><td><code>--perm &quot;\\fs01\Data&quot; --' +
    'perm-profile &quot;Quarterly review&quot; --xlsx &quot;D:\Reports\permissions_{date}.xlsx&quot;</code></td></tr><tr><td>Check that a backup is intact</td><td><code class="s">--verify &quot;E:\Backup\m' +
    'anifest_sha256.csv&quot;</code> (code 3 = differences)</td></tr><tr><td>Folder diagram for documentation</td><td><code>--scan &quot;\\fs01\Data&quot; --tree-txt D:\tree.txt --tree-depth 3 --tree-unico' +
    'de</code></td></tr></table></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;

const
  CLI_GUIDE_DOC_EN: string =
    'H1	Command-line guide – tFolderAudit' + #10 +
    'P	The command-line edition does almost everything the GUI does: scan disk usage, export reports, audit permissions and security, find duplicate files, send email, and run the folder tools. Use it to *' +
    '*run on a schedule** (Task Scheduler, cron), on **headless servers / NAS**, or from **scripts** (PowerShell, batch, bash).' + #10 +
    'P	Quick list of every option: `tFolderAudit-cli.exe --help`. This guide explains the options by task, with examples.' + #10 +
    'H2	m1	1. Getting started' + #10 +
    'H3		Which file to run' + #10 +
    'TR	System	Command	Notes' + #10 +
    'TR	Windows	`tFolderAudit-cli.exe`	next to `tFolderAudit.exe` in the portable package – **use this in scripts**: waits until done and returns an exit code' + #10 +
    'TR	Windows	`tFolderAudit.exe --scan …`	also works, but it is a GUI program, so scripts cannot wait for it or read its exit code' + #10 +
    'TR	Linux / NAS (SPK package)	`tfolderaudit`	' + #10 +
    'TR	Docker	`docker run --rm … tfolderaudit <options>`	see section 15' + #10 +
    '/T' + #10 +
    'P	On Windows, **run as administrator** when scanning company-wide drives / shares: the app enables the *Backup privilege* to read folders that deny access – still **read-only**, permissions are neve' +
    'r changed.' + #10 +
    'H3		General rules' + #10 +
    'LI	Paths with spaces must be in **double quotes**: `--scan "D:\My Projects"`.' + #10 +
    'LI	Network shares use UNC paths: `"\\fs01\Data"` (no drive mapping needed).' + #10 +
    'LI	**File name patterns** in `--html`, `--pdf`, `--csv`…: `{name}` scanned folder name · `{date}` date (yyyy-mm-dd) · `{time}` time · `{host}` computer name. E.g. `--pdf "D:\Reports\{name}_{date}' +
    '.pdf"` → `Data_2026-12-08.pdf`. Missing target folders are created.' + #10 +
    'LI	**Language** of reports & messages: `--lang en` · `--lang vi` (or the `TFA_LANG` environment variable).' + #10 +
    'LI	**Report profiles** created in the GUI (*Report profile* button) work on the command line: `--profile "<name>"`. List them: `--list-profiles`. Options given on the command line **override** the pro' +
    'file.' + #10 +
    'LI	Settings (profiles, source sets, email, connections…) are shared with the GUI: the portable edition (writable exe folder, not under Program Files) keeps them next to the exe; installed editions u' +
    'se `%APPDATA%\tinsoftware\tFolderAudit` (Windows), `~/.config/tFolderAudit` (Linux). Override with the environment variable `TFA_CONFIG=<folder>`.' + #10 +
    'H3		Exit codes (for scripts)' + #10 +
    'TR	Code	Meaning' + #10 +
    'TR	0	done' + #10 +
    'TR	1	error (unreadable folder, email failed, some files failed to copy…)' + #10 +
    'TR	2	wrong options / missing configuration / feature locked' + #10 +
    'TR	3	compare / manifest check: **differences found** · backup series (`--dup-mode series`): **series need attention** · `--type-real`: **renamed / disguised / mismatched files**' + #10 +
    'TR	10	`--check-update`: a new version is available' + #10 +
    '/T' + #10 +
    'P	PowerShell: `& .\tFolderAudit-cli.exe --scan … ; if ($LASTEXITCODE -ne 0) { … }` · batch: `if errorlevel 1 …` · bash: `$?`.' + #10 +
    'H2	m2	2. Scan disk usage & export reports' + #10 +
    'P	Basic command: `--scan <folder>` + at least one output (`--html`, `--pdf`, `--csv`, `--tree-txt`, `--find`…).' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\Reports\{name}_{date}.pdf"' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\ --html D:\Reports\drive-D.html --csv D:\Reports\drive-D.csv' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "Management summary" --pdf "D:\Reports\{name}_{date}.pdf"' + #10 +
    '/C' + #10 +
    'TR	Option	Effect' + #10 +
    'TR	`--html <file>` · `--pdf <file>`	formatted report according to the profile' + #10 +
    'TR	`--csv <file>`	the whole folder tree (opens in Excel); with data groups also `<name>_units.csv`' + #10 +
    'TR	`--tree-txt <file>`	text tree diagram (like `tree /A`); `--tree-files` include files · `--tree-depth <n>` · `--tree-size` · `--tree-by-size` · `--tree-unicode`' + #10 +
    'TR	`--threads <n>`	scan threads (default: network drives 12, local drives 4)' + #10 +
    'TR	`--exclude "<pattern;…>"`	skip folders, e.g. `"node_modules;.git;$RECYCLE.BIN"` (Synology NAS: `"#recycle;@eaDir;#snapshot"`)' + #10 +
    'TR	`--compare last|<.tfs file>|none`	compare with a previous scan (default `last`)' + #10 +
    'TR	`--no-history`	do not save this scan to history' + #10 +
    'TR	`--no-trend`	omit the *Storage trend & disk-full forecast* section' + #10 +
    'TR	`--owners`	add the *Usage by owner* section (reads each file''s owner – slow)' + #10 +
    'TR	`--with-perm`	add the *Usage & permissions* section (read-only) · `--perm-depth <n>` · `--perm-profile <name>`' + #10 +
    'TR	`--manifest`	also export a SHA-256 manifest (`<name>_sha256.csv` + `<name>.sha256`) – reads every file, slow · PRO' + #10 +
    '/T' + #10 +
    'H3		Data groups (departments, projects…)' + #10 +
    'P	`--units` groups folders so the report is broken down by department. Paths are relative to the scanned folder, separated by `;`:' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf D:\Reports\data.pdf ^' + #10 +
    'C	  --units "Accounting = Accounting dept | Back office; Sales\* ; Projects\2026\*"' + #10 +
    '/C' + #10 +
    'LI	`*` = every subfolder is a group; `= Display name`; `| Division` = combine groups into a division.' + #10 +
    'LI	A group inside another group: by default its size is **subtracted** from the parent (each byte counted once); `--units-gross` = do not subtract · `--units-net` = subtract.' + #10 +
    'LI	`--scope units` = report only on the data groups · `--scope all` = the whole folder.' + #10 +
    'H3		Splitting reports' + #10 +
    'TR	Option	Effect' + #10 +
    'TR	`--split unit`	one report per data group (`{unit}` in the file name), plus a summary report' + #10 +
    'TR	`--split group`	one report per division' + #10 +
    'TR	`--split none`	no splitting' + #10 +
    'TR	`--no-summary`	when splitting: omit the summary report' + #10 +
    'TR	`--one-file`	when splitting: a single file – overview first, each group on the following pages (`--separate-files` = several files)' + #10 +
    '/T' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --profile "By department" --split unit --pdf "D:\Reports\{unit}_{date}.pdf"' + #10 +
    '/C' + #10 +
    'H3		Layout & report details' + #10 +
    'LI	Fonts, paper: `--font "Exo 2"` (`--font-body` / `--font-head` separately) · `--font-size 10` · `--paper A4|A3|A5|Letter` · `--landscape` · `--margin 15` · `--color #2563EB`.' + #10 +
    'LI	Text fields: `--title`, `--subtitle`, `--doc-no "RPT-{year}-01/IT"`, `--report-date`, `--date-style 0|1|2`, `--to`, `--classif "Internal"`, `--org`, `--author`, `--footer`. Placeholders: `{name} {d' +
    'ate} {day} {month} {quarter} {year} {host}`.' + #10 +
    'LI	`--hide-tech` hides technical details (computer, account, scan time) · `--clean` clean report (no app name / logo – PRO).' + #10 +
    'H2	m3	3. Find files by criteria' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --find "ext=pst,ost; size>=1GB" --find-csv D:\Reports\pst.csv' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --find "age>=365; path=Archive" --find-csv D:\Reports\old.csv' + #10 +
    '/C' + #10 +
    'P	Criteria separated by `;` (all must match): `name=` `notname=` (masks `*` `?`) · `ext=` (several extensions with `,`) · `path=` · `size>=` `size<` (`500KB`, `1GB`) · `age>=` `age<=` (days since ' +
    'last modified) · `after=` `before=` (`yyyy-mm-dd`) · `attr=` `noattr=` (`R H S A C E O L`). Without `--find-csv` only a summary is printed.' + #10 +
    'H3		By type – video, images, music… and real-type detection (PRO)' + #10 +
    'C	rem every video + image (by extension, free)' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --type video,image --type-csv D:\Reports\video-images.csv' + #10 +
    'C	rem detect real type: only write files with issues (wrong / no extension, disguised, content mismatch)' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --type-real --type-issues --type-csv D:\Reports\real-type.csv' + #10 +
    '/C' + #10 +
    'P	`--type` = `video image audio doc sheet slide pdf ebook archive disk backup email db exe script code font design other` (several groups separated by `,`; empty = all) · `--type-real` (PRO) reads th' +
    'e first 64 KB of each file · `--type-issues` writes only files with issues · issues found → exit code **3**. `--find` accepts `type=video,image` (by extension).' + #10 +
    'H2	m4	4. Duplicate files' + #10 +
    'P	**Report only** – the command line never deletes / moves files (handle them in the GUI, Find files › Duplicates tab).' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --dup-html D:\Reports\dups.html --dup-csv D:\Reports\dups.csv --dup-min 1MB' + #10 +
    '/C' + #10 +
    'P	`--dup-min <size>` (default 500KB) · `--dup-types video;image;audio;doc;email;archive;db;software;code;temp;font;other` · `--dup-keep oldest|newest|shortest|<preferred folder>` (suggested copy to ' +
    'keep) · `--no-dup-cache`.' + #10 +
    'H3		Modes – same name, similar names, backup series (PRO)' + #10 +
    'C	rem same file name in different folders (ignoring case and Vietnamese accents)' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --dup-mode name --dup-html D:\Reports\same-name.html' + #10 +
    'C	rem similar names: "Report Q3 (1).docx", "report_q3 - Copy.docx", "Report Q3 final.docx"…' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --dup-mode similar --dup-sim 80 --dup-csv D:\Reports\similar.csv' + #10 +
    'C	rem backup series: keep a GFS set per series, report copies outside the policy + backup health' + #10 +
    'C	tFolderAudit-cli.exe --scan E:\Backup --dup-mode series --dup-policy 7d,4w,12m,2y --dup-html D:\Reports\backups.html --mail alert' + #10 +
    '/C' + #10 +
    'TR	`--dup-mode`	Finds	Reads content' + #10 +
    'TR	`content` (default)	byte-identical files	yes (xxHash64)' + #10 +
    'TR	`name`	same file name in **different folders**; flags same / different size	no' + #10 +
    'TR	`similar`	similar names after removing accents, case, separators, copy suffixes (`Copy`, `(1)`, `final`, `_v2`…) – same extension	no' + #10 +
    'TR	`series`	same base name, different **timestamp** (`2026-12-01`, `20261201`, `01-12-2026_2300`…) or **version number** (`_v2`, `(3)`, `.001`, `.bak`)	no' + #10 +
    '/T' + #10 +
    'LI	`--dup-sim <50–100>` (default 85) – name similarity for `similar`.' + #10 +
    'LI	`--dup-policy` – retention policy for `series`: `keep:N` (N newest) · `age:<days>,<minimum>` · GFS `7d,4w,12m,2y` (newest copy per day / week / month / year). Copies **outside the policy** can ' +
    'be cleaned up; the space they use is reported.' + #10 +
    'LI	**Backup health** (`series`): newest copy too old for the usual interval (the backup job may have stopped), missing backups, unusually small copies (< 50% of usual – may be corrupt) → exit code' +
    ' **3**; with `--mail` a *Backup health* alert is sent.' + #10 +
    'LI	`--dup-across-dirs` – merge same-named series across folders (default: one series per folder).' + #10 +
    'LI	`--dup-sort waste|name|size|date|count|path` – group order in reports.' + #10 +
    'LI	Name-based modes have no minimum size by default (`--dup-min` still applies if given). Groups marked *Not a duplicate* in the GUI (`dup-ignore.txt`) are skipped on the command line too.' + #10 +
    'LI	Scheduled runs: **Settings › Schedules & tasks › New schedule › Check backup series**.' + #10 +
    'H2	m5	5. Security & compliance (read-only)' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --sec-html D:\Reports\security.html --sec-csv D:\Reports\security.csv' + #10 +
    'C	tFolderAudit-cli.exe --scan D:\Data --sec-html D:\Reports\security.html --sec-deep' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --open-csv D:\Reports\open-files.csv' + #10 +
    '/C' + #10 +
    'P	Checks: ransomware indicators, EFS-encrypted files, CLSID folders, hidden files, over-long paths, invalid names; volumes (BitLocker, Shadow Copies, quotas) and SMB shares. `--sec-deep` also reads al' +
    'ternate data streams (ADS), EFS users, `desktop.ini`, owners – slower. `--no-volume` skips the volume & share part. `--open-csv` lists open files (who has them, read / write) – it **never** closes' +
    ' files.' + #10 +
    'H3		Disk health (S.M.A.R.T.)' + #10 +
    'C	tFolderAudit-cli.exe --disk-health' + #10 +
    'C	tFolderAudit-cli.exe --disk-health --json' + #10 +
    'C	tFolderAudit-cli.exe --disk-health --html D:\Reports\disks.html --csv D:\Reports\disks.csv --mail alert' + #10 +
    '/C' + #10 +
    'P	Reads S.M.A.R.T. of every physical disk (HDD, SATA SSD, NVMe, USB disks via SAT bridges) – **read-only**, no self-test. Windows: run as administrator. Linux / NAS / Docker: needs `smartctl` (smart' +
    'montools) and root (Docker: `--privileged` or `--device /dev/sda`). Prints **Good / Needs attention / Danger**, life left, temperature, power-on hours, data written / TBW, the findings and a **plain-l' +
    'anguage verdict**. `--json` for scripts / monitoring. Exit codes: `0` all disks good · `3` a disk needs attention / is in danger · `1` no disk could be read. PRO: `--html` / `--csv` reports, trend &' +
    ' forecast (history in `<config folder>/disk-health/`), `--alerts` / `--mail [always|alert]` alerts (danger = URGENT, needs attention, new errors, ≥ 90 % of the warranty limit written or forecast wit' +
    'hin 90 days). Your own warranty limit: `disk-health.ini`, section `[tbw]`, `serial=TB`. Scheduled: **Schedules › New › Disk health**.' + #10 +
    'H3		Recycle Bin' + #10 +
    'C	tFolderAudit-cli.exe --recycle-bin' + #10 +
    'C	tFolderAudit-cli.exe --recycle-bin --all-users --json' + #10 +
    'C	tFolderAudit-cli.exe --empty-recycle-bin --older-than 30' + #10 +
    'C	tFolderAudit-cli.exe --empty-recycle-bin --older-than 30 --all-users --yes --mail alert' + #10 +
    'C	tFolderAudit-cli.exe --recycle-bin --path "\\fs01\Data" --alerts --max-gb 50 --max-pct 10' + #10 +
    '/C' + #10 +
    'P	`--recycle-bin` prints size, item count and oldest item of each drive''s Recycle Bin (`--json` for scripts). `--empty-recycle-bin` **deletes permanently** – without `--yes` it is only a dry run (pr' +
    'ints what would be deleted); `--drive D:` for one drive only. PRO: `--all-users` (every account – run as administrator), `--others` (list other users'' item names), `--path` (server `\\srv\share` →' +
    ' the server''s local Recycle Bin via `\\srv\X$`; NAS `#recycle` / `@Recycle` / `.recycle`), `--older-than <days>`, `--alerts` (exit code 3 when a drive''s Recycle Bin is ≥ `--max-gb` or ≥ `--max-pct' +
    '` % of the drive), `--mail`. Every emptying is logged in `recycle-log.csv`. Scheduled: **Schedules › Empty Recycle Bin**.' + #10 +
    'H3		Quick search by name' + #10 +
    'C	tFolderAudit-cli.exe --quick-find "contract ext:pdf"' + #10 +
    'C	tFolderAudit-cli.exe --quick-find "*.bak size:>1gb" --drive D: --limit 500 --json' + #10 +
    'C	tFolderAudit-cli.exe --quick-find "path:Accounting folder: 2026"' + #10 +
    '/C' + #10 +
    'P	Finds files / folders by name on whole drives without a scan. Windows + NTFS + run as administrator: reads the MFT via the USN journal (seconds for a million files); otherwise walks the folders. Def' +
    'ault: all fixed drives; `--drive` for one drive or folder. Syntax: words (all must match, case- and accent-insensitive) · `"exact phrase"` · `*.bak` · `ext:pdf,docx` · `path:<text>` · `folder:` /' +
    ' `file:` · `size:>1gb` / `size:<10kb` · `modified:>2026-01-01` · `!word` (exclude). Exit code `0` results found · `1` none.' + #10 +
    'H3		Recover hidden files (USB shortcut virus)' + #10 +
    'C	tFolderAudit-cli.exe --usb-check E:\' + #10 +
    'C	tFolderAudit-cli.exe --usb-fix E:\ --quarantine' + #10 +
    'C	tFolderAudit-cli.exe --usb-fix E:\ --quarantine --yes' + #10 +
    'C	tFolderAudit-cli.exe --usb-undo "%APPDATA%\tFolderAudit\usb-fix\unhide-20261215-101500.csv"' + #10 +
    '/C' + #10 +
    'P	`--usb-check` (read-only, `--json`): folders / files set Hidden + System, fake shortcuts (named like a hidden folder or running cmd / wscript / rundll32 / powershell / scripts), `autorun.inf`, scrip' +
    'ts at the drive root – exit code `3` when found. `--usb-fix` removes the Hidden / System / Read-only attributes, `--quarantine` also moves fake shortcuts / autorun / scripts into the quarantine fold' +
    'er (never deleted); without `--yes` it is only a dry run. Each fix prints a log file – `--usb-undo <log>` reverts it. Not an antivirus: scan the drive with Windows Security afterwards.' + #10 +
    'H3		Back up, restore & repair permissions' + #10 +
    'C	tFolderAudit-cli.exe --perm-backup "D:\Data" --out "E:\Backup\data-acl.tfaacl"' + #10 +
    'C	tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl"' + #10 +
    'C	tFolderAudit-cli.exe --perm-restore "E:\Backup\data-acl.tfaacl" --root "F:\Data" --owner --yes' + #10 +
    'C	tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op inherit' + #10 +
    'C	tFolderAudit-cli.exe --perm-fix "D:\Data\KeToan" --op orphans --tree --yes' + #10 +
    '/C' + #10 +
    'P	`--perm-backup` saves owner + permissions (ACL) of the whole tree (`--files` files too, `--sacl` auditing – admin) into `.tfaacl` plus an `.icacls` file that the built-in `icacls "<parent>" /resto' +
    're <file>.icacls` can restore without tFolderAudit (Linux: POSIX ACL via `getfacl` / `setfacl`). `--perm-restore` lists the items that differ from the backup (exit code `3`); `--yes` restores only tho' +
    'se (`--root` into another folder, `--owner` owners too). `--perm-fix --op inherit | reset | orphans | takeown` (Windows): re-enable inheritance · reset children to inherit only (like `icacls /reset /' +
    't`) · remove unknown accounts · take ownership for Administrators; without `--yes` it is a dry run; with `--yes` the current permissions are **backed up first** (undo command printed). PRO: `--tree`' +
    ', `--op reset`. Scheduled: **Schedules › Permission backup** (PRO). Every change is logged in `perm-fix-log.csv`.' + #10 +
    'H3		Access check & temporary access' + #10 +
    'C	tFolderAudit-cli.exe --access-check "\\fs01\Data\Accounting" --user CONGTY\lan.nguyen' + #10 +
    'C	tFolderAudit-cli.exe --grant "\\fs01\Data\Audit 2026" --user CONGTY\auditor --level read --days 7 --reason "2026 audit" --yes' + #10 +
    'C	tFolderAudit-cli.exe --temp-access-list' + #10 +
    'C	tFolderAudit-cli.exe --temp-access-revoke 261215101530123' + #10 +
    '/C' + #10 +
    'P	`--access-check` prints the effective access (share + NTFS + all groups + Deny + inheritance), what blocks it and the matching entries (`--json`; exit code `3` = no access). `--grant … --level rea' +
    'd|modify` adds one permission entry (logged); without `--yes` it is a dry run; with `--days N` it becomes **temporary access** (PRO) – revoked automatically by the *Revoke temporary access* schedule' +
    ' (`--temp-access-due`, every hour), email reminder one day before.' + #10 +
    'H3		Access review' + #10 +
    'C	tFolderAudit-cli.exe --access-review "\\fs01\Data" --days 14 --send' + #10 +
    'C	tFolderAudit-cli.exe --access-review-list' + #10 +
    'C	tFolderAudit-cli.exe --access-review-import RaSoatQuyen_KeToan.csv' + #10 +
    'C	tFolderAudit-cli.exe --access-review-apply --yes' + #10 +
    'C	tFolderAudit-cli.exe --access-review-minutes --out minutes.html' + #10 +
    '/C' + #10 +
    'P	`--access-review <folder>` starts a campaign: each subfolder (or `--units "A;B\*"`) is a group; lists the accounts / groups with access. `--send` (PRO) mails each group to its recipients with a CSV ' +
    'to fill **KEEP (GIỮ) / REVOKE (THU HỒI)**; `--if-due 3` only starts a new campaign when the latest is older than 3 months (used by the *Access review* schedule). `--access-review-apply` (PRO) revo' +
    'kes the REVOKE rows – backing up permissions first; without `--yes` it is a dry run (exit code 2). `--access-review-minutes` writes HTML minutes. No campaign id = the latest one.' + #10 +
    'H3		Ransomware canaries' + #10 +
    'C	tFolderAudit-cli.exe --canary-place "\\fs01\Data\Accounting"' + #10 +
    'C	tFolderAudit-cli.exe --canary-check' + #10 +
    'C	tFolderAudit-cli.exe --canary-watch 59' + #10 +
    'C	tFolderAudit-cli.exe --canary-list --json' + #10 +
    'C	tFolderAudit-cli.exe --canary-rearm' + #10 +
    '/C' + #10 +
    'P	`--canary-place` places 2 canary files (sorting first / last); `--canary-check` checks once – exit code `3` = a canary was modified / deleted / renamed (logged to `canary-log.csv`); `--canary-watc' +
    'h <minutes>` (PRO) watches continuously, checks every 30 seconds, sends the urgent email and (if enabled) disconnects the suspect''s SMB sessions – the *Ransomware canaries* schedule runs it hourly. ' +
    '`--canary-rearm` re-arms after an incident; `--canary-remove <folder|all>`.' + #10 +
    'H3		Recent growth (who filled the drive?)' + #10 +
    'C	tFolderAudit-cli.exe --recent-growth D:\ --hours 24' + #10 +
    'C	tFolderAudit-cli.exe --recent-growth "\\fs01\Data" --hours 168 --alert-gb 100 --html growth.html --mail alert' + #10 +
    '/C' + #10 +
    'P	New / grown files in the last N hours grouped by owner and folder + largest files. Windows NTFS + admin: USN journal (seconds); otherwise walks by modified time. `--alert-gb N`: exit code `3` when o' +
    'ne owner added ≥ N GB. PRO: `--html`, `--mail`, scheduled job *Recent growth*.' + #10 +
    'H3		File server handover document, migration, storage cost' + #10 +
    'C	tFolderAudit-cli.exe --handover D:\Data --html handover.html' + #10 +
    'C	tFolderAudit-cli.exe --migrate-check --src D:\Data --dst "\\new-fs\E$\Data"' + #10 +
    'C	tFolderAudit-cli.exe --migrate-verify --src D:\Data --dst "\\new-fs\E$\Data"' + #10 +
    'C	tFolderAudit-cli.exe --cost-set 250000 --copies 3 --currency ₫' + #10 +
    '/C' + #10 +
    'P	`--handover` writes the file server handover document (drives, shares & share permissions, quotas, main folders, schedules, temporary access, handover notes). `--migrate-check` / `--migrate-verify` ' +
    'run the pre-check / verify steps of the migration assistant (exit code `3` = blockers / differences). `--cost-set` stores the price per TB per month used for the estimated cost in reports (0 = off).' + #10 +
    'H2	m6	6. Permission matrix (read-only)' + #10 +
    'C	tFolderAudit-cli.exe --perm "\\fs01\Data" --depth 3 --html D:\Reports\permissions.html --xlsx D:\Reports\permissions.xlsx' + #10 +
    'C	tFolderAudit-cli.exe --perm "\\fs01\Data" --perm-profile "Quarterly review" --html "D:\Reports\permissions_{date}.html"' + #10 +
    '/C' + #10 +
    'TR	Option	Effect' + #10 +
    'TR	`--depth <n>`	number of levels (root = 1, default 3) · `--depth-at "Accounting=4;Projects\2026=5"` per-branch depth' + #10 +
    'TR	`--skip-dirs` · `--skip-users`	exclude folders (whole branch) / accounts from the audit' + #10 +
    'TR	`--hide-dirs` · `--hide-users`	hide from the table (still audited) · `--hide-cols name;dept;note`' + #10 +
    'TR	`--usermap <file.csv>`	`account;full name;department` – display names' + #10 +
    'TR	`--codes icacls|custom|"R1=R/RX:Read only;RW=M/F:Read write"`	permission codes in the table' + #10 +
    'TR	`--show-admins`	also show SYSTEM, Administrators, CREATOR OWNER…' + #10 +
    'TR	`--no-ldap`	do not query Active Directory' + #10 +
    'TR	`--with-size`	show the size under each folder name' + #10 +
    'TR	`--user-sort account|name` · `--folder-sort az|za`	sorting' + #10 +
    'TR	`--omit legend;includes;groups;changes;risks;details;data`	omit report parts' + #10 +
    'TR	`--compare last|<.tps file>|none` · `--no-history`	compare with the previous audit' + #10 +
    '/T' + #10 +
    'H2	m7	7. Multi-source scan (PRO)' + #10 +
    'P	Combines several drives / folders / shares into **one tree** – one branch per source. By default exports a summary report plus one report per source.' + #10 +
    'C	rem a source set saved in the GUI (Sources ▾ › Source sets…)' + #10 +
    'C	tFolderAudit-cli.exe --sources "File servers" --pdf "D:\Reports\{unit}_{date}.pdf"' + #10 +
    'C	' + #10 +
    'C	rem or list the sources directly, separated by |' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data|\\fs02\Projects|E:\Archive" --set-name "File servers" --html D:\Reports\all.html' + #10 +
    '/C' + #10 +
    'P	`--split none` = summary report only. Sources that cannot be opened are skipped with a warning; the rest are still scanned. Trends & scan comparison use the set name (`--set-name`).' + #10 +
    'P	**Importing a source list** (e.g. tNetKit › *Export shares for tFolderAudit*, or typed by hand): one path per line, or a CSV whose first column is used (`;` `,` tab); header lines, `#` lines and d' +
    'uplicates are skipped. Saving a set needs no PRO – scanning several sources does.' + #10 +
    'C	tFolderAudit-cli.exe --import-sources D:\shares.csv --name "LAN shares"' + #10 +
    'C	tFolderAudit-cli.exe --list-sources' + #10 +
    'C	tFolderAudit-cli.exe --sources "LAN shares" --html D:\Reports\shares.html --with-perm' + #10 +
    '/C' + #10 +
    'P	The GUI opens them directly: `tFolderAudit.exe --source-file D:\shares.csv --name "LAN shares"` (save then scan) or `tFolderAudit.exe --source-set "LAN shares"`; add `--page perm|files|tree|types|ag' +
    'es|units|dup|security|volume` to open that tab when the scan ends (e.g. `tFolderAudit.exe "\\NAS01\Public" --page files`).' + #10 +
    'H2	m8	8. Email & threshold alerts (PRO)' + #10 +
    'P	Configure the SMTP server, recipients and thresholds once in the GUI: **Settings › Email & alerts** (server edition: the Settings page).' + #10 +
    'C	rem test the email settings' + #10 +
    'C	tFolderAudit-cli.exe --mail-test --mail-to it@company.com' + #10 +
    'C	' + #10 +
    'C	rem scan and always send the report (PDF attached)' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --pdf "D:\Reports\{name}_{date}.pdf" --mail always' + #10 +
    'C	' + #10 +
    'C	rem send only when there is an alert (disk almost full, sudden growth, quota exceeded, ransomware)' + #10 +
    'C	tFolderAudit-cli.exe --sources "File servers" --pdf "D:\Reports\{unit}_{date}.pdf" --mail alert --mail-to "it@company.com;boss@company.com"' + #10 +
    'C	' + #10 +
    'C	rem only check the thresholds and print the result' + #10 +
    'C	tFolderAudit-cli.exe --scan "\\fs01\Data" --alerts' + #10 +
    '/C' + #10 +
    'P	`--mail always|alert|never` · `--mail-to "<address;…>"` overrides the saved recipients. Alerts appear at the top of the email, followed by a summary of changes since the previous scan (top 5 grow' +
    'ing folders); reports are attached (above the size limit only the path is included). Ransomware indicators are flagged **URGENT** in the subject and also sent to the *Also send URGENT alerts to* list.' + #10 +
    'LI	**No repeated alerts**: `--mail alert` only sends when an alert is **new**, **worse** or due for a **reminder** (Settings › Email & alerts › Noise control); cleared alerts are listed as "resolv' +
    'ed". The key is per scanned folder – override with `--mail-scope <key>`.' + #10 +
    'LI	`--mail-attach link` lists report paths instead of attaching · `--mail-attach none` does not mention files.' + #10 +
    'LI	`--mail-units`: split the report by data group and send each group to its own recipients (Settings › Report recipients); the general recipients still get the summary.' + #10 +
    'LI	Permission audits (`--perm`) and SHA-256 verification (`--verify`) also accept `--alerts` / `--mail`: high / medium risks, permissions changed since last time · files modified / missing / new comp' +
    'ared with the catalog.' + #10 +
    'P	Environment variables override the settings (handy for Docker): `TFA_SMTP_HOST`, `TFA_SMTP_PORT`, `TFA_SMTP_SECURITY` (0 none · 1 STARTTLS · 2 SSL), `TFA_SMTP_USER`, `TFA_SMTP_PASSWORD`, `TFA_SMTP' +
    '_FROM`, `TFA_SMTP_TO`.' + #10 +
    'P	**Send via Microsoft 365 (Microsoft Graph – EXPERIMENTAL, needs `--experimental`):** no SMTP server / password – sign in once with a device code (`Mail.Send` permission); mail is sent from that ' +
    'account''s mailbox. Requires the Client ID of an app registered in Microsoft Entra ID (delegated `Mail.Send`, *Allow public client flows* on). Graph messages are limited to 4 MB, so attachments are cap' +
    'ped at 2 MB.' + #10 +
    'C	tFolderAudit-cli.exe --experimental --mail-login --client-id <Client ID> --tenant company.onmicrosoft.com' + #10 +
    'C	tFolderAudit-cli.exe --experimental --mail-test --mail-to it@company.com' + #10 +
    'C	rem back to SMTP' + #10 +
    'C	tFolderAudit-cli.exe --mail-via smtp' + #10 +
    '/C' + #10 +
    'H2	m9	9. Remote sources – FTP / SFTP / OneDrive / SharePoint (EXPERIMENTAL)' + #10 +
    'P	**Locked** by default. Enable for one run with `--experimental`, or permanently in **Settings › Experimental features** (or the environment variable `TFA_EXPERIMENTAL=1`). Only folder & file listi' +
    'ngs are read (name, size, modified date) – file contents are never downloaded and nothing is changed on the server. OneDrive / SharePoint are PRO.' + #10 +
    'C	rem create a connection (password via an environment variable so it does not appear on the command line)' + #10 +
    'C	set TFA_REMOTE_PASSWORD=secret' + #10 +
    'C	tFolderAudit-cli.exe --remote-save NAS01 --kind ftps --host nas01.company.local --user report --root /data --insecure' + #10 +
    'C	set TFA_REMOTE_PASSWORD=' + #10 +
    'C	' + #10 +
    'C	tFolderAudit-cli.exe --remote-list' + #10 +
    'C	tFolderAudit-cli.exe --experimental --remote-test NAS01' + #10 +
    'C	tFolderAudit-cli.exe --experimental --scan "ftp://NAS01/Accounting" --html D:\Reports\nas01.html' + #10 +
    'C	tFolderAudit-cli.exe --experimental --scan "sftp://report@10.0.0.5/srv/data" --csv D:\Reports\srv.csv' + #10 +
    '/C' + #10 +
    'LI	Path: `<kind>://<connection name or host>/<folder>` – kinds: `ftp`, `ftps`, `sftp`, `onedrive`, `sharepoint`. A host given directly (no saved connection) has no password: anonymous FTP, SFTP uses' +
    ' this computer''s SSH keys.' + #10 +
    'LI	`--remote-save <name> --kind …` creates / edits: `--host`, `--port`, `--user`, `--password` (prefer `TFA_REMOTE_PASSWORD`), `--root`, `--insecure` (FTPS self-signed certificate), `--hostkey <SHA2' +
    '56>` (SFTP), `--site`, `--library`, `--tenant`, `--client-id` (OneDrive / SharePoint). Delete: `--remote-delete <name>`.' + #10 +
    'LI	OneDrive / SharePoint sign in with a **device code** in the GUI (*Sign in to Microsoft…* button in the connection dialog); requires the Client ID of an app registered in Microsoft Entra ID (a sha' +
    'red tinsoftware app will come later).' + #10 +
    'LI	SFTP on Windows uses `curl\curl.exe` bundled in the portable package (libssh2 SSH library) – extract the whole `curl` folder next to `tFolderAudit.exe`. Set the server key fingerprint `--hostkey ' +
    'SHA256:…` (get it with `ssh-keyscan <host> | ssh-keygen -lf -` on a trusted machine); left blank, the server key is not verified.' + #10 +
    'LI	Works in source sets: `--scan "\\fs01\Data|ftp://NAS01/data" --set-name "Everything" --experimental`.' + #10 +
    'H2	m10	10. Tools that change data – always do a dry run first' + #10 +
    'P	The commands below **change data**. Always run them with `--dry-run` first (plans only; add `--plan-csv <file>` to see the list) before running for real. Every real run writes a **CSV log** and can ' +
    'be undone.' + #10 +
    'H3		Bulk folder creation' + #10 +
    'C	tFolderAudit-cli.exe --mkdirs "Departments" --root "\\fs01\Data" --data D:\departments.csv --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --mkdirs "Departments" --root "\\fs01\Data" --data D:\departments.csv' + #10 +
    '/C' + #10 +
    'P	Only creates new folders – never deletes, renames or touches files / permissions. `--no-accent` strips diacritics · `--no-header`.' + #10 +
    'H3		Bulk copy & move' + #10 +
    'C	tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --dry-run --plan-csv D:\plan.csv' + #10 +
    'C	tFolderAudit-cli.exe --copy "D:\Data" --dest "\\nas01\Backup\Data" --conflict newer --acl --verify' + #10 +
    'C	tFolderAudit-cli.exe --copy "D:\Scan" --dest "\\fs01\Data\Scan" --move --filter "ext=pdf; age>=1"' + #10 +
    'C	tFolderAudit-cli.exe --copy-job "Nightly backup"' + #10 +
    'C	tFolderAudit-cli.exe --undo-copy "<.csv log printed on the Log: line>"' + #10 +
    '/C' + #10 +
    'P	`--move` move · `--mirror` one-way sync (PRO – extra files at the target are moved away only with `--confirm-extras`; `--extras quarantine|recycle|keep`) · `--conflict skip|newer|diff|always|ren' +
    'ame` · `--filter "<criteria as in --find>"` · `--exclude` · `--acl` keep NTFS permissions · `--verify` SHA-256 verification (PRO) · `--no-backup` · `--subdir` · `--engine auto|builtin|robocopy`' +
    '.' + #10 +
    'H3		Organize files by rules' + #10 +
    'C	tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --organize-folder "%USERPROFILE%\Downloads" --preset bytype' + #10 +
    'C	tFolderAudit-cli.exe --organize "Tidy scan folder" --plan-csv D:\plan.csv --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --undo-organize "<.csv log printed on the Log: line>"' + #10 +
    '/C' + #10 +
    'P	Built-in presets: `bytype` (by type) · `photos` (photos & videos by year/month) · `archive` (old files → Archive) · `cleanup` (old temp files → Recycle Bin); `--recurse` includes subfolders. ' +
    '`--organize-watch <rule set>` watches a folder and organizes new files automatically (PRO, runs until Ctrl+C).' + #10 +
    'H3		Compare folders (read-only)' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --cmp-html D:\Reports\compare.html' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Backup\Data" --content --cmp-csv D:\Reports\diff.csv' + #10 +
    'C	tFolderAudit-cli.exe --verify "E:\Archive\manifest_sha256.csv"' + #10 +
    '/C' + #10 +
    'P	`--content` compare contents (PRO) · `--acl` compare NTFS permissions (PRO) · `--list-same` · `--against <.csv/.sha256 manifest>` = check against a manifest · `--verify <manifest> [--root <folde' +
    'r>] [--quick]` (PRO). Exit code **3** = differences found. Always prints a **verdict** `COMPLETE` / `INCOMPLETE` (is A fully saved in B). `--anywhere` (PRO): find content matches anywhere in B.' + #10 +
    'P	**Delete from A files already in B** (PRO – only files verified byte for byte, both sides re-read right before deleting, B is never touched):' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Archive\Data" --anywhere --delete-verified --dry-run' + #10 +
    'C	tFolderAudit-cli.exe --compare-dirs "D:\Data" --against "\\nas01\Archive\Data" --anywhere --delete-verified quarantine --yes' + #10 +
    'C	tFolderAudit-cli.exe --undo-quarantine "D:\tFolderAudit-CachLy\20261227-090000"' + #10 +
    '/C' + #10 +
    'P	`--delete-verified quarantine|recycle|delete` (default `quarantine`) · runs only with a **COMPLETE** verdict – add `--partial` to process just the verified files · `--dry-run` preview · `--yes`' +
    ' run for real · `--quarantine-dir <folder>` · refused when A and B are nested. `--undo-quarantine <log | quarantine folder>` moves files back (also for duplicate quarantine). Exit code **3** = files' +
    ' skipped.' + #10 +
    'H2	m11	11. Scheduling' + #10 +
    'H3		Schedules & tasks (recommended)' + #10 +
    'P	Create schedules in the GUI: **Settings › Schedules & tasks › New schedule** – storage scan, permission audit, storage + permissions, SHA-256 verification, copy, organize. Schedules are stored' +
    ' in `jobs.ini` (config folder); Task Scheduler only calls:' + #10 +
    'C	tFolderAudit-cli.exe --list-jobs' + #10 +
    'C	tFolderAudit-cli.exe --job <schedule ID | name>' + #10 +
    '/C' + #10 +
    'P	Each run: folder `<output folder>\<yyyy-mm-dd_hhnnss>\` (reports + `run.log`), history `job-log\<ID>.csv`, the N most recent runs kept; no overlapping runs (another running schedule is waited for up' +
    ' to 90 minutes); failed schedules / schedules that did not run on time → email (Settings › Email & alerts). The Windows task is created from XML: **runs when missed** (computer was off), no overla' +
    'pping instances, 12-hour limit; choose *Another account* to run whether signed in or not (the password is passed to Windows only, never saved).' + #10 +
    'H3		Windows – Task Scheduler (by hand)' + #10 +
    'P	To create a task yourself with `schtasks` (from an elevated command prompt):' + #10 +
    'C	schtasks /Create /TN "tFolderAudit\Scan Data" /SC WEEKLY /D MON /ST 07:00 /RL HIGHEST /F ^' + #10 +
    'C	  /TR "\"C:\Tools\tFolderAudit\tFolderAudit-cli.exe\" --scan \"\\fs01\Data\" --pdf \"D:\Reports\{name}_{date}.pdf\" --mail alert"' + #10 +
    '/C' + #10 +
    'P	The account running the task must be able to read the network shares (usually a service account, with *Run whether user is logged on or not*).' + #10 +
    'H3		Linux / NAS – cron' + #10 +
    'C	# every Monday at 7:00' + #10 +
    'C	0 7 * * 1 /usr/local/bin/tfolderaudit --scan /volume1/data --pdf "/volume1/reports/{name}_{date}.pdf" --mail alert' + #10 +
    '/C' + #10 +
    'H3		Server edition with a web interface (NAS / Docker / Windows Server)' + #10 +
    'C	tFolderAudit-cli.exe --serve --port 8080 --data "D:\Shares" --reports "E:\Reports"' + #10 +
    '/C' + #10 +
    'P	Schedule jobs, pick folders and configure email in the browser. Environment variables: `TFA_PORT`, `TFA_DATA` (several areas separated by `;`), `TFA_REPORTS`, `TFA_CONFIG`, `TFA_PASSWORD` (initial a' +
    'dmin password). Details: `docs/gd6-nas.md`.' + #10 +
    'H2	m12	12. Activating Pro' + #10 +
    'P	**PRO** features (email & alerts, multi-source scan, SHA-256 manifest, OneDrive / SharePoint, scheduled / mirror / verified copy, folder watching, compare by content / permissions / anywhere in B, d' +
    'elete from A files already in B) come with a **30-day trial** from the first run. After that an activation key is required; the free features keep working. When a PRO feature is locked the command ret' +
    'urns exit code **2**.' + #10 +
    'C	rem status + machine ID (exit code 0 = Pro available, 2 = locked)' + #10 +
    'C	tFolderAudit-cli.exe --license' + #10 +
    'C	' + #10 +
    'C	rem activate online with a short key (needs Internet – the server counts computers)' + #10 +
    'C	tFolderAudit-cli.exe --activate TFA-ABCD-EFGH-JKLM-NPQR' + #10 +
    'C	' + #10 +
    'C	rem computer without Internet: show the machine ID, get a long key for this computer at' + #10 +
    'C	rem tbox.tinsoftware.net/en/activate/tfolderaudit (from a phone / another computer – short key + machine ID), then activate' + #10 +
    'C	tFolderAudit-cli.exe --machine-id' + #10 +
    'C	tFolderAudit-cli.exe --activate "D:\tFolderAudit.lic"' + #10 +
    'C	' + #10 +
    'C	rem remove the key from this computer (online key: frees 1 seat for another computer)' + #10 +
    'C	tFolderAudit-cli.exe --deactivate' + #10 +
    '/C' + #10 +
    'LI	**Perpetual** key: works forever; includes new versions until the *updates-until* date – builds released after that date lock PRO (older builds keep working).' + #10 +
    'LI	**Annual** key: PRO features lock when it expires, until renewed.' + #10 +
    'LI	Docker / NAS: set `TFA_LICENSE` = the long key or the path to a `.lic` file (mounted into the container), or enter it in the web interface › Settings › Activate Pro.' + #10 +
    'LI	Online activation sends to the tinsoftware server: the short key, a **machine ID** (a hash – reveals nothing about the hardware), the computer name and the version number – nothing about scanne' +
    'd data.' + #10 +
    'H2	m13	13. Updates' + #10 +
    'C	tFolderAudit-cli.exe --check-update' + #10 +
    'C	tFolderAudit-cli.exe --update' + #10 +
    '/C' + #10 +
    'P	`--check-update` returns exit code **10** when a new version is available · `--update` (Windows) downloads, verifies the SHA-256 and replaces the files next to the exe · `--force` reinstall · `--' +
    'source 1|2|3` ask only one source.' + #10 +
    'H2	m14	14. AI assistants – MCP server (PRO)' + #10 +
    'P	Let AI assistants (Claude Desktop / Claude Code, VS Code Copilot agent mode, Cursor…) call tFolderAudit through **MCP (Model Context Protocol)** and answer with real data: "why is drive D full?", ' +
    '"who can write to the Accounting folder?", "how much can we clean up?", "are the SQL backups regular?". The assistant starts the program itself – nobody types commands.' + #10 +
    'P	**Quickest – add automatically** (recommended): app › **Settings › AI assistant (MCP)** › *Add to every AI assistant on this computer* (or *Add / fix* per row), or the command line:' + #10 +
    'C	tFolderAudit-cli.exe --mcp-clients' + #10 +
    'C	tFolderAudit-cli.exe --mcp-install all' + #10 +
    'C	tFolderAudit-cli.exe --mcp-install claude-desktop --mcp-roots "D:\Data;\\fs01\share"' + #10 +
    'C	tFolderAudit-cli.exe --mcp-uninstall cursor' + #10 +
    '/C' + #10 +
    'P	Supported: `claude-desktop` (also the Microsoft Store edition – it reads the file in `%LOCALAPPDATA%\Packages\Claude_…\LocalCache\Roaming\Claude\`, not `%APPDATA%\Claude\`; tFolderAudit writes e' +
    'very copy it finds) · `claude-code` (via `claude mcp add --scope user`) · `cursor` · `windsurf` · `antigravity` (`~/.gemini/config/mcp_config.json`) · `gemini-cli` · `vscode` (user-level `mcp.js' +
    'on`) · `cline` · `codex` (`~/.codex/config.toml`) · `lmstudio`. Every write backs up `<file>.bak-tfa-<time>`, keeps all other entries and repairs files broken by a pasted second `{ }` block or by `' +
    'mcpServers` pasted inside `"preferences"`. Then quit the assistant completely and reopen it.' + #10 +
    'P	**On this computer (stdio) – step by step**' + #10 +
    'P	Needs: tFolderAudit unpacked (e.g. `D:\tFolderAudit\`), a PRO license or the trial. Copy the snippet with your real path from the app › **Settings › AI assistant (MCP)** (Copy buttons) or `tFold' +
    'erAudit-cli.exe --mcp-config`.' + #10 +
    'P	*Claude Desktop* (the Claude desktop app – also works on the Free plan):' + #10 +
    'OL	1.	Open Claude Desktop › **Settings › Developer › Edit Config** – it opens the exact `claude_desktop_config.json` Claude uses (do not hunt for the file in AppData – there may be several c' +
    'opies).' + #10 +
    'OL	2.	**Empty file / just `{}`**: replace everything with ```json { "mcpServers": { "tfolderaudit": { "command": "D:\\tFolderAudit\\tFolderAudit-cli.exe", "args": ["--mcp"] } } } ```' + #10 +
    'OL	3.	**File already has content** (usually `"preferences": { … }`): do **NOT** paste a second `{ … }` block at the end – a JSON file has **one** outer `{ }`. Add `"mcpServers"` **inside** that ' +
    'outer pair, **before the last `}`**, with a **comma** after the previous entry: ```json { "preferences": { …unchanged… }, "mcpServers": { "tfolderaudit": { "command": "D:\\tFolderAudit\\tFolderAud' +
    'it-cli.exe", "args": ["--mcp"] } } } ``` Already have `"mcpServers"` (other servers)? Only add the `"tfolderaudit": { … }` block inside it (comma-separated). Paths in JSON use `\\` (double backslash' +
    ').' + #10 +
    'OL	4.	Save, **quit** Claude completely (right-click the tray icon › Quit) and open it again.' + #10 +
    'OL	5.	Check: **Settings › Developer** shows `tfolderaudit` · *running*. *Couldn''t load app settings … Unexpected non-whitespace character after JSON* = the file has two `{ }` blocks (redo step 3)' +
    '; *Expected '','' or ''}''* = a missing / extra comma. Server error: **Open Logs Folder** › `mcp-server-tfolderaudit.log`; test `"D:\tFolderAudit\tFolderAudit-cli.exe" --mcp` in cmd – it prints one JS' +
    'ON line and waits (Ctrl+C to quit).' + #10 +
    'P	*Claude Code* (command line – separate configuration, NOT shared with Claude Desktop):' + #10 +
    'C	claude mcp add --scope user tfolderaudit -- "D:\tFolderAudit\tFolderAudit-cli.exe" --mcp' + #10 +
    'C	claude mcp list' + #10 +
    '/C' + #10 +
    'P	`claude mcp list` showing `tfolderaudit … ✓ Connected` means it works (`--scope user` = every folder; without it = current project only). In a Claude Code session type `/mcp` to see the tools. R' +
    'emove: `claude mcp remove tfolderaudit`.' + #10 +
    'P	*VS Code (Copilot – Agent mode) / Cursor*: create `.vscode/mcp.json` (Cursor: `.cursor/mcp.json`) from the snippet on the Settings page.' + #10 +
    'P	`--mcp-roots "D:\Data;\\fs01\share"` (add to `args`) allows only these folders · `--mcp-allow-write` enables the write tools (below).' + #10 +
    'P	**Connected – how to use it** – just ask in the chat and **name the folder / drive**; the assistant calls tFolderAudit by itself (the first time Claude asks to run the tool – choose *Allow* / ' +
    '*Always allow*). For a new folder it first runs `scan` (large folders take a few minutes); later questions reuse that result in the session. Examples:' + #10 +
    'LI	*"Use tfolderaudit to scan D:\Data – which folders take the most space, which files are the largest?"*' + #10 +
    'LI	*"Any duplicate files in \\fs01\Accounting, how many GB can be freed? Make a safe clean-up plan."*' + #10 +
    'LI	*"Videos and archives older than 1 year in D:\Data – list the 20 largest."*' + #10 +
    'LI	*"Who can write / delete in D:\Data\Accounting? Any permission risks?"*' + #10 +
    'LI	*"How fast is drive D growing, when will it be full?"* · *"Run a security check on D:\Data (ransomware signs)."*' + #10 +
    'LI	*"How healthy are the disks of this machine, which one should be replaced?"* (`disk_health` – run Claude as administrator)' + #10 +
    'LI	*"Export a storage report of D:\Data as HTML."* · Ready prompts: in the chat click **+** › pick a tfolderaudit prompt (`storage_audit`, `cleanup_plan`, `permission_review`, `backup_health`, `sec' +
    'urity_check`).' + #10 +
    'P	**Server / NAS (HTTP)** – `--serve`: web page **Settings › AI assistant (MCP)** › *Enable & create token* (the token is shown once and stored as a hash), or the `TFA_MCP_TOKEN` environment var' +
    'iable (Docker). Endpoint `http://<server>:8080/mcp` (POST, `Authorization: Bearer <token>`), scope = the `--data` areas. From the Internet: put it behind an HTTPS reverse proxy.' + #10 +
    'C	claude mcp add --transport http tfolderaudit http://nas:8080/mcp --header "Authorization: Bearer tfa_…"' + #10 +
    '/C' + #10 +
    'TR	Tool	What it does (**read-only** by default)' + #10 +
    'TR	`scan`	scan a folder (cached per session – other tools reuse it), total size, 10 largest folders' + #10 +
    'TR	`top_folders` · `largest_files`	largest folders / files (per sub-folder, several levels)' + #10 +
    'TR	`find_files`	criteria like `--find` (`type=video; size>=1GB; age>=365`…), paged' + #10 +
    'TR	`files_by_type`	by file-type group; `real_type` = real-type detection (renamed, disguised, mismatched)' + #10 +
    'TR	`duplicates`	same content / name / similar names / backup series (retention policy, health)' + #10 +
    'TR	`permissions` · `permission_risks`	permission matrix (NTFS / POSIX, AD) · exceptions & risks with advice' + #10 +
    'TR	`security_scan`	ransomware indicators, EFS, long paths, invalid names…' + #10 +
    'TR	`recycle_bin` · `empty_recycle_bin`	Recycle Bin per drive / user · empty it (write tool – 2 steps, cannot be undone)' + #10 +
    'TR	`access_check` · `grant_access`	Effective access of an account on a folder and what blocks it · grant read / modify (write tool – 2 steps; days > 0 = temporary, PRO)' + #10 +
    'TR	`temp_access_list`	Temporary access entries (folder, account, expiry, state)' + #10 +
    'TR	`access_review`	Access review campaigns: who has access per data group, KEEP / REVOKE decisions, whether revoked' + #10 +
    'TR	`ransomware_canaries`	Ransomware canaries: state of the canary files, check now (read-only)' + #10 +
    'TR	`recent_growth`	New / grown files in the last N hours by owner & folder (who filled the drive)' + #10 +
    'TR	`quick_find`	Quick search by name on whole drives (NTFS: MFT / USN index kept in memory, updates itself)' + #10 +
    'TR	`usb_check` · `usb_fix`	USB shortcut virus: find hidden files / fake shortcuts · unhide + quarantine (write tool – 2 steps, reversible)' + #10 +
    'TR	`perm_backup` · `perm_fix`	Back up folder permissions (ACL) · repair permissions (write tool – 2 steps, backs up first, PRO)' + #10 +
    'TR	`disk_health`	disk health (S.M.A.R.T.) of the machine: status, verdict, life left, TBW, trend & forecast' + #10 +
    'TR	`compare_previous` · `growth_trend`	change since the last scan · growth rate, disk-full forecast' + #10 +
    'TR	`export_report`	standard HTML / PDF / CSV report (`mcp-reports` in the config folder)' + #10 +
    '/T' + #10 +
    'P	Plus **resources** (`tfa://session`, CLI guide, find syntax) and **prompts**: `storage_audit`, `permission_review`, `cleanup_plan`, `backup_health`, `security_check`.' + #10 +
    'P	**Write tools** (only with `--mcp-allow-write` / the server setting): `quarantine_duplicates` (move extra copies to a quarantine folder), `fix_extensions` (rename to the real type''s extension), `und' +
    'o_quarantine`, `undo_fix_extensions`. Always **two steps**: the first call returns a plan and a **confirmation code** (the assistant must ask the user), the second call with the code does it; everythi' +
    'ng is reversible and logged. There is no permanent-delete tool.' + #10 +
    'LI	Every call is logged in `mcp-log.csv` (config folder). Results returned to the assistant (folder / file / account names, sizes) **are sent to that AI provider** – consider this for sensitive data' +
    ' and limit the scope with `--mcp-roots`.' + #10 +
    'LI	Results are paged (`limit` ≤ 500, `offset`). Test with `npx @modelcontextprotocol/inspector tFolderAudit-cli.exe --mcp`.' + #10 +
    'LI	PRO feature: when not activated / trial ended, tools return an activation message.' + #10 +
    'H3		tinsoftware app link (tKit Link)' + #10 +
    'P	tinsoftware desktop apps (tFolderAudit, tNetKit, tVideoAuto) register themselves when opened (`HKCU\Software\tinsoftware\Apps\<app>`; Linux / macOS `~/.config/tinsoftware/apps.ini`) so they can find' +
    ' each other – e.g. tNetKit sends a list of shared folders to `tFolderAudit.exe --source-file <csv> --name <name>`.' + #10 +
    'LI	`tFolderAudit-cli --capabilities` – prints one line of JSON: version, the arguments tFolderAudit accepts (`page`, `source-file`, `source-set`, `import-sources`, `list-sources`, `mcp`), exe path.' + #10 +
    'LI	`tFolderAudit-cli --find-app tnk` (`tfa` / `tnk` / `tva`) – where that app is, its version and where it was found (`manual` · `registry` · `sibling` · `installed` · `known`); not found → ex' +
    'it code 1 plus the folder auto-install would use.' + #10 +
    'P	**tKit tinsoftware browser extension** (Native Messaging – the browser starts `tFolderAudit-cli` itself, no network port is opened):' + #10 +
    'C	tFolderAudit-cli.exe --browser-status' + #10 +
    'C	tFolderAudit-cli.exe --browser-install' + #10 +
    'C	tFolderAudit-cli.exe --browser-install chrome,edge' + #10 +
    'C	tFolderAudit-cli.exe --browser-uninstall' + #10 +
    '/C' + #10 +
    'LI	`--browser-install [list]` registers `net.tinsoftware.tfa` with every browser on this computer (or exactly `chrome`, `edge`, `chromium`, `brave`, `coccoc`, `firefox`) – current user only (HKCU / ' +
    'home folder), no admin rights; exit code 1 when no browser is found. `--browser-uninstall [list]` removes it (no list = every connected browser).' + #10 +
    'LI	Commands the extension calls: `tfa.open` (a `C:\…` / `\\server\share\…` / `file:///…` path + page `tree|perm|files|types|ages|dup|security|volume|disk` → opens `tFolderAudit.exe "<folder>" ' +
    '--page <page>`; a missing folder → `not_found` error) · `tfa.downloads` (your Downloads folder, page `files`) · `tkit.open` (pages that open without scanning: `access`, `growth`, `tempaccess`, `mi' +
    'grate`, `canary`, `review`, `openfiles`, `permfix`, `copy`) · `tkit.status` (last scan). The native host only opens the app – it never scans or reads files.' + #10 +
    'H2	m15	15. Docker' + #10 +
    'C	# one-off scan, reports written to ./reports' + #10 +
    'C	docker run --rm -v /srv/company:/data:ro -v ./reports:/reports -v ./config:/config tfolderaudit \' + #10 +
    'C	  --scan /data --html /reports/data.html --csv /reports/data.csv' + #10 +
    'C	' + #10 +
    'C	# email the report (SMTP configured via environment variables)' + #10 +
    'C	docker run --rm -v /srv/company:/data:ro -v ./reports:/reports \' + #10 +
    'C	  -e TFA_SMTP_HOST=smtp.office365.com -e TFA_SMTP_PORT=587 -e TFA_SMTP_SECURITY=1 \' + #10 +
    'C	  -e TFA_SMTP_USER=reports@company.com -e TFA_SMTP_PASSWORD=... -e TFA_SMTP_TO=it@company.com \' + #10 +
    'C	  tfolderaudit --scan /data --pdf /reports/data.pdf --mail always' + #10 +
    '/C' + #10 +
    'P	Mount data folders read-only (`:ro`) when you only take inventory.' + #10 +
    'H2	m16	16. Environment variables' + #10 +
    'TR	Variable	Effect' + #10 +
    'TR	`TFA_LANG`	`en` / `vi`' + #10 +
    'TR	`TFA_CONFIG`	fixed settings folder' + #10 +
    'TR	`TFA_PORT`, `TFA_DATA`, `TFA_REPORTS`, `TFA_PASSWORD`	server edition' + #10 +
    'TR	`TFA_MCP_TOKEN`	MCP token of the server edition (AI assistants – section 14)' + #10 +
    'TR	`TFA_SMTP_HOST` … `TFA_SMTP_TO`	override email settings (section 8)' + #10 +
    'TR	`TFA_EXPERIMENTAL=1`	enable experimental features (remote sources)' + #10 +
    'TR	`TFA_REMOTE_PASSWORD`	password for `--remote-save`' + #10 +
    'TR	`TFA_LICENSE`	Pro activation key (long key or path to a `.lic` file) – handy for Docker / NAS' + #10 +
    '/T' + #10 +
    'H2	m17	17. Recipes' + #10 +
    'TR	Task	Command' + #10 +
    'TR	Weekly usage report for management, by email	`--scan "\\fs01\Data" --profile "Management summary" --pdf "D:\Reports\{name}_{date}.pdf" --mail always`' + #10 +
    'TR	One report per department	`--scan "\\fs01\Data" --units "*" --split unit --pdf "D:\Reports\{unit}_{date}.pdf"`' + #10 +
    'TR	Find large Outlook (.pst) files	`--scan "\\fs01\Users" --find "ext=pst; size>=2GB" --find-csv D:\Reports\pst.csv`' + #10 +
    'TR	Files nobody changed for 3+ years	`--scan "\\fs01\Data" --find "age>=1095" --find-csv D:\Reports\old.csv`' + #10 +
    'TR	Hourly ransomware alert	hourly task: `--scan "\\fs01\Data" --alerts --mail alert --no-history`' + #10 +
    'TR	Quarterly permission review	`--perm "\\fs01\Data" --perm-profile "Quarterly review" --xlsx "D:\Reports\permissions_{date}.xlsx"`' + #10 +
    'TR	Check that a backup is intact	`--verify "E:\Backup\manifest_sha256.csv"` (code 3 = differences)' + #10 +
    'TR	Folder diagram for documentation	`--scan "\\fs01\Data" --tree-txt D:\tree.txt --tree-depth 3 --tree-unicode`' + #10 +
    '/T' + #10;
