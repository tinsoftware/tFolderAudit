{ sinh tự động bởi scripts/gen_cliguide.py từ docs/huong-dan-su-dung.md + docs/user-guide.md – không sửa tay }
const
  USER_GUIDE_HTML_VI: string =
    '<!DOCTYPE html><html lang="vi"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Hướng dẫn sử dụng tFolderAudit</title><style>' + #10 +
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
    '</style></head><body><header><b><span>t</span><em>FolderAudit</em></b><div>Hướng dẫn sử dụng · tinsoftware.net</div></header><nav><a href="#start">Bắt đầu: quét một ổ đĩa / thư ' +
    'mục</a> <a href="#tree">Cây thư mục</a> <a href="#units">Nhóm dữ liệu</a> <a href="#class">Phân loại file</a> <a href="#findgrp">Tìm file</a> <a href="#perm">Phân quyền</a> <a href="' +
    '#sec">Bảo mật</a> <a href="#vol">Ổ đĩa &amp; chia sẻ</a> <a href="#tools">Công cụ</a> <a href="#export">Xuất báo cáo</a> <a href="#profiles">Hồ sơ báo cáo</a> <a href="#settings"' +
    '>Cài đặt</a> <a href="#pro">Kích hoạt Pro</a> <a href="#keys">Phím tắt</a> <a href="#data">Dữ liệu &amp; quyền riêng tư</a></nav><main><h1>Hướng dẫn sử dụng tFolderAudit</h1' +
    '>' + #10 +
    '<p>Hướng dẫn từng thẻ của giao diện. Trong app: bấm <b>F1</b> để mở đúng mục của thẻ đang xem, hoặc <b>ⓘ › Hướng dẫn sử dụng</b>. Dòng lệnh (Task Schedul' +
    'er, Server Core, NAS) có tài liệu riêng: <b>ⓘ › Hướng dẫn dòng lệnh</b>.</p>' + #10 +
    '<p>Các thẻ <b>kiểm tra</b> (Cây thư mục → Ổ đĩa &amp; chia sẻ) <b>chỉ đọc</b>: không đổi tên, không xoá, không sửa quyền / Active Directory, không đóng file, khôn' +
    'g ngắt phiên. Chỉ thẻ <b>Công cụ</b> thay đổi dữ liệu – luôn có chạy thử, hỏi lại, nhật ký và hoàn tác khi làm được.</p>' + #10 +
    '<h2 id="start">Bắt đầu: quét một ổ đĩa / thư mục</h2>' + #10 +
    '<figure><img src="{IMG}tree.png" alt="Màn hình chính sau khi quét" onerror="this.parentNode.remove()"><figcaption>Màn hình chính sau khi quét</figcaption></figure>' + #10 +
    '<ol><li>Chọn nguồn ở ô <b>Ổ đĩa / thư mục</b>: gõ đường dẫn (<code class="s">D:\Data</code>, <code class="s">\\maychu\share</code>), bấm <b>Nguồn quét ▾</b> để chọn ' +
    'ổ đĩa / chia sẻ, hoặc <b>Chọn thư mục…</b>.</li><li>Bấm <b>QUÉT</b> (F5). Thanh trạng thái hiện tiến độ; <b>Dừng</b> (Esc) để ngừng – phần đã quét vẫn xem ' +
    'được.</li><li>Xong, các thẻ phía dưới dùng chung kết quả quét. F5 = quét lại cả thư mục gốc; Shift+F5 = chỉ quét lại nhánh đang chọn trong cây (nhanh hơn khi vừ' +
    'a dọn một thư mục).</li></ol>' + #10 +
    '<ul><li><b>Chạy quyền quản trị</b>: nút trên thanh đầu mở lại app bằng UAC – đọc được cả thư mục bị chặn quyền (bật <code class="s">SeBackupPrivilege</code>).<' +
    '/li><li><b>Quét nhiều nguồn</b> (PRO): <b>Nguồn quét ▾ › Bộ nguồn quét…</b> gom nhiều ổ / chia sẻ thành một bộ có tên; quét chung thành một cây, mỗi nguồn mộ' +
    't nhánh cấp 1. Ô đường dẫn cũng nhận <code class="s">nguồn 1|nguồn 2</code>.</li><li><b>Nguồn từ xa</b> (thử nghiệm, bật ở Cài đặt): <b>Nguồn quét ▾ › FTP / SFT' +
    'P · OneDrive / SharePoint…</b>.</li><li>Thanh đầu còn có: ngôn ngữ, cỡ chữ <b>Aa</b>, <b>Cài đặt</b> (Ctrl+,), <b>ⓘ</b> Giới thiệu &amp; kích hoạt Pro.</li><li>Mỗi lần ' +
    'quét lưu một bản tóm tắt nhỏ trên máy để so sánh lần sau (xu hướng, tăng / giảm).</li></ul>' + #10 +
    '<h2 id="tree">Cây thư mục</h2>' + #10 +
    '<p>Cây dung lượng: mỗi dòng một thư mục (tuỳ chọn hiện cả file), thanh % so với thư mục cha, số file / thư mục, ngày sửa.</p>' + #10 +
    '<ul><li>Bấm tiêu đề cột để sắp xếp; chuột phải tiêu đề cột để chọn cột hiện / ẩn.</li><li>Nút mở rộng theo cấp (1, 2, 3 cấp / <i>Mở rộng hết</i>), l' +
    'ùi / tiến / lên thư mục cha (Alt+← / Alt+→ / Alt+↑), thanh đường dẫn, <b>Ctrl+F</b> tìm trong cây (F3 / Shift+F3 kết quả kế / trước).</li><li><b>Lọc</b> (menu Hiển th' +
    'ị): ẩn thư mục rỗng, chỉ hiện một loại file (ảnh, video…), lọc theo mẫu tên.</li><li><b>Bản đồ dung lượng</b> bên phải (treemap): ô càng to càng nặng; nhấp ' +
    'ô để chọn thư mục trong cây.</li><li><b>Chuột phải</b> một thư mục: Mở, Hiện trong Explorer, Sao chép đường dẫn, Quét thư mục này, Quét lại nhánh, Xuất báo c' +
    'áo thư mục này, Xuất sơ đồ cây thư mục, Đặt làm nhóm dữ liệu, Loại khỏi kết quả, CMD / PowerShell tại đây, Xoá… – kèm menu chuột phải của Windows (Shift' +
    ' + chuột phải: thêm lệnh mở rộng).</li><li><b>Del</b> = vào Thùng rác, <b>Shift+Del</b> = xoá vĩnh viễn (có hỏi lại). Kết quả tự cập nhật, không cần quét lại.</l' +
    'i><li><b>Xuất bảng như đang hiển thị</b> (Ctrl+Shift+E): PDF / HTML / CSV đúng các cột, thứ tự, sắp xếp, bộ lọc và các nhánh đang mở.</li></ul>' + #10 +
    '<h2 id="units">Nhóm dữ liệu</h2>' + #10 +
    '<figure><img src="{IMG}units.png" alt="Thẻ Nhóm dữ liệu" onerror="this.parentNode.remove()"><figcaption>Thẻ Nhóm dữ liệu</figcaption></figure>' + #10 +
    '<p>Nhóm dữ liệu = các thư mục là &quot;khoá&quot; của báo cáo (phòng ban, dự án…), ở cấp nào cũng được.</p>' + #10 +
    '<ul><li>Đặt nhanh: chuột phải thư mục trong cây › <b>Đặt làm nhóm dữ liệu</b> / <b>Đặt các thư mục con làm nhóm dữ liệu</b>.</li><li><b>Sửa nhóm dữ liệu…</b' +
    '>: lưới <i>Thư mục → Tên hiển thị → Nhóm</i> (VD <code class="s">Ke toan</code> → <i>Phòng Kế toán</i> → <i>Khối Văn phòng</i>); chọn nhiều thư mục một lần bằn' +
    'g <b>Chọn thư mục…</b>. Các nhóm dữ liệu cùng nhóm được gom thêm một bảng trên báo cáo.</li><li><b>Trừ nhóm con khỏi nhóm cha</b> (mặc định bật): khi chọn c' +
    'ả <code class="s">Ke toan</code> và <code class="s">Ke toan\Hoa don</code>, mỗi byte chỉ tính cho một nhóm, tổng = 100%. Bỏ chọn để nhóm cha tính cả thư mục như Properties ' +
    'của Windows.</li><li>Cột <b>So với lần trước</b> cho biết tăng / giảm từ lần quét trước.</li><li>Cuối thẻ: <b>Xu hướng dung lượng</b> – biểu đồ tổng và các' +
    ' nhóm lớn nhất (tối đa 180 ngày), tốc độ tăng / tháng, ngày ổ dự kiến đầy.</li><li>Nhóm dữ liệu lưu trong <b>hồ sơ báo cáo</b> đang chọn (ô <i>Hồ sơ</i> tr' +
    'ên thẻ).</li></ul>' + #10 +
    '<h2 id="class">Phân loại file</h2>' + #10 +
    '<p>Ba thẻ con, đều có bản đồ dung lượng và xuất như đang hiển thị.</p>' + #10 +
    '<h3 id="types">Theo loại file</h3>' + #10 +
    '<figure><img src="{IMG}types.png" alt="Theo loại file" onerror="this.parentNode.remove()"><figcaption>Theo loại file</figcaption></figure>' + #10 +
    '<p>Dung lượng &amp; số file theo nhóm loại (tài liệu, ảnh, video, âm thanh, nén &amp; sao lưu, mã nguồn…) và theo từng đuôi file. Mở một nhóm để xem các đuôi bên ' +
    'trong; chuột phải để lọc cây theo loại đó.</p>' + #10 +
    '<h3 id="ages">Theo tuổi file</h3>' + #10 +
    '<p>Dung lượng theo ngày sửa cuối (dưới 30 ngày, 1–6 tháng, 6–12 tháng, 1–2 năm, 2–5 năm, trên 5 năm) – để lên kế hoạch lưu trữ hoặc dọn dữ liệu cũ. Ngư' +
    'ỡng &quot;file cũ&quot; đặt trong hồ sơ báo cáo.</p>' + #10 +
    '<h3 id="denied">Không đọc được</h3>' + #10 +
    '<p>Thư mục / file không đọc được khi quét (bị chặn quyền, đường dẫn hỏng, đang khoá) kèm lý do. Nhiều dòng <i>Access denied</i> → chạy lại bằng <b>Chạy quy' +
    'ền quản trị</b>.</p>' + #10 +
    '<h2 id="findgrp">Tìm file</h2>' + #10 +
    '<h3 id="find">Theo điều kiện</h3>' + #10 +
    '<figure><img src="{IMG}findq.png" alt="Tìm file theo điều kiện" onerror="this.parentNode.remove()"><figcaption>Tìm file theo điều kiện</figcaption></figure>' + #10 +
    '<p>Tìm trong kết quả quét (không đọc lại đĩa): tên / trừ tên (mẫu <code class="s">* ?</code>), đuôi, thư mục chứa, dung lượng, ngày sửa, thuộc tính (ẩn, hệ th' +
    'ống, chỉ đọc, chỉ lưu trên mây…) – mọi điều kiện cùng đúng.</p>' + #10 +
    '<ul><li>10 bộ có sẵn (Outlook .pst, video lớn, file cũ hơn 1 năm…); <b>Lưu</b> bộ điều kiện riêng để dùng lại.</li><li>Gõ thẳng cú pháp ngắn, VD <code class="s">ext=p' +
    'st,ost; size&gt;=1GB; age&gt;=365</code> (giống dòng lệnh <code class="s">--find</code>).</li><li>Chuột phải kết quả: mở, hiện trong Explorer, sao chép đường dẫn, xoá… Xuấ' +
    't PDF / HTML / CSV.</li></ul>' + #10 +
    '<h3 id="files">File lớn nhất</h3>' + #10 +
    '<p>1.000 file lớn nhất trong kết quả quét, sắp theo dung lượng; dùng chung menu chuột phải với <i>Theo điều kiện</i>.</p>' + #10 +
    '<h3 id="dup">Trùng lặp</h3>' + #10 +
    '<figure><img src="{IMG}dup.png" alt="Tìm file trùng lặp" onerror="this.parentNode.remove()"><figcaption>Tìm file trùng lặp</figcaption></figure>' + #10 +
    '<p>Tìm file <b>trùng nội dung</b> (giống từng byte, không xét tên hay ngày). Bấm <b>Tìm trùng</b>.</p>' + #10 +
    '<ul><li>Cách tìm đọc đĩa ít nhất: cùng kích thước → băm phần đầu / giữa / cuối → băm toàn bộ (xxHash64). Có bộ nhớ đệm – lần sau chỉ băm file đã đổ' +
    'i.</li><li>Không tính nhầm: hard link, file chỉ có trên mây (OneDrive chưa tải về), file hệ thống được bỏ qua.</li><li>Mặc định bỏ file &lt; 500 KB, lọc được theo ' +
    'loại. <b>Dung lượng lãng phí</b> = (số bản − 1) × kích thước, xem theo nhóm dữ liệu.</li><li><b>Bản giữ lại</b> theo quy tắc (cũ nhất, mới nhất, đường dẫn n' +
    'gắn nhất, thư mục ưu tiên); chuột phải › <i>Giữ lại bản này</i> để chọn tay.</li><li>Mặc định <b>chỉ báo cáo</b>. <b>Xử lý…</b> chỉ áp cho bản thừa đã' +
    ' tích chọn, theo bậc: dời vào thư mục cách ly (hoàn tác được) · Thùng rác · thay bằng hard link · xoá vĩnh viễn. Mỗi bậc có cảnh báo, phải tích xác nhận; b' +
    'ậc nặng phải gõ số file. Ngay trước khi xử lý, file được băm lại – file đã đổi / đang khoá bị bỏ qua. Nhật ký ở <code class="s">dup-log\</code>.</li></ul>' + #10 +
    '<h2 id="perm">Phân quyền</h2>' + #10 +
    '<figure><img src="{IMG}perm.png" alt="Ma trận phân quyền" onerror="this.parentNode.remove()"><figcaption>Ma trận phân quyền</figcaption></figure>' + #10 +
    '<p>Ma trận <b>tài khoản × thư mục</b> theo quyền NTFS (chỉ đọc). Chọn độ sâu rồi bấm <b>Lập ma trận</b>.</p>' + #10 +
    '<ul><li>Mã quyền theo chuẩn icacls: <b>F</b> Toàn quyền · <b>M</b> Sửa · <b>RX</b> Đọc &amp; thực thi · <b>R</b> Đọc · <b>W</b> Ghi; **<code class="s">*</code><b> = có quyền ' +
    'đặc biệt / Deny một phần (bấm ô để xem chi tiết); </b>✕** = bị từ chối. Ô tô màu theo level nơi quyền được đặt.</li><li><b>Tra Active Directory</b>: mở nhóm th' +
    'ành thành viên (kể cả nhóm lồng nhau), lấy họ tên / phòng ban. Bỏ chọn để chỉ dùng nhóm cục bộ.</li><li>Thao tác trên ma trận: tiêu đề có <b>▸N</b> = còn N t' +
    'hư mục con → nhấp đúp để xem sâu thêm; chuột phải tiêu đề để thu gọn nhánh, đưa thư mục ra ngoài phạm vi; nhấp đúp ô họ tên / phòng ban để sửa rồi <' +
    'b>Lưu họ tên</b> (file CSV ánh xạ).</li><li><b>Sắp xếp &amp; ẩn</b>: đổi thứ tự tài khoản / thư mục (Alt+mũi tên), tạm ẩn, ẩn / hiện cột <i>Họ tên</i>, <i>Phò' +
    'ng ban</i>, <i>Ghi chú</i>.</li><li><b>Ngoài phạm vi (N)</b>: thư mục / tài khoản không đưa vào kiểm tra (VD tài khoản sao lưu) – báo cáo luôn ghi rõ phạm vi.</li><li>Chế' +
    ' độ xem <b>Ngoại lệ &amp; rủi ro</b>: nhóm chung có quyền ghi, cấp quyền trực tiếp cho người dùng, Toàn quyền cho tài khoản thường, SID mồ côi, tài khoản bị v' +
    'ô hiệu hoá, Deny, tắt kế thừa… kèm khuyến nghị.</li><li>Chế độ xem <b>Thay đổi</b>: so với lần kiểm tra trước (quyền mới cấp, bị thu hồi, tài khoản mới' +
    ' / không còn).</li><li><b>Hồ sơ</b> phân quyền (ô <i>Hồ sơ</i>, nút ⋯) ghi nhớ độ sâu, nhánh riêng, họ tên, phạm vi, màu và cách hiển thị.</li><li><b>Xuất…</b>: ' +
    'Excel (.xlsx) có màu, HTML, CSV – <i>như đang hiển thị</i> hoặc <i>đầy đủ</i>, chọn cột / tài khoản / thư mục, có xem trước. <b>Thông tin báo cáo…</b> để đặt' +
    ' tiêu đề, số hiệu, kính gửi, mức độ mật; <b>Báo cáo sạch</b> bỏ thương hiệu tFolderAudit.</li><li>Đã quét dung lượng cùng thư mục gốc thì tiêu đề thư mụ' +
    'c ghi thêm dung lượng cả nhánh.</li></ul>' + #10 +
    '<h2 id="sec">Bảo mật</h2>' + #10 +
    '<figure><img src="{IMG}security.png" alt="Thẻ Bảo mật" onerror="this.parentNode.remove()"><figcaption>Thẻ Bảo mật</figcaption></figure>' + #10 +
    '<p>Kiểm tra nhanh tự chạy từ kết quả quét (không đọc thêm đĩa); <b>Kiểm tra sâu</b> đọc thêm (chạy nền, có việc cần quyền quản trị). Chọn một nhóm / dòn' +
    'g để xem ý nghĩa &amp; khuyến nghị. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm.</p>' + #10 +
    '<ul><li>Dấu hiệu <b>mã độc tống tiền</b>: đuôi của họ mã độc đã biết, file &quot;hướng dẫn chuộc dữ liệu&quot;, nhiều tài liệu cùng bị thêm một đuôi l' +
    'ạ, nhiều file bị sửa trong cùng một giờ.</li><li><b>Mã hoá EFS</b> (cao nếu không có tác nhân khôi phục), <b>thư mục ngụy trang CLSID</b>, <b>luồng dữ liệu phụ (AD' +
    'S)</b>, <b>chủ sở hữu</b> là tài khoản đã xoá, file / thư mục <b>ẩn</b>, đường dẫn quá dài, tên lỗi, liên kết, file nén / thưa / trên mây.</li><li><b>Kiểm toán t' +
    'ruy cập (Auditing – SACL)</b> (kiểm tra sâu, cần quyền quản trị): mục kiểm toán của thư mục, đối chiếu chính sách <i>Audit File System</i> của máy.</li><li>Xuất HT' +
    'ML / CSV.</li></ul>' + #10 +
    '<h2 id="vol">Ổ đĩa &amp; chia sẻ</h2>' + #10 +
    '<figure><img src="{IMG}volume.png" alt="Thẻ Ổ đĩa &amp; chia sẻ" onerror="this.parentNode.remove()"><figcaption>Thẻ Ổ đĩa &amp; chia sẻ</figcaption></figure>' + #10 +
    '<p>Thông tin ổ / máy chủ chứa thư mục đang chọn (thư mục <code class="s">\\máy\chia sẻ</code> thì hỏi máy chủ đó – cần quyền quản trị). Bấm <b>Kiểm tra</b>.</' +
    'p>' + #10 +
    '<ul><li><b>BitLocker</b>: trạng thái, thuật toán, khoá bảo vệ – cảnh báo ổ dữ liệu không mã hoá, không có mật khẩu khôi phục.</li><li><b>Shadow Copy / VSS</b>: số b' +
    'ản, cũ nhất / mới nhất. <b>Hạn mức</b> NTFS và FSRM.</li><li><b>Chia sẻ &amp; quyền hiệu lực</b>: các chia sẻ SMB, quyền qua mạng = chặt hơn giữa quyền chia sẻ v' +
    'à quyền NTFS ở gốc chia sẻ.</li><li><b>File đang mở</b> (chỉ liệt kê): file đang mở qua mạng, ai mở, chế độ; <b>Phiên SMB</b>; <b>Ứng dụng giữ file</b> trên chính' +
    ' máy này.</li></ul>' + #10 +
    '<h2 id="tools">Công cụ</h2>' + #10 +
    '<p>Bốn công cụ – ba công cụ đầu <b>thay đổi dữ liệu</b>: luôn bấm <b>Chạy thử</b> để xem kế hoạch trước, <b>Chạy…</b> hỏi lại kèm tóm tắt, mọi thao t' +
    'ác ghi nhật ký CSV và <b>Hoàn tác…</b> được.</p>' + #10 +
    '<h3 id="mk">Tạo thư mục</h3>' + #10 +
    '<figure><img src="{IMG}mkdir.png" alt="Tạo thư mục hàng loạt" onerror="this.parentNode.remove()"><figcaption>Tạo thư mục hàng loạt</figcaption></figure>' + #10 +
    '<p>Dựng cả cây thư mục theo <b>mẫu</b> + <b>danh sách</b> (dán từ Excel, mở CSV hoặc lấy từ nhóm dữ liệu).</p>' + #10 +
    '<ul><li>Mỗi dòng mẫu một thư mục, thụt lề = thư mục con; biến <code class="s">{ten}</code>, <code class="s">{yyyy}</code>, <code class="s">{t:00}</code>…; cuối dòng <code class' +
    '="s">[lặp: t = 1..12]</code>, <code class="s">[nếu: kho = có]</code>, <code class="s">[sắp: cột]</code>.</li><li>Xem trước: xanh = sẽ tạo · xám = đã có · đỏ = lỗi. Chỉ <b>' +
    'tạo</b> thư mục mới, không đụng file, không sửa quyền.</li><li><b>Hoàn tác</b> lần tạo gần nhất = xoá các thư mục do lần đó tạo <b>nếu vẫn rỗng</b>. Lưu m' +
    'ẫu để dùng lại (có 3 mẫu ví dụ).</li></ul>' + #10 +
    '<h3 id="copy">Sao chép &amp; di chuyển</h3>' + #10 +
    '<figure><img src="{IMG}copy.png" alt="Sao chép &amp; di chuyển" onerror="this.parentNode.remove()"><figcaption>Sao chép &amp; di chuyển</figcaption></figure>' + #10 +
    '<p>Nhiều nguồn → một đích: <b>Sao chép</b>, <b>Di chuyển</b> (chép đủ rồi mới xoá nguồn) hoặc <b>Đồng bộ một chiều</b> (PRO).</p>' + #10 +
    '<ul><li>Trùng tên: bỏ qua · ghi đè nếu nguồn mới hơn · nếu khác · luôn ghi đè · giữ cả hai. Lọc file theo cú pháp Tìm file, bỏ qua thư mục.</li><li>Giữ quyền N' +
    'TFS, xác minh SHA-256 (PRO), cất bản bị ghi đè. Trên Windows dùng robocopy khi được (đa luồng).</li><li>Lưu tác vụ; chọn nhiều tác vụ = hàng đợi; <b>Lịch…</b> (PRO' +
    ') đặt Task Scheduler chạy bản dòng lệnh.</li></ul>' + #10 +
    '<h3 id="org">Sắp xếp theo quy tắc</h3>' + #10 +
    '<figure><img src="{IMG}organize.png" alt="Sắp xếp file theo quy tắc" onerror="this.parentNode.remove()"><figcaption>Sắp xếp file theo quy tắc</figcaption></figure>' + #10 +
    '<p>Bộ quy tắc <b>NẾU – VÀ / HOẶC – THÌ</b> cho một hay nhiều thư mục (VD Downloads).</p>' + #10 +
    '<ul><li>Điều kiện: tên, đuôi, loại, dung lượng, ngày sửa / tạo, đường dẫn, thuộc tính. Hành động: dời / chép vào thư mục, đổi tên, cách ly, Thùng rác, gi' +
    'ữ nguyên. Đích dùng mẫu <code class="s">{year} {month} {category}…</code>. Mỗi file theo quy tắc khớp đầu tiên.</li><li>Mẫu dựng sẵn: xếp theo loại, ảnh &amp; video the' +
    'o năm/tháng, file cũ → Lưu trữ, file tạm cũ → Thùng rác.</li><li>Chạy tay (miễn phí), <b>Lịch…</b> hoặc <b>Theo dõi thư mục</b> (PRO – chạy nền ở khay hệ thốn' +
    'g).</li></ul>' + #10 +
    '<h3 id="cmp">So sánh thư mục</h3>' + #10 +
    '<figure><img src="{IMG}cmp.png" alt="So sánh thư mục" onerror="this.parentNode.remove()"><figcaption>So sánh thư mục</figcaption></figure>' + #10 +
    '<p>So <b>A ↔ B</b> (chỉ đọc) theo tên + dung lượng + ngày sửa; theo nội dung từng byte hoặc theo quyền NTFS (PRO); hoặc kiểm tra theo <b>danh mục SHA-256</b> đã xuất tr' +
    'ước đó (khớp / đã sửa / thiếu / mới).</p>' + #10 +
    '<ul><li>Lọc theo trạng thái, sắp xếp theo cột, xuất HTML / CSV.</li><li><b>Chép phần thiếu…</b> mở <i>Sao chép &amp; di chuyển</i> với đúng các mục chỉ có ở A.</li' +
    '></ul>' + #10 +
    '<h2 id="export">Xuất báo cáo</h2>' + #10 +
    '<figure><img src="{IMG}export.png" alt="Xuất báo cáo" onerror="this.parentNode.remove()"><figcaption>Xuất báo cáo</figcaption></figure>' + #10 +
    '<p>Nút <b>Xuất báo cáo</b> (Ctrl+E) – báo cáo đầy đủ theo <b>hồ sơ báo cáo</b> đang chọn: HTML, PDF (nhúng phông, không cần máy in ảo), CSV.</p>' + #10 +
    '<ul><li><b>Xem trước</b> bên phải, đổi hồ sơ / tuỳ chọn là cập nhật ngay; <i>Mở trên trình duyệt</i> = bản HTML.</li><li><b>Tách theo nhóm dữ liệu</b>: mỗi nhóm (' +
    'hoặc mỗi khối) một báo cáo riêng + báo cáo tổng hợp, hoặc một file nhiều phần.</li><li>Ô <b>Kèm phân quyền</b>, <b>Kèm dung lượng theo chủ sở hữu</b>, <b>Kèm d' +
    'anh mục SHA-256</b> (PRO) – các phần chậm, chỉ đọc khi xuất.</li><li>Mũi tên ▸ cạnh nút: xuất thẻ đang xem như đang hiển thị, sơ đồ cây thư mục, <b>Lịch qu' +
    'ét &amp; gửi báo cáo qua email…</b> (PRO).</li></ul>' + #10 +
    '<h2 id="profiles">Hồ sơ báo cáo</h2>' + #10 +
    '<figure><img src="{IMG}profiles.png" alt="Hồ sơ báo cáo" onerror="this.parentNode.remove()"><figcaption>Hồ sơ báo cáo</figcaption></figure>' + #10 +
    '<p>Bộ thiết lập báo cáo có tên: <i>Chi tiết cho IT</i>, <i>Tóm tắt cho lãnh đạo</i>, <i>Dọn dẹp &amp; lưu trữ</i>, <i>Theo phòng ban</i> + tự tạo.</p>' + #10 +
    '<ul><li>Chọn phần báo cáo, số cấp cây, top N, ngưỡng file cũ, ngưỡng cảnh báo ổ đầy, <b>phạm vi</b> (toàn bộ / chỉ nhóm dữ liệu), nhóm dữ liệu.</li><li><b>S' +
    'ố hiệu, ngày…</b>: tiêu đề, kỳ báo cáo, số hiệu, kính gửi, mức độ mật, đơn vị, người lập, logo; mẫu <code class="s">{month}</code>, <code class="s">{year}</code' +
    '>…</li><li><b>Trình bày…</b>: phông, cỡ chữ, khổ giấy, lề, màu chủ đạo – có xem trước. <b>Báo cáo sạch</b>: bỏ thương hiệu tFolderAudit.</li></ul>' + #10 +
    '<h2 id="settings">Cài đặt</h2>' + #10 +
    '<figure><img src="{IMG}settings.png" alt="Cài đặt" onerror="this.parentNode.remove()"><figcaption>Cài đặt</figcaption></figure>' + #10 +
    '<p>Nút bánh răng (Ctrl+,) – mọi tuỳ chọn ở một bảng, đổi là áp dụng ngay: hiển thị cây &amp; danh sách, bản đồ dung lượng, đơn vị / số thập phân, menu ch' +
    'uột phải (gọn / mở rộng, menu Windows, thêm &quot;Quét bằng tFolderAudit&quot; vào Explorer), thư mục luôn bỏ qua khi quét, tự cập nhật, <b>Email &amp; cảnh báo…</b> (' +
    'PRO), tính năng thử nghiệm (nguồn quét từ xa).</p>' + #10 +
    '<ul><li><b>Email &amp; cảnh báo…</b>: chọn mẫu máy chủ (Gmail, Microsoft 365, …) hoặc <b>Microsoft 365 – gửi qua Microsoft Graph</b> (thử nghiệm): không cần mật khẩu SMT' +
    'P, bấm Lưu → mở trang đăng nhập Microsoft, nhập mã hiện trên màn hình (cần Client ID ứng dụng của tổ chức).</li><li><b>Nguồn quét từ xa</b> (thử nghiệm): SFTP t' +
    'rên Windows dùng <code class="s">curl\curl.exe</code> đi kèm gói portable – giữ nguyên thư mục <code class="s">curl</code> cạnh <code class="s">tFolderAudit.exe</code>.</li></ul>' + #10 +
    '<h2 id="pro">Kích hoạt Pro</h2>' + #10 +
    '<figure><img src="{IMG}pro.png" alt="Kích hoạt Pro" onerror="this.parentNode.remove()"><figcaption>Kích hoạt Pro</figcaption></figure>' + #10 +
    '<p>Tính năng <b>PRO</b> dùng thử 30 ngày; hết hạn thì cần mã – phần miễn phí vẫn dùng bình thường. Mở <b>ⓘ › Kích hoạt Pro</b>.</p>' + #10 +
    '<ul><li><b>Mã ngắn</b> <code class="s">TFA-XXXX-XXXX-XXXX-XXXX</code>: dán vào ô rồi bấm <b>Kích hoạt</b> (cần Internet – máy chủ tinsoftware đếm số máy).</li><li>Máy không' +
    ' ra Internet: dán <b>mã dài</b> <code class="s">TFA1-…</code> hoặc <b>Mở file .lic…</b> do tinsoftware gửi.</li><li><b>Chép mã máy</b> khi cần mã dài gắn riêng một máy. <b>G' +
    'ỡ mã khỏi máy này</b> để trả lại chỗ trước khi chuyển sang máy khác.</li><li>Gói vĩnh viễn (dùng mãi, được cập nhật tới hạn cập nhật) hoặc theo năm.</li' +
    '></ul>' + #10 +
    '<h2 id="keys">Phím tắt</h2>' + #10 +
    '<table><tr><th>Phím</th><th>Tác dụng</th></tr><tr><td>F1</td><td>Hướng dẫn sử dụng – mục của thẻ đang xem</td></tr><tr><td>F5 / Shift+F5</td><td>Quét lại cả thư mục gốc' +
    ' / chỉ quét lại nhánh đang chọn</td></tr><tr><td>Esc</td><td>Dừng quét</td></tr><tr><td>Enter</td><td>Mở</td></tr><tr><td>Del / Shift+Del</td><td>Xoá vào Thùng rác / xoá vĩnh viễ' +
    'n</td></tr><tr><td>Ctrl+C</td><td>Sao chép đường dẫn</td></tr><tr><td>Ctrl+F · F3</td><td>Tìm trong cây · kết quả kế</td></tr><tr><td>Alt+← / Alt+→ / Alt+↑</td><td>Lùi / tiến' +
    ' / thư mục cha</td></tr><tr><td>Ctrl+E</td><td>Xuất báo cáo đầy đủ</td></tr><tr><td>Ctrl+Shift+E</td><td>Xuất thẻ đang xem như đang hiển thị</td></tr><tr><td>Ctrl+,</td><td>Cà' +
    'i đặt</td></tr><tr><td>Menu / Shift+F10</td><td>Menu chuột phải</td></tr></table>' + #10 +
    '<h2 id="data">Dữ liệu &amp; quyền riêng tư</h2>' + #10 +
    '<ul><li>Bản portable lưu cài đặt, hồ sơ, lịch sử quét, nhật ký <b>cạnh file exe</b> (mang theo USB được); thư mục exe không ghi được thì lưu ở <code class="s">%APPD' +
    'ATA%\tinsoftware\tFolderAudit</code>. Đường dẫn xem ở <b>ⓘ</b>.</li><li>Quét hoàn toàn trên máy – không gửi tên file, đường dẫn hay báo cáo lên mạng. Chỉ kiểm tra b' +
    'ản mới và kích hoạt Pro online mới liên lạc máy chủ (chi tiết ở <b>ⓘ › Quyền riêng tư</b>).</li></ul></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;

const
  USER_GUIDE_HTML_EN: string =
    '<!DOCTYPE html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>tFolderAudit user guide</title><style>' + #10 +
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
    '</style></head><body><header><b><span>t</span><em>FolderAudit</em></b><div>User guide · tinsoftware.net</div></header><nav><a href="#start">Getting started: scan a drive / folder</a> <a href="#tree">' +
    'Folder tree</a> <a href="#units">Data groups</a> <a href="#class">File breakdown</a> <a href="#findgrp">Find files</a> <a href="#perm">Permissions</a> <a href="#sec">Security</a> <a href="#vol">Volume' +
    's &amp; shares</a> <a href="#tools">Tools</a> <a href="#export">Export report</a> <a href="#profiles">Report profile</a> <a href="#settings">Settings</a> <a href="#pro">Activate Pro</a> <a href="#keys' +
    '">Keyboard shortcuts</a> <a href="#data">Data &amp; privacy</a></nav><main><h1>tFolderAudit user guide</h1>' + #10 +
    '<p>A tab-by-tab guide to the interface. In the app, press <b>F1</b> to open the section for the current tab, or use <b>ⓘ › User guide</b>. The command line (Task Scheduler, Server Core, NAS) has i' +
    'ts own guide: <b>ⓘ › Command-line guide</b>.</p>' + #10 +
    '<p>The <b>audit</b> tabs (Folder tree → Volumes &amp; shares) are <b>read-only</b>: they never rename, delete, change permissions or Active Directory, close files or disconnect sessions. Only the <b' +
    '>Tools</b> tab changes data – always with a dry run, a confirmation, a log and undo where possible.</p>' + #10 +
    '<h2 id="start">Getting started: scan a drive / folder</h2>' + #10 +
    '<figure><img src="{IMG}tree.png" alt="Main window after a scan" onerror="this.parentNode.remove()"><figcaption>Main window after a scan</figcaption></figure>' + #10 +
    '<ol><li>Pick a source in the <b>Drive / folder</b> box: type a path (<code class="s">D:\Data</code>, <code class="s">\\server\share</code>), click <b>Sources ▾</b> to choose a drive / share, or <b>B' +
    'rowse folder…</b>.</li><li>Click <b>SCAN</b> (F5). The status bar shows progress; <b>Stop</b> (Esc) ends the scan – what has been scanned stays available.</li><li>All tabs below share the scan res' +
    'ult. F5 rescans the whole root; Shift+F5 rescans only the branch selected in the tree (faster right after cleaning up one folder).</li></ol>' + #10 +
    '<ul><li><b>Run as administrator</b>: the button in the top bar restarts the app through UAC so it can read folders you are denied (enables <code class="s">SeBackupPrivilege</code>).</li><li><b>Multi-s' +
    'ource scan</b> (PRO): <b>Sources ▾ › Source sets…</b> groups several drives / shares into a named set, scanned as one tree with one level-1 branch per source. The path box also accepts <code cla' +
    'ss="s">source 1|source 2</code>.</li><li><b>Remote sources</b> (experimental, enable in Settings): <b>Sources ▾ › FTP / SFTP · OneDrive / SharePoint…</b>.</li><li>The top bar also has the langu' +
    'age button, font size <b>Aa</b>, <b>Settings</b> (Ctrl+,) and <b>ⓘ</b> About &amp; Pro activation.</li><li>Each scan saves a small summary on this computer for later comparison (trend, growth / shri' +
    'nk).</li></ul>' + #10 +
    '<h2 id="tree">Folder tree</h2>' + #10 +
    '<p>The size tree: one row per folder (optionally files too), a % bar relative to the parent folder, file / folder counts, modified date.</p>' + #10 +
    '<ul><li>Click a column header to sort; right-click a header to show / hide columns.</li><li>Expand-level button (1, 2, 3 levels / <i>Expand all</i>), back / forward / parent folder (Alt+← / Alt+→ ' +
    '/ Alt+↑), path bar, <b>Ctrl+F</b> to find in the tree (F3 / Shift+F3 next / previous match).</li><li><b>Filter</b> (View menu): hide empty folders, show only one file category (images, video…), fi' +
    'lter by name pattern.</li><li><b>Storage map</b> on the right (treemap): bigger boxes are heavier; click a box to select that folder in the tree.</li><li><b>Right-click</b> a folder: Open, Show in Exp' +
    'lorer, Copy path, Scan this folder, Rescan branch, Export report for this folder, Export folder tree diagram, Set as data group, Exclude from results, CMD / PowerShell here, Delete… – plus the Win' +
    'dows context menu (Shift + right-click: extended commands).</li><li><b>Del</b> = Recycle Bin, <b>Shift+Del</b> = delete permanently (asks first). Results update without rescanning.</li><li><b>Export t' +
    'his table as shown</b> (Ctrl+Shift+E): PDF / HTML / CSV with exactly the visible columns, order, sorting, filters and expanded branches.</li></ul>' + #10 +
    '<h2 id="units">Data groups</h2>' + #10 +
    '<figure><img src="{IMG}units.png" alt="Data groups tab" onerror="this.parentNode.remove()"><figcaption>Data groups tab</figcaption></figure>' + #10 +
    '<p>Data groups are the folders a report is keyed on (departments, projects…), at any level.</p>' + #10 +
    '<ul><li>Quick setup: right-click a folder in the tree › <b>Set as data group</b> / <b>Set subfolders as data groups</b>.</li><li><b>Edit data groups…</b>: a <i>Folder → Display name → Group</i' +
    '> grid (e.g. <code class="s">Accounting</code> → <i>Accounting Dept.</i> → <i>Back office</i>); pick many folders at once with <b>Browse folder…</b>. Data groups sharing a group get an extra tab' +
    'le in the report.</li><li><b>Exclude nested groups from parent</b> (on by default): when both <code class="s">Accounting</code> and <code class="s">Accounting\Invoices</code> are chosen, each byte cou' +
    'nts for one group only and the total is 100%. Turn it off to count the parent like Windows Properties does.</li><li>The <b>vs. previous</b> column shows growth / shrink since the previous scan.</li><l' +
    'i>At the bottom: <b>Storage trend</b> – total and largest groups (up to 180 days), growth per month, predicted date the drive fills up.</li><li>Data groups are stored in the selected <b>report profi' +
    'le</b> (the <i>Profile</i> box on the tab).</li></ul>' + #10 +
    '<h2 id="class">File breakdown</h2>' + #10 +
    '<p>Three sub-tabs, each with a storage map and export as shown.</p>' + #10 +
    '<h3 id="types">By file type</h3>' + #10 +
    '<figure><img src="{IMG}types.png" alt="By file type" onerror="this.parentNode.remove()"><figcaption>By file type</figcaption></figure>' + #10 +
    '<p>Size and file count by category (documents, images, video, audio, archives &amp; backups, source code…) and by extension. Open a category to see its extensions; right-click to filter the tree by ' +
    'that type.</p>' + #10 +
    '<h3 id="ages">By file age</h3>' + #10 +
    '<p>Size by last-modified date (under 30 days, 1–6 months, 6–12 months, 1–2 years, 2–5 years, over 5 years) – for archiving plans or cleaning up old data. The &quot;old file&quot; threshold i' +
    's set in the report profile.</p>' + #10 +
    '<h3 id="denied">Inaccessible</h3>' + #10 +
    '<p>Folders / files that could not be read during the scan (access denied, broken path, locked) with the reason. Many <i>Access denied</i> rows → scan again with <b>Run as administrator</b>.</p>' + #10 +
    '<h2 id="findgrp">Find files</h2>' + #10 +
    '<h3 id="find">By conditions</h3>' + #10 +
    '<figure><img src="{IMG}findq.png" alt="Find files by conditions" onerror="this.parentNode.remove()"><figcaption>Find files by conditions</figcaption></figure>' + #10 +
    '<p>Searches the scan result (no extra disk reads): name / exclude name (<code class="s">* ?</code> patterns), extension, containing folder, size, modified date, attributes (hidden, system, read-only, ' +
    'online-only…) – all conditions must match.</p>' + #10 +
    '<ul><li>10 built-in sets (Outlook .pst, large videos, files older than 1 year…); <b>Save</b> your own sets.</li><li>Type the short syntax directly, e.g. <code class="s">ext=pst,ost; size&gt;=1GB; ag' +
    'e&gt;=365</code> (same as the <code class="s">--find</code> command-line option).</li><li>Right-click a result: open, show in Explorer, copy path, delete… Export PDF / HTML / CSV.</li></ul>' + #10 +
    '<h3 id="files">Largest files</h3>' + #10 +
    '<p>The 1,000 largest files in the scan result, sorted by size; same context menu as <i>By conditions</i>.</p>' + #10 +
    '<h3 id="dup">Duplicates</h3>' + #10 +
    '<figure><img src="{IMG}dup.png" alt="Find duplicate files" onerror="this.parentNode.remove()"><figcaption>Find duplicate files</figcaption></figure>' + #10 +
    '<p>Finds files with <b>identical content</b> (byte for byte, regardless of name or date). Click <b>Find duplicates</b>.</p>' + #10 +
    '<ul><li>Reads as little as possible: same size → hash of start / middle / end → full hash (xxHash64). A hash cache means later runs only hash changed files.</li><li>No false matches: hard links, o' +
    'nline-only files (OneDrive not downloaded) and system files are skipped.</li><li>Files &lt; 500 KB are skipped by default; filter by category. <b>Wasted space</b> = (copies − 1) × size, also per da' +
    'ta group.</li><li>The <b>copy to keep</b> follows a rule (oldest, newest, shortest path, preferred folder); right-click › <i>Keep this copy</i> to choose manually.</li><li>Default is <b>report only<' +
    '/b>. <b>Process…</b> acts only on the ticked surplus copies, by level: move to a quarantine folder (undoable) · Recycle Bin · replace with a hard link · delete permanently. Every level shows a wa' +
    'rning and needs a tick; the heavy ones need you to type the number of files. Files are re-hashed right before processing – changed / locked files are skipped. Logs in <code class="s">dup-log\</code>' +
    '.</li></ul>' + #10 +
    '<h2 id="perm">Permissions</h2>' + #10 +
    '<figure><img src="{IMG}perm.png" alt="Permission matrix" onerror="this.parentNode.remove()"><figcaption>Permission matrix</figcaption></figure>' + #10 +
    '<p>An <b>account × folder</b> matrix of NTFS permissions (read-only). Choose a depth and click <b>Build matrix</b>.</p>' + #10 +
    '<ul><li>icacls codes: <b>F</b> Full control · <b>M</b> Modify · <b>RX</b> Read &amp; execute · <b>R</b> Read · <b>W</b> Write; **<code class="s">*</code><b> = special permissions / partial Deny (c' +
    'lick the cell for details); </b>✕** = denied. Cells are coloured by the level where the permission is set.</li><li><b>Query Active Directory</b>: expands groups into members (including nested groups' +
    ') and reads names / departments. Untick to use local groups only.</li><li>On the matrix: <b>▸N</b> on a header = N more subfolders → double-click to go one level deeper; right-click a header to co' +
    'llapse a branch or exclude a folder; double-click a name / department cell to edit it, then <b>Save names</b> (CSV mapping file).</li><li><b>Sort &amp; hide</b>: reorder accounts / folders (Alt+arrows' +
    '), hide temporarily, show / hide the <i>Name</i>, <i>Department</i>, <i>Note</i> columns.</li><li><b>Excluded (N)</b>: folders / accounts left out of the audit (e.g. a backup service account) – repo' +
    'rts always state the scope.</li><li><b>Exceptions &amp; risks</b> view: broad groups with write access, permissions granted directly to users, Full control for normal accounts, orphaned SIDs, disabled' +
    ' accounts, Deny, inheritance turned off… with recommendations.</li><li><b>Changes</b> view: compared with the previous audit (newly granted, revoked, new / removed accounts).</li><li>Permission <b>p' +
    'rofiles</b> (<i>Profile</i> box, ⋯ button) remember depth, per-branch depth, names, scope, colours and view settings.</li><li><b>Export…</b>: colour Excel (.xlsx), HTML, CSV – <i>as shown</i> or' +
    ' <i>full</i>, choose columns / accounts / folders, with preview. <b>Report details…</b> sets title, document number, recipient, classification; <b>Unbranded report</b> removes tFolderAudit branding.' +
    '</li><li>If the same root has been scanned for size, folder headers also show the size of each branch.</li></ul>' + #10 +
    '<h2 id="sec">Security</h2>' + #10 +
    '<figure><img src="{IMG}security.png" alt="Security tab" onerror="this.parentNode.remove()"><figcaption>Security tab</figcaption></figure>' + #10 +
    '<p>A quick check runs from the scan result (no extra disk reads); <b>Deep check</b> reads more (in the background, some items need administrator rights). Select a group / row for its meaning and recom' +
    'mendation. Findings are hints to investigate – false positives are possible.</p>' + #10 +
    '<ul><li><b>Ransomware</b> signs: extensions of known families, ransom-note files, many documents with the same odd extension added, many files modified within one hour.</li><li><b>EFS encryption</b> (' +
    'high if there is no recovery agent), <b>CLSID-disguised folders</b>, <b>alternate data streams (ADS)</b>, <b>owners</b> that are deleted accounts, <b>hidden</b> files / folders, over-long paths, inval' +
    'id names, links, compressed / sparse / cloud files.</li><li><b>Access auditing (SACL)</b> (deep check, needs administrator): audit entries of the folders, compared with the computer&#x27;s <i>Audit Fi' +
    'le System</i> policy.</li><li>Export HTML / CSV.</li></ul>' + #10 +
    '<h2 id="vol">Volumes &amp; shares</h2>' + #10 +
    '<figure><img src="{IMG}volume.png" alt="Volumes &amp; shares tab" onerror="this.parentNode.remove()"><figcaption>Volumes &amp; shares tab</figcaption></figure>' + #10 +
    '<p>Information about the drive / server holding the selected folder (for <code class="s">\\server\share</code> the server is queried – needs administrator rights). Click <b>Check</b>.</p>' + #10 +
    '<ul><li><b>BitLocker</b>: status, algorithm, protectors – warns about unencrypted data drives or missing recovery passwords.</li><li><b>Shadow Copy / VSS</b>: number of copies, oldest / newest. NTFS' +
    ' and FSRM <b>quotas</b>.</li><li><b>Shares &amp; effective access</b>: SMB shares; network access = the stricter of share and NTFS permissions at the share root.</li><li><b>Open files</b> (listing onl' +
    'y): files open over the network, who opened them, mode; <b>SMB sessions</b>; <b>Apps holding files</b> on this computer.</li></ul>' + #10 +
    '<h2 id="tools">Tools</h2>' + #10 +
    '<p>Four tools – the first three <b>change data</b>: always click <b>Dry run</b> to see the plan first, <b>Run…</b> asks again with a summary, every operation is logged to CSV and can be reverted w' +
    'ith <b>Undo…</b>.</p>' + #10 +
    '<h3 id="mk">Create folders</h3>' + #10 +
    '<figure><img src="{IMG}mkdir.png" alt="Create folders in bulk" onerror="this.parentNode.remove()"><figcaption>Create folders in bulk</figcaption></figure>' + #10 +
    '<p>Builds whole folder trees from a <b>template</b> + a <b>list</b> (pasted from Excel, opened from CSV or taken from data groups).</p>' + #10 +
    '<ul><li>One folder per template line, indentation = subfolder; variables <code class="s">{ten}</code>, <code class="s">{yyyy}</code>, <code class="s">{t:00}</code>…; line suffixes <code class="s">[l' +
    'oop: t = 1..12]</code>, <code class="s">[if: store = yes]</code>, <code class="s">[sort: column]</code>.</li><li>Preview: green = will be created · grey = exists · red = error. Only <b>creates</b> n' +
    'ew folders – never touches files or permissions.</li><li><b>Undo</b> the last run = remove the folders it created <b>if they are still empty</b>. Save templates for reuse (3 examples included).</li>' +
    '</ul>' + #10 +
    '<h3 id="copy">Copy &amp; move</h3>' + #10 +
    '<figure><img src="{IMG}copy.png" alt="Copy &amp; move" onerror="this.parentNode.remove()"><figcaption>Copy &amp; move</figcaption></figure>' + #10 +
    '<p>Many sources → one destination: <b>Copy</b>, <b>Move</b> (copies everything before deleting the source) or <b>One-way sync (mirror)</b> (PRO).</p>' + #10 +
    '<ul><li>Name conflicts: skip · overwrite if source is newer · if different · always overwrite · keep both. Filter files with the Find-files syntax, skip folders.</li><li>Keep NTFS permissions, SHA' +
    '-256 verification (PRO), keep overwritten copies. On Windows robocopy is used when possible (multi-threaded).</li><li>Save jobs; selecting several jobs = a queue; <b>Schedule…</b> (PRO) creates a Ta' +
    'sk Scheduler task running the command-line edition.</li></ul>' + #10 +
    '<h3 id="org">Organize by rules</h3>' + #10 +
    '<figure><img src="{IMG}organize.png" alt="Organize files by rules" onerror="this.parentNode.remove()"><figcaption>Organize files by rules</figcaption></figure>' + #10 +
    '<p><b>IF – AND / OR – THEN</b> rule sets for one or more folders (e.g. Downloads).</p>' + #10 +
    '<ul><li>Conditions: name, extension, category, size, modified / created date, path, attributes. Actions: move / copy to a folder, rename, quarantine, Recycle Bin, leave as is. Destinations use pattern' +
    's such as <code class="s">{year} {month} {category}…</code>. Each file follows the first matching rule.</li><li>Built-in presets: sort by type, photos &amp; videos by year/month, old files → Archi' +
    've, old temp files → Recycle Bin.</li><li>Run manually (free), <b>Schedule…</b> or <b>Watch folders</b> (PRO – runs in the background from the system tray).</li></ul>' + #10 +
    '<h3 id="cmp">Compare folders</h3>' + #10 +
    '<figure><img src="{IMG}cmp.png" alt="Compare folders" onerror="this.parentNode.remove()"><figcaption>Compare folders</figcaption></figure>' + #10 +
    '<p>Compares <b>A ↔ B</b> (read-only) by name + size + modified date; by byte content or NTFS permissions (PRO); or verifies against a previously exported <b>SHA-256 manifest</b> (match / modified / ' +
    'missing / new).</p>' + #10 +
    '<ul><li>Filter by status, sort by column, export HTML / CSV.</li><li><b>Copy missing…</b> opens <i>Copy &amp; move</i> with exactly the items found only in A.</li></ul>' + #10 +
    '<h2 id="export">Export report</h2>' + #10 +
    '<figure><img src="{IMG}export.png" alt="Export report" onerror="this.parentNode.remove()"><figcaption>Export report</figcaption></figure>' + #10 +
    '<p>The <b>Export report</b> button (Ctrl+E) – a full report following the selected <b>report profile</b>: HTML, PDF (fonts embedded, no PDF printer needed), CSV.</p>' + #10 +
    '<ul><li>Live <b>preview</b> on the right, updated as you change profile / options; <i>Open in browser</i> = the HTML version.</li><li><b>Split by data group</b>: one report per group (or per group of ' +
    'groups) plus a summary, or a single file with several parts.</li><li><b>Include permissions</b>, <b>Include size by owner</b>, <b>Include SHA-256 manifest</b> (PRO) – slow parts, read only when expo' +
    'rting.</li><li>The ▸ arrow next to the button: export the current tab as shown, folder tree diagram, <b>Scan schedule &amp; email reports…</b> (PRO).</li></ul>' + #10 +
    '<h2 id="profiles">Report profile</h2>' + #10 +
    '<figure><img src="{IMG}profiles.png" alt="Report profiles" onerror="this.parentNode.remove()"><figcaption>Report profiles</figcaption></figure>' + #10 +
    '<p>Named report settings: <i>Detailed for IT</i>, <i>Executive summary</i>, <i>Cleanup &amp; archiving</i>, <i>By department</i> + your own.</p>' + #10 +
    '<ul><li>Choose report sections, tree depth, top N, old-file threshold, full-drive warning threshold, <b>scope</b> (everything / data groups only), data groups.</li><li><b>Doc no., date…</b>: title, ' +
    'period, document number, recipient, classification, organisation, author, logo; patterns <code class="s">{month}</code>, <code class="s">{year}</code>…</li><li><b>Layout…</b>: fonts, sizes, paper,' +
    ' margins, accent colour – with preview. <b>Unbranded report</b>: removes tFolderAudit branding.</li></ul>' + #10 +
    '<h2 id="settings">Settings</h2>' + #10 +
    '<figure><img src="{IMG}settings.png" alt="Settings" onerror="this.parentNode.remove()"><figcaption>Settings</figcaption></figure>' + #10 +
    '<p>The gear button (Ctrl+,) – every option on one page, applied immediately: tree &amp; list display, storage map, units / decimals, context menu (compact / extended, Windows menu, &quot;Scan with t' +
    'FolderAudit&quot; in Explorer), folders always skipped when scanning, automatic updates, <b>Email &amp; alerts…</b> (PRO), experimental features (remote sources).</p>' + #10 +
    '<ul><li><b>Email &amp; alerts…</b>: pick a server preset (Gmail, Microsoft 365, …) or <b>Microsoft 365 – send via Microsoft Graph</b> (experimental): no SMTP password; click Save → the Microso' +
    'ft sign-in page opens, enter the code shown (needs your organization&#x27;s app Client ID).</li><li><b>Remote sources</b> (experimental): SFTP on Windows uses <code class="s">curl\curl.exe</code> bund' +
    'led with the portable package – keep the <code class="s">curl</code> folder next to <code class="s">tFolderAudit.exe</code>.</li></ul>' + #10 +
    '<h2 id="pro">Activate Pro</h2>' + #10 +
    '<figure><img src="{IMG}pro.png" alt="Activate Pro" onerror="this.parentNode.remove()"><figcaption>Activate Pro</figcaption></figure>' + #10 +
    '<p><b>PRO</b> features have a 30-day trial; after that a key is needed – the free features keep working. Open <b>ⓘ › Activate Pro</b>.</p>' + #10 +
    '<ul><li><b>Short key</b> <code class="s">TFA-XXXX-XXXX-XXXX-XXXX</code>: paste it and click <b>Activate</b> (needs Internet – the tinsoftware server counts computers).</li><li>Computers without Inte' +
    'rnet: paste the <b>long key</b> <code class="s">TFA1-…</code> or <b>Open .lic file…</b> sent by tinsoftware.</li><li><b>Copy machine ID</b> when you need a long key bound to one computer. <b>Remov' +
    'e key from this computer</b> frees its seat before moving to another computer.</li><li>Perpetual (use forever, updates until the update date) or annual plans.</li></ul>' + #10 +
    '<h2 id="keys">Keyboard shortcuts</h2>' + #10 +
    '<table><tr><th>Key</th><th>Action</th></tr><tr><td>F1</td><td>User guide – section for the current tab</td></tr><tr><td>F5 / Shift+F5</td><td>Rescan the whole root / rescan only the selected branch<' +
    '/td></tr><tr><td>Esc</td><td>Stop scanning</td></tr><tr><td>Enter</td><td>Open</td></tr><tr><td>Del / Shift+Del</td><td>Delete to Recycle Bin / delete permanently</td></tr><tr><td>Ctrl+C</td><td>Copy ' +
    'path</td></tr><tr><td>Ctrl+F · F3</td><td>Find in tree · next match</td></tr><tr><td>Alt+← / Alt+→ / Alt+↑</td><td>Back / forward / parent folder</td></tr><tr><td>Ctrl+E</td><td>Export full re' +
    'port</td></tr><tr><td>Ctrl+Shift+E</td><td>Export the current tab as shown</td></tr><tr><td>Ctrl+,</td><td>Settings</td></tr><tr><td>Menu / Shift+F10</td><td>Context menu</td></tr></table>' + #10 +
    '<h2 id="data">Data &amp; privacy</h2>' + #10 +
    '<ul><li>The portable edition keeps settings, profiles, scan history and logs <b>next to the exe</b> (works from a USB drive); if the exe folder is not writable they go to <code class="s">%APPDATA%\tin' +
    'software\tFolderAudit</code>. The location is shown in <b>ⓘ</b>.</li><li>Scanning happens entirely on this computer – no file names, paths or reports are sent anywhere. Only the update check and o' +
    'nline Pro activation contact a server (details in <b>ⓘ › Privacy</b>).</li></ul></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;
