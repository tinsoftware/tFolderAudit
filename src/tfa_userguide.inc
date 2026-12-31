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
    '#sec">Bảo mật</a> <a href="#vol">Ổ đĩa</a> <a href="#shares">Thư mục chia sẻ</a> <a href="#tools">Công cụ</a> <a href="#export">Xuất báo cáo</a> <a href="#profiles">Hồ sơ báo c' +
    'áo</a> <a href="#settings">Cài đặt</a> <a href="#pro">Kích hoạt Pro</a> <a href="#keys">Phím tắt</a> <a href="#data">Dữ liệu &amp; quyền riêng tư</a></nav><main><h1>Hướng dẫn s' +
    'ử dụng tFolderAudit</h1>' + #10 +
    '<p>Hướng dẫn từng thẻ của giao diện. Trong app: bấm <b>F1</b> để mở đúng mục của thẻ đang xem, hoặc <b>ⓘ › Hướng dẫn sử dụng</b>. Cửa sổ hướng dẫn:' +
    ' mục lục bên trái (nhấp để nhảy tới mục), ô tìm (Ctrl+F, Enter / F3 kết quả kế), chọn ngôn ngữ hướng dẫn, nút <b>Sao chép</b> ở mỗi khối lệnh, <b>Mở tron' +
    'g trình duyệt</b> để in. Dòng lệnh (Task Scheduler, Server Core, NAS) có tài liệu riêng: <b>ⓘ › Hướng dẫn dòng lệnh</b>.</p>' + #10 +
    '<p>Các thẻ <b>kiểm tra</b> (Cây thư mục → Thư mục chia sẻ) <b>chỉ đọc</b>: không đổi tên, không xoá, không sửa quyền / Active Directory, không đóng file, không ng' +
    'ắt phiên. Chỉ thẻ <b>Công cụ</b> thay đổi dữ liệu – luôn có chạy thử, hỏi lại, nhật ký và hoàn tác khi làm được.</p>' + #10 +
    '<h2 id="start">Bắt đầu: quét một ổ đĩa / thư mục</h2>' + #10 +
    '<figure><img src="{IMG}tree.png" alt="Màn hình chính sau khi quét" onerror="this.parentNode.remove()"><figcaption>Màn hình chính sau khi quét</figcaption></figure>' + #10 +
    '<ol><li>Chọn nguồn ở ô <b>Ổ đĩa / thư mục</b>: gõ đường dẫn (<code class="s">D:\Data</code>, <code class="s">\\maychu\share</code>), bấm <b>Nguồn quét ▾</b> để chọn ' +
    'ổ đĩa / chia sẻ, hoặc <b>Chọn thư mục…</b> – nhanh nhất: <b>kéo thả</b> thư mục / ổ đĩa từ Explorer vào cửa sổ là quét ngay (thả file = quét thư mục chứa ' +
    'file; thả nhiều thư mục = quét chung nhiều nguồn – PRO).</li><li>Bấm <b>QUÉT</b> (F5). Thanh trạng thái hiện tiến độ; <b>Dừng</b> (Esc) để ngừng – phần đã quét' +
    ' vẫn xem được.</li><li>Xong, các thẻ phía dưới dùng chung kết quả quét. F5 = quét lại cả thư mục gốc; Shift+F5 = chỉ quét lại nhánh đang chọn trong cây (nhanh h' +
    'ơn khi vừa dọn một thư mục).</li></ol>' + #10 +
    '<ul><li><b>Chạy quyền quản trị</b>: nút trên thanh đầu mở lại app bằng UAC – đọc được cả thư mục bị chặn quyền (bật <code class="s">SeBackupPrivilege</code>).<' +
    '/li><li><b>Quét nhiều nguồn</b> (PRO): <b>Nguồn quét ▾ › Bộ nguồn quét…</b> gom nhiều ổ / chia sẻ thành một bộ có tên; quét chung thành một cây, mỗi nguồn mộ' +
    't nhánh cấp 1. Ô đường dẫn cũng nhận <code class="s">nguồn 1|nguồn 2</code>.</li><li><b>Từ tNetKit</b>: máy trạm / thư mục chia sẻ tNetKit tìm thấy có nút <b>Mở bằn' +
    'g tFolderAudit</b> (quét chia sẻ đó, mở thẳng thẻ Phân quyền hoặc File lớn nhất) và <b>Xuất chia sẻ cho tFolderAudit…</b> (lưu thành bộ nguồn rồi quét chung một c' +
    'ây).</li><li><b>Nguồn từ xa</b> (thử nghiệm, bật ở Cài đặt): <b>Nguồn quét ▾ › FTP / SFTP · OneDrive / SharePoint…</b>.</li><li><b>Bấm logo / tên tFolderAudit</b> (góc t' +
    'rái) = mở Giới thiệu.</li><li><b>Nút phiên bản</b> (luôn có, đầu dãy nút bên phải – cạnh nút Quyền quản trị): <b>xanh</b> = đang dùng bản mới nhất · <b>cam</b>' +
    ' = có bản mới (<i>Có bản 1.0.25</i>), đang tải, hoặc đã tải xong chờ khởi động lại · <b>đỏ</b> = bản đang dùng <b>đã cũ</b> (bản mới hơn đã ra từ 30 ngày' +
    ', hoặc cách từ 2 bản) · tối = chưa kiểm tra. Bấm vào tuỳ tình huống: xem Giới thiệu, mở bảng cập nhật (có gì mới + Cập nhật ngay), khởi động lại để d' +
    'ùng bản mới, hoặc kiểm tra ngay.</li><li>Thanh đầu còn có: ngôn ngữ, cỡ chữ <b>Aa</b> (đổi ngôn ngữ / cỡ chữ <b>áp dụng ngay</b>, không cần mở lại app – kế' +
    't quả quét, thẻ đang xem, việc đang chạy như quét, sao chép, theo dõi thư mục vẫn giữ nguyên; đang mở hộp thoại thì tự áp dụng khi hộp đóng), <b>Hướng dẫn<' +
    '/b> (F1 – mở đúng mục của thẻ đang xem), <b>ⓘ</b> Giới thiệu &amp; kích hoạt Pro, <b>Cài đặt</b> (Ctrl+, – ngoài cùng bên phải, mở thẻ <b>Cài đặt</b> cuối d' +
    'ãy thẻ).</li><li>Mỗi lần quét lưu một bản tóm tắt nhỏ trên máy để so sánh lần sau (xu hướng, tăng / giảm).</li></ul>' + #10 +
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
    '<p>Ba thẻ con: <b>Theo loại file</b>, <b>Theo tuổi file</b> (có bản đồ dung lượng, xuất như đang hiển thị) và <b>Theo chủ sở hữu</b>.</p>' + #10 +
    '<h3 id="types">Theo loại file</h3>' + #10 +
    '<figure><img src="{IMG}types.png" alt="Theo loại file" onerror="this.parentNode.remove()"><figcaption>Theo loại file</figcaption></figure>' + #10 +
    '<p>Dung lượng &amp; số file theo nhóm loại (tài liệu, ảnh, video, âm thanh, nén &amp; sao lưu, mã nguồn…) và theo từng đuôi file. Mở một nhóm để xem các đuôi bên ' +
    'trong; chuột phải để lọc cây theo loại đó.</p>' + #10 +
    '<h3 id="ages">Theo tuổi file</h3>' + #10 +
    '<p>Dung lượng theo ngày sửa cuối (dưới 30 ngày, 1–6 tháng, 6–12 tháng, 1–2 năm, 2–5 năm, trên 5 năm) – để lên kế hoạch lưu trữ hoặc dọn dữ liệu cũ. Ngư' +
    'ỡng &quot;file cũ&quot; đặt trong hồ sơ báo cáo.</p>' + #10 +
    '<h3 id="owners">Theo chủ sở hữu</h3>' + #10 +
    '<p>Ai đang chiếm bao nhiêu dung lượng: bấm <b>Đọc chủ sở hữu</b> – đọc chủ sở hữu (Owner) từng file của lần quét (chạy nền, chậm với thư mục lớn / ổ ' +
    'mạng). Bảng: chủ sở hữu, dung lượng, %, số file, chi phí / năm (nếu bật Chi phí lưu trữ). Dòng <b>tài khoản không xác định (SID mồ côi)</b> tô cam – <b>Sửa t' +
    'ài khoản không xác định…</b> mở Phân quyền › Sao lưu &amp; sửa quyền. Xuất CSV.</p>' + #10 +
    '<h2 id="findgrp">Tìm file</h2>' + #10 +
    '<h3 id="quick">Tìm nhanh</h3>' + #10 +
    '<figure><img src="{IMG}quick.png" alt="Tìm nhanh" onerror="this.parentNode.remove()"><figcaption>Tìm nhanh</figcaption></figure>' + #10 +
    '<p>Tìm theo <b>tên</b> trên cả ổ, gõ tới đâu ra tới đó – <b>không cần quét</b> (kiểu &quot;Everything&quot;). Mở bằng <b>Ctrl+Shift+F</b>.</p>' + #10 +
    '<ul><li>Windows + ổ <b>NTFS</b> + chạy bằng <b>Quyền quản trị</b>: đọc thẳng bảng MFT qua nhật ký thay đổi USN – vài giây cho cả triệu file, sau đó tự cập nhật' +
    ' theo nhật ký (file mới tạo / đổi tên / xoá hiện ngay). Ổ khác (FAT, exFAT, mạng), không có quyền quản trị, Linux / NAS: duyệt thư mục một lần rồi giữ chỉ m' +
    'ục trong bộ nhớ (bấm <b>Lập lại chỉ mục</b> để đọc lại).</li><li>Chọn phạm vi: <b>Mọi ổ cứng</b> hoặc một ổ. Chỉ đọc tên – dung lượng, ngày sửa ch' +
    'ỉ lấy cho kết quả hiện ra. File có nhiều tên (liên kết cứng – hard link, VD file hệ thống trong <code class="s">System32</code> cũng nằm ở <code class="s">WinSxS</code>) ' +
    'chỉ hiện một đường dẫn khi đọc qua MFT.</li><li>Cú pháp (nút <b>?</b>): <code class="s">hop dong</code> (đủ các từ, không phân biệt hoa thường, gõ không dấu cũng đ' +
    'ược) · <code class="s">&quot;bao cao thang&quot;</code> (cả cụm) · <code class="s">*.bak</code>, <code class="s">~$*</code> (mẫu tên) · <code class="s">ext:pdf,docx</code> · <code class=' +
    '"s">path:KeToan</code> · <code class="s">folder:</code> / <code class="s">file:</code> · <code class="s">size:&gt;1gb</code>, <code class="s">size:&lt;10kb</code> · <code class="s">modified:&gt;202' +
    '6-01-01</code> · <code class="s">!tam</code> (loại trừ).</li><li>Chuột phải kết quả: <b>Mở</b>, <b>Mở thư mục chứa</b>, <b>Sao chép đường dẫn</b>, <b>Quét dung lượng t' +
    'hư mục này</b>.</li><li>Khác <b>Theo điều kiện</b> bên cạnh: thẻ đó lọc trong <i>kết quả quét</i> (có dung lượng thư mục, thuộc tính, tuổi file…); Tìm nhanh tìm' +
    ' tên trên cả ổ, không cần quét trước.</li></ul>' + #10 +
    '<h3 id="find">Theo điều kiện</h3>' + #10 +
    '<figure><img src="{IMG}findq.png" alt="Tìm file theo điều kiện" onerror="this.parentNode.remove()"><figcaption>Tìm file theo điều kiện</figcaption></figure>' + #10 +
    '<p>Tìm trong kết quả quét (không đọc lại đĩa): tên / trừ tên (mẫu <code class="s">* ?</code>), đuôi, thư mục chứa, dung lượng, ngày sửa, thuộc tính (ẩn, hệ th' +
    'ống, chỉ đọc, chỉ lưu trên mây…) – mọi điều kiện cùng đúng.</p>' + #10 +
    '<ul><li>10 bộ có sẵn (Outlook .pst, video lớn, file cũ hơn 1 năm…); <b>Lưu</b> bộ điều kiện riêng để dùng lại.</li><li>Gõ thẳng cú pháp ngắn, VD <code class="s">ext=p' +
    'st,ost; size&gt;=1GB; age&gt;=365</code> (giống dòng lệnh <code class="s">--find</code>).</li><li>Chuột phải kết quả: mở, hiện trong Explorer, sao chép đường dẫn, xoá… Xuấ' +
    't PDF / HTML / CSV.</li></ul>' + #10 +
    '<h3 id="ftype">Theo định dạng</h3>' + #10 +
    '<p>Liệt kê file theo <b>nhóm</b>: Video, Ảnh, Nhạc &amp; âm thanh, Văn bản, Bảng tính, Trình chiếu, PDF, Sách điện tử, Nén, Đĩa ảo &amp; ISO, Bản sao lưu, Email, Cơ s' +
    'ở dữ liệu, Chương trình &amp; cài đặt, Script &amp; lối tắt, Mã nguồn, Font, Thiết kế &amp; CAD.</p>' + #10 +
    '<ul><li><b>Cơ bản (miễn phí)</b>: theo đuôi file, lấy ngay từ kết quả quét – không đọc file. Lọc cỡ tối thiểu, lọc theo tên / thư mục, sắp theo cột, xuất CSV' +
    '.</li><li><b>Nhận diện loại thật (PRO)</b>: đọc 64 KB đầu mỗi file, nhận diện theo chữ ký nội dung (như lệnh <code class="s">file</code> / libmagic) – tìm được cả ' +
    'file đã <b>đổi đuôi</b> hoặc <b>không có đuôi</b>. Trạng thái từng file: - <b>Đuôi sai</b> – VD <code class="s">phim.dat</code> thật ra là video MP4, <code class="s">baocao.xl' +
    'sx</code> thật ra là Word. - <b>Không có đuôi</b> – nhận diện được loại nhưng tên không có đuôi. - <b>Giả dạng – nguy hiểm</b> – chương trình / script mang đuôi' +
    ' ảnh, tài liệu (<code class="s">hoadon.jpg</code> là exe), tên hai đuôi (<code class="s">hoadon.pdf.exe</code>), tên có ký tự đảo chiều. Không mở – kiểm tra bằng phần m' +
    'ềm diệt virus. - <b>Nội dung không khớp đuôi</b> – đuôi <code class="s">.docx</code>, <code class="s">.jpg</code>, <code class="s">.pdf</code>… nhưng nội dung không phải loại ' +
    'đó: file hỏng; nội dung toàn dữ liệu ngẫu nhiên thì có thể đã <b>bị mã hoá (mã độc tống tiền)</b>.</li><li>Ô <b>Hiện</b> lọc theo trạng thái (mặc định <i>C' +
    'ó vấn đề</i> khi chọn <i>Tất cả nhóm</i>). Cột <b>Thông tin</b>: ảnh – cỡ, ngày chụp, máy ảnh (EXIF); video – cỡ khung hình, thời lượng (MP4 / MOV / AVI).</li><li' +
    '><b>Sửa đuôi…</b> đổi đuôi các file <i>Đuôi sai</i> / <i>Không có đuôi</i> về đúng loại (<code class="s">phim.dat</code> → <code class="s">phim.mp4</code>) – chỉ đổi t' +
    'ên, ghi nhật ký <code class="s">type-log\</code>, chuột phải › <i>Hoàn tác lần sửa đuôi gần nhất</i>. Không bao giờ đổi thành đuôi chương trình; file giả dạng kh' +
    'ông sửa, không mở được từ đây.</li><li>Có bộ nhớ đệm (<code class="s">typecache.tsv</code>) – lần sau chỉ đọc file mới / đã đổi; bỏ qua file chỉ có trên mâ' +
    'y (không kích hoạt tải về).</li></ul>' + #10 +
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
    '<p><b>Kiểu tìm</b> (PRO – không đọc nội dung, chỉ dùng tên, cỡ, ngày từ lần quét nên rất nhanh):</p>' + #10 +
    '<ul><li><b>Trùng tên</b> – cùng tên file ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt); ghi rõ <i>cùng cỡ</i> (nhiều khả năng trùng) hay <i>k' +
    'hác cỡ</i>.</li><li><b>Tên gần giống</b> – bỏ dấu, ký tự ngăn cách và đuôi kiểu bản sao (<code class="s">Copy</code>, <code class="s">(1)</code>, <code class="s">final</code>' +
    ', <code class="s">_v2</code>…) rồi so độ giống tên trong cùng đuôi file; chọn mức <b>Giống ≥</b> (mặc định 85%).</li><li><b>Chuỗi bản sao lưu / phiên bản</b> – cùn' +
    'g gốc tên, khác mốc thời gian (<code class="s">ketoan_2026-12-01.bak</code>, <code class="s">site_20261201_2300.zip</code>, <code class="s">01-12-2026</code>…) hoặc số phiên bản (<cod' +
    'e class="s">_v2</code>, <code class="s">(3)</code>, <code class="s">.001</code>, <code class="s">.bak</code>). Mốc lấy từ tên, không có thì ngày sửa. <b>Chính sách giữ</b>: N bản m' +
    'ới nhất · bản trong N ngày (tối thiểu M) · GFS (bản mới nhất mỗi ngày / tuần / tháng / năm) – gõ được chính sách riêng, đổi lúc nào cũng được không cần' +
    ' tìm lại; bản <b>ngoài chính sách</b> là bản có thể dọn. <b>Sức khoẻ sao lưu</b> cảnh báo bản mới nhất quá cũ, thiếu lần sao lưu, bản nhỏ bất thường. Mặ' +
    'c định mỗi thư mục một chuỗi – bật <i>Gộp chuỗi ở nhiều thư mục</i> để gộp.</li><li><b>Sắp xếp</b> nhóm: lãng phí nhiều nhất · tên · cỡ file · mới nh' +
    'ất · nhiều bản nhất · đường dẫn. Chuột phải › <b>Không phải trùng</b> để ẩn nhóm (lần sau không hiện – <code class="s">dup-ignore.txt</code>).</li><li>Nhóm theo' +
    ' tên không chắc trùng nội dung → chỉ cho <b>Cách ly</b> / <b>Thùng rác</b>; ngay trước khi xử lý kiểm lại cỡ &amp; ngày sửa.</li><li>Chạy định kỳ: <b>Cài đặt ' +
    '› Lịch &amp; tác vụ › Lịch mới › Kiểm tra chuỗi sao lưu</b> (báo cáo + email cảnh báo <i>Sức khoẻ sao lưu</i>).</li></ul>' + #10 +
    '<h2 id="perm">Phân quyền</h2>' + #10 +
    '<figure><img src="{IMG}perm.png" alt="Ma trận phân quyền" onerror="this.parentNode.remove()"><figcaption>Ma trận phân quyền</figcaption></figure>' + #10 +
    '<p>Ma trận <b>tài khoản × thư mục</b> theo quyền NTFS (chỉ đọc). Chọn độ sâu rồi bấm <b>Lập ma trận</b>.</p>' + #10 +
    '<ul><li>Mã quyền theo chuẩn icacls: <b>F</b> Toàn quyền · <b>M</b> Sửa · <b>RX</b> Đọc &amp; thực thi · <b>R</b> Đọc · <b>W</b> Ghi; **<code class="s">*</code><b> = có quyền ' +
    'đặc biệt / Deny một phần (bấm ô để xem chi tiết); </b>✕** = bị từ chối. Ô tô màu theo level nơi quyền được đặt.</li><li><b>Tra Active Directory</b>: mở nhóm th' +
    'ành thành viên (kể cả nhóm lồng nhau), lấy họ tên / phòng ban. Bỏ chọn để chỉ dùng nhóm cục bộ.</li><li>Thao tác trên ma trận: tiêu đề có <b>▸N</b> = còn N t' +
    'hư mục con → nhấp đúp để xem sâu thêm; chuột phải tiêu đề để thu gọn nhánh, đưa thư mục ra ngoài phạm vi; nhấp đúp ô họ tên / phòng ban để sửa rồi <' +
    'b>Lưu họ tên</b> (file CSV ánh xạ).</li><li><b>Sắp xếp &amp; ẩn</b>: đổi thứ tự tài khoản / thư mục (Alt+mũi tên), tạm ẩn, ẩn / hiện cột <i>Họ tên</i>, <i>Phò' +
    'ng ban</i>, <i>Ghi chú</i>.</li><li><b>Ngoài phạm vi (N)</b>: thư mục / tài khoản không đưa vào kiểm tra (VD tài khoản sao lưu) – báo cáo luôn ghi rõ phạm vi.</li><li>Chế' +
    ' độ xem <b>Ngoại lệ &amp; rủi ro</b>: nhóm chung có quyền ghi, cấp quyền trực tiếp cho người dùng, Toàn quyền cho tài khoản thường, không xác định, tài khoản ' +
    'bị vô hiệu hoá, Deny, tắt kế thừa… kèm khuyến nghị.</li><li>Chế độ xem <b>Thay đổi</b>: so với lần kiểm tra trước (quyền mới cấp, bị thu hồi, tài khoản' +
    ' mới / không còn).</li><li><b>Hồ sơ</b> phân quyền (ô <i>Hồ sơ</i>, nút ⋯) ghi nhớ độ sâu, nhánh riêng, họ tên, phạm vi, màu và cách hiển thị.</li><li><b>Xuất…' +
    '</b>: Excel (.xlsx) có màu, HTML, CSV – <i>như đang hiển thị</i> hoặc <i>đầy đủ</i>, chọn cột / tài khoản / thư mục, có xem trước. <b>Thông tin báo cáo…</b> để ' +
    'đặt tiêu đề, số hiệu, kính gửi, mức độ mật; <b>Báo cáo sạch</b> (PRO) bỏ thương hiệu tFolderAudit.</li><li>Đã quét dung lượng cùng thư mục gốc thì tiêu đ' +
    'ề thư mục ghi thêm dung lượng cả nhánh.</li></ul>' + #10 +
    '<p>Thẻ <b>Phân quyền</b> có 4 thẻ con: <b>Ma trận quyền</b> (ở trên) · <b>Kiểm tra truy cập</b> · <b>Quyền tạm thời</b> · <b>Sao lưu &amp; sửa quyền</b>.</p>' + #10 +
    '<h3 id="access">Kiểm tra truy cập</h3>' + #10 +
    '<figure><img src="{IMG}access.png" alt="Kiểm tra truy cập" onerror="this.parentNode.remove()"><figcaption>Kiểm tra truy cập</figcaption></figure>' + #10 +
    '<p>&quot;Vì sao người này không vào được thư mục?&quot; – nhập hoặc <b>chọn tài khoản</b> (nút ▾: vừa dùng, đang có quyền ở thư mục, nhóm có sẵn, tài kho' +
    'ản của máy; gõ từ 2 chữ để tìm trong Active Directory) – người hoặc nhóm: <code class="s">CONGTY\lan.nguyen</code>, <code class="s">lan.nguyen</code>, tên nhóm – và <b>thư ' +
    'mục</b>, bấm <b>Vì sao bị từ chối?</b>. Chuột phải thư mục trong cây › <i>Kiểm tra truy cập…</i> cũng mở thẻ này.</p>' + #10 +
    '<ul><li>tFolderAudit tính <b>quyền hiệu lực</b> như tab <i>Effective Access</i> của Windows: mọi nhóm của người đó (kể cả nhóm AD lồng nhau, Everyone, Authenticated Users), ' +
    'quyền <b>chia sẻ</b> (khi vào qua <code class="s">\\máy\chia sẻ</code> – hoặc chia sẻ cục bộ chứa thư mục) và quyền <b>NTFS</b>, lấy phần chung.</li><li>Kết luận: <i>' +
    'Toàn quyền / Sửa / Chỉ đọc / Không vào được</i> + <b>chỗ đang chặn</b>: quyền chia sẻ thấp hơn NTFS · mục <b>Từ chối (Deny)</b> của nhóm nào (kế thừa từ th' +
    'ư mục nào) · không có mục quyền nào · thư mục <b>chặn kế thừa</b>. Bảng dưới liệt kê từng mục quyền khớp với người đó (lớp, cho phép / từ chối, quy' +
    'ền, tài khoản / nhóm, kế thừa từ đâu) và danh sách nhóm của người đó.</li><li>Sửa nhanh: <b>Cấp quyền Đọc… / Cấp quyền Sửa…</b> (thêm đúng một mục quy' +
    'ền, ghi <code class="s">perm-fix-log.csv</code>) hoặc <b>Cấp tạm thời…</b> (PRO). Nên cấp cho <b>nhóm</b> phòng ban thay vì từng người.</li><li>Linux / NAS: tính theo uid + cá' +
    'c nhóm (lệnh <code class="s">id</code>) với ACL POSIX / quyền chủ – nhóm – người khác. Miễn phí.</li></ul>' + #10 +
    '<h3 id="tempaccess">Quyền tạm thời</h3>' + #10 +
    '<figure><img src="{IMG}tempaccess.png" alt="Quyền tạm thời" onerror="this.parentNode.remove()"><figcaption>Quyền tạm thời</figcaption></figure>' + #10 +
    '<p>Cấp quyền <b>có ngày hết hạn</b> (VD kiểm toán 7 ngày, người làm thay 2 tuần): thư mục, tài khoản, <b>Đọc / Sửa</b>, thời hạn (1 – 90 ngày), lý do → <b>Cấ' +
    'p quyền tạm thời</b>.</p>' + #10 +
    '<ul><li>Hết hạn thì tFolderAudit <b>tự thu hồi đúng mục quyền đã cấp</b> (không đụng quyền khác): lịch <i>Thu hồi quyền tạm thời</i> chạy mỗi giờ (tự tạo ' +
    'ở Cài đặt › Lịch &amp; tác vụ); mở thẻ cũng tự thu hồi mục quá hạn. Email nhắc trước 1 ngày (nếu đã cài email).</li><li>Danh sách: thư mục, tài khoản, quy' +
    'ền, từ – hết hạn, còn lại, trạng thái, người cấp, lý do; <b>Thu hồi ngay…</b>, <b>Gia hạn 7 ngày</b>, <i>Hiện cả mục đã thu hồi</i>. Mọi lần cấp / thu hồ' +
    'i ghi nhật ký. PRO.</li></ul>' + #10 +
    '<h3 id="denied">Bị từ chối khi quét</h3>' + #10 +
    '<p>Thư mục / file bị từ chối truy cập (<i>Access denied</i>) hoặc lỗi khi quét (đường dẫn hỏng, đang khoá) kèm lý do. Nhiều dòng <i>Access denied</i> → quét lại b' +
    'ằng <b>Chạy quyền quản trị</b>, hoặc dùng <b>Kiểm tra truy cập</b> để xem tài khoản đang bị chặn ở đâu.</p>' + #10 +
    '<h3 id="review">Rà soát quyền định kỳ</h3>' + #10 +
    '<figure><img src="{IMG}review.png" alt="Rà soát quyền định kỳ" onerror="this.parentNode.remove()"><figcaption>Rà soát quyền định kỳ</figcaption></figure>' + #10 +
    '<p>Rà soát quyền truy cập định kỳ (<i>Access review</i> – ISO/IEC 27001 A.5.18): người phụ trách từng nhóm dữ liệu xác nhận ai được giữ quyền, ai phải thu hồi ' +
    '– nên làm mỗi quý.</p>' + #10 +
    '<ol><li><b>Lập đợt rà soát</b>: đọc quyền thư mục của từng <b>nhóm dữ liệu</b> (chưa có nhóm → chọn thư mục dữ liệu chung, mỗi thư mục con là một nhóm) ' +
    '– mỗi tài khoản / nhóm một dòng: quyền cao nhất, cấp trực tiếp hay kế thừa, có Từ chối. Tài khoản <b>không xác định</b> hoặc <b>đã vô hiệu hoá</b> đượ' +
    'c gợi ý sẵn THU HỒI.</li><li><b>Gửi người phụ trách…</b> (PRO): mỗi nhóm gửi cho người nhận của nhóm (Cài đặt › Email &amp; cảnh báo › Người nhận theo nh' +
    'óm dữ liệu) kèm file CSV – người phụ trách điền cột <i>Quyết định</i> <b>GIỮ</b> hoặc <b>THU HỒI</b> rồi gửi lại.</li><li><b>Nhập file đã điền…</b> (chọn' +
    ' nhiều file một lần) – hoặc chuột phải các dòng › GIỮ / THU HỒI ngay trong app.</li><li><b>Thu hồi các mục THU HỒI…</b> (PRO): tự <b>sao lưu quyền</b> thư mục tr' +
    'ước, rồi gỡ quyền ghi trực tiếp của tài khoản đó. Quyền <b>kế thừa</b> không gỡ ở đây – ghi rõ để thu hồi ở thư mục cha (nơi cấp).</li><li><b>Biên b' +
    'ản…</b>: biên bản HTML (in / lưu PDF) – từng nhóm, quyết định, người quyết định, thời điểm, kết quả thực hiện, chỗ ký.</li></ol>' + #10 +
    '<p><b>Lịch rà soát…</b> (PRO): tự lập đợt mới và gửi người phụ trách mỗi 3 / 6 / 12 tháng. Dòng lệnh: <code class="s">--access-review</code>, <code class="s">--access-rev' +
    'iew-import</code>, <code class="s">--access-review-apply</code>, <code class="s">--access-review-minutes</code>.</p>' + #10 +
    '<h3 id="permfix">Sao lưu &amp; sửa quyền</h3>' + #10 +
    '<figure><img src="{IMG}permfix.png" alt="Sao lưu &amp; sửa quyền" onerror="this.parentNode.remove()"><figcaption>Sao lưu &amp; sửa quyền</figcaption></figure>' + #10 +
    '<p>Ba thẻ con – dùng khi quyền thư mục bị sửa nhầm, trước khi chuyển dữ liệu sang máy chủ mới, hoặc khi gặp &quot;Access denied&quot;.</p>' + #10 +
    '<ul><li><b>Sao lưu quyền</b>: lưu chủ sở hữu + danh sách quyền (ACL) của cả cây thư mục (tuỳ chọn cả file, kèm SACL – cần Quyền quản trị) thành 2 tệp: <code cl' +
    'ass="s">.tfaacl</code> (tFolderAudit đọc, so sánh, khôi phục) và <code class="s">.icacls</code> – khôi phục được bằng lệnh có sẵn của Windows trên máy không có tFolderAud' +
    'it: <code>icacls &quot;&lt;thư mục cha của gốc&gt;&quot; /restore &quot;&lt;tệp&gt;.icacls&quot;</code>. Linux: ACL POSIX qua <code class="s">getfacl</code> (khôi phục <code class="s">setf' +
    'acl --restore</code>). Danh sách <b>bản sao lưu gần đây</b> – bấm đúp để khôi phục. <b>Đặt lịch…</b> (PRO): lịch <i>Sao lưu quyền</i> hằng ngày, giữ nhiều bản.' +
    '</li><li><b>Khôi phục quyền</b>: chọn bản sao lưu, <b>So sánh với hiện tại</b> (mục nào đã khác: hiện tại ↔ trong bản sao lưu) rồi <b>Khôi phục quyền…</b> – ' +
    'chỉ ghi lại các mục khác, cha trước con. <i>Khôi phục vào</i> thư mục khác khi đã chuyển dữ liệu sang ổ / máy khác; tuỳ chọn khôi phục cả chủ sở hữu.</li>' +
    '<li><b>Sửa quyền</b> (Windows / NTFS): <b>Bật kế thừa</b> (thư mục đang chặn kế thừa) · <b>Đặt lại quyền mọi mục con theo thư mục cha</b> (như <code class="s">icacl' +
    's /reset /t</code> – PRO) · <b>Xoá tài khoản không xác định</b> (quyền cấp cho tài khoản đã bị xoá, hiện dạng <code class="s">S-1-5-21-…</code>) · <b>Nhận quyền sở' +
    ' hữu</b> (chủ sở hữu → Administrators + Toàn quyền cho Administrators, như <code class="s">takeown</code> + <code class="s">icacls /grant</code>). <b>Chạy thử</b> liệt kê mục s' +
    'ẽ thay đổi; <b>Sửa quyền…</b> luôn <b>tự sao lưu</b> quyền hiện tại trước (thư mục <code class="s">perm-backups</code> trong cấu hình) – <b>Hoàn tác lần sửa trư' +
    'ớc</b> = khôi phục bản đó. Mỗi thay đổi ghi <code class="s">perm-fix-log.csv</code>. Không cho sửa cả cây ở thư mục hệ thống (Windows, Program Files, ProgramData) và gố' +
    'c ổ.</li><li>Miễn phí: sao lưu, khôi phục, sửa riêng một thư mục. PRO: <b>Cả thư mục con</b>, đặt lại quyền, lịch sao lưu quyền, MCP <code class="s">perm_fix</code>.<' +
    '/li></ul>' + #10 +
    '<h2 id="sec">Bảo mật</h2>' + #10 +
    '<p>Hai thẻ con: <b>Dấu hiệu bất thường</b> (chỉ đọc) và <b>Bẫy mã độc tống tiền</b>.</p>' + #10 +
    '<figure><img src="{IMG}security.png" alt="Thẻ Bảo mật" onerror="this.parentNode.remove()"><figcaption>Thẻ Bảo mật</figcaption></figure>' + #10 +
    '<p><b>Dấu hiệu bất thường</b> – kiểm tra nhanh tự chạy từ kết quả quét (không đọc thêm đĩa); <b>Kiểm tra sâu</b> đọc thêm (chạy nền, có việc cần quyền ' +
    'quản trị). Chọn một nhóm / dòng để xem ý nghĩa &amp; khuyến nghị. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm.</p>' + #10 +
    '<ul><li>Dấu hiệu <b>mã độc tống tiền</b>: đuôi của họ mã độc đã biết, file &quot;hướng dẫn chuộc dữ liệu&quot;, nhiều tài liệu cùng bị thêm một đuôi l' +
    'ạ, nhiều file bị sửa trong cùng một giờ.</li><li><b>Mã hoá EFS</b> (cao nếu không có tác nhân khôi phục), <b>thư mục ngụy trang CLSID</b>, <b>luồng dữ liệu phụ (AD' +
    'S)</b>, <b>chủ sở hữu</b> là tài khoản đã xoá, file / thư mục <b>ẩn</b>, đường dẫn quá dài, tên lỗi, liên kết, file nén / thưa / trên mây.</li><li><b>Kiểm toán t' +
    'ruy cập (Auditing – SACL)</b> (kiểm tra sâu, cần quyền quản trị): mục kiểm toán của thư mục, đối chiếu chính sách <i>Audit File System</i> của máy.</li><li>Xuất HT' +
    'ML / CSV.</li></ul>' + #10 +
    '<h3 id="canary">Bẫy mã độc tống tiền</h3>' + #10 +
    '<figure><img src="{IMG}canary.png" alt="Bẫy mã độc tống tiền" onerror="this.parentNode.remove()"><figcaption>Bẫy mã độc tống tiền</figcaption></figure>' + #10 +
    '<p>Phát hiện mã độc tống tiền (<i>ransomware</i>) <b>ngay khi nó bắt đầu mã hoá</b>, trước khi lan hết dữ liệu: đặt <b>file mồi</b> (<i>canary / honeyfile</i>) vào c' +
    'ác thư mục chia sẻ quan trọng – 2 file mỗi thư mục, tên đứng <b>đầu</b> và <b>cuối</b> danh sách (mã độc thường mã hoá theo thứ tự tên). Người dùng thật k' +
    'hông cần mở; file mồi bị <b>sửa, xoá hoặc đổi tên</b> (thêm đuôi lạ) là báo động.</p>' + #10 +
    '<ul><li><b>Đặt file mồi</b> / <b>Gỡ</b> / <b>Đặt lại</b> (sau khi xử lý xong sự cố) / <b>Kiểm tra ngay</b>. Khi app đang mở: kiểm tra mỗi 15 giây, báo động thì hiện' +
    ' cửa sổ cảnh báo + nhật ký (kể cả khi đang ở thẻ khác) – miễn phí.</li><li><b>Gửi email khẩn</b> (PRO): tới người nhận chung + người nhận <i>cảnh báo khẩn' +
    '</i> (Cài đặt › Email &amp; cảnh báo).</li><li><b>Tự ngắt phiên SMB của người nghi ngờ</b> (PRO, Windows, cần quyền quản trị máy chủ): người đang mở file mồi / ' +
    'nhiều file để ghi nhất trên máy chủ bị ngắt mọi kết nối chia sẻ – chặn mã hoá lan tiếp. Nút <b>Ngắt phiên người nghi ngờ</b> làm tay.</li><li><b>Theo dõi liê' +
    'n tục (khi app đóng)…</b> (PRO): lịch chạy nền mỗi giờ, mỗi lần canh 59 phút (kiểm tra mỗi 30 giây).</li><li>Việc cần làm khi báo động: ngắt mạng máy nghi nhi' +
    'ễm, tạm dừng chia sẻ, kiểm tra <b>Shadow Copy</b> / bản sao lưu (Ổ đĩa › Tổng quan).</li><li>Dòng lệnh: <code class="s">--canary-place</code>, <code class="s">--canary-check</c' +
    'ode> (mã thoát 3 = bị tác động), <code class="s">--canary-watch &lt;phút&gt;</code>, <code class="s">--canary-list</code>, <code class="s">--canary-rearm</code>, <code class="s">--canary-remo' +
    've</code>. Trợ lý AI: công cụ <code class="s">ransomware_canaries</code>.</li></ul>' + #10 +
    '<h2 id="vol">Ổ đĩa</h2>' + #10 +
    '<p>Bốn thẻ con: <b>Tổng quan ổ đĩa</b> · <b>Tăng trưởng gần đây</b> · <b>Sức khoẻ ổ đĩa</b> · <b>Thùng rác</b>.</p>' + #10 +
    '<figure><img src="{IMG}volume.png" alt="Thẻ Ổ đĩa" onerror="this.parentNode.remove()"><figcaption>Thẻ Ổ đĩa</figcaption></figure>' + #10 +
    '<p><b>Tổng quan ổ đĩa</b> (Windows): thông tin ổ / máy chủ chứa thư mục đang chọn (thư mục <code class="s">\\máy\chia sẻ</code> thì hỏi máy chủ đó – cần quyền q' +
    'uản trị). Bấm <b>Kiểm tra</b>.</p>' + #10 +
    '<ul><li><b>BitLocker</b>: trạng thái, thuật toán, khoá bảo vệ – cảnh báo ổ dữ liệu không mã hoá, không có mật khẩu khôi phục.</li><li><b>Shadow Copy / VSS</b>: số b' +
    'ản, cũ nhất / mới nhất. <b>Hạn mức</b> NTFS và FSRM.</li><li>Trên: <b>Cần chú ý</b> (mức, mục, phát hiện, khuyến nghị – gồm cả chia sẻ); dưới: bảng ổ đĩa' +
    '.</li></ul>' + #10 +
    '<h2 id="shares">Thư mục chia sẻ</h2>' + #10 +
    '<figure><img src="{IMG}shares.png" alt="Thư mục chia sẻ" onerror="this.parentNode.remove()"><figcaption>Thư mục chia sẻ</figcaption></figure>' + #10 +
    '<p>Như <i>Computer Management › Shared Folders</i> của Windows, dùng chung lần <b>Kiểm tra</b> với Ổ đĩa › Tổng quan:</p>' + #10 +
    '<ul><li><b>Chia sẻ &amp; quyền hiệu lực</b>: các chia sẻ SMB; quyền qua mạng = chặt hơn giữa quyền chia sẻ và quyền NTFS ở gốc chia sẻ.</li><li><b>Phiên SMB</b>: máy' +
    ', người dùng, số file mở, thời gian kết nối / không hoạt động.</li><li><b>File đang mở</b> (chỉ liệt kê): file đang mở qua mạng theo thư mục, ai mở, chế độ, ' +
    'khoá.</li><li><b>Tiến trình khoá file</b>: ứng dụng / dịch vụ đang giữ file trên chính máy này.</li></ul>' + #10 +
    '<h3 id="growth">Tăng trưởng gần đây</h3>' + #10 +
    '<figure><img src="{IMG}growth.png" alt="Tăng trưởng gần đây" onerror="this.parentNode.remove()"><figcaption>Tăng trưởng gần đây</figcaption></figure>' + #10 +
    '<p>&quot;Ai vừa làm đầy ổ?&quot; – chọn ổ / thư mục / <code class="s">\\máy\chia sẻ</code> và khoảng thời gian (<b>1 giờ / 24 giờ / 7 ngày qua</b>) → <b>Xem</b>: file <' +
    'b>mới hoặc to lên</b> gom theo <b>chủ sở hữu</b> (thường là người tạo) và theo <b>thư mục</b>, cùng danh sách file lớn nhất – không cần quét lại cả ổ.</p>' + #10 +
    '<ul><li>Windows + ổ NTFS + Quyền quản trị: đọc <b>nhật ký thay đổi USN</b> – vài giây. Chia sẻ mạng, không quyền quản trị, Linux / NAS: duyệt thư mục theo ngày s' +
    'ửa (chậm hơn). Nhật ký USN chỉ giữ thay đổi gần đây (theo dung lượng nhật ký).</li><li>Chuột phải thư mục trong cây › <i>Tăng trưởng gần đây…</i>. Bấm đ' +
    'úp file = hiện trong Explorer.</li><li>PRO: <b>Cảnh báo theo lịch…</b> (mỗi ngày, email khi một người thêm quá N GB), <b>Xuất HTML…</b>. Xem thì miễn phí.</li></ul>' + #10 +
    '<h3 id="disk">Sức khoẻ ổ đĩa</h3>' + #10 +
    '<figure><img src="{IMG}disk.png" alt="Sức khoẻ ổ đĩa" onerror="this.parentNode.remove()"><figcaption>Sức khoẻ ổ đĩa</figcaption></figure>' + #10 +
    '<p>Thẻ con <b>Sức khoẻ ổ đĩa</b> đọc S.M.A.R.T. của mọi ổ vật lý trên máy (HDD, SSD SATA, NVMe, ổ USB nếu hộp hỗ trợ) – <b>chỉ đọc</b>, không chạy self-test' +
    ', không ghi gì lên ổ. Windows cần <b>Quyền quản trị</b>; Linux / NAS cần <code class="s">smartctl</code> (gói smartmontools) và quyền root.</p>' + #10 +
    '<ul><li>Bảng trên: <b>Sức khoẻ</b> (Tốt · Cần chú ý · Nguy hiểm), ổ logic (C: D:), model, loại, dung lượng, <b>tuổi thọ còn lại</b>, nhiệt độ, thời gian đã ch' +
    'ạy, <b>dữ liệu đã ghi / mức ghi bảo hành (TBW)</b>, <b>kết luận bằng lời</b> (VD &quot;Ổ chưa có lỗi nhưng đã dùng nhiều – nên lên kế hoạch thay trong 6–12 t' +
    'háng tới&quot;).</li><li>Bên dưới: các phát hiện của ổ đang chọn (sector thay thế / chờ thay, lỗi không sửa được, NVMe báo nghiêm trọng, quá nóng, mất điện đ' +
    'ột ngột, lỗi cáp SATA…) và <b>bảng thuộc tính</b> S.M.A.R.T. (ID, Hiện tại, Tệ nhất, Ngưỡng, Raw, giá trị đã giải mã, ý nghĩa).</li><li><b>Mức ghi bảo hành…<' +
    '/b>: TBW lấy theo bảng thông số hãng của tFolderAudit (tham khảo); model chưa có hoặc muốn sửa thì nhập tay.</li><li>PRO: <b>xu hướng</b> (ghi trung bình bao nhiêu TB / th' +
    'áng, tuổi thọ giảm bao nhiêu % / năm), <b>dự báo</b> ngày chạm mức ghi bảo hành / hết tuổi thọ, <b>lỗi mới phát sinh</b> so với lần đọc trước, <b>Xuất báo c' +
    'áo</b> HTML / CSV, <b>Theo dõi theo lịch…</b> (lịch &quot;Sức khoẻ ổ cứng&quot; đọc mỗi ngày, gửi email khi ổ cần chú ý / nguy hiểm / lỗi mới / gần mức bảo h' +
    'ành). Mỗi lần đọc đều được ghi lại (kể cả bản miễn phí) nên khi kích hoạt PRO đã có sẵn lịch sử.</li><li>Ổ sau bộ điều khiển RAID cứng, ổ ảo (máy' +
    ' ảo) hoặc hộp USB không hỗ trợ thì không đọc được – dùng công cụ của hãng.</li></ul>' + #10 +
    '<h3 id="recycle">Thùng rác</h3>' + #10 +
    '<figure><img src="{IMG}recycle.png" alt="Thùng rác" onerror="this.parentNode.remove()"><figcaption>Thùng rác</figcaption></figure>' + #10 +
    '<p>Thẻ con <b>Thùng rác</b> cho biết Thùng rác từng ổ đang chứa bao nhiêu (dung lượng, số mục, mục cũ nhất) – Windows (<code class="s">$Recycle.Bin</code>), Linux (Trash)' +
    ', Thùng rác của thư mục chia sẻ NAS (<code class="s">#recycle</code>, <code class="s">@Recycle</code>, <code class="s">.recycle</code>). Thanh thông tin ổ ở đầu cửa sổ cũng hiệ' +
    'n <i>&quot;Thùng rác 12,4 GB&quot;</i>; trong cây thư mục, <code class="s">$Recycle.Bin</code> / <code class="s">#recycle</code> hiện là &quot;Thùng rác (…)&quot;.</p>' + #10 +
    '<ul><li>Danh sách mục: tên, chỗ cũ, ngày xoá, dung lượng – lọc <i>Đã nằm trong Thùng rác hơn 7 / 14 / 30 / 60 / 90 ngày</i> (PRO).</li><li><b>Khôi phục</b>: trả mục về' +
    ' chỗ cũ (trùng tên thì thêm &quot;(khôi phục N)&quot;). <b>Xoá vĩnh viễn…</b> mục đang chọn.</li><li><b>Làm trống Thùng rác…</b>: hỏi xác nhận (ổ nào, của ai, bao' +
    ' nhiêu mục / GB, <i>không khôi phục được</i>); chọn một dòng ở bảng trên để chỉ làm trống Thùng rác đó; chọn lọc tuổi để chỉ xoá mục cũ. Mỗi lần là' +
    'm trống / khôi phục ghi <code class="s">recycle-log.csv</code> (thư mục cấu hình).</li><li>PRO: <b>Mọi người dùng</b> (Thùng rác của mọi tài khoản trên máy – cần Quyề' +
    'n quản trị; mặc định không liệt kê tên mục của người khác vì riêng tư, chỉ số mục &amp; dung lượng; làm trống của người khác phải xác nhận thêm), <b>m' +
    'áy chủ / NAS</b> (ô đường dẫn – <code class="s">\\fs01\Data</code> đọc Thùng rác cục bộ của máy chủ qua <code class="s">\\fs01\D$</code>; xoá qua mạng SMB <b>không</b> v' +
    'ào Thùng rác), lọc tuổi, <b>Đặt lịch…</b> (lịch <i>Làm trống Thùng rác</i>: mục cũ hơn N ngày, mỗi tuần), cảnh báo khi Thùng rác một ổ quá lớn.</li><li><b>D' +
    'ọn rác khác…</b> mở <b>tCleanKit</b> (app dọn rác của tinsoftware – file tạm, cache trình duyệt, Windows Update, Zalo, cache AI &amp; lập trình; xem trước, cách ly, hoàn t' +
    'ác). Trong cây thư mục, chuột phải thư mục rác / cache (Temp, Cache, <code class="s">node_modules</code>, <code class="s">.ollama</code>, Zalo…) › <b>Dọn bằng tCleanKit…</b> m' +
    'ở đúng thẻ của tCleanKit. Chưa có tCleanKit thì tFolderAudit đề nghị tải &amp; cài tự động.</li></ul>' + #10 +
    '<h2 id="tools">Công cụ</h2>' + #10 +
    '<p>Sáu công cụ – các công cụ <b>thay đổi dữ liệu / quyền</b> luôn có <b>Chạy thử</b> để xem kế hoạch trước, hỏi lại kèm tóm tắt trước khi làm, mọi thao' +
    ' tác ghi nhật ký và <b>Hoàn tác</b> được.</p>' + #10 +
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
    ') mở <b>Cài đặt › Lịch &amp; tác vụ</b> với tác vụ đã chọn.</li></ul>' + #10 +
    '<h3 id="org">Sắp xếp theo quy tắc</h3>' + #10 +
    '<figure><img src="{IMG}organize.png" alt="Sắp xếp file theo quy tắc" onerror="this.parentNode.remove()"><figcaption>Sắp xếp file theo quy tắc</figcaption></figure>' + #10 +
    '<p>Bộ quy tắc <b>NẾU – VÀ / HOẶC – THÌ</b> cho một hay nhiều thư mục (VD Downloads).</p>' + #10 +
    '<ul><li>Điều kiện: tên, đuôi, loại, dung lượng, ngày sửa / tạo, đường dẫn, thuộc tính. Hành động: dời / chép vào thư mục, đổi tên, cách ly, Thùng rác, gi' +
    'ữ nguyên. Đích dùng mẫu <code class="s">{year} {month} {category}…</code>. Mỗi file theo quy tắc khớp đầu tiên.</li><li>Mẫu dựng sẵn: xếp theo loại, ảnh &amp; video the' +
    'o năm/tháng, file cũ → Lưu trữ, file tạm cũ → Thùng rác.</li><li>Chạy tay (miễn phí), <b>Lịch…</b> (mở Cài đặt › Lịch &amp; tác vụ) hoặc <b>Theo dõi thư mục<' +
    '/b> (PRO – chạy nền ở khay hệ thống).</li></ul>' + #10 +
    '<h3 id="cmp">So sánh thư mục</h3>' + #10 +
    '<figure><img src="{IMG}cmp.png" alt="So sánh thư mục" onerror="this.parentNode.remove()"><figcaption>So sánh thư mục</figcaption></figure>' + #10 +
    '<p>So <b>A ↔ B</b> (chỉ đọc) theo tên + dung lượng + ngày sửa; theo nội dung từng byte hoặc theo quyền NTFS (PRO); hoặc kiểm tra theo <b>danh mục SHA-256</b> đã xuất tr' +
    'ước đó (khớp / đã sửa / thiếu / mới).</p>' + #10 +
    '<ul><li>Lọc theo trạng thái, sắp xếp theo cột, xuất HTML / CSV.</li><li><b>Kết luận</b> ngay dưới dòng thông tin: <b>ĐÃ ĐỦ</b> (nền xanh – mọi file của A đều có ' +
    'ở B; ghi rõ khớp nội dung từng byte hay mới khớp tên + dung lượng + ngày sửa) hoặc <b>CHƯA ĐỦ</b> (nền vàng – còn bao nhiêu file chỉ có ở A, khác nhau, lỗi đ' +
    'ọc). File chỉ có ở B không ảnh hưởng kết luận. Báo cáo HTML ghi kèm kết luận – dùng làm <i>biên bản đối chiếu</i> trước khi xoá bản gốc.</li><li>Khi so nộ' +
    'i dung, file <b>cùng nội dung chỉ khác ngày sửa</b> (bản chép không giữ ngày sửa) được tính là Giống nhau.</li><li><b>Tìm ở bất kỳ đâu trong B</b> (PRO): file chỉ ' +
    'có ở A / khác nhau được tìm bản trùng từng byte ở mọi thư mục của B – dùng khi ở B đã sắp xếp lại (VD <code class="s">Ảnh\2024</code> → <code class="s">Lưu tr' +
    'ữ\Ảnh</code>). Trạng thái <b>Có ở B (chỗ khác)</b>, cột <i>Khác biệt</i> ghi đường dẫn ở B. Luôn so nội dung.</li><li><b>Chép phần thiếu…</b> mở <i>Sao chép &amp' +
    '; di chuyển</i> với đúng các mục chỉ có ở A.</li><li><b>Xoá ở A các file đã có ở B…</b> (PRO) – giải phóng A sau khi đã lưu sang B: chỉ xử lý file <b>đã xác mi' +
    'nh trùng từng byte</b> với bản ở B (cần <i>So nội dung</i> hoặc <i>Tìm ở bất kỳ đâu trong B</i>). Chọn <b>Dời vào thư mục cách ly</b> (hoàn tác được) · <b>Thùn' +
    'g rác</b> (chỉ ổ trên máy) · <b>Xoá vĩnh viễn</b>; hộp cảnh báo nghiêm trọng phải tích xác nhận (xoá vĩnh viễn: gõ số file). Ngay trước khi xử lý đọc lại v' +
    'à so từng byte cả hai bên – file vừa sửa, đang khoá, bản ở B không còn, file hệ thống được bỏ qua; <b>B không bao giờ bị đụng tới</b>. Kết luận CHƯA ĐỦ ' +
    'thì hỏi lại (chỉ xử lý phần đã xác minh, phần còn lại giữ nguyên). Từ chối khi A và B lồng nhau. Xong thì dọn thư mục rỗng trên đường dẫn đã xử lý; nh' +
    'ật ký ở <code class="s">cmp-log\</code>. <b>Hoàn tác một lần cách ly…</b> ở cùng nút.</li></ul>' + #10 +
    '<h3 id="migrate">Chuyển máy chủ file</h3>' + #10 +
    '<figure><img src="{IMG}migrate.png" alt="Chuyển máy chủ file" onerror="this.parentNode.remove()"><figcaption>Chuyển máy chủ file</figcaption></figure>' + #10 +
    '<p>Chuyển dữ liệu sang máy chủ / NAS mới theo <b>7 bước</b> – chọn bước rồi bấm <b>Chạy bước đã chọn</b> (hoặc bấm đúp); trạng thái được lưu, làm tiế' +
    'p hôm sau được:</p>' + #10 +
    '<ol><li><b>Kiểm tra trước</b> (chỉ đọc, miễn phí): số file, dung lượng, chỗ trống ở đích, đường dẫn quá 255 ký tự, tên không hợp lệ, liên kết (junction), t' +
    'hư mục không đọc được, chia sẻ đang trỏ vào nguồn, file đang mở qua mạng.</li><li><b>Sao lưu quyền</b> (bản <code class="s">.tfaacl</code> – khôi phục / so sánh quy' +
    'ền ở đích).</li><li><b>Chép</b>: Windows <code>robocopy /E /COPY:DATSO /DCOPY:DAT /MT:16</code> (quyền quản trị: thêm <code class="s">/COPY:DATSOU /B</code>; giữ quyền, chủ sở h' +
    'ữu, thời gian); Linux <code class="s">rsync -aAXH</code>. Nhật ký riêng.</li><li><b>Chép bù</b>: chạy lại ngay trước khi chuyển (ngoài giờ làm việc) – chỉ chép phần tha' +
    'y đổi.</li><li><b>Xác minh</b>: số file, dung lượng, file thiếu / khác cỡ / thừa ở đích; quyền ở đích so với bản sao lưu.</li><li><b>Chuyển chia sẻ</b>: lệnh Power' +
    'Shell <code class="s">New-SmbShare</code> tạo lại các chia sẻ ở đích (đã sao chép) + lưu ý tắt chia sẻ cũ, cập nhật DFS / ánh xạ ổ.</li><li><b>Biên bản</b>: HTML in đ' +
    'ược (các bước, kết quả, khác biệt, chỗ ký xác nhận).</li></ol>' + #10 +
    '<p>Bước 2 – 7 là PRO.</p>' + #10 +
    '<h3 id="usbfix">Khôi phục file ẩn (USB)</h3>' + #10 +
    '<figure><img src="{IMG}usbfix.png" alt="Khôi phục file ẩn (USB)" onerror="this.parentNode.remove()"><figcaption>Khôi phục file ẩn (USB)</figcaption></figure>' + #10 +
    '<p>USB / thẻ nhớ bị <b>&quot;virus shortcut&quot;</b>: thư mục, file biến mất, chỉ còn các shortcut cùng tên (bấm vào là chạy virus).</p>' + #10 +
    '<ul><li>Chọn ổ USB (tự liệt kê ổ rời) hoặc thư mục bất kỳ → <b>Kiểm tra</b> (chỉ đọc): thư mục / file bị bật thuộc tính <i>Ẩn + Hệ thống</i> (bỏ qua th' +
    'ư mục hệ thống thật), <b>shortcut giả</b> (trùng tên thư mục bị ẩn, hoặc chạy <code class="s">cmd</code>, <code class="s">wscript</code>, <code class="s">rundll32</code>, <code' +
    ' class="s">powershell</code>, <code class="s">.vbs</code>, <code class="s">.js</code>…), <code class="s">autorun.inf</code>, script ở gốc ổ. Mục nên cách ly được tích sẵn.</li><li><' +
    'b>Khôi phục file bị ẩn</b>: bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc (như <code class="s">attrib -h -s -r /s /d</code>). <b>Cách ly mục đã chọn…</b>: chuyển shortcut gi' +
    'ả / <code class="s">autorun.inf</code> / script vào thư mục cách ly (<code class="s">usb-fix</code> trong cấu hình, đổi đuôi <code class="s">.quarantine</code> – không chạy đượ' +
    'c), <b>không xoá thẳng</b>. <b>Hoàn tác lần trước</b> trả lại như cũ.</li><li>tFolderAudit <b>không phải phần mềm diệt virus</b> – sau khi khôi phục, bấm <b>Mở Windo' +
    'ws Security</b> để quét USB. Miễn phí.</li></ul>' + #10 +
    '<h2 id="export">Xuất báo cáo</h2>' + #10 +
    '<figure><img src="{IMG}export.png" alt="Xuất báo cáo" onerror="this.parentNode.remove()"><figcaption>Xuất báo cáo</figcaption></figure>' + #10 +
    '<p>Nút <b>Xuất báo cáo</b> (Ctrl+E) – báo cáo đầy đủ theo <b>hồ sơ báo cáo</b> đang chọn: HTML, PDF (nhúng phông, không cần máy in ảo), CSV.</p>' + #10 +
    '<ul><li><b>Xem trước</b> bên phải, đổi hồ sơ / tuỳ chọn là cập nhật ngay; <i>Mở trên trình duyệt</i> = bản HTML.</li><li><b>Tách theo nhóm dữ liệu</b>: mỗi nhóm (' +
    'hoặc mỗi khối) một báo cáo riêng + báo cáo tổng hợp, hoặc một file nhiều phần.</li><li>Ô <b>Kèm phân quyền</b>, <b>Kèm dung lượng theo chủ sở hữu</b>, <b>Kèm d' +
    'anh mục SHA-256</b> (PRO) – các phần chậm, chỉ đọc khi xuất.</li><li>Mũi tên ▸ cạnh nút: xuất thẻ đang xem như đang hiển thị, sơ đồ cây thư mục, <b>Lịch qu' +
    'ét &amp; gửi báo cáo qua email…</b> (PRO – mở Cài đặt › Lịch &amp; tác vụ, lịch mới điền sẵn thư mục đang xem).</li><li><b>Tài liệu bàn giao máy chủ file…</' +
    'b> (mũi tên ▸): một trang HTML in được cho người tiếp nhận – ổ đĩa (dung lượng, BitLocker, Shadow Copy, hạn mức), chia sẻ &amp; quyền chia sẻ, hạn mức FSRM, cá' +
    'c thư mục chính (dung lượng, chủ sở hữu, quyền ghi trực tiếp, chặn kế thừa, cột <i>Người phụ trách</i> để điền), lịch &amp; tác vụ của tFolderAudit, quy' +
    'ền tạm thời đang hiệu lực, chi phí ước tính và phần ghi chú bàn giao.</li></ul>' + #10 +
    '<h2 id="profiles">Hồ sơ báo cáo</h2>' + #10 +
    '<figure><img src="{IMG}profiles.png" alt="Hồ sơ báo cáo" onerror="this.parentNode.remove()"><figcaption>Hồ sơ báo cáo</figcaption></figure>' + #10 +
    '<p>Bộ thiết lập báo cáo có tên: <i>Chi tiết cho IT</i>, <i>Tóm tắt cho lãnh đạo</i>, <i>Dọn dẹp &amp; lưu trữ</i>, <i>Theo phòng ban</i> + tự tạo.</p>' + #10 +
    '<ul><li>Chọn phần báo cáo, số cấp cây, top N, ngưỡng file cũ, ngưỡng cảnh báo ổ đầy, <b>phạm vi</b> (toàn bộ / chỉ nhóm dữ liệu), nhóm dữ liệu.</li><li><b>S' +
    'ố hiệu, ngày…</b>: tiêu đề, kỳ báo cáo, số hiệu, kính gửi, mức độ mật, đơn vị, người lập, logo; mẫu <code class="s">{month}</code>, <code class="s">{year}</code' +
    '>…</li><li><b>Trình bày…</b>: phông, cỡ chữ, khổ giấy, lề, màu chủ đạo – có xem trước. <b>Báo cáo sạch</b> (PRO): bỏ thương hiệu tFolderAudit.</li></ul>' + #10 +
    '<h2 id="settings">Cài đặt</h2>' + #10 +
    '<figure><img src="{IMG}settings.png" alt="Cài đặt" onerror="this.parentNode.remove()"><figcaption>Cài đặt</figcaption></figure>' + #10 +
    '<p>Thẻ <b>Cài đặt</b> cuối dãy thẻ (nút bánh răng · Ctrl+,). Cột trái chia nhóm, mỗi trang tự cuộn; đổi là áp dụng ngay:</p>' + #10 +
    '<ul><li><b>Hiển thị</b>: cây &amp; danh sách, bản đồ dung lượng, % thư mục cha, đơn vị / số thập phân.</li><li><b>Quét</b>: thư mục luôn bỏ qua, <b>lịch sử quét</' +
    'b> (giữ bao nhiêu lần gần nhất cho mỗi thư mục), bộ nguồn quét, kết nối từ xa, tính năng thử nghiệm (nguồn quét từ xa – SFTP trên Windows dùng <code class="s">c' +
    'url\curl.exe</code> đi kèm gói portable).</li><li><b>Email &amp; cảnh báo</b> · <b>Lịch &amp; tác vụ</b> · <b>Người nhận báo cáo</b> (PRO) – xem bên dưới.</li><li><b>Menu chu' +
    'ột phải</b>: menu tFolderAudit gọn / mở rộng, menu Windows, và menu <b>t F o l d e r A u d i t ▸</b> trong Explorer (chuột phải thư mục, ổ đĩa, nền thư mục đang mở ho' +
    'ặc file – Windows 11: <i>Hiện thêm tuỳ chọn</i>). Bật / tắt từng lệnh: - Thứ tự (vạch ngăn giữa các nhóm): <b>Quét dung lượng</b> · <b>Tìm file trùng lặp</b> · ' +
    '<b>Tăng trưởng gần đây</b> ─ <b>Ai đang mở thư mục này</b> ─ <b>Kiểm tra truy cập…</b> · <b>Ma trận quyền</b> · <b>Sao lưu &amp; sửa quyền…</b> ─ <b>Sao chép ' +
    'đường dẫn</b> · <b>Sao chép đường dẫn mạng (UNC)</b> · <b>Mở dòng lệnh tại đây ▸</b> ─ <b>Thuộc tính &amp; ngày giờ…</b> · <b>Sao chép / di chuyển tới…</b' +
    '> · <b>Xoá thư mục rỗng…</b> ─ <b>Đặt file mồi chống mã độc tống tiền…</b> (xem trước – ai đang mở – phân quyền – đường dẫn &amp; dòng lệnh – lệ' +
    'nh thay đổi dữ liệu – thiết lập ít dùng ở cuối). - File chỉ có: <b>Kiểm tra truy cập…</b> ─ <b>Sao chép đường dẫn</b> · <b>Sao chép đường dẫn mạng (UNC)<' +
    '/b> · <b>Mã băm SHA-256…</b> (dán mã nhà cung cấp để so: KHỚP / KHÔNG KHỚP) ─ <b>Thuộc tính &amp; ngày giờ…</b>. - <b>Sao chép đường dẫn mạng (UNC)</b>: ổ ánh x' +
    'ạ Z: → <code class="s">\\máy chủ\chia sẻ\…</code>; thư mục trong chia sẻ của máy này → <code class="s">\\tên máy\chia sẻ\…</code>. <b>Thuộc tính &amp; ngày giờ…</b>' +
    ': Chỉ đọc / Ẩn / Hệ thống / Lưu trữ, ngày tạo / sửa / truy cập; tuỳ chọn áp cho cả thư mục con – chỉ đổi đúng mục bạn sửa. <b>Xoá thư mục rỗng…</b' +
    '>: liệt kê &amp; hỏi lại; giữ thư mục có desktop.ini / Thumbs.db. - <b>Mở dòng lệnh tại đây ▸</b>: Command Prompt · PowerShell (PowerShell 7 nếu có) · Windows Terminal –' +
    ' thường hoặc <b>quyền quản trị</b> (biểu tượng khiên, hỏi UAC); thư mục mạng <code class="s">\\máy chủ\chia sẻ</code> vẫn mở được (Command Prompt tự gán ổ t' +
    'ạm bằng <code class="s">pushd</code>). - <b>Một cửa sổ</b>: lệnh mở thẻ (quét, trùng lặp, quyền, ai đang mở…) chuyển sang cửa sổ tFolderAudit đang mở – thư mục' +
    ' nằm trong cây đã quét thì nhảy tới nhánh đó, không quét lại; chọn nhiều thư mục rồi Quét = quét chung (Quét nhiều nguồn – PRO); đang quét thì hỏi <i>Dừng &a' +
    'mp; quét thư mục mới / Mở cửa sổ mới / Huỷ</i>. <b>Giữ Shift</b> khi bấm = cửa sổ mới; Cài đặt có tuỳ chọn <i>Luôn mở cửa sổ mới</i>. Lệnh nhanh (sao ché' +
    'p đường dẫn, SHA-256, thuộc tính, xoá thư mục rỗng, dòng lệnh) luôn chạy riêng. - Máy đã bật mục cũ &quot;Quét bằng tFolderAudit&quot; (bản ≤ 1.0.22): mở app m' +
    'ột lần là tự chuyển sang menu mới. Dòng lệnh / triển khai hàng loạt: <code>tFolderAudit-cli.exe --explorer-menu on [--off 11hash,14empty]</code> · <code class="s">--explorer-menu o' +
    'ff</code>.</li><li><b>Trợ lý AI (MCP)</b> (PRO): kết nối Claude Desktop, Claude Code, VS Code, Cursor để hỏi bằng lời (&quot;thư mục nào chiếm nhiều nhất?&quot;, &quot;dọn ' +
    'được bao nhiêu?&quot;, &quot;ai ghi được thư mục Kế toán?&quot;) – trợ lý AI tự gọi <code class="s">tFolderAudit-cli --mcp</code> (mặc định chỉ đọc), nhật ký <code' +
    ' class="s">mcp-log.csv</code>. Nút <b>Thêm vào mọi trợ lý AI có trên máy</b> (và <i>Thêm / sửa</i> · <i>Gỡ</i> từng dòng: Claude Desktop, Claude Code, Cursor, Windsurf, Antigravit' +
    'y, Gemini CLI, VS Code, Cline, Codex, LM Studio) tự ghi đúng tệp cấu hình. Trang này cũng có <b>từng bước cho Claude Desktop</b> (Settings › Developer › Edit Config; tệp đã c' +
    'ó nội dung thì chỉ thêm <code class="s">&quot;mcpServers&quot;</code> vào <b>bên trong</b> cặp <code class="s">{ }</code> ngoài cùng, có dấu phẩy – không dán khối <code class="' +
    's">{ }</code> thứ hai), đoạn cấu hình đúng đường dẫn máy bạn (nút Sao chép), lệnh Claude Code và <b>câu hỏi mẫu</b>. Chi tiết, lỗi thường gặp: Hướng dẫn dòn' +
    'g lệnh, mục <i>Trợ lý AI</i>.</li><li><b>Ứng dụng liên kết</b>: tNetKit, tVideoAuto có trên máy chưa (phiên bản, đường dẫn) – nút <b>Mở</b>, <b>Cài / cài lại…</b>' +
    ' (tải bản mới nhất từ trang phát hành chính thức, kiểm tra SHA-256, cài <b>thẳng vào thư mục bạn chọn</b> – không lồng thêm thư mục con; gợi ý cạnh các app t' +
    'insoftware đã có, VD <code class="s">E:\SOFTWARE\tFolderAudit</code> → <code class="s">E:\SOFTWARE\tNetKit</code>, không có thì <code class="s">%LOCALAPPDATA%\tinsoftware\&lt;app&gt;</code>; t' +
    'hư mục đã có tệp khác thì hỏi cài vào thư mục con – không cần quyền quản trị), <b>Chọn đường dẫn…</b> (app để ở chỗ khác), <b>Di chuyển…</b> (khi app ' +
    'đã có: chuyển cả thư mục cài sang chỗ mới, giữ cấu hình, sửa lối tắt; app đó tự sửa menu Explorer, lịch chạy khi mở lần đầu ở chỗ mới), <b>Giới thi' +
    'ệu</b>. Thẻ Ổ đĩa › <i>Tìm thư mục chia sẻ trong mạng bằng tNetKit…</i> mở tNetKit để chọn chia sẻ rồi gửi về tFolderAudit quét. - <b>Trình duyệt – extension' +
    ' tKit tinsoftware</b> (cuối trang): <b>KẾT NỐI TRÌNH DUYỆT</b> đăng ký tFolderAudit cho Chrome, Edge, Chromium, Brave, Cốc Cốc, Firefox có trên máy (chỉ của tài khoản đang d' +
    'ùng, không cần quyền quản trị) · <b>Gỡ kết nối</b>; dòng trạng thái cho biết trình duyệt nào đã kết nối. Cài extension <i>tKit tinsoftware</i> rồi bấm <i>Làm m' +
    'ới</i> trong extension: bôi đen / chuột phải lên đường dẫn thư mục (<code class="s">D:\Data\Kế toán</code>, <code class="s">\\fs01\Data</code>) hoặc link <code class="s">file://' +
    '/…</code> › <b>Mở trong tFolderAudit</b> (quét rồi mở thẳng trang – mặc định Cây thư mục); popup có nút <b>Dọn thư mục Tải về</b> (mở <i>File lớn nhất</i> củ' +
    'a thư mục Tải về, kèm nút <i>Theo tuổi file</i> · <i>Trùng lặp</i>). Extension chỉ mở app với thư mục bạn chọn – không đọc tệp, không mở cổng mạng, không đ' +
    'ọc lịch sử duyệt web; mọi thao tác xoá / dọn làm trong cửa sổ tFolderAudit. Sau <b>Di chuyển…</b> thư mục cài, đăng ký tự trỏ sang chỗ mới.</li><li><b>Bản quy' +
    'ền &amp; cập nhật</b>: trạng thái Pro, Kích hoạt Pro, Mua bản quyền, tự cập nhật, kiểm tra bản mới. Tự cập nhật chạy trên Windows và Linux: bản <code class="s">' +
    '.tar.gz</code> tự thay file ở nền; bản <code class="s">.deb</code> hỏi mật khẩu quản trị rồi cài bằng apt. <b>Thư mục cài</b> của tFolderAudit + <b>Mở thư mục</b> · ' +
    '<b>Di chuyển…</b>: chép cả thư mục cài (cấu hình, giấy phép, dữ liệu portable) sang chỗ mới, mở lại app ở đó rồi xoá chỗ cũ; tự sửa lối tắt Desktop / Sta' +
    'rt menu, menu chuột phải Explorer, lịch chạy (Task Scheduler), trợ lý AI (MCP), khởi động cùng Windows. Lịch chạy bằng tài khoản có mật khẩu: mở Lịch &amp; tác vụ' +
    ' › Sửa › Lưu lại. Bản cài trong Program Files (cấu hình ở <code class="s">%APPDATA%</code>) – cấu hình không di chuyển.</li></ul>' + #10 +
    '<h3 id="cost">Chi phí lưu trữ</h3>' + #10 +
    '<p>Nhập <b>đơn giá mỗi TB mỗi tháng</b> (₫, USD…) và <b>số bản lưu</b> (1 bản chính + số bản sao lưu) → tFolderAudit quy dung lượng ra <b>tiền mỗi năm (ước tí' +
    'nh)</b>: ở thanh tổng, cột <i>Chi phí/năm</i> của Nhóm dữ liệu, Trùng lặp (<i>tốn ≈ …</i>), Tăng trưởng gần đây và Tài liệu bàn giao máy chủ file – dùng đ' +
    'ể báo cáo lãnh đạo. Để trống = không hiện tiền. Dòng lệnh: <code>--cost-set &lt;đơn giá&gt; [--copies N] [--currency ₫]</code>.</p>' + #10 +
    '<h3 id="mail">Email &amp; cảnh báo</h3>' + #10 +
    '<figure><img src="{IMG}mail.png" alt="Email &amp; cảnh báo" onerror="this.parentNode.remove()"><figcaption>Email &amp; cảnh báo</figcaption></figure>' + #10 +
    '<ul><li>Máy chủ gửi thư: chọn mẫu (Gmail, Microsoft 365, …) hoặc <b>Microsoft 365 – gửi qua Microsoft Graph</b> (thử nghiệm): không cần mật khẩu SMTP, bấm Lưu → mở ' +
    'trang đăng nhập Microsoft, nhập mã hiện trên màn hình (cần Client ID ứng dụng của tổ chức).</li><li><b>Gmail / Google Workspace</b>: ô mật khẩu là <b>Mật khẩu ứng d' +
    'ụng</b> 16 ký tự (myaccount.google.com › Bảo mật › bật Xác minh 2 bước › Mật khẩu ứng dụng), không phải mật khẩu Google; Yahoo / Zoho tương tự; Microsoft 365 c' +
    'ần bật <i>Authenticated SMTP</i> hoặc gửi qua Graph. Chú thích dưới ô mật khẩu đổi theo dịch vụ đang chọn.</li><li>Ngưỡng: ổ sắp đầy (% hoặc dự báo đầy), ' +
    'tăng đột biến, nhóm dữ liệu / thư mục vượt hạn mức, dấu hiệu mã độc tống tiền.</li><li><b>Chống làm phiền</b>: cùng một cảnh báo chỉ báo khi <b>mới</b>' +
    ', <b>nặng hơn</b> hoặc tới hạn <b>nhắc lại</b> (N ngày); cảnh báo đã hết ghi &quot;đã hết&quot; trong thư sau. Cảnh báo <b>KHẨN</b> gửi thêm danh sách riêng. Báo k' +
    'hi lịch chạy lỗi / một lịch không chạy đúng hẹn.</li></ul>' + #10 +
    '<h3 id="jobs">Lịch &amp; tác vụ</h3>' + #10 +
    '<figure><img src="{IMG}jobs.png" alt="Lịch &amp; tác vụ" onerror="this.parentNode.remove()"><figcaption>Lịch &amp; tác vụ</figcaption></figure>' + #10 +
    '<p>Mọi lịch của app ở một nơi: <b>Quét dung lượng</b>, <b>Kiểm tra quyền</b>, <b>Dung lượng + phân quyền</b>, <b>Kiểm tra SHA-256</b>, <b>Sao chép &amp; di chuyển</b>, <b' +
    '>Sắp xếp theo quy tắc</b>.</p>' + #10 +
    '<ul><li><b>Lịch mới ▾</b> → chọn loại; hộp thoại: nguồn / tác vụ, hồ sơ, <b>lặp lại</b> (mỗi vài giờ · hằng ngày · các thứ trong tuần · ngày N hoặc ngày' +
    ' cuối tháng), thư mục lưu (mỗi lần chạy một thư mục con theo ngày giờ, <b>giữ N lần</b> gần nhất), email (không / luôn / chỉ khi có cảnh báo mới), đính kèm ha' +
    'y chỉ ghi đường dẫn, người nhận riêng, <b>gửi riêng báo cáo từng nhóm dữ liệu</b>, <b>tài khoản chạy</b> (Windows: chạy cả khi không đăng nhập – mật khẩu ' +
    'chỉ đưa cho Windows).</li><li>Danh sách: lần chạy gần nhất, kết quả, lần kế tiếp (<b>trễ lịch!</b> khi quá hẹn), email. <b>Chạy ngay</b> (ở nền), <b>Tạm dừng</b' +
    '> / <b>Bật lại</b>, <b>Sửa</b>, <b>Xoá</b>, <b>Thư mục báo cáo</b>. Dưới: <b>nhật ký chạy</b> – nhấp đúp mở thư mục của lần chạy.</li><li>Windows: chạy bằng Ta' +
    'sk Scheduler (thư mục <i>tFolderAudit</i>) – không cần mở app; máy tắt đúng giờ thì <b>chạy bù</b> khi bật lại; không chạy chồng (các lịch chờ nhau). Linux / NAS: d' +
    'òng crontab hiện khi lưu, hoặc dùng bản máy chủ (<code class="s">--serve</code>).</li><li>Dòng lệnh: <code class="s">--list-jobs</code>, <code class="s">--job &lt;mã | tên&gt;</code> ' +
    '(Task Scheduler / cron gọi đúng lệnh này).</li></ul>' + #10 +
    '<h3 id="unitmail">Người nhận theo nhóm dữ liệu</h3>' + #10 +
    '<figure><img src="{IMG}unitmail.png" alt="Người nhận theo nhóm dữ liệu" onerror="this.parentNode.remove()"><figcaption>Người nhận theo nhóm dữ liệu</figcaption></figure>' + #10 +
    '<p>Thẻ thứ hai trong <b>Email &amp; cảnh báo</b>. Mỗi <b>nhóm dữ liệu</b> (phòng ban…) một danh sách người nhận. Lịch quét bật <i>Gửi riêng báo cáo từng nhóm dữ' +
    ' liệu</i> thì mỗi trưởng phòng chỉ nhận báo cáo của phòng mình (kèm cảnh báo vượt hạn mức của nhóm); IT vẫn nhận bản tổng hợp. <b>Gửi thư thử tới dòn' +
    'g đang chọn</b> để kiểm tra địa chỉ.</p>' + #10 +
    '<h2 id="pro">Kích hoạt Pro</h2>' + #10 +
    '<figure><img src="{IMG}pro.png" alt="Kích hoạt Pro" onerror="this.parentNode.remove()"><figcaption>Kích hoạt Pro</figcaption></figure>' + #10 +
    '<p>Tính năng <b>PRO</b> dùng thử 30 ngày; hết hạn thì cần mã – phần miễn phí vẫn dùng bình thường. Mở <b>ⓘ › Kích hoạt Pro</b>.</p>' + #10 +
    '<ul><li><b>Mã ngắn</b> <code class="s">TFA-XXXX-XXXX-XXXX-XXXX</code>: dán vào ô rồi bấm <b>Kích hoạt</b> (cần Internet – máy chủ tinsoftware đếm số máy).</li><li>Máy không' +
    ' ra Internet: <b>Chép mã máy</b>, rồi dùng điện thoại / máy khác mở <b>tbox.tinsoftware.net/activate/tfolderaudit</b>, nhập mã ngắn + mã máy → nhận <b>mã dài</b> <code clas' +
    's="s">TFA1-…</code> (hoặc file <b>.lic</b>) chỉ dùng cho đúng máy đó (tính 1 chỗ như kích hoạt online). Dán vào ô hoặc <b>Mở file .lic…</b>. <b>Gỡ mã khỏi máy này</b' +
    '> để trả lại chỗ trước khi chuyển sang máy khác.</li><li>Gói vĩnh viễn (dùng mãi, được cập nhật tới hạn cập nhật) hoặc theo năm.</li><li><b>Mã tKit Trọn b' +
    'ộ</b> <code class="s">TKS-XXXX-XXXX-XXXX-XXXX</code> (mã dài <code class="s">TKS1-…</code>): một mã mở Pro <b>mọi app tKit</b> (tFolderAudit, tNetKit, tCleanKit, tVideoAuto… cả app ra' +
    ' sau), bán theo năm, đếm <b>theo máy</b> – một máy dùng nhiều app vẫn tính 1 chỗ. Kích hoạt ở một app thì các app tKit khác trên máy tự nhận (<i>Đã có tKit Pro tr' +
    'ên máy này</i>). Máy không có Internet: lấy mã dài bằng <b>mã máy &quot;với mã TKS&quot;</b> hiện trong hộp Kích hoạt Pro. Cài đặt › Bản quyền &amp; cập nhật ghi ' +
    '<b>Áp dụng cho: …</b>.</li></ul>' + #10 +
    '<h2 id="keys">Phím tắt</h2>' + #10 +
    '<table><tr><th>Phím</th><th>Tác dụng</th></tr><tr><td>F1</td><td>Hướng dẫn sử dụng – mục của thẻ đang xem</td></tr><tr><td>F5 / Shift+F5</td><td>Quét lại cả thư mục gốc' +
    ' / chỉ quét lại nhánh đang chọn</td></tr><tr><td>Esc</td><td>Dừng quét</td></tr><tr><td>Enter</td><td>Mở</td></tr><tr><td>Del / Shift+Del</td><td>Xoá vào Thùng rác / xoá vĩnh viễ' +
    'n</td></tr><tr><td>Ctrl+C</td><td>Sao chép đường dẫn</td></tr><tr><td>Ctrl+F · F3</td><td>Tìm trong cây · kết quả kế</td></tr><tr><td>Ctrl+Shift+F</td><td>Tìm nhanh theo tên trên c' +
    'ả ổ</td></tr><tr><td>Alt+← / Alt+→ / Alt+↑</td><td>Lùi / tiến / thư mục cha</td></tr><tr><td>Ctrl+E</td><td>Xuất báo cáo đầy đủ</td></tr><tr><td>Ctrl+Shift+E</td><td>Xuất t' +
    'hẻ đang xem như đang hiển thị</td></tr><tr><td>Ctrl+,</td><td>Cài đặt</td></tr><tr><td>Menu / Shift+F10</td><td>Menu chuột phải</td></tr></table>' + #10 +
    '<h2 id="data">Dữ liệu &amp; quyền riêng tư</h2>' + #10 +
    '<ul><li>Bản portable lưu cài đặt, hồ sơ, lịch sử quét, nhật ký <b>cạnh file exe</b> (mang theo USB được); thư mục exe không ghi được thì lưu ở <code class="s">%APPD' +
    'ATA%\tinsoftware\tFolderAudit</code>. Đường dẫn xem ở <b>ⓘ</b>.</li><li>Quét hoàn toàn trên máy – không gửi tên file, đường dẫn hay báo cáo lên mạng. Chỉ kiểm tra b' +
    'ản mới và kích hoạt Pro online mới liên lạc máy chủ (chi tiết ở <b>ⓘ › Quyền riêng tư</b>).</li></ul></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;

const
  USER_GUIDE_DOC_VI: string =
    'H1	Hướng dẫn sử dụng tFolderAudit' + #10 +
    'P	Hướng dẫn từng thẻ của giao diện. Trong app: bấm **F1** để mở đúng mục của thẻ đang xem, hoặc **ⓘ › Hướng dẫn sử dụng**. Cửa sổ hướng dẫn: mục ' +
    'lục bên trái (nhấp để nhảy tới mục), ô tìm (Ctrl+F, Enter / F3 kết quả kế), chọn ngôn ngữ hướng dẫn, nút **Sao chép** ở mỗi khối lệnh, **Mở trong trình du' +
    'yệt** để in. Dòng lệnh (Task Scheduler, Server Core, NAS) có tài liệu riêng: **ⓘ › Hướng dẫn dòng lệnh**.' + #10 +
    'P	Các thẻ **kiểm tra** (Cây thư mục → Thư mục chia sẻ) **chỉ đọc**: không đổi tên, không xoá, không sửa quyền / Active Directory, không đóng file, không ngắt phi' +
    'ên. Chỉ thẻ **Công cụ** thay đổi dữ liệu – luôn có chạy thử, hỏi lại, nhật ký và hoàn tác khi làm được.' + #10 +
    'H2	start	Bắt đầu: quét một ổ đĩa / thư mục' + #10 +
    'IMG	tree	Màn hình chính sau khi quét' + #10 +
    'OL	1.	Chọn nguồn ở ô **Ổ đĩa / thư mục**: gõ đường dẫn (`D:\Data`, `\\maychu\share`), bấm **Nguồn quét ▾** để chọn ổ đĩa / chia sẻ, hoặc **Chọn thư mục…' +
    '** – nhanh nhất: **kéo thả** thư mục / ổ đĩa từ Explorer vào cửa sổ là quét ngay (thả file = quét thư mục chứa file; thả nhiều thư mục = quét chung nhiều ngu' +
    'ồn – PRO).' + #10 +
    'OL	2.	Bấm **QUÉT** (F5). Thanh trạng thái hiện tiến độ; **Dừng** (Esc) để ngừng – phần đã quét vẫn xem được.' + #10 +
    'OL	3.	Xong, các thẻ phía dưới dùng chung kết quả quét. F5 = quét lại cả thư mục gốc; Shift+F5 = chỉ quét lại nhánh đang chọn trong cây (nhanh hơn khi vừa dọn mộ' +
    't thư mục).' + #10 +
    'LI	**Chạy quyền quản trị**: nút trên thanh đầu mở lại app bằng UAC – đọc được cả thư mục bị chặn quyền (bật `SeBackupPrivilege`).' + #10 +
    'LI	**Quét nhiều nguồn** (PRO): **Nguồn quét ▾ › Bộ nguồn quét…** gom nhiều ổ / chia sẻ thành một bộ có tên; quét chung thành một cây, mỗi nguồn một nhánh c' +
    'ấp 1. Ô đường dẫn cũng nhận `nguồn 1|nguồn 2`.' + #10 +
    'LI	**Từ tNetKit**: máy trạm / thư mục chia sẻ tNetKit tìm thấy có nút **Mở bằng tFolderAudit** (quét chia sẻ đó, mở thẳng thẻ Phân quyền hoặc File lớn nhất) và ' +
    '**Xuất chia sẻ cho tFolderAudit…** (lưu thành bộ nguồn rồi quét chung một cây).' + #10 +
    'LI	**Nguồn từ xa** (thử nghiệm, bật ở Cài đặt): **Nguồn quét ▾ › FTP / SFTP · OneDrive / SharePoint…**.' + #10 +
    'LI	**Bấm logo / tên tFolderAudit** (góc trái) = mở Giới thiệu.' + #10 +
    'LI	**Nút phiên bản** (luôn có, đầu dãy nút bên phải – cạnh nút Quyền quản trị): **xanh** = đang dùng bản mới nhất · **cam** = có bản mới (*Có bản 1.0.25*), đ' +
    'ang tải, hoặc đã tải xong chờ khởi động lại · **đỏ** = bản đang dùng **đã cũ** (bản mới hơn đã ra từ 30 ngày, hoặc cách từ 2 bản) · tối = chưa kiểm t' +
    'ra. Bấm vào tuỳ tình huống: xem Giới thiệu, mở bảng cập nhật (có gì mới + Cập nhật ngay), khởi động lại để dùng bản mới, hoặc kiểm tra ngay.' + #10 +
    'LI	Thanh đầu còn có: ngôn ngữ, cỡ chữ **Aa** (đổi ngôn ngữ / cỡ chữ **áp dụng ngay**, không cần mở lại app – kết quả quét, thẻ đang xem, việc đang chạy n' +
    'hư quét, sao chép, theo dõi thư mục vẫn giữ nguyên; đang mở hộp thoại thì tự áp dụng khi hộp đóng), **Hướng dẫn** (F1 – mở đúng mục của thẻ đang xem), **' +
    'ⓘ** Giới thiệu & kích hoạt Pro, **Cài đặt** (Ctrl+, – ngoài cùng bên phải, mở thẻ **Cài đặt** cuối dãy thẻ).' + #10 +
    'LI	Mỗi lần quét lưu một bản tóm tắt nhỏ trên máy để so sánh lần sau (xu hướng, tăng / giảm).' + #10 +
    'H2	tree	Cây thư mục' + #10 +
    'P	Cây dung lượng: mỗi dòng một thư mục (tuỳ chọn hiện cả file), thanh % so với thư mục cha, số file / thư mục, ngày sửa.' + #10 +
    'LI	Bấm tiêu đề cột để sắp xếp; chuột phải tiêu đề cột để chọn cột hiện / ẩn.' + #10 +
    'LI	Nút mở rộng theo cấp (1, 2, 3 cấp / *Mở rộng hết*), lùi / tiến / lên thư mục cha (Alt+← / Alt+→ / Alt+↑), thanh đường dẫn, **Ctrl+F** tìm trong cây (F3 / Shift+F' +
    '3 kết quả kế / trước).' + #10 +
    'LI	**Lọc** (menu Hiển thị): ẩn thư mục rỗng, chỉ hiện một loại file (ảnh, video…), lọc theo mẫu tên.' + #10 +
    'LI	**Bản đồ dung lượng** bên phải (treemap): ô càng to càng nặng; nhấp ô để chọn thư mục trong cây.' + #10 +
    'LI	**Chuột phải** một thư mục: Mở, Hiện trong Explorer, Sao chép đường dẫn, Quét thư mục này, Quét lại nhánh, Xuất báo cáo thư mục này, Xuất sơ đồ cây thư ' +
    'mục, Đặt làm nhóm dữ liệu, Loại khỏi kết quả, CMD / PowerShell tại đây, Xoá… – kèm menu chuột phải của Windows (Shift + chuột phải: thêm lệnh mở rộng).' + #10 +
    'LI	**Del** = vào Thùng rác, **Shift+Del** = xoá vĩnh viễn (có hỏi lại). Kết quả tự cập nhật, không cần quét lại.' + #10 +
    'LI	**Xuất bảng như đang hiển thị** (Ctrl+Shift+E): PDF / HTML / CSV đúng các cột, thứ tự, sắp xếp, bộ lọc và các nhánh đang mở.' + #10 +
    'H2	units	Nhóm dữ liệu' + #10 +
    'IMG	units	Thẻ Nhóm dữ liệu' + #10 +
    'P	Nhóm dữ liệu = các thư mục là "khoá" của báo cáo (phòng ban, dự án…), ở cấp nào cũng được.' + #10 +
    'LI	Đặt nhanh: chuột phải thư mục trong cây › **Đặt làm nhóm dữ liệu** / **Đặt các thư mục con làm nhóm dữ liệu**.' + #10 +
    'LI	**Sửa nhóm dữ liệu…**: lưới *Thư mục → Tên hiển thị → Nhóm* (VD `Ke toan` → *Phòng Kế toán* → *Khối Văn phòng*); chọn nhiều thư mục một lần bằng **' +
    'Chọn thư mục…**. Các nhóm dữ liệu cùng nhóm được gom thêm một bảng trên báo cáo.' + #10 +
    'LI	**Trừ nhóm con khỏi nhóm cha** (mặc định bật): khi chọn cả `Ke toan` và `Ke toan\Hoa don`, mỗi byte chỉ tính cho một nhóm, tổng = 100%. Bỏ chọn để nhóm cha tính' +
    ' cả thư mục như Properties của Windows.' + #10 +
    'LI	Cột **So với lần trước** cho biết tăng / giảm từ lần quét trước.' + #10 +
    'LI	Cuối thẻ: **Xu hướng dung lượng** – biểu đồ tổng và các nhóm lớn nhất (tối đa 180 ngày), tốc độ tăng / tháng, ngày ổ dự kiến đầy.' + #10 +
    'LI	Nhóm dữ liệu lưu trong **hồ sơ báo cáo** đang chọn (ô *Hồ sơ* trên thẻ).' + #10 +
    'H2	class	Phân loại file' + #10 +
    'P	Ba thẻ con: **Theo loại file**, **Theo tuổi file** (có bản đồ dung lượng, xuất như đang hiển thị) và **Theo chủ sở hữu**.' + #10 +
    'H3	types	Theo loại file' + #10 +
    'IMG	types	Theo loại file' + #10 +
    'P	Dung lượng & số file theo nhóm loại (tài liệu, ảnh, video, âm thanh, nén & sao lưu, mã nguồn…) và theo từng đuôi file. Mở một nhóm để xem các đuôi bên trong; ch' +
    'uột phải để lọc cây theo loại đó.' + #10 +
    'H3	ages	Theo tuổi file' + #10 +
    'P	Dung lượng theo ngày sửa cuối (dưới 30 ngày, 1–6 tháng, 6–12 tháng, 1–2 năm, 2–5 năm, trên 5 năm) – để lên kế hoạch lưu trữ hoặc dọn dữ liệu cũ. Ngư' +
    'ỡng "file cũ" đặt trong hồ sơ báo cáo.' + #10 +
    'H3	owners	Theo chủ sở hữu' + #10 +
    'P	Ai đang chiếm bao nhiêu dung lượng: bấm **Đọc chủ sở hữu** – đọc chủ sở hữu (Owner) từng file của lần quét (chạy nền, chậm với thư mục lớn / ổ mạ' +
    'ng). Bảng: chủ sở hữu, dung lượng, %, số file, chi phí / năm (nếu bật Chi phí lưu trữ). Dòng **tài khoản không xác định (SID mồ côi)** tô cam – **Sửa tài kho' +
    'ản không xác định…** mở Phân quyền › Sao lưu & sửa quyền. Xuất CSV.' + #10 +
    'H2	findgrp	Tìm file' + #10 +
    'H3	quick	Tìm nhanh' + #10 +
    'IMG	quick	Tìm nhanh' + #10 +
    'P	Tìm theo **tên** trên cả ổ, gõ tới đâu ra tới đó – **không cần quét** (kiểu "Everything"). Mở bằng **Ctrl+Shift+F**.' + #10 +
    'LI	Windows + ổ **NTFS** + chạy bằng **Quyền quản trị**: đọc thẳng bảng MFT qua nhật ký thay đổi USN – vài giây cho cả triệu file, sau đó tự cập nhật theo nhậ' +
    't ký (file mới tạo / đổi tên / xoá hiện ngay). Ổ khác (FAT, exFAT, mạng), không có quyền quản trị, Linux / NAS: duyệt thư mục một lần rồi giữ chỉ mục trong b' +
    'ộ nhớ (bấm **Lập lại chỉ mục** để đọc lại).' + #10 +
    'LI	Chọn phạm vi: **Mọi ổ cứng** hoặc một ổ. Chỉ đọc tên – dung lượng, ngày sửa chỉ lấy cho kết quả hiện ra. File có nhiều tên (liên kết cứng – hard l' +
    'ink, VD file hệ thống trong `System32` cũng nằm ở `WinSxS`) chỉ hiện một đường dẫn khi đọc qua MFT.' + #10 +
    'LI	Cú pháp (nút **?**): `hop dong` (đủ các từ, không phân biệt hoa thường, gõ không dấu cũng được) · `"bao cao thang"` (cả cụm) · `*.bak`, `~$*` (mẫu tên) · `ext:pdf' +
    ',docx` · `path:KeToan` · `folder:` / `file:` · `size:>1gb`, `size:<10kb` · `modified:>2026-01-01` · `!tam` (loại trừ).' + #10 +
    'LI	Chuột phải kết quả: **Mở**, **Mở thư mục chứa**, **Sao chép đường dẫn**, **Quét dung lượng thư mục này**.' + #10 +
    'LI	Khác **Theo điều kiện** bên cạnh: thẻ đó lọc trong *kết quả quét* (có dung lượng thư mục, thuộc tính, tuổi file…); Tìm nhanh tìm tên trên cả ổ, không cầ' +
    'n quét trước.' + #10 +
    'H3	find	Theo điều kiện' + #10 +
    'IMG	findq	Tìm file theo điều kiện' + #10 +
    'P	Tìm trong kết quả quét (không đọc lại đĩa): tên / trừ tên (mẫu `* ?`), đuôi, thư mục chứa, dung lượng, ngày sửa, thuộc tính (ẩn, hệ thống, chỉ đọc, ch' +
    'ỉ lưu trên mây…) – mọi điều kiện cùng đúng.' + #10 +
    'LI	10 bộ có sẵn (Outlook .pst, video lớn, file cũ hơn 1 năm…); **Lưu** bộ điều kiện riêng để dùng lại.' + #10 +
    'LI	Gõ thẳng cú pháp ngắn, VD `ext=pst,ost; size>=1GB; age>=365` (giống dòng lệnh `--find`).' + #10 +
    'LI	Chuột phải kết quả: mở, hiện trong Explorer, sao chép đường dẫn, xoá… Xuất PDF / HTML / CSV.' + #10 +
    'H3	ftype	Theo định dạng' + #10 +
    'P	Liệt kê file theo **nhóm**: Video, Ảnh, Nhạc & âm thanh, Văn bản, Bảng tính, Trình chiếu, PDF, Sách điện tử, Nén, Đĩa ảo & ISO, Bản sao lưu, Email, Cơ sở dữ li' +
    'ệu, Chương trình & cài đặt, Script & lối tắt, Mã nguồn, Font, Thiết kế & CAD.' + #10 +
    'LI	**Cơ bản (miễn phí)**: theo đuôi file, lấy ngay từ kết quả quét – không đọc file. Lọc cỡ tối thiểu, lọc theo tên / thư mục, sắp theo cột, xuất CSV.' + #10 +
    'LI	**Nhận diện loại thật (PRO)**: đọc 64 KB đầu mỗi file, nhận diện theo chữ ký nội dung (như lệnh `file` / libmagic) – tìm được cả file đã **đổi đuôi** ho' +
    'ặc **không có đuôi**. Trạng thái từng file: - **Đuôi sai** – VD `phim.dat` thật ra là video MP4, `baocao.xlsx` thật ra là Word. - **Không có đuôi** – nhận diện được ' +
    'loại nhưng tên không có đuôi. - **Giả dạng – nguy hiểm** – chương trình / script mang đuôi ảnh, tài liệu (`hoadon.jpg` là exe), tên hai đuôi (`hoadon.pdf.exe`), tên c' +
    'ó ký tự đảo chiều. Không mở – kiểm tra bằng phần mềm diệt virus. - **Nội dung không khớp đuôi** – đuôi `.docx`, `.jpg`, `.pdf`… nhưng nội dung không phải lo' +
    'ại đó: file hỏng; nội dung toàn dữ liệu ngẫu nhiên thì có thể đã **bị mã hoá (mã độc tống tiền)**.' + #10 +
    'LI	Ô **Hiện** lọc theo trạng thái (mặc định *Có vấn đề* khi chọn *Tất cả nhóm*). Cột **Thông tin**: ảnh – cỡ, ngày chụp, máy ảnh (EXIF); video – cỡ khung h' +
    'ình, thời lượng (MP4 / MOV / AVI).' + #10 +
    'LI	**Sửa đuôi…** đổi đuôi các file *Đuôi sai* / *Không có đuôi* về đúng loại (`phim.dat` → `phim.mp4`) – chỉ đổi tên, ghi nhật ký `type-log\`, chuột phải › *' +
    'Hoàn tác lần sửa đuôi gần nhất*. Không bao giờ đổi thành đuôi chương trình; file giả dạng không sửa, không mở được từ đây.' + #10 +
    'LI	Có bộ nhớ đệm (`typecache.tsv`) – lần sau chỉ đọc file mới / đã đổi; bỏ qua file chỉ có trên mây (không kích hoạt tải về).' + #10 +
    'H3	files	File lớn nhất' + #10 +
    'P	1.000 file lớn nhất trong kết quả quét, sắp theo dung lượng; dùng chung menu chuột phải với *Theo điều kiện*.' + #10 +
    'H3	dup	Trùng lặp' + #10 +
    'IMG	dup	Tìm file trùng lặp' + #10 +
    'P	Tìm file **trùng nội dung** (giống từng byte, không xét tên hay ngày). Bấm **Tìm trùng**.' + #10 +
    'LI	Cách tìm đọc đĩa ít nhất: cùng kích thước → băm phần đầu / giữa / cuối → băm toàn bộ (xxHash64). Có bộ nhớ đệm – lần sau chỉ băm file đã đổi.' + #10 +
    'LI	Không tính nhầm: hard link, file chỉ có trên mây (OneDrive chưa tải về), file hệ thống được bỏ qua.' + #10 +
    'LI	Mặc định bỏ file < 500 KB, lọc được theo loại. **Dung lượng lãng phí** = (số bản − 1) × kích thước, xem theo nhóm dữ liệu.' + #10 +
    'LI	**Bản giữ lại** theo quy tắc (cũ nhất, mới nhất, đường dẫn ngắn nhất, thư mục ưu tiên); chuột phải › *Giữ lại bản này* để chọn tay.' + #10 +
    'LI	Mặc định **chỉ báo cáo**. **Xử lý…** chỉ áp cho bản thừa đã tích chọn, theo bậc: dời vào thư mục cách ly (hoàn tác được) · Thùng rác · thay bằng hard ' +
    'link · xoá vĩnh viễn. Mỗi bậc có cảnh báo, phải tích xác nhận; bậc nặng phải gõ số file. Ngay trước khi xử lý, file được băm lại – file đã đổi / đang k' +
    'hoá bị bỏ qua. Nhật ký ở `dup-log\`.' + #10 +
    'P	**Kiểu tìm** (PRO – không đọc nội dung, chỉ dùng tên, cỡ, ngày từ lần quét nên rất nhanh):' + #10 +
    'LI	**Trùng tên** – cùng tên file ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt); ghi rõ *cùng cỡ* (nhiều khả năng trùng) hay *khác cỡ*.' + #10 +
    'LI	**Tên gần giống** – bỏ dấu, ký tự ngăn cách và đuôi kiểu bản sao (`Copy`, `(1)`, `final`, `_v2`…) rồi so độ giống tên trong cùng đuôi file; chọn mức **Giốn' +
    'g ≥** (mặc định 85%).' + #10 +
    'LI	**Chuỗi bản sao lưu / phiên bản** – cùng gốc tên, khác mốc thời gian (`ketoan_2026-12-01.bak`, `site_20261201_2300.zip`, `01-12-2026`…) hoặc số phiên bản (`_v2`, `(3)`, ' +
    '`.001`, `.bak`). Mốc lấy từ tên, không có thì ngày sửa. **Chính sách giữ**: N bản mới nhất · bản trong N ngày (tối thiểu M) · GFS (bản mới nhất mỗi ngày / tu' +
    'ần / tháng / năm) – gõ được chính sách riêng, đổi lúc nào cũng được không cần tìm lại; bản **ngoài chính sách** là bản có thể dọn. **Sức khoẻ sao lưu** ' +
    'cảnh báo bản mới nhất quá cũ, thiếu lần sao lưu, bản nhỏ bất thường. Mặc định mỗi thư mục một chuỗi – bật *Gộp chuỗi ở nhiều thư mục* để gộp.' + #10 +
    'LI	**Sắp xếp** nhóm: lãng phí nhiều nhất · tên · cỡ file · mới nhất · nhiều bản nhất · đường dẫn. Chuột phải › **Không phải trùng** để ẩn nhóm (lần' +
    ' sau không hiện – `dup-ignore.txt`).' + #10 +
    'LI	Nhóm theo tên không chắc trùng nội dung → chỉ cho **Cách ly** / **Thùng rác**; ngay trước khi xử lý kiểm lại cỡ & ngày sửa.' + #10 +
    'LI	Chạy định kỳ: **Cài đặt › Lịch & tác vụ › Lịch mới › Kiểm tra chuỗi sao lưu** (báo cáo + email cảnh báo *Sức khoẻ sao lưu*).' + #10 +
    'H2	perm	Phân quyền' + #10 +
    'IMG	perm	Ma trận phân quyền' + #10 +
    'P	Ma trận **tài khoản × thư mục** theo quyền NTFS (chỉ đọc). Chọn độ sâu rồi bấm **Lập ma trận**.' + #10 +
    'LI	Mã quyền theo chuẩn icacls: **F** Toàn quyền · **M** Sửa · **RX** Đọc & thực thi · **R** Đọc · **W** Ghi; **`*`** = có quyền đặc biệt / Deny một phần (bấm ô đ' +
    'ể xem chi tiết); **✕** = bị từ chối. Ô tô màu theo level nơi quyền được đặt.' + #10 +
    'LI	**Tra Active Directory**: mở nhóm thành thành viên (kể cả nhóm lồng nhau), lấy họ tên / phòng ban. Bỏ chọn để chỉ dùng nhóm cục bộ.' + #10 +
    'LI	Thao tác trên ma trận: tiêu đề có **▸N** = còn N thư mục con → nhấp đúp để xem sâu thêm; chuột phải tiêu đề để thu gọn nhánh, đưa thư mục ra ngoài ph' +
    'ạm vi; nhấp đúp ô họ tên / phòng ban để sửa rồi **Lưu họ tên** (file CSV ánh xạ).' + #10 +
    'LI	**Sắp xếp & ẩn**: đổi thứ tự tài khoản / thư mục (Alt+mũi tên), tạm ẩn, ẩn / hiện cột *Họ tên*, *Phòng ban*, *Ghi chú*.' + #10 +
    'LI	**Ngoài phạm vi (N)**: thư mục / tài khoản không đưa vào kiểm tra (VD tài khoản sao lưu) – báo cáo luôn ghi rõ phạm vi.' + #10 +
    'LI	Chế độ xem **Ngoại lệ & rủi ro**: nhóm chung có quyền ghi, cấp quyền trực tiếp cho người dùng, Toàn quyền cho tài khoản thường, không xác định, tài khoản' +
    ' bị vô hiệu hoá, Deny, tắt kế thừa… kèm khuyến nghị.' + #10 +
    'LI	Chế độ xem **Thay đổi**: so với lần kiểm tra trước (quyền mới cấp, bị thu hồi, tài khoản mới / không còn).' + #10 +
    'LI	**Hồ sơ** phân quyền (ô *Hồ sơ*, nút ⋯) ghi nhớ độ sâu, nhánh riêng, họ tên, phạm vi, màu và cách hiển thị.' + #10 +
    'LI	**Xuất…**: Excel (.xlsx) có màu, HTML, CSV – *như đang hiển thị* hoặc *đầy đủ*, chọn cột / tài khoản / thư mục, có xem trước. **Thông tin báo cáo…** để ' +
    'đặt tiêu đề, số hiệu, kính gửi, mức độ mật; **Báo cáo sạch** (PRO) bỏ thương hiệu tFolderAudit.' + #10 +
    'LI	Đã quét dung lượng cùng thư mục gốc thì tiêu đề thư mục ghi thêm dung lượng cả nhánh.' + #10 +
    'P	Thẻ **Phân quyền** có 4 thẻ con: **Ma trận quyền** (ở trên) · **Kiểm tra truy cập** · **Quyền tạm thời** · **Sao lưu & sửa quyền**.' + #10 +
    'H3	access	Kiểm tra truy cập' + #10 +
    'IMG	access	Kiểm tra truy cập' + #10 +
    'P	"Vì sao người này không vào được thư mục?" – nhập hoặc **chọn tài khoản** (nút ▾: vừa dùng, đang có quyền ở thư mục, nhóm có sẵn, tài khoản của máy;' +
    ' gõ từ 2 chữ để tìm trong Active Directory) – người hoặc nhóm: `CONGTY\lan.nguyen`, `lan.nguyen`, tên nhóm – và **thư mục**, bấm **Vì sao bị từ chối?**. Chuột phả' +
    'i thư mục trong cây › *Kiểm tra truy cập…* cũng mở thẻ này.' + #10 +
    'LI	tFolderAudit tính **quyền hiệu lực** như tab *Effective Access* của Windows: mọi nhóm của người đó (kể cả nhóm AD lồng nhau, Everyone, Authenticated Users), quyền **chi' +
    'a sẻ** (khi vào qua `\\máy\chia sẻ` – hoặc chia sẻ cục bộ chứa thư mục) và quyền **NTFS**, lấy phần chung.' + #10 +
    'LI	Kết luận: *Toàn quyền / Sửa / Chỉ đọc / Không vào được* + **chỗ đang chặn**: quyền chia sẻ thấp hơn NTFS · mục **Từ chối (Deny)** của nhóm nào (kế thừ' +
    'a từ thư mục nào) · không có mục quyền nào · thư mục **chặn kế thừa**. Bảng dưới liệt kê từng mục quyền khớp với người đó (lớp, cho phép / từ chối' +
    ', quyền, tài khoản / nhóm, kế thừa từ đâu) và danh sách nhóm của người đó.' + #10 +
    'LI	Sửa nhanh: **Cấp quyền Đọc… / Cấp quyền Sửa…** (thêm đúng một mục quyền, ghi `perm-fix-log.csv`) hoặc **Cấp tạm thời…** (PRO). Nên cấp cho **nhóm** phòng ' +
    'ban thay vì từng người.' + #10 +
    'LI	Linux / NAS: tính theo uid + các nhóm (lệnh `id`) với ACL POSIX / quyền chủ – nhóm – người khác. Miễn phí.' + #10 +
    'H3	tempaccess	Quyền tạm thời' + #10 +
    'IMG	tempaccess	Quyền tạm thời' + #10 +
    'P	Cấp quyền **có ngày hết hạn** (VD kiểm toán 7 ngày, người làm thay 2 tuần): thư mục, tài khoản, **Đọc / Sửa**, thời hạn (1 – 90 ngày), lý do → **Cấp quyề' +
    'n tạm thời**.' + #10 +
    'LI	Hết hạn thì tFolderAudit **tự thu hồi đúng mục quyền đã cấp** (không đụng quyền khác): lịch *Thu hồi quyền tạm thời* chạy mỗi giờ (tự tạo ở Cài đ' +
    'ặt › Lịch & tác vụ); mở thẻ cũng tự thu hồi mục quá hạn. Email nhắc trước 1 ngày (nếu đã cài email).' + #10 +
    'LI	Danh sách: thư mục, tài khoản, quyền, từ – hết hạn, còn lại, trạng thái, người cấp, lý do; **Thu hồi ngay…**, **Gia hạn 7 ngày**, *Hiện cả mục đã thu h' +
    'ồi*. Mọi lần cấp / thu hồi ghi nhật ký. PRO.' + #10 +
    'H3	denied	Bị từ chối khi quét' + #10 +
    'P	Thư mục / file bị từ chối truy cập (*Access denied*) hoặc lỗi khi quét (đường dẫn hỏng, đang khoá) kèm lý do. Nhiều dòng *Access denied* → quét lại bằng **Chạ' +
    'y quyền quản trị**, hoặc dùng **Kiểm tra truy cập** để xem tài khoản đang bị chặn ở đâu.' + #10 +
    'H3	review	Rà soát quyền định kỳ' + #10 +
    'IMG	review	Rà soát quyền định kỳ' + #10 +
    'P	Rà soát quyền truy cập định kỳ (*Access review* – ISO/IEC 27001 A.5.18): người phụ trách từng nhóm dữ liệu xác nhận ai được giữ quyền, ai phải thu hồi – n' +
    'ên làm mỗi quý.' + #10 +
    'OL	1.	**Lập đợt rà soát**: đọc quyền thư mục của từng **nhóm dữ liệu** (chưa có nhóm → chọn thư mục dữ liệu chung, mỗi thư mục con là một nhóm) – mỗi' +
    ' tài khoản / nhóm một dòng: quyền cao nhất, cấp trực tiếp hay kế thừa, có Từ chối. Tài khoản **không xác định** hoặc **đã vô hiệu hoá** được gợi ý sẵ' +
    'n THU HỒI.' + #10 +
    'OL	2.	**Gửi người phụ trách…** (PRO): mỗi nhóm gửi cho người nhận của nhóm (Cài đặt › Email & cảnh báo › Người nhận theo nhóm dữ liệu) kèm file CSV – ng' +
    'ười phụ trách điền cột *Quyết định* **GIỮ** hoặc **THU HỒI** rồi gửi lại.' + #10 +
    'OL	3.	**Nhập file đã điền…** (chọn nhiều file một lần) – hoặc chuột phải các dòng › GIỮ / THU HỒI ngay trong app.' + #10 +
    'OL	4.	**Thu hồi các mục THU HỒI…** (PRO): tự **sao lưu quyền** thư mục trước, rồi gỡ quyền ghi trực tiếp của tài khoản đó. Quyền **kế thừa** không gỡ ở ' +
    'đây – ghi rõ để thu hồi ở thư mục cha (nơi cấp).' + #10 +
    'OL	5.	**Biên bản…**: biên bản HTML (in / lưu PDF) – từng nhóm, quyết định, người quyết định, thời điểm, kết quả thực hiện, chỗ ký.' + #10 +
    'P	**Lịch rà soát…** (PRO): tự lập đợt mới và gửi người phụ trách mỗi 3 / 6 / 12 tháng. Dòng lệnh: `--access-review`, `--access-review-import`, `--access-review-apply`, `-' +
    '-access-review-minutes`.' + #10 +
    'H3	permfix	Sao lưu & sửa quyền' + #10 +
    'IMG	permfix	Sao lưu & sửa quyền' + #10 +
    'P	Ba thẻ con – dùng khi quyền thư mục bị sửa nhầm, trước khi chuyển dữ liệu sang máy chủ mới, hoặc khi gặp "Access denied".' + #10 +
    'LI	**Sao lưu quyền**: lưu chủ sở hữu + danh sách quyền (ACL) của cả cây thư mục (tuỳ chọn cả file, kèm SACL – cần Quyền quản trị) thành 2 tệp: `.tfaacl` (tFold' +
    'erAudit đọc, so sánh, khôi phục) và `.icacls` – khôi phục được bằng lệnh có sẵn của Windows trên máy không có tFolderAudit: `icacls "<thư mục cha của gốc>" /restor' +
    'e "<tệp>.icacls"`. Linux: ACL POSIX qua `getfacl` (khôi phục `setfacl --restore`). Danh sách **bản sao lưu gần đây** – bấm đúp để khôi phục. **Đặt lịch…** (PRO): lịch' +
    ' *Sao lưu quyền* hằng ngày, giữ nhiều bản.' + #10 +
    'LI	**Khôi phục quyền**: chọn bản sao lưu, **So sánh với hiện tại** (mục nào đã khác: hiện tại ↔ trong bản sao lưu) rồi **Khôi phục quyền…** – chỉ ghi lại' +
    ' các mục khác, cha trước con. *Khôi phục vào* thư mục khác khi đã chuyển dữ liệu sang ổ / máy khác; tuỳ chọn khôi phục cả chủ sở hữu.' + #10 +
    'LI	**Sửa quyền** (Windows / NTFS): **Bật kế thừa** (thư mục đang chặn kế thừa) · **Đặt lại quyền mọi mục con theo thư mục cha** (như `icacls /reset /t` – PRO) · ' +
    '**Xoá tài khoản không xác định** (quyền cấp cho tài khoản đã bị xoá, hiện dạng `S-1-5-21-…`) · **Nhận quyền sở hữu** (chủ sở hữu → Administrators + Toàn qu' +
    'yền cho Administrators, như `takeown` + `icacls /grant`). **Chạy thử** liệt kê mục sẽ thay đổi; **Sửa quyền…** luôn **tự sao lưu** quyền hiện tại trước (thư mục ' +
    '`perm-backups` trong cấu hình) – **Hoàn tác lần sửa trước** = khôi phục bản đó. Mỗi thay đổi ghi `perm-fix-log.csv`. Không cho sửa cả cây ở thư mục hệ thống (W' +
    'indows, Program Files, ProgramData) và gốc ổ.' + #10 +
    'LI	Miễn phí: sao lưu, khôi phục, sửa riêng một thư mục. PRO: **Cả thư mục con**, đặt lại quyền, lịch sao lưu quyền, MCP `perm_fix`.' + #10 +
    'H2	sec	Bảo mật' + #10 +
    'P	Hai thẻ con: **Dấu hiệu bất thường** (chỉ đọc) và **Bẫy mã độc tống tiền**.' + #10 +
    'IMG	security	Thẻ Bảo mật' + #10 +
    'P	**Dấu hiệu bất thường** – kiểm tra nhanh tự chạy từ kết quả quét (không đọc thêm đĩa); **Kiểm tra sâu** đọc thêm (chạy nền, có việc cần quyền quản ' +
    'trị). Chọn một nhóm / dòng để xem ý nghĩa & khuyến nghị. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm.' + #10 +
    'LI	Dấu hiệu **mã độc tống tiền**: đuôi của họ mã độc đã biết, file "hướng dẫn chuộc dữ liệu", nhiều tài liệu cùng bị thêm một đuôi lạ, nhiều file ' +
    'bị sửa trong cùng một giờ.' + #10 +
    'LI	**Mã hoá EFS** (cao nếu không có tác nhân khôi phục), **thư mục ngụy trang CLSID**, **luồng dữ liệu phụ (ADS)**, **chủ sở hữu** là tài khoản đã xoá, file / thư' +
    ' mục **ẩn**, đường dẫn quá dài, tên lỗi, liên kết, file nén / thưa / trên mây.' + #10 +
    'LI	**Kiểm toán truy cập (Auditing – SACL)** (kiểm tra sâu, cần quyền quản trị): mục kiểm toán của thư mục, đối chiếu chính sách *Audit File System* của máy.' + #10 +
    'LI	Xuất HTML / CSV.' + #10 +
    'H3	canary	Bẫy mã độc tống tiền' + #10 +
    'IMG	canary	Bẫy mã độc tống tiền' + #10 +
    'P	Phát hiện mã độc tống tiền (*ransomware*) **ngay khi nó bắt đầu mã hoá**, trước khi lan hết dữ liệu: đặt **file mồi** (*canary / honeyfile*) vào các thư mục chi' +
    'a sẻ quan trọng – 2 file mỗi thư mục, tên đứng **đầu** và **cuối** danh sách (mã độc thường mã hoá theo thứ tự tên). Người dùng thật không cần mở; file m' +
    'ồi bị **sửa, xoá hoặc đổi tên** (thêm đuôi lạ) là báo động.' + #10 +
    'LI	**Đặt file mồi** / **Gỡ** / **Đặt lại** (sau khi xử lý xong sự cố) / **Kiểm tra ngay**. Khi app đang mở: kiểm tra mỗi 15 giây, báo động thì hiện cửa sổ cản' +
    'h báo + nhật ký (kể cả khi đang ở thẻ khác) – miễn phí.' + #10 +
    'LI	**Gửi email khẩn** (PRO): tới người nhận chung + người nhận *cảnh báo khẩn* (Cài đặt › Email & cảnh báo).' + #10 +
    'LI	**Tự ngắt phiên SMB của người nghi ngờ** (PRO, Windows, cần quyền quản trị máy chủ): người đang mở file mồi / nhiều file để ghi nhất trên máy chủ bị ng' +
    'ắt mọi kết nối chia sẻ – chặn mã hoá lan tiếp. Nút **Ngắt phiên người nghi ngờ** làm tay.' + #10 +
    'LI	**Theo dõi liên tục (khi app đóng)…** (PRO): lịch chạy nền mỗi giờ, mỗi lần canh 59 phút (kiểm tra mỗi 30 giây).' + #10 +
    'LI	Việc cần làm khi báo động: ngắt mạng máy nghi nhiễm, tạm dừng chia sẻ, kiểm tra **Shadow Copy** / bản sao lưu (Ổ đĩa › Tổng quan).' + #10 +
    'LI	Dòng lệnh: `--canary-place`, `--canary-check` (mã thoát 3 = bị tác động), `--canary-watch <phút>`, `--canary-list`, `--canary-rearm`, `--canary-remove`. Trợ lý AI: công cụ `ransom' +
    'ware_canaries`.' + #10 +
    'H2	vol	Ổ đĩa' + #10 +
    'P	Bốn thẻ con: **Tổng quan ổ đĩa** · **Tăng trưởng gần đây** · **Sức khoẻ ổ đĩa** · **Thùng rác**.' + #10 +
    'IMG	volume	Thẻ Ổ đĩa' + #10 +
    'P	**Tổng quan ổ đĩa** (Windows): thông tin ổ / máy chủ chứa thư mục đang chọn (thư mục `\\máy\chia sẻ` thì hỏi máy chủ đó – cần quyền quản trị). Bấm **Ki' +
    'ểm tra**.' + #10 +
    'LI	**BitLocker**: trạng thái, thuật toán, khoá bảo vệ – cảnh báo ổ dữ liệu không mã hoá, không có mật khẩu khôi phục.' + #10 +
    'LI	**Shadow Copy / VSS**: số bản, cũ nhất / mới nhất. **Hạn mức** NTFS và FSRM.' + #10 +
    'LI	Trên: **Cần chú ý** (mức, mục, phát hiện, khuyến nghị – gồm cả chia sẻ); dưới: bảng ổ đĩa.' + #10 +
    'H2	shares	Thư mục chia sẻ' + #10 +
    'IMG	shares	Thư mục chia sẻ' + #10 +
    'P	Như *Computer Management › Shared Folders* của Windows, dùng chung lần **Kiểm tra** với Ổ đĩa › Tổng quan:' + #10 +
    'LI	**Chia sẻ & quyền hiệu lực**: các chia sẻ SMB; quyền qua mạng = chặt hơn giữa quyền chia sẻ và quyền NTFS ở gốc chia sẻ.' + #10 +
    'LI	**Phiên SMB**: máy, người dùng, số file mở, thời gian kết nối / không hoạt động.' + #10 +
    'LI	**File đang mở** (chỉ liệt kê): file đang mở qua mạng theo thư mục, ai mở, chế độ, khoá.' + #10 +
    'LI	**Tiến trình khoá file**: ứng dụng / dịch vụ đang giữ file trên chính máy này.' + #10 +
    'H3	growth	Tăng trưởng gần đây' + #10 +
    'IMG	growth	Tăng trưởng gần đây' + #10 +
    'P	"Ai vừa làm đầy ổ?" – chọn ổ / thư mục / `\\máy\chia sẻ` và khoảng thời gian (**1 giờ / 24 giờ / 7 ngày qua**) → **Xem**: file **mới hoặc to lên** gom theo **ch' +
    'ủ sở hữu** (thường là người tạo) và theo **thư mục**, cùng danh sách file lớn nhất – không cần quét lại cả ổ.' + #10 +
    'LI	Windows + ổ NTFS + Quyền quản trị: đọc **nhật ký thay đổi USN** – vài giây. Chia sẻ mạng, không quyền quản trị, Linux / NAS: duyệt thư mục theo ngày sửa (ch' +
    'ậm hơn). Nhật ký USN chỉ giữ thay đổi gần đây (theo dung lượng nhật ký).' + #10 +
    'LI	Chuột phải thư mục trong cây › *Tăng trưởng gần đây…*. Bấm đúp file = hiện trong Explorer.' + #10 +
    'LI	PRO: **Cảnh báo theo lịch…** (mỗi ngày, email khi một người thêm quá N GB), **Xuất HTML…**. Xem thì miễn phí.' + #10 +
    'H3	disk	Sức khoẻ ổ đĩa' + #10 +
    'IMG	disk	Sức khoẻ ổ đĩa' + #10 +
    'P	Thẻ con **Sức khoẻ ổ đĩa** đọc S.M.A.R.T. của mọi ổ vật lý trên máy (HDD, SSD SATA, NVMe, ổ USB nếu hộp hỗ trợ) – **chỉ đọc**, không chạy self-test, khôn' +
    'g ghi gì lên ổ. Windows cần **Quyền quản trị**; Linux / NAS cần `smartctl` (gói smartmontools) và quyền root.' + #10 +
    'LI	Bảng trên: **Sức khoẻ** (Tốt · Cần chú ý · Nguy hiểm), ổ logic (C: D:), model, loại, dung lượng, **tuổi thọ còn lại**, nhiệt độ, thời gian đã chạy, **dữ ' +
    'liệu đã ghi / mức ghi bảo hành (TBW)**, **kết luận bằng lời** (VD "Ổ chưa có lỗi nhưng đã dùng nhiều – nên lên kế hoạch thay trong 6–12 tháng tới").' + #10 +
    'LI	Bên dưới: các phát hiện của ổ đang chọn (sector thay thế / chờ thay, lỗi không sửa được, NVMe báo nghiêm trọng, quá nóng, mất điện đột ngột, lỗi cáp S' +
    'ATA…) và **bảng thuộc tính** S.M.A.R.T. (ID, Hiện tại, Tệ nhất, Ngưỡng, Raw, giá trị đã giải mã, ý nghĩa).' + #10 +
    'LI	**Mức ghi bảo hành…**: TBW lấy theo bảng thông số hãng của tFolderAudit (tham khảo); model chưa có hoặc muốn sửa thì nhập tay.' + #10 +
    'LI	PRO: **xu hướng** (ghi trung bình bao nhiêu TB / tháng, tuổi thọ giảm bao nhiêu % / năm), **dự báo** ngày chạm mức ghi bảo hành / hết tuổi thọ, **lỗi mới phát si' +
    'nh** so với lần đọc trước, **Xuất báo cáo** HTML / CSV, **Theo dõi theo lịch…** (lịch "Sức khoẻ ổ cứng" đọc mỗi ngày, gửi email khi ổ cần chú ý / nguy hiểm' +
    ' / lỗi mới / gần mức bảo hành). Mỗi lần đọc đều được ghi lại (kể cả bản miễn phí) nên khi kích hoạt PRO đã có sẵn lịch sử.' + #10 +
    'LI	Ổ sau bộ điều khiển RAID cứng, ổ ảo (máy ảo) hoặc hộp USB không hỗ trợ thì không đọc được – dùng công cụ của hãng.' + #10 +
    'H3	recycle	Thùng rác' + #10 +
    'IMG	recycle	Thùng rác' + #10 +
    'P	Thẻ con **Thùng rác** cho biết Thùng rác từng ổ đang chứa bao nhiêu (dung lượng, số mục, mục cũ nhất) – Windows (`$Recycle.Bin`), Linux (Trash), Thùng rác của thư ' +
    'mục chia sẻ NAS (`#recycle`, `@Recycle`, `.recycle`). Thanh thông tin ổ ở đầu cửa sổ cũng hiện *"Thùng rác 12,4 GB"*; trong cây thư mục, `$Recycle.Bin` / `#recycle` hiện là' +
    ' "Thùng rác (…)".' + #10 +
    'LI	Danh sách mục: tên, chỗ cũ, ngày xoá, dung lượng – lọc *Đã nằm trong Thùng rác hơn 7 / 14 / 30 / 60 / 90 ngày* (PRO).' + #10 +
    'LI	**Khôi phục**: trả mục về chỗ cũ (trùng tên thì thêm "(khôi phục N)"). **Xoá vĩnh viễn…** mục đang chọn.' + #10 +
    'LI	**Làm trống Thùng rác…**: hỏi xác nhận (ổ nào, của ai, bao nhiêu mục / GB, *không khôi phục được*); chọn một dòng ở bảng trên để chỉ làm trống Thùng r' +
    'ác đó; chọn lọc tuổi để chỉ xoá mục cũ. Mỗi lần làm trống / khôi phục ghi `recycle-log.csv` (thư mục cấu hình).' + #10 +
    'LI	PRO: **Mọi người dùng** (Thùng rác của mọi tài khoản trên máy – cần Quyền quản trị; mặc định không liệt kê tên mục của người khác vì riêng tư, chỉ ' +
    'số mục & dung lượng; làm trống của người khác phải xác nhận thêm), **máy chủ / NAS** (ô đường dẫn – `\\fs01\Data` đọc Thùng rác cục bộ của máy chủ qua `' +
    '\\fs01\D$`; xoá qua mạng SMB **không** vào Thùng rác), lọc tuổi, **Đặt lịch…** (lịch *Làm trống Thùng rác*: mục cũ hơn N ngày, mỗi tuần), cảnh báo khi Thùng rác ' +
    'một ổ quá lớn.' + #10 +
    'LI	**Dọn rác khác…** mở **tCleanKit** (app dọn rác của tinsoftware – file tạm, cache trình duyệt, Windows Update, Zalo, cache AI & lập trình; xem trước, cách ly, hoàn tác)' +
    '. Trong cây thư mục, chuột phải thư mục rác / cache (Temp, Cache, `node_modules`, `.ollama`, Zalo…) › **Dọn bằng tCleanKit…** mở đúng thẻ của tCleanKit. Chưa có tCleanK' +
    'it thì tFolderAudit đề nghị tải & cài tự động.' + #10 +
    'H2	tools	Công cụ' + #10 +
    'P	Sáu công cụ – các công cụ **thay đổi dữ liệu / quyền** luôn có **Chạy thử** để xem kế hoạch trước, hỏi lại kèm tóm tắt trước khi làm, mọi thao tác g' +
    'hi nhật ký và **Hoàn tác** được.' + #10 +
    'H3	mk	Tạo thư mục' + #10 +
    'IMG	mkdir	Tạo thư mục hàng loạt' + #10 +
    'P	Dựng cả cây thư mục theo **mẫu** + **danh sách** (dán từ Excel, mở CSV hoặc lấy từ nhóm dữ liệu).' + #10 +
    'LI	Mỗi dòng mẫu một thư mục, thụt lề = thư mục con; biến `{ten}`, `{yyyy}`, `{t:00}`…; cuối dòng `[lặp: t = 1..12]`, `[nếu: kho = có]`, `[sắp: cột]`.' + #10 +
    'LI	Xem trước: xanh = sẽ tạo · xám = đã có · đỏ = lỗi. Chỉ **tạo** thư mục mới, không đụng file, không sửa quyền.' + #10 +
    'LI	**Hoàn tác** lần tạo gần nhất = xoá các thư mục do lần đó tạo **nếu vẫn rỗng**. Lưu mẫu để dùng lại (có 3 mẫu ví dụ).' + #10 +
    'H3	copy	Sao chép & di chuyển' + #10 +
    'IMG	copy	Sao chép & di chuyển' + #10 +
    'P	Nhiều nguồn → một đích: **Sao chép**, **Di chuyển** (chép đủ rồi mới xoá nguồn) hoặc **Đồng bộ một chiều** (PRO).' + #10 +
    'LI	Trùng tên: bỏ qua · ghi đè nếu nguồn mới hơn · nếu khác · luôn ghi đè · giữ cả hai. Lọc file theo cú pháp Tìm file, bỏ qua thư mục.' + #10 +
    'LI	Giữ quyền NTFS, xác minh SHA-256 (PRO), cất bản bị ghi đè. Trên Windows dùng robocopy khi được (đa luồng).' + #10 +
    'LI	Lưu tác vụ; chọn nhiều tác vụ = hàng đợi; **Lịch…** (PRO) mở **Cài đặt › Lịch & tác vụ** với tác vụ đã chọn.' + #10 +
    'H3	org	Sắp xếp theo quy tắc' + #10 +
    'IMG	organize	Sắp xếp file theo quy tắc' + #10 +
    'P	Bộ quy tắc **NẾU – VÀ / HOẶC – THÌ** cho một hay nhiều thư mục (VD Downloads).' + #10 +
    'LI	Điều kiện: tên, đuôi, loại, dung lượng, ngày sửa / tạo, đường dẫn, thuộc tính. Hành động: dời / chép vào thư mục, đổi tên, cách ly, Thùng rác, giữ ngu' +
    'yên. Đích dùng mẫu `{year} {month} {category}…`. Mỗi file theo quy tắc khớp đầu tiên.' + #10 +
    'LI	Mẫu dựng sẵn: xếp theo loại, ảnh & video theo năm/tháng, file cũ → Lưu trữ, file tạm cũ → Thùng rác.' + #10 +
    'LI	Chạy tay (miễn phí), **Lịch…** (mở Cài đặt › Lịch & tác vụ) hoặc **Theo dõi thư mục** (PRO – chạy nền ở khay hệ thống).' + #10 +
    'H3	cmp	So sánh thư mục' + #10 +
    'IMG	cmp	So sánh thư mục' + #10 +
    'P	So **A ↔ B** (chỉ đọc) theo tên + dung lượng + ngày sửa; theo nội dung từng byte hoặc theo quyền NTFS (PRO); hoặc kiểm tra theo **danh mục SHA-256** đã xuất trước ' +
    'đó (khớp / đã sửa / thiếu / mới).' + #10 +
    'LI	Lọc theo trạng thái, sắp xếp theo cột, xuất HTML / CSV.' + #10 +
    'LI	**Kết luận** ngay dưới dòng thông tin: **ĐÃ ĐỦ** (nền xanh – mọi file của A đều có ở B; ghi rõ khớp nội dung từng byte hay mới khớp tên + dung lượng + ng' +
    'ày sửa) hoặc **CHƯA ĐỦ** (nền vàng – còn bao nhiêu file chỉ có ở A, khác nhau, lỗi đọc). File chỉ có ở B không ảnh hưởng kết luận. Báo cáo HTML ghi kèm k' +
    'ết luận – dùng làm *biên bản đối chiếu* trước khi xoá bản gốc.' + #10 +
    'LI	Khi so nội dung, file **cùng nội dung chỉ khác ngày sửa** (bản chép không giữ ngày sửa) được tính là Giống nhau.' + #10 +
    'LI	**Tìm ở bất kỳ đâu trong B** (PRO): file chỉ có ở A / khác nhau được tìm bản trùng từng byte ở mọi thư mục của B – dùng khi ở B đã sắp xếp lại (VD `' +
    'Ảnh\2024` → `Lưu trữ\Ảnh`). Trạng thái **Có ở B (chỗ khác)**, cột *Khác biệt* ghi đường dẫn ở B. Luôn so nội dung.' + #10 +
    'LI	**Chép phần thiếu…** mở *Sao chép & di chuyển* với đúng các mục chỉ có ở A.' + #10 +
    'LI	**Xoá ở A các file đã có ở B…** (PRO) – giải phóng A sau khi đã lưu sang B: chỉ xử lý file **đã xác minh trùng từng byte** với bản ở B (cần *So nội dung* ho' +
    'ặc *Tìm ở bất kỳ đâu trong B*). Chọn **Dời vào thư mục cách ly** (hoàn tác được) · **Thùng rác** (chỉ ổ trên máy) · **Xoá vĩnh viễn**; hộp cảnh báo nghiêm' +
    ' trọng phải tích xác nhận (xoá vĩnh viễn: gõ số file). Ngay trước khi xử lý đọc lại và so từng byte cả hai bên – file vừa sửa, đang khoá, bản ở B không cò' +
    'n, file hệ thống được bỏ qua; **B không bao giờ bị đụng tới**. Kết luận CHƯA ĐỦ thì hỏi lại (chỉ xử lý phần đã xác minh, phần còn lại giữ nguyên). T' +
    'ừ chối khi A và B lồng nhau. Xong thì dọn thư mục rỗng trên đường dẫn đã xử lý; nhật ký ở `cmp-log\`. **Hoàn tác một lần cách ly…** ở cùng nút.' + #10 +
    'H3	migrate	Chuyển máy chủ file' + #10 +
    'IMG	migrate	Chuyển máy chủ file' + #10 +
    'P	Chuyển dữ liệu sang máy chủ / NAS mới theo **7 bước** – chọn bước rồi bấm **Chạy bước đã chọn** (hoặc bấm đúp); trạng thái được lưu, làm tiếp hôm ' +
    'sau được:' + #10 +
    'OL	1.	**Kiểm tra trước** (chỉ đọc, miễn phí): số file, dung lượng, chỗ trống ở đích, đường dẫn quá 255 ký tự, tên không hợp lệ, liên kết (junction), thư m' +
    'ục không đọc được, chia sẻ đang trỏ vào nguồn, file đang mở qua mạng.' + #10 +
    'OL	2.	**Sao lưu quyền** (bản `.tfaacl` – khôi phục / so sánh quyền ở đích).' + #10 +
    'OL	3.	**Chép**: Windows `robocopy /E /COPY:DATSO /DCOPY:DAT /MT:16` (quyền quản trị: thêm `/COPY:DATSOU /B`; giữ quyền, chủ sở hữu, thời gian); Linux `rsync -aAXH`. Nhật ký riê' +
    'ng.' + #10 +
    'OL	4.	**Chép bù**: chạy lại ngay trước khi chuyển (ngoài giờ làm việc) – chỉ chép phần thay đổi.' + #10 +
    'OL	5.	**Xác minh**: số file, dung lượng, file thiếu / khác cỡ / thừa ở đích; quyền ở đích so với bản sao lưu.' + #10 +
    'OL	6.	**Chuyển chia sẻ**: lệnh PowerShell `New-SmbShare` tạo lại các chia sẻ ở đích (đã sao chép) + lưu ý tắt chia sẻ cũ, cập nhật DFS / ánh xạ ổ.' + #10 +
    'OL	7.	**Biên bản**: HTML in được (các bước, kết quả, khác biệt, chỗ ký xác nhận).' + #10 +
    'P	Bước 2 – 7 là PRO.' + #10 +
    'H3	usbfix	Khôi phục file ẩn (USB)' + #10 +
    'IMG	usbfix	Khôi phục file ẩn (USB)' + #10 +
    'P	USB / thẻ nhớ bị **"virus shortcut"**: thư mục, file biến mất, chỉ còn các shortcut cùng tên (bấm vào là chạy virus).' + #10 +
    'LI	Chọn ổ USB (tự liệt kê ổ rời) hoặc thư mục bất kỳ → **Kiểm tra** (chỉ đọc): thư mục / file bị bật thuộc tính *Ẩn + Hệ thống* (bỏ qua thư mục hệ' +
    ' thống thật), **shortcut giả** (trùng tên thư mục bị ẩn, hoặc chạy `cmd`, `wscript`, `rundll32`, `powershell`, `.vbs`, `.js`…), `autorun.inf`, script ở gốc ổ. Mục nên cá' +
    'ch ly được tích sẵn.' + #10 +
    'LI	**Khôi phục file bị ẩn**: bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc (như `attrib -h -s -r /s /d`). **Cách ly mục đã chọn…**: chuyển shortcut giả / `autorun.inf` / s' +
    'cript vào thư mục cách ly (`usb-fix` trong cấu hình, đổi đuôi `.quarantine` – không chạy được), **không xoá thẳng**. **Hoàn tác lần trước** trả lại như cũ.' + #10 +
    'LI	tFolderAudit **không phải phần mềm diệt virus** – sau khi khôi phục, bấm **Mở Windows Security** để quét USB. Miễn phí.' + #10 +
    'H2	export	Xuất báo cáo' + #10 +
    'IMG	export	Xuất báo cáo' + #10 +
    'P	Nút **Xuất báo cáo** (Ctrl+E) – báo cáo đầy đủ theo **hồ sơ báo cáo** đang chọn: HTML, PDF (nhúng phông, không cần máy in ảo), CSV.' + #10 +
    'LI	**Xem trước** bên phải, đổi hồ sơ / tuỳ chọn là cập nhật ngay; *Mở trên trình duyệt* = bản HTML.' + #10 +
    'LI	**Tách theo nhóm dữ liệu**: mỗi nhóm (hoặc mỗi khối) một báo cáo riêng + báo cáo tổng hợp, hoặc một file nhiều phần.' + #10 +
    'LI	Ô **Kèm phân quyền**, **Kèm dung lượng theo chủ sở hữu**, **Kèm danh mục SHA-256** (PRO) – các phần chậm, chỉ đọc khi xuất.' + #10 +
    'LI	Mũi tên ▸ cạnh nút: xuất thẻ đang xem như đang hiển thị, sơ đồ cây thư mục, **Lịch quét & gửi báo cáo qua email…** (PRO – mở Cài đặt › Lịch & tác v' +
    'ụ, lịch mới điền sẵn thư mục đang xem).' + #10 +
    'LI	**Tài liệu bàn giao máy chủ file…** (mũi tên ▸): một trang HTML in được cho người tiếp nhận – ổ đĩa (dung lượng, BitLocker, Shadow Copy, hạn mức), chia sẻ &' +
    ' quyền chia sẻ, hạn mức FSRM, các thư mục chính (dung lượng, chủ sở hữu, quyền ghi trực tiếp, chặn kế thừa, cột *Người phụ trách* để điền), lịch & tá' +
    'c vụ của tFolderAudit, quyền tạm thời đang hiệu lực, chi phí ước tính và phần ghi chú bàn giao.' + #10 +
    'H2	profiles	Hồ sơ báo cáo' + #10 +
    'IMG	profiles	Hồ sơ báo cáo' + #10 +
    'P	Bộ thiết lập báo cáo có tên: *Chi tiết cho IT*, *Tóm tắt cho lãnh đạo*, *Dọn dẹp & lưu trữ*, *Theo phòng ban* + tự tạo.' + #10 +
    'LI	Chọn phần báo cáo, số cấp cây, top N, ngưỡng file cũ, ngưỡng cảnh báo ổ đầy, **phạm vi** (toàn bộ / chỉ nhóm dữ liệu), nhóm dữ liệu.' + #10 +
    'LI	**Số hiệu, ngày…**: tiêu đề, kỳ báo cáo, số hiệu, kính gửi, mức độ mật, đơn vị, người lập, logo; mẫu `{month}`, `{year}`…' + #10 +
    'LI	**Trình bày…**: phông, cỡ chữ, khổ giấy, lề, màu chủ đạo – có xem trước. **Báo cáo sạch** (PRO): bỏ thương hiệu tFolderAudit.' + #10 +
    'H2	settings	Cài đặt' + #10 +
    'IMG	settings	Cài đặt' + #10 +
    'P	Thẻ **Cài đặt** cuối dãy thẻ (nút bánh răng · Ctrl+,). Cột trái chia nhóm, mỗi trang tự cuộn; đổi là áp dụng ngay:' + #10 +
    'LI	**Hiển thị**: cây & danh sách, bản đồ dung lượng, % thư mục cha, đơn vị / số thập phân.' + #10 +
    'LI	**Quét**: thư mục luôn bỏ qua, **lịch sử quét** (giữ bao nhiêu lần gần nhất cho mỗi thư mục), bộ nguồn quét, kết nối từ xa, tính năng thử nghiệm (nguồn ' +
    'quét từ xa – SFTP trên Windows dùng `curl\curl.exe` đi kèm gói portable).' + #10 +
    'LI	**Email & cảnh báo** · **Lịch & tác vụ** · **Người nhận báo cáo** (PRO) – xem bên dưới.' + #10 +
    'LI	**Menu chuột phải**: menu tFolderAudit gọn / mở rộng, menu Windows, và menu **t F o l d e r A u d i t ▸** trong Explorer (chuột phải thư mục, ổ đĩa, nền thư mục đang m' +
    'ở hoặc file – Windows 11: *Hiện thêm tuỳ chọn*). Bật / tắt từng lệnh: - Thứ tự (vạch ngăn giữa các nhóm): **Quét dung lượng** · **Tìm file trùng lặp** · **Tă' +
    'ng trưởng gần đây** ─ **Ai đang mở thư mục này** ─ **Kiểm tra truy cập…** · **Ma trận quyền** · **Sao lưu & sửa quyền…** ─ **Sao chép đường dẫn** · **Sao' +
    ' chép đường dẫn mạng (UNC)** · **Mở dòng lệnh tại đây ▸** ─ **Thuộc tính & ngày giờ…** · **Sao chép / di chuyển tới…** · **Xoá thư mục rỗng…** ─ **Đ' +
    'ặt file mồi chống mã độc tống tiền…** (xem trước – ai đang mở – phân quyền – đường dẫn & dòng lệnh – lệnh thay đổi dữ liệu – thiết lập ít dùn' +
    'g ở cuối). - File chỉ có: **Kiểm tra truy cập…** ─ **Sao chép đường dẫn** · **Sao chép đường dẫn mạng (UNC)** · **Mã băm SHA-256…** (dán mã nhà cung cấp để' +
    ' so: KHỚP / KHÔNG KHỚP) ─ **Thuộc tính & ngày giờ…**. - **Sao chép đường dẫn mạng (UNC)**: ổ ánh xạ Z: → `\\máy chủ\chia sẻ\…`; thư mục trong chia sẻ của m' +
    'áy này → `\\tên máy\chia sẻ\…`. **Thuộc tính & ngày giờ…**: Chỉ đọc / Ẩn / Hệ thống / Lưu trữ, ngày tạo / sửa / truy cập; tuỳ chọn áp cho cả thư mục co' +
    'n – chỉ đổi đúng mục bạn sửa. **Xoá thư mục rỗng…**: liệt kê & hỏi lại; giữ thư mục có desktop.ini / Thumbs.db. - **Mở dòng lệnh tại đây ▸**: Command Pro' +
    'mpt · PowerShell (PowerShell 7 nếu có) · Windows Terminal – thường hoặc **quyền quản trị** (biểu tượng khiên, hỏi UAC); thư mục mạng `\\máy chủ\chia sẻ` vẫn mở ' +
    'được (Command Prompt tự gán ổ tạm bằng `pushd`). - **Một cửa sổ**: lệnh mở thẻ (quét, trùng lặp, quyền, ai đang mở…) chuyển sang cửa sổ tFolderAudit đang m' +
    'ở – thư mục nằm trong cây đã quét thì nhảy tới nhánh đó, không quét lại; chọn nhiều thư mục rồi Quét = quét chung (Quét nhiều nguồn – PRO); đang quét thì ' +
    'hỏi *Dừng & quét thư mục mới / Mở cửa sổ mới / Huỷ*. **Giữ Shift** khi bấm = cửa sổ mới; Cài đặt có tuỳ chọn *Luôn mở cửa sổ mới*. Lệnh nhanh (sao ch' +
    'ép đường dẫn, SHA-256, thuộc tính, xoá thư mục rỗng, dòng lệnh) luôn chạy riêng. - Máy đã bật mục cũ "Quét bằng tFolderAudit" (bản ≤ 1.0.22): mở app một lần' +
    ' là tự chuyển sang menu mới. Dòng lệnh / triển khai hàng loạt: `tFolderAudit-cli.exe --explorer-menu on [--off 11hash,14empty]` · `--explorer-menu off`.' + #10 +
    'LI	**Trợ lý AI (MCP)** (PRO): kết nối Claude Desktop, Claude Code, VS Code, Cursor để hỏi bằng lời ("thư mục nào chiếm nhiều nhất?", "dọn được bao nhiêu?", "ai ghi đ' +
    'ược thư mục Kế toán?") – trợ lý AI tự gọi `tFolderAudit-cli --mcp` (mặc định chỉ đọc), nhật ký `mcp-log.csv`. Nút **Thêm vào mọi trợ lý AI có trên máy** (và ' +
    '*Thêm / sửa* · *Gỡ* từng dòng: Claude Desktop, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio) tự ghi đúng tệp cấu hình. Trang này cũng c' +
    'ó **từng bước cho Claude Desktop** (Settings › Developer › Edit Config; tệp đã có nội dung thì chỉ thêm `"mcpServers"` vào **bên trong** cặp `{ }` ngoài cùng, có dấu ph' +
    'ẩy – không dán khối `{ }` thứ hai), đoạn cấu hình đúng đường dẫn máy bạn (nút Sao chép), lệnh Claude Code và **câu hỏi mẫu**. Chi tiết, lỗi thường gặp: H' +
    'ướng dẫn dòng lệnh, mục *Trợ lý AI*.' + #10 +
    'LI	**Ứng dụng liên kết**: tNetKit, tVideoAuto có trên máy chưa (phiên bản, đường dẫn) – nút **Mở**, **Cài / cài lại…** (tải bản mới nhất từ trang phát hành c' +
    'hính thức, kiểm tra SHA-256, cài **thẳng vào thư mục bạn chọn** – không lồng thêm thư mục con; gợi ý cạnh các app tinsoftware đã có, VD `E:\SOFTWARE\tFolderAudit` →' +
    ' `E:\SOFTWARE\tNetKit`, không có thì `%LOCALAPPDATA%\tinsoftware\<app>`; thư mục đã có tệp khác thì hỏi cài vào thư mục con – không cần quyền quản trị), **Chọn đườ' +
    'ng dẫn…** (app để ở chỗ khác), **Di chuyển…** (khi app đã có: chuyển cả thư mục cài sang chỗ mới, giữ cấu hình, sửa lối tắt; app đó tự sửa menu Explorer' +
    ', lịch chạy khi mở lần đầu ở chỗ mới), **Giới thiệu**. Thẻ Ổ đĩa › *Tìm thư mục chia sẻ trong mạng bằng tNetKit…* mở tNetKit để chọn chia sẻ rồi g' +
    'ửi về tFolderAudit quét. - **Trình duyệt – extension tKit tinsoftware** (cuối trang): **KẾT NỐI TRÌNH DUYỆT** đăng ký tFolderAudit cho Chrome, Edge, Chromium, Brave, Cốc Cốc,' +
    ' Firefox có trên máy (chỉ của tài khoản đang dùng, không cần quyền quản trị) · **Gỡ kết nối**; dòng trạng thái cho biết trình duyệt nào đã kết nối. Cài ext' +
    'ension *tKit tinsoftware* rồi bấm *Làm mới* trong extension: bôi đen / chuột phải lên đường dẫn thư mục (`D:\Data\Kế toán`, `\\fs01\Data`) hoặc link `file:///…` › **M' +
    'ở trong tFolderAudit** (quét rồi mở thẳng trang – mặc định Cây thư mục); popup có nút **Dọn thư mục Tải về** (mở *File lớn nhất* của thư mục Tải về, kèm ' +
    'nút *Theo tuổi file* · *Trùng lặp*). Extension chỉ mở app với thư mục bạn chọn – không đọc tệp, không mở cổng mạng, không đọc lịch sử duyệt web; mọi thao' +
    ' tác xoá / dọn làm trong cửa sổ tFolderAudit. Sau **Di chuyển…** thư mục cài, đăng ký tự trỏ sang chỗ mới.' + #10 +
    'LI	**Bản quyền & cập nhật**: trạng thái Pro, Kích hoạt Pro, Mua bản quyền, tự cập nhật, kiểm tra bản mới. Tự cập nhật chạy trên Windows và Linux: bản `.tar.gz' +
    '` tự thay file ở nền; bản `.deb` hỏi mật khẩu quản trị rồi cài bằng apt. **Thư mục cài** của tFolderAudit + **Mở thư mục** · **Di chuyển…**: chép cả thư mụ' +
    'c cài (cấu hình, giấy phép, dữ liệu portable) sang chỗ mới, mở lại app ở đó rồi xoá chỗ cũ; tự sửa lối tắt Desktop / Start menu, menu chuột phải Explorer, lị' +
    'ch chạy (Task Scheduler), trợ lý AI (MCP), khởi động cùng Windows. Lịch chạy bằng tài khoản có mật khẩu: mở Lịch & tác vụ › Sửa › Lưu lại. Bản cài trong Pro' +
    'gram Files (cấu hình ở `%APPDATA%`) – cấu hình không di chuyển.' + #10 +
    'H3	cost	Chi phí lưu trữ' + #10 +
    'P	Nhập **đơn giá mỗi TB mỗi tháng** (₫, USD…) và **số bản lưu** (1 bản chính + số bản sao lưu) → tFolderAudit quy dung lượng ra **tiền mỗi năm (ước tính)**: ' +
    'ở thanh tổng, cột *Chi phí/năm* của Nhóm dữ liệu, Trùng lặp (*tốn ≈ …*), Tăng trưởng gần đây và Tài liệu bàn giao máy chủ file – dùng để báo cáo lãnh ' +
    'đạo. Để trống = không hiện tiền. Dòng lệnh: `--cost-set <đơn giá> [--copies N] [--currency ₫]`.' + #10 +
    'H3	mail	Email & cảnh báo' + #10 +
    'IMG	mail	Email & cảnh báo' + #10 +
    'LI	Máy chủ gửi thư: chọn mẫu (Gmail, Microsoft 365, …) hoặc **Microsoft 365 – gửi qua Microsoft Graph** (thử nghiệm): không cần mật khẩu SMTP, bấm Lưu → mở trang đ' +
    'ăng nhập Microsoft, nhập mã hiện trên màn hình (cần Client ID ứng dụng của tổ chức).' + #10 +
    'LI	**Gmail / Google Workspace**: ô mật khẩu là **Mật khẩu ứng dụng** 16 ký tự (myaccount.google.com › Bảo mật › bật Xác minh 2 bước › Mật khẩu ứng dụng), khôn' +
    'g phải mật khẩu Google; Yahoo / Zoho tương tự; Microsoft 365 cần bật *Authenticated SMTP* hoặc gửi qua Graph. Chú thích dưới ô mật khẩu đổi theo dịch vụ đang chọn' +
    '.' + #10 +
    'LI	Ngưỡng: ổ sắp đầy (% hoặc dự báo đầy), tăng đột biến, nhóm dữ liệu / thư mục vượt hạn mức, dấu hiệu mã độc tống tiền.' + #10 +
    'LI	**Chống làm phiền**: cùng một cảnh báo chỉ báo khi **mới**, **nặng hơn** hoặc tới hạn **nhắc lại** (N ngày); cảnh báo đã hết ghi "đã hết" trong thư sau. C' +
    'ảnh báo **KHẨN** gửi thêm danh sách riêng. Báo khi lịch chạy lỗi / một lịch không chạy đúng hẹn.' + #10 +
    'H3	jobs	Lịch & tác vụ' + #10 +
    'IMG	jobs	Lịch & tác vụ' + #10 +
    'P	Mọi lịch của app ở một nơi: **Quét dung lượng**, **Kiểm tra quyền**, **Dung lượng + phân quyền**, **Kiểm tra SHA-256**, **Sao chép & di chuyển**, **Sắp xếp theo quy' +
    ' tắc**.' + #10 +
    'LI	**Lịch mới ▾** → chọn loại; hộp thoại: nguồn / tác vụ, hồ sơ, **lặp lại** (mỗi vài giờ · hằng ngày · các thứ trong tuần · ngày N hoặc ngày cuối th' +
    'áng), thư mục lưu (mỗi lần chạy một thư mục con theo ngày giờ, **giữ N lần** gần nhất), email (không / luôn / chỉ khi có cảnh báo mới), đính kèm hay chỉ ghi ' +
    'đường dẫn, người nhận riêng, **gửi riêng báo cáo từng nhóm dữ liệu**, **tài khoản chạy** (Windows: chạy cả khi không đăng nhập – mật khẩu chỉ đưa cho Wi' +
    'ndows).' + #10 +
    'LI	Danh sách: lần chạy gần nhất, kết quả, lần kế tiếp (**trễ lịch!** khi quá hẹn), email. **Chạy ngay** (ở nền), **Tạm dừng** / **Bật lại**, **Sửa**, **Xoá**' +
    ', **Thư mục báo cáo**. Dưới: **nhật ký chạy** – nhấp đúp mở thư mục của lần chạy.' + #10 +
    'LI	Windows: chạy bằng Task Scheduler (thư mục *tFolderAudit*) – không cần mở app; máy tắt đúng giờ thì **chạy bù** khi bật lại; không chạy chồng (các lịch chờ nh' +
    'au). Linux / NAS: dòng crontab hiện khi lưu, hoặc dùng bản máy chủ (`--serve`).' + #10 +
    'LI	Dòng lệnh: `--list-jobs`, `--job <mã | tên>` (Task Scheduler / cron gọi đúng lệnh này).' + #10 +
    'H3	unitmail	Người nhận theo nhóm dữ liệu' + #10 +
    'IMG	unitmail	Người nhận theo nhóm dữ liệu' + #10 +
    'P	Thẻ thứ hai trong **Email & cảnh báo**. Mỗi **nhóm dữ liệu** (phòng ban…) một danh sách người nhận. Lịch quét bật *Gửi riêng báo cáo từng nhóm dữ liệu* thì' +
    ' mỗi trưởng phòng chỉ nhận báo cáo của phòng mình (kèm cảnh báo vượt hạn mức của nhóm); IT vẫn nhận bản tổng hợp. **Gửi thư thử tới dòng đang chọn** ' +
    'để kiểm tra địa chỉ.' + #10 +
    'H2	pro	Kích hoạt Pro' + #10 +
    'IMG	pro	Kích hoạt Pro' + #10 +
    'P	Tính năng **PRO** dùng thử 30 ngày; hết hạn thì cần mã – phần miễn phí vẫn dùng bình thường. Mở **ⓘ › Kích hoạt Pro**.' + #10 +
    'LI	**Mã ngắn** `TFA-XXXX-XXXX-XXXX-XXXX`: dán vào ô rồi bấm **Kích hoạt** (cần Internet – máy chủ tinsoftware đếm số máy).' + #10 +
    'LI	Máy không ra Internet: **Chép mã máy**, rồi dùng điện thoại / máy khác mở **tbox.tinsoftware.net/activate/tfolderaudit**, nhập mã ngắn + mã máy → nhận **mã dài** `TFA1' +
    '-…` (hoặc file **.lic**) chỉ dùng cho đúng máy đó (tính 1 chỗ như kích hoạt online). Dán vào ô hoặc **Mở file .lic…**. **Gỡ mã khỏi máy này** để trả lại chỗ' +
    ' trước khi chuyển sang máy khác.' + #10 +
    'LI	Gói vĩnh viễn (dùng mãi, được cập nhật tới hạn cập nhật) hoặc theo năm.' + #10 +
    'LI	**Mã tKit Trọn bộ** `TKS-XXXX-XXXX-XXXX-XXXX` (mã dài `TKS1-…`): một mã mở Pro **mọi app tKit** (tFolderAudit, tNetKit, tCleanKit, tVideoAuto… cả app ra sau), bán theo năm, đ' +
    'ếm **theo máy** – một máy dùng nhiều app vẫn tính 1 chỗ. Kích hoạt ở một app thì các app tKit khác trên máy tự nhận (*Đã có tKit Pro trên máy này*). Máy không c' +
    'ó Internet: lấy mã dài bằng **mã máy "với mã TKS"** hiện trong hộp Kích hoạt Pro. Cài đặt › Bản quyền & cập nhật ghi **Áp dụng cho: …**.' + #10 +
    'H2	keys	Phím tắt' + #10 +
    'TR	Phím	Tác dụng' + #10 +
    'TR	F1	Hướng dẫn sử dụng – mục của thẻ đang xem' + #10 +
    'TR	F5 / Shift+F5	Quét lại cả thư mục gốc / chỉ quét lại nhánh đang chọn' + #10 +
    'TR	Esc	Dừng quét' + #10 +
    'TR	Enter	Mở' + #10 +
    'TR	Del / Shift+Del	Xoá vào Thùng rác / xoá vĩnh viễn' + #10 +
    'TR	Ctrl+C	Sao chép đường dẫn' + #10 +
    'TR	Ctrl+F · F3	Tìm trong cây · kết quả kế' + #10 +
    'TR	Ctrl+Shift+F	Tìm nhanh theo tên trên cả ổ' + #10 +
    'TR	Alt+← / Alt+→ / Alt+↑	Lùi / tiến / thư mục cha' + #10 +
    'TR	Ctrl+E	Xuất báo cáo đầy đủ' + #10 +
    'TR	Ctrl+Shift+E	Xuất thẻ đang xem như đang hiển thị' + #10 +
    'TR	Ctrl+,	Cài đặt' + #10 +
    'TR	Menu / Shift+F10	Menu chuột phải' + #10 +
    '/T' + #10 +
    'H2	data	Dữ liệu & quyền riêng tư' + #10 +
    'LI	Bản portable lưu cài đặt, hồ sơ, lịch sử quét, nhật ký **cạnh file exe** (mang theo USB được); thư mục exe không ghi được thì lưu ở `%APPDATA%\tinsoftware\tFolde' +
    'rAudit`. Đường dẫn xem ở **ⓘ**.' + #10 +
    'LI	Quét hoàn toàn trên máy – không gửi tên file, đường dẫn hay báo cáo lên mạng. Chỉ kiểm tra bản mới và kích hoạt Pro online mới liên lạc máy chủ (chi tiết' +
    ' ở **ⓘ › Quyền riêng tư**).' + #10;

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
    'Folder tree</a> <a href="#units">Data groups</a> <a href="#class">File breakdown</a> <a href="#findgrp">Find files</a> <a href="#perm">Permissions</a> <a href="#sec">Security</a> <a href="#vol">Drives' +
    '</a> <a href="#shares">Shared folders</a> <a href="#tools">Tools</a> <a href="#export">Export report</a> <a href="#profiles">Report profile</a> <a href="#settings">Settings</a> <a href="#pro">Activate' +
    ' Pro</a> <a href="#keys">Keyboard shortcuts</a> <a href="#data">Data &amp; privacy</a></nav><main><h1>tFolderAudit user guide</h1>' + #10 +
    '<p>A tab-by-tab guide to the interface. In the app, press <b>F1</b> to open the section for the current tab, or use <b>ⓘ › User guide</b>. The guide window has the contents on the left (click to j' +
    'ump), a search box (Ctrl+F, Enter / F3 for the next match), a guide language picker, a <b>Copy</b> button on every command block and <b>Open in browser</b> for printing. The command line (Task Schedul' +
    'er, Server Core, NAS) has its own guide: <b>ⓘ › Command-line guide</b>.</p>' + #10 +
    '<p>The <b>audit</b> tabs (Folder tree → Shared folders) are <b>read-only</b>: they never rename, delete, change permissions or Active Directory, close files or disconnect sessions. Only the <b>Tools' +
    '</b> tab changes data – always with a dry run, a confirmation, a log and undo where possible.</p>' + #10 +
    '<h2 id="start">Getting started: scan a drive / folder</h2>' + #10 +
    '<figure><img src="{IMG}tree.png" alt="Main window after a scan" onerror="this.parentNode.remove()"><figcaption>Main window after a scan</figcaption></figure>' + #10 +
    '<ol><li>Pick a source in the <b>Drive / folder</b> box: type a path (<code class="s">D:\Data</code>, <code class="s">\\server\share</code>), click <b>Sources ▾</b> to choose a drive / share, or <b>B' +
    'rowse folder…</b> – quickest: <b>drag &amp; drop</b> a folder / drive from Explorer onto the window to scan it right away (dropping a file scans its folder; dropping several folders scans them tog' +
    'ether as multiple sources – PRO).</li><li>Click <b>SCAN</b> (F5). The status bar shows progress; <b>Stop</b> (Esc) ends the scan – what has been scanned stays available.</li><li>All tabs below sha' +
    're the scan result. F5 rescans the whole root; Shift+F5 rescans only the branch selected in the tree (faster right after cleaning up one folder).</li></ol>' + #10 +
    '<ul><li><b>Run as administrator</b>: the button in the top bar restarts the app through UAC so it can read folders you are denied (enables <code class="s">SeBackupPrivilege</code>).</li><li><b>Multi-s' +
    'ource scan</b> (PRO): <b>Sources ▾ › Source sets…</b> groups several drives / shares into a named set, scanned as one tree with one level-1 branch per source. The path box also accepts <code cla' +
    'ss="s">source 1|source 2</code>.</li><li><b>From tNetKit</b>: endpoints / shared folders found by tNetKit offer <b>Open in tFolderAudit</b> (scans that share and opens the Permissions or Largest files' +
    ' tab) and <b>Export shares for tFolderAudit…</b> (saved as a source set, scanned as one tree).</li><li><b>Remote sources</b> (experimental, enable in Settings): <b>Sources ▾ › FTP / SFTP · OneD' +
    'rive / SharePoint…</b>.</li><li><b>Click the tFolderAudit logo / name</b> (top left) to open About.</li><li><b>Version button</b> (always shown, first of the right-hand buttons – next to Administr' +
    'ator): <b>green</b> = latest version · <b>orange</b> = an update is available (<i>1.0.25 available</i>), downloading, or downloaded and waiting for a restart · <b>red</b> = the version in use is <b>' +
    'outdated</b> (a newer one has been out for 30 days, or it is 2+ releases behind) · dark = not checked yet. Clicking does the right thing: About, the update window (what&#x27;s new + Update now), rest' +
    'art into the new version, or check now.</li><li>The top bar also has the language button, font size <b>Aa</b> (language / font size changes <b>apply instantly</b>, no restart – scan results, the ope' +
    'n tab and running tasks such as scans, copies and folder watching are kept; if a dialog is open, it applies as soon as the dialog closes), <b>Guide</b> (F1 – opens the section for the current tab), ' +
    '<b>ⓘ</b> About &amp; Pro activation and <b>Settings</b> (Ctrl+, – far right).</li><li>Each scan saves a small summary on this computer for later comparison (trend, growth / shrink).</li></ul>' + #10 +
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
    '<p>Three sub-tabs: <b>By file type</b>, <b>By file age</b> (with a storage map, export as shown) and <b>By owner</b>.</p>' + #10 +
    '<h3 id="types">By file type</h3>' + #10 +
    '<figure><img src="{IMG}types.png" alt="By file type" onerror="this.parentNode.remove()"><figcaption>By file type</figcaption></figure>' + #10 +
    '<p>Size and file count by category (documents, images, video, audio, archives &amp; backups, source code…) and by extension. Open a category to see its extensions; right-click to filter the tree by ' +
    'that type.</p>' + #10 +
    '<h3 id="ages">By file age</h3>' + #10 +
    '<p>Size by last-modified date (under 30 days, 1–6 months, 6–12 months, 1–2 years, 2–5 years, over 5 years) – for archiving plans or cleaning up old data. The &quot;old file&quot; threshold i' +
    's set in the report profile.</p>' + #10 +
    '<h3 id="owners">By owner</h3>' + #10 +
    '<p>Who uses how much space: click <b>Read owners</b> – reads the owner of every file in the scan (in the background; slow on large folders / network drives). Table: owner, size, %, files, cost / yea' +
    'r (when Storage cost is on). <b>Unknown accounts (orphaned SIDs)</b> are shown in orange – <b>Fix unknown accounts…</b> opens Permissions › Back up &amp; repair permissions. Export CSV.</p>' + #10 +
    '<h2 id="findgrp">Find files</h2>' + #10 +
    '<h3 id="quick">Quick search</h3>' + #10 +
    '<figure><img src="{IMG}quick.png" alt="Quick search" onerror="this.parentNode.remove()"><figcaption>Quick search</figcaption></figure>' + #10 +
    '<p>Search by <b>name</b> across whole drives with results as you type – <b>no scan needed</b> (&quot;Everything&quot;-style). Open it with <b>Ctrl+Shift+F</b>.</p>' + #10 +
    '<ul><li>Windows + <b>NTFS</b> drive + running <b>as administrator</b>: reads the MFT directly via the USN change journal – seconds for a million files, then keeps itself up to date from the journal ' +
    '(new / renamed / deleted files show up at once). Other drives (FAT, exFAT, network), no admin rights, Linux / NAS: walks the folders once and keeps the index in memory (click <b>Rebuild index</b> to r' +
    'e-read).</li><li>Scope: <b>All hard drives</b> or one drive. Only names are indexed – size and modified time are read for the shown results only. Files with several names (hard links, e.g. system fi' +
    'les in <code class="s">System32</code> that also live in <code class="s">WinSxS</code>) show one path when read via the MFT.</li><li>Syntax (the <b>?</b> button): <code class="s">contract</code> (all ' +
    'words, case-insensitive, accents optional) · <code class="s">&quot;monthly report&quot;</code> (exact phrase) · <code class="s">*.bak</code>, <code class="s">~$*</code> (name patterns) · <code clas' +
    's="s">ext:pdf,docx</code> · <code class="s">path:Accounting</code> · <code class="s">folder:</code> / <code class="s">file:</code> · <code class="s">size:&gt;1gb</code>, <code class="s">size:&lt;10' +
    'kb</code> · <code class="s">modified:&gt;2026-01-01</code> · <code class="s">!temp</code> (exclude).</li><li>Right-click a result: <b>Open</b>, <b>Open containing folder</b>, <b>Copy path</b>, <b>Sc' +
    'an the size of this folder</b>.</li><li>Unlike <b>By conditions</b> next to it (which filters the <i>scan result</i> – folder sizes, attributes, file age…), Quick search finds names on whole drive' +
    's without scanning first.</li></ul>' + #10 +
    '<h3 id="find">By conditions</h3>' + #10 +
    '<figure><img src="{IMG}findq.png" alt="Find files by conditions" onerror="this.parentNode.remove()"><figcaption>Find files by conditions</figcaption></figure>' + #10 +
    '<p>Searches the scan result (no extra disk reads): name / exclude name (<code class="s">* ?</code> patterns), extension, containing folder, size, modified date, attributes (hidden, system, read-only, ' +
    'online-only…) – all conditions must match.</p>' + #10 +
    '<ul><li>10 built-in sets (Outlook .pst, large videos, files older than 1 year…); <b>Save</b> your own sets.</li><li>Type the short syntax directly, e.g. <code class="s">ext=pst,ost; size&gt;=1GB; ag' +
    'e&gt;=365</code> (same as the <code class="s">--find</code> command-line option).</li><li>Right-click a result: open, show in Explorer, copy path, delete… Export PDF / HTML / CSV.</li></ul>' + #10 +
    '<h3 id="ftype">By format</h3>' + #10 +
    '<p>Lists files by <b>group</b>: Video, Images, Music &amp; audio, Documents, Spreadsheets, Presentations, PDF, E-books, Archives, Disk images &amp; ISO, Backups, Email, Databases, Programs &amp; insta' +
    'llers, Scripts &amp; shortcuts, Source code, Fonts, Design &amp; CAD.</p>' + #10 +
    '<ul><li><b>Basic (free)</b>: by file extension, straight from the scan – no file is read. Minimum size, filter by name / folder, sort by column, CSV export.</li><li><b>Detect real type (PRO)</b>: re' +
    'ads the first 64 KB of each file and identifies it by its content signature (like <code class="s">file</code> / libmagic) – finds files whose <b>extension was changed</b> or that have <b>no extensio' +
    'n</b>. Status of each file: - <b>Wrong extension</b> – e.g. <code class="s">movie.dat</code> is really an MP4 video, <code class="s">report.xlsx</code> is really a Word document. - <b>No extension</' +
    'b> – the type is known but the name has no extension. - <b>Disguised – dangerous</b> – a program / script with an image or document extension (<code class="s">invoice.jpg</code> is an exe), a do' +
    'uble extension (<code class="s">invoice.pdf.exe</code>), a right-to-left override character in the name. Do not open it – check it with your antivirus. - <b>Content does not match extension</b> – ' +
    '<code class="s">.docx</code>, <code class="s">.jpg</code>, <code class="s">.pdf</code>… but the content is not that type: a damaged file; random-looking content may mean it was <b>encrypted by ranso' +
    'mware</b>.</li><li><b>Show</b> filters by status (default <i>Issues</i> when <i>All groups</i> is selected). <b>Info</b> column: images – size, date taken, camera (EXIF); video – frame size, durat' +
    'ion (MP4 / MOV / AVI).</li><li><b>Fix extensions…</b> renames <i>Wrong extension</i> / <i>No extension</i> files to the right extension (<code class="s">movie.dat</code> → <code class="s">movie.mp' +
    '4</code>) – rename only, logged in <code class="s">type-log\</code>, right-click › <i>Undo the last extension fix</i>. Never renames to a program extension; disguised files are not fixed and canno' +
    't be opened from here.</li><li>Results are cached (<code class="s">typecache.tsv</code>) – later runs only read new / changed files; online-only cloud files are skipped (no download is triggered).</' +
    'li></ul>' + #10 +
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
    '<p><b>Modes</b> (PRO – no content is read, only name, size and date from the scan, so they are very fast):</p>' + #10 +
    '<ul><li><b>Same name</b> – same file name in different folders (ignoring case and Vietnamese accents); flags <i>same size</i> (likely duplicates) or <i>different size</i>.</li><li><b>Similar names</' +
    'b> – removes accents, separators and copy suffixes (<code class="s">Copy</code>, <code class="s">(1)</code>, <code class="s">final</code>, <code class="s">_v2</code>…) and compares name similarity' +
    ' within the same extension; set <b>Similar ≥</b> (default 85%).</li><li><b>Backup / version series</b> – same base name, different timestamp (<code class="s">accounting_2026-12-01.bak</code>, <cod' +
    'e class="s">site_20261201_2300.zip</code>, <code class="s">01-12-2026</code>…) or version number (<code class="s">_v2</code>, <code class="s">(3)</code>, <code class="s">.001</code>, <code class="s"' +
    '>.bak</code>). The timestamp comes from the name, otherwise the modified date. <b>Retention policy</b>: N newest · copies from N days (min. M) · GFS (newest per day / week / month / year) – type y' +
    'our own, change it any time without searching again; copies <b>outside the policy</b> can be cleaned up. <b>Backup health</b> warns about a stale newest copy, missing backups and unusually small copie' +
    's. Each folder is its own series by default – tick <i>Merge series across folders</i> to merge.</li><li><b>Sort</b> groups: most wasted · name · file size · newest · most copies · path. Right-c' +
    'lick › <b>Not a duplicate</b> hides a group (it won&#x27;t show again – <code class="s">dup-ignore.txt</code>).</li><li>Name-based groups may differ in content → only <b>Quarantine</b> / <b>Recy' +
    'cle Bin</b>; size &amp; modified date are re-checked right before acting.</li><li>Scheduled runs: <b>Settings › Schedules &amp; tasks › New schedule › Check backup series</b> (report + <i>Backup' +
    ' health</i> email alert).</li></ul>' + #10 +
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
    ' <i>full</i>, choose columns / accounts / folders, with preview. <b>Report details…</b> sets title, document number, recipient, classification; <b>Unbranded report</b> (PRO) removes tFolderAudit bra' +
    'nding.</li><li>If the same root has been scanned for size, folder headers also show the size of each branch.</li></ul>' + #10 +
    '<p>The <b>Permissions</b> tab has 4 sub-tabs: <b>Permission matrix</b> (above) · <b>Access check</b> · <b>Temporary access</b> · <b>Back up &amp; repair permissions</b>.</p>' + #10 +
    '<h3 id="access">Access check</h3>' + #10 +
    '<figure><img src="{IMG}access.png" alt="Access check" onerror="this.parentNode.remove()"><figcaption>Access check</figcaption></figure>' + #10 +
    '<p>&quot;Why can&#x27;t this person open the folder?&quot; – type or <b>pick the account</b> (▾ button: recently used, already has access to the folder, built-in groups, this computer&#x27;s accou' +
    'nts; type 2+ letters to search Active Directory) – user or group: <code class="s">COMPANY\lan.nguyen</code>, <code class="s">lan.nguyen</code>, a group name – and the <b>folder</b>, click <b>Why i' +
    's access denied?</b>. Right-click a folder in the tree › <i>Access check…</i> opens this tab too.</p>' + #10 +
    '<ul><li>tFolderAudit computes <b>effective access</b> like Windows&#x27; <i>Effective Access</i> tab: all of the user&#x27;s groups (including nested AD groups, Everyone, Authenticated Users), <b>shar' +
    'e</b> permissions (when accessed through <code class="s">\\server\share</code> – or a local share containing the folder) and <b>NTFS</b> permissions, taking the overlap.</li><li>Verdict: <i>Full con' +
    'trol / Modify / Read only / No access</i> + <b>what blocks it</b>: share permissions lower than NTFS · a <b>Deny</b> entry of which group (inherited from which folder) · no permission entry at all ' +
    '· the folder <b>blocks inheritance</b>. The table lists every entry that applies to the user (layer, allow / deny, rights, account / group, inherited from) and the user&#x27;s groups.</li><li>Quick f' +
    'ix: <b>Grant Read… / Grant Modify…</b> (adds exactly one entry, logged in <code class="s">perm-fix-log.csv</code>) or <b>Grant temporarily…</b> (PRO). Prefer granting a department <b>group</b> i' +
    'nstead of individuals.</li><li>Linux / NAS: uses the uid + groups (<code class="s">id</code> command) against POSIX ACLs / owner – group – others. Free.</li></ul>' + #10 +
    '<h3 id="tempaccess">Temporary access</h3>' + #10 +
    '<figure><img src="{IMG}tempaccess.png" alt="Temporary access" onerror="this.parentNode.remove()"><figcaption>Temporary access</figcaption></figure>' + #10 +
    '<p>Grant access <b>with an expiry date</b> (e.g. a 7-day audit, a 2-week stand-in): folder, account, <b>Read / Modify</b>, duration (1 – 90 days), reason → <b>Grant temporary access</b>.</p>' + #10 +
    '<ul><li>When it expires tFolderAudit <b>revokes exactly the entry it added</b> (other permissions untouched): the <i>Revoke temporary access</i> schedule runs every hour (created automatically in Sett' +
    'ings › Schedules &amp; tasks); opening the tab also revokes overdue entries. Email reminder 1 day before (if email is set up).</li><li>List: folder, account, access, from – expires, time left, sta' +
    'te, granted by, reason; <b>Revoke now…</b>, <b>Extend 7 days</b>, <i>Show revoked entries too</i>. Every grant / revoke is logged. PRO.</li></ul>' + #10 +
    '<h3 id="denied">Denied during scan</h3>' + #10 +
    '<p>Folders / files whose access was denied (<i>Access denied</i>) or that failed during the scan (broken path, locked) with the reason. Many <i>Access denied</i> rows → scan again with <b>Run as adm' +
    'inistrator</b>, or use <b>Access check</b> to see where the account is blocked.</p>' + #10 +
    '<h3 id="review">Access review</h3>' + #10 +
    '<figure><img src="{IMG}review.png" alt="Access review" onerror="this.parentNode.remove()"><figcaption>Access review</figcaption></figure>' + #10 +
    '<p>Periodic user access review (ISO/IEC 27001 A.5.18): the owner of each data group confirms who keeps access and who must be revoked – best done every quarter.</p>' + #10 +
    '<ol><li><b>New review campaign</b>: reads the folder permissions of every <b>data group</b> (no groups → pick the shared data folder, each subfolder is a group) – one row per account / group: high' +
    'est access, granted directly or inherited, Deny. <b>Unknown</b> or <b>disabled</b> accounts are pre-marked REVOKE.</li><li><b>Send to owners…</b> (PRO): each group goes to the group&#x27;s recipient' +
    's (Settings › Email &amp; alerts › Recipients by data group) with a CSV file – the owner fills the <i>Decision</i> column with <b>KEEP</b> (GIỮ) or <b>REVOKE</b> (THU HỒI) and sends it back.' +
    '</li><li><b>Import filled files…</b> (several at once) – or right-click rows › KEEP / REVOKE inside the app.</li><li><b>Revoke the REVOKE rows…</b> (PRO): <b>backs up the folder permissions</b' +
    '> first, then removes the account&#x27;s explicit entries. <b>Inherited</b> access is not removed here – it is flagged to be revoked on the parent folder (where it was granted).</li><li><b>Minutes' +
    '…</b>: HTML minutes (print / save PDF) – per group, decision, who decided, when, result, signature lines.</li></ol>' + #10 +
    '<p><b>Review schedule…</b> (PRO): starts a new campaign and mails the owners every 3 / 6 / 12 months. Command line: <code class="s">--access-review</code>, <code class="s">--access-review-import</co' +
    'de>, <code class="s">--access-review-apply</code>, <code class="s">--access-review-minutes</code>.</p>' + #10 +
    '<h3 id="permfix">Back up &amp; repair permissions</h3>' + #10 +
    '<figure><img src="{IMG}permfix.png" alt="Back up &amp; repair permissions" onerror="this.parentNode.remove()"><figcaption>Back up &amp; repair permissions</figcaption></figure>' + #10 +
    '<p>Three sub-tabs – for when folder permissions were changed by mistake, before moving data to a new server, or on &quot;Access denied&quot;.</p>' + #10 +
    '<ul><li><b>Permission backup</b>: saves owner + permission list (ACL) of the whole folder tree (optionally files too, plus SACL – needs admin rights) into 2 files: <code class="s">.tfaacl</code> (tF' +
    'olderAudit reads, compares, restores it) and <code class="s">.icacls</code> – restorable with the built-in Windows command on a machine without tFolderAudit: <code>icacls &quot;&lt;parent of the roo' +
    't&gt;&quot; /restore &quot;&lt;file&gt;.icacls&quot;</code>. Linux: POSIX ACLs via <code class="s">getfacl</code> (restore with <code class="s">setfacl --restore</code>). The <b>recent backups</b> lis' +
    't – double-click to restore. <b>Schedule…</b> (PRO): a daily <i>Permission backup</i> job that keeps several copies.</li><li><b>Restore permissions</b>: choose a backup, <b>Compare with current</b' +
    '> (which items differ: current ↔ in the backup), then <b>Restore permissions…</b> – only differing items are written, parents before children. <i>Restore into</i> another folder after moving the' +
    ' data to another drive / machine; optionally restore the owner too.</li><li><b>Repair permissions</b> (Windows / NTFS): <b>Enable inheritance</b> (folder blocking inheritance) · <b>Reset permissions ' +
    'of all children to the parent</b> (like <code class="s">icacls /reset /t</code> – PRO) · <b>Remove unknown accounts</b> (permissions of deleted accounts, shown as <code class="s">S-1-5-21-…</code' +
    '>) · <b>Take ownership</b> (owner → Administrators + Full control for Administrators, like <code class="s">takeown</code> + <code class="s">icacls /grant</code>). <b>Dry run</b> lists what would ch' +
    'ange; <b>Repair permissions…</b> always <b>backs up</b> the current permissions first (<code class="s">perm-backups</code> in the config folder) – <b>Undo last repair</b> restores that backup. Eve' +
    'ry change is logged to <code class="s">perm-fix-log.csv</code>. Whole-tree changes are refused on system folders (Windows, Program Files, ProgramData) and drive roots.</li><li>Free: backup, restore, r' +
    'epairing a single folder. PRO: <b>Include subfolders</b>, reset, scheduled permission backups, MCP <code class="s">perm_fix</code>.</li></ul>' + #10 +
    '<h2 id="sec">Security</h2>' + #10 +
    '<p>Two sub-tabs: <b>Security findings</b> (read-only) and <b>Ransomware canaries</b>.</p>' + #10 +
    '<figure><img src="{IMG}security.png" alt="Security tab" onerror="this.parentNode.remove()"><figcaption>Security tab</figcaption></figure>' + #10 +
    '<p><b>Security findings</b> – a quick check runs from the scan result (no extra disk reads); <b>Deep check</b> reads more (in the background, some items need administrator rights). Select a group / ' +
    'row for its meaning and recommendation. Findings are hints to investigate – false positives are possible.</p>' + #10 +
    '<ul><li><b>Ransomware</b> signs: extensions of known families, ransom-note files, many documents with the same odd extension added, many files modified within one hour.</li><li><b>EFS encryption</b> (' +
    'high if there is no recovery agent), <b>CLSID-disguised folders</b>, <b>alternate data streams (ADS)</b>, <b>owners</b> that are deleted accounts, <b>hidden</b> files / folders, over-long paths, inval' +
    'id names, links, compressed / sparse / cloud files.</li><li><b>Access auditing (SACL)</b> (deep check, needs administrator): audit entries of the folders, compared with the computer&#x27;s <i>Audit Fi' +
    'le System</i> policy.</li><li>Export HTML / CSV.</li></ul>' + #10 +
    '<h3 id="canary">Ransomware canaries</h3>' + #10 +
    '<figure><img src="{IMG}canary.png" alt="Ransomware canaries" onerror="this.parentNode.remove()"><figcaption>Ransomware canaries</figcaption></figure>' + #10 +
    '<p>Detect ransomware <b>as soon as it starts encrypting</b>, before it reaches all data: place <b>canary files</b> (honeyfiles) in important shared folders – 2 files per folder, named to sort <b>fir' +
    'st</b> and <b>last</b> (ransomware usually encrypts in name order). Real users never need them; a canary that is <b>modified, deleted or renamed</b> (odd extension added) raises the alarm.</p>' + #10 +
    '<ul><li><b>Place canaries</b> / <b>Remove</b> / <b>Re-arm</b> (after the incident is handled) / <b>Check now</b>. While the app is open it checks every 15 seconds and shows an alarm window + log (even' +
    ' on other tabs) – free.</li><li><b>Urgent email</b> (PRO): to the normal recipients + the <i>urgent alert</i> recipients (Settings › Email &amp; alerts).</li><li><b>Disconnect the suspect&#x27;s S' +
    'MB sessions</b> (PRO, Windows, administrator on the server): the user holding the canary / most files open for writing on the server loses all share connections – stopping the encryption from spread' +
    'ing. <b>Disconnect suspect</b> does it by hand.</li><li><b>Watch continuously (app closed)…</b> (PRO): a background schedule every hour, each run watches for 59 minutes (checks every 30 seconds).</l' +
    'i><li>When the alarm fires: unplug the suspect computer, pause the shares, check <b>Shadow Copies</b> / backups (Drives › Overview).</li><li>Command line: <code class="s">--canary-place</code>, <cod' +
    'e class="s">--canary-check</code> (exit code 3 = tripped), <code class="s">--canary-watch &lt;minutes&gt;</code>, <code class="s">--canary-list</code>, <code class="s">--canary-rearm</code>, <code cla' +
    'ss="s">--canary-remove</code>. AI assistant tool: <code class="s">ransomware_canaries</code>.</li></ul>' + #10 +
    '<h2 id="vol">Drives</h2>' + #10 +
    '<p>Four sub-tabs: <b>Drive overview</b> · <b>Recent growth</b> · <b>Disk health</b> · <b>Recycle Bin</b>.</p>' + #10 +
    '<figure><img src="{IMG}volume.png" alt="Drives tab" onerror="this.parentNode.remove()"><figcaption>Drives tab</figcaption></figure>' + #10 +
    '<p><b>Drive overview</b> (Windows): the drive / server holding the selected folder (for <code class="s">\\server\share</code> the server is queried – needs administrator rights). Click <b>Check</b>.' +
    '</p>' + #10 +
    '<ul><li><b>BitLocker</b>: status, algorithm, protectors – warns about unencrypted data drives or missing recovery passwords.</li><li><b>Shadow Copy / VSS</b>: number of copies, oldest / newest. NTFS' +
    ' and FSRM <b>quotas</b>.</li><li>Top: <b>Needs attention</b> (severity, area, finding, recommendation – shares included); below: the drive table.</li></ul>' + #10 +
    '<h2 id="shares">Shared folders</h2>' + #10 +
    '<figure><img src="{IMG}shares.png" alt="Shared folders" onerror="this.parentNode.remove()"><figcaption>Shared folders</figcaption></figure>' + #10 +
    '<p>Like Windows <i>Computer Management › Shared Folders</i>, sharing the same <b>Check</b> as Drives › Overview:</p>' + #10 +
    '<ul><li><b>Shares &amp; effective access</b>: SMB shares; network access = the stricter of share and NTFS permissions at the share root.</li><li><b>SMB sessions</b>: computer, user, open files, connec' +
    'ted / idle time.</li><li><b>Open files</b> (listing only): files open over the network by folder, who opened them, mode, locks.</li><li><b>File locks</b>: apps / services holding files on this compute' +
    'r.</li></ul>' + #10 +
    '<h3 id="growth">Recent growth</h3>' + #10 +
    '<figure><img src="{IMG}growth.png" alt="Recent growth" onerror="this.parentNode.remove()"><figcaption>Recent growth</figcaption></figure>' + #10 +
    '<p>&quot;Who just filled the drive?&quot; – choose a drive / folder / <code class="s">\\server\share</code> and a period (<b>last hour / 24 hours / 7 days</b>) → <b>Show</b>: <b>new or grown</b> f' +
    'iles grouped by <b>owner</b> (usually the creator) and by <b>folder</b>, plus the largest files – no full rescan.</p>' + #10 +
    '<ul><li>Windows + NTFS drive + administrator: reads the <b>USN change journal</b> – seconds. Network shares, no admin rights, Linux / NAS: walks folders by modified time (slower). The USN journal on' +
    'ly keeps recent changes (limited by its size).</li><li>Right-click a folder in the tree › <i>Recent growth…</i>. Double-click a file = show in Explorer.</li><li>PRO: <b>Scheduled alert…</b> (dai' +
    'ly, email when one person adds more than N GB), <b>Export HTML…</b>. Viewing is free.</li></ul>' + #10 +
    '<h3 id="disk">Disk health</h3>' + #10 +
    '<figure><img src="{IMG}disk.png" alt="Disk health" onerror="this.parentNode.remove()"><figcaption>Disk health</figcaption></figure>' + #10 +
    '<p>The <b>Disk health</b> sub-tab reads S.M.A.R.T. of every physical disk (HDD, SATA SSD, NVMe, USB disks if the enclosure supports it) – <b>read-only</b>, no self-test, nothing is written to the di' +
    'sk. Windows needs <b>administrator rights</b>; Linux / NAS needs <code class="s">smartctl</code> (smartmontools package) and root.</p>' + #10 +
    '<ul><li>Top table: <b>Health</b> (Good · Needs attention · Danger), volumes (C: D:), model, type, size, <b>life left</b>, temperature, power-on time, <b>data written / warranty write limit (TBW)</b>' +
    ', a <b>plain-language verdict</b> (e.g. &quot;No errors yet but heavily used – plan to replace it within the next 6–12 months&quot;).</li><li>Below: findings of the selected disk (reallocated / pe' +
    'nding sectors, uncorrectable errors, NVMe critical warnings, overheating, unexpected power losses, SATA cable errors…) and the S.M.A.R.T. <b>attribute table</b> (ID, Current, Worst, Threshold, Raw, ' +
    'decoded value, meaning).</li><li><b>Warranty TBW…</b>: TBW comes from tFolderAudit&#x27;s table of manufacturer specs (for reference); enter it yourself for unknown models.</li><li>PRO: <b>trend</b>' +
    ' (TB written per month, % life lost per year), <b>forecast</b> of when the warranty limit / NAND life will be reached, <b>new errors</b> since the previous reading, <b>Export report</b> HTML / CSV, <b' +
    '>Track on a schedule…</b> (a daily &quot;Disk health&quot; schedule that emails you when a disk needs attention / is in danger / gets new errors / nears its warranty limit). Every reading is recorde' +
    'd (also in the free edition), so the history is ready when you activate PRO.</li><li>Disks behind a hardware RAID controller, virtual disks (VMs) or unsupported USB enclosures cannot be read – use t' +
    'he vendor&#x27;s tool.</li></ul>' + #10 +
    '<h3 id="recycle">Recycle Bin</h3>' + #10 +
    '<figure><img src="{IMG}recycle.png" alt="Recycle Bin" onerror="this.parentNode.remove()"><figcaption>Recycle Bin</figcaption></figure>' + #10 +
    '<p>The <b>Recycle Bin</b> sub-tab shows how much each drive&#x27;s Recycle Bin holds (size, item count, oldest item) – Windows (<code class="s">$Recycle.Bin</code>), Linux (Trash) and NAS share recy' +
    'cle bins (<code class="s">#recycle</code>, <code class="s">@Recycle</code>, <code class="s">.recycle</code>). The drive bar at the top also shows <i>&quot;Recycle Bin 12.4 GB&quot;</i>; in the folder ' +
    'tree <code class="s">$Recycle.Bin</code> / <code class="s">#recycle</code> appear as &quot;Recycle Bin (…)&quot;.</p>' + #10 +
    '<ul><li>Item list: name, original location, deletion date, size – filter <i>In the Recycle Bin for more than 7 / 14 / 30 / 60 / 90 days</i> (PRO).</li><li><b>Restore</b> puts items back where they w' +
    'ere (an existing name gets &quot;(restored N)&quot;). <b>Delete permanently…</b> the selected items.</li><li><b>Empty Recycle Bin…</b> asks for confirmation (drive, owner, how many items / GB, <i>' +
    'cannot be undone</i>); select a row above to empty only that Recycle Bin; pick an age filter to delete only old items. Every emptying / restore is logged in <code class="s">recycle-log.csv</code> (con' +
    'fig folder).</li><li>PRO: <b>Every user</b> (every account on the computer – needs administrator rights; other users&#x27; item names are not listed by default for privacy, only counts &amp; sizes; ' +
    'emptying someone else&#x27;s bin needs an extra confirmation), <b>server / NAS</b> (path box – <code class="s">\\fs01\Data</code> reads the server&#x27;s local Recycle Bin via <code class="s">\\fs01' +
    '\D$</code>; deleting over SMB does <b>not</b> use the Recycle Bin), age filter, <b>Schedule…</b> (an <i>Empty Recycle Bin</i> schedule: items older than N days, weekly), alerts when a drive&#x27;s R' +
    'ecycle Bin gets too large.</li><li><b>Clean other junk…</b> opens <b>tCleanKit</b> (tinsoftware&#x27;s cleanup app – temp files, browser caches, Windows Update, Zalo, AI &amp; developer caches; pr' +
    'eview, quarantine, undo). In the folder tree, right-click a junk / cache folder (Temp, Cache, <code class="s">node_modules</code>, <code class="s">.ollama</code>, Zalo…) › <b>Clean with tCleanKit' +
    '…</b> opens the matching tCleanKit tab. If tCleanKit is missing, tFolderAudit offers to download &amp; install it.</li></ul>' + #10 +
    '<h2 id="tools">Tools</h2>' + #10 +
    '<p>Six tools – the ones that <b>change data / permissions</b> always offer a <b>Dry run</b> to see the plan first, ask again with a summary before acting, log every operation and can be reverted wit' +
    'h <b>Undo</b>.</p>' + #10 +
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
    '-256 verification (PRO), keep overwritten copies. On Windows robocopy is used when possible (multi-threaded).</li><li>Save jobs; selecting several jobs = a queue; <b>Schedule…</b> (PRO) opens <b>Set' +
    'tings › Schedules &amp; tasks</b> with the selected job.</li></ul>' + #10 +
    '<h3 id="org">Organize by rules</h3>' + #10 +
    '<figure><img src="{IMG}organize.png" alt="Organize files by rules" onerror="this.parentNode.remove()"><figcaption>Organize files by rules</figcaption></figure>' + #10 +
    '<p><b>IF – AND / OR – THEN</b> rule sets for one or more folders (e.g. Downloads).</p>' + #10 +
    '<ul><li>Conditions: name, extension, category, size, modified / created date, path, attributes. Actions: move / copy to a folder, rename, quarantine, Recycle Bin, leave as is. Destinations use pattern' +
    's such as <code class="s">{year} {month} {category}…</code>. Each file follows the first matching rule.</li><li>Built-in presets: sort by type, photos &amp; videos by year/month, old files → Archi' +
    've, old temp files → Recycle Bin.</li><li>Run manually (free), <b>Schedule…</b> (opens Settings › Schedules &amp; tasks) or <b>Watch folders</b> (PRO – runs in the background from the system t' +
    'ray).</li></ul>' + #10 +
    '<h3 id="cmp">Compare folders</h3>' + #10 +
    '<figure><img src="{IMG}cmp.png" alt="Compare folders" onerror="this.parentNode.remove()"><figcaption>Compare folders</figcaption></figure>' + #10 +
    '<p>Compares <b>A ↔ B</b> (read-only) by name + size + modified date; by byte content or NTFS permissions (PRO); or verifies against a previously exported <b>SHA-256 manifest</b> (match / modified / ' +
    'missing / new).</p>' + #10 +
    '<ul><li>Filter by status, sort by column, export HTML / CSV.</li><li><b>Verdict</b> right below the info line: <b>COMPLETE</b> (green – every file of A is in B; states whether contents match byte fo' +
    'r byte or only name + size + modified date) or <b>INCOMPLETE</b> (amber – how many files are only in A, different, read errors). Files only in B do not affect the verdict. The HTML report includes t' +
    'he verdict – use it as <i>reconciliation evidence</i> before deleting the originals.</li><li>When comparing contents, files with <b>identical contents and only a different modified date</b> (copies ' +
    'that did not keep the date) count as Same.</li><li><b>Search anywhere in B</b> (PRO): files only in A / different are matched byte for byte against every folder of B – for when B was reorganized (e.' +
    'g. <code class="s">Photos\2024</code> → <code class="s">Archive\Photos</code>). Status <b>In B (elsewhere)</b>, the <i>Differences</i> column shows the path in B. Always compares contents.</li><li><' +
    'b>Copy missing…</b> opens <i>Copy &amp; move</i> with exactly the items found only in A.</li><li><b>Delete from A files already in B…</b> (PRO) – free up A after saving it to B: only files <b>ve' +
    'rified byte for byte</b> against the copy in B are processed (needs <i>Compare contents</i> or <i>Search anywhere in B</i>). Choose <b>Move to quarantine</b> (undoable) · <b>Recycle Bin</b> (local dr' +
    'ives only) · <b>Delete permanently</b>; the critical warning dialog needs a confirmation tick (permanent delete: type the file count). Right before each file, both sides are re-read and compared – ' +
    'files just changed, locked, missing from B or system files are skipped; <b>B is never touched</b>. With an INCOMPLETE verdict you are asked again (only verified files are processed, the rest stays). R' +
    'efused when A and B are nested. Empty folders on processed paths are removed; log in <code class="s">cmp-log\</code>. <b>Undo a quarantine run…</b> is on the same button.</li></ul>' + #10 +
    '<h3 id="migrate">File server migration</h3>' + #10 +
    '<figure><img src="{IMG}migrate.png" alt="File server migration" onerror="this.parentNode.remove()"><figcaption>File server migration</figcaption></figure>' + #10 +
    '<p>Move data to a new server / NAS in <b>7 steps</b> – select a step and click <b>Run selected step</b> (or double-click); progress is saved, so you can continue the next day:</p>' + #10 +
    '<ol><li><b>Pre-check</b> (read-only, free): file count, size, free space on the target, paths over 255 characters, invalid names, links (junctions), unreadable folders, shares pointing into the source' +
    ', files open over the network.</li><li><b>Back up permissions</b> (a <code class="s">.tfaacl</code> backup – to restore / compare permissions on the target).</li><li><b>Copy</b>: Windows <code>roboc' +
    'opy /E /COPY:DATSO /DCOPY:DAT /MT:16</code> (as administrator also <code class="s">/COPY:DATSOU /B</code>; keeps permissions, owner, timestamps); Linux <code class="s">rsync -aAXH</code>. Own log.</li' +
    '><li><b>Delta sync</b>: run again right before cutover (outside working hours) – copies changes only.</li><li><b>Verify</b>: file count, size, files missing / different size / extra on the target; t' +
    'arget permissions vs. the backup.</li><li><b>Cutover shares</b>: PowerShell <code class="s">New-SmbShare</code> commands to recreate the shares on the target (copied) + notes on turning off old shares' +
    ', updating DFS / drive mappings.</li><li><b>Record</b>: printable HTML (steps, results, differences, signature boxes).</li></ol>' + #10 +
    '<p>Steps 2 – 7 are PRO.</p>' + #10 +
    '<h3 id="usbfix">Recover hidden files (USB)</h3>' + #10 +
    '<figure><img src="{IMG}usbfix.png" alt="Recover hidden files (USB)" onerror="this.parentNode.remove()"><figcaption>Recover hidden files (USB)</figcaption></figure>' + #10 +
    '<p>USB stick / memory card hit by the <b>&quot;shortcut virus&quot;</b>: folders and files vanish, only shortcuts with the same names remain (clicking them runs the virus).</p>' + #10 +
    '<ul><li>Choose the USB drive (removable drives are listed) or any folder → <b>Check</b> (read-only): folders / files set <i>Hidden + System</i> (real system folders are skipped), <b>fake shortcuts</' +
    'b> (named like a hidden folder, or running <code class="s">cmd</code>, <code class="s">wscript</code>, <code class="s">rundll32</code>, <code class="s">powershell</code>, <code class="s">.vbs</code>, ' +
    '<code class="s">.js</code>…), <code class="s">autorun.inf</code>, scripts at the drive root. Items to quarantine are pre-ticked.</li><li><b>Unhide hidden files</b>: removes the Hidden / System / Rea' +
    'd-only attributes (like <code class="s">attrib -h -s -r /s /d</code>). <b>Quarantine selected…</b>: moves fake shortcuts / <code class="s">autorun.inf</code> / scripts into a quarantine folder (<cod' +
    'e class="s">usb-fix</code> in the config folder, renamed <code class="s">.quarantine</code> – cannot run), <b>never deleted</b>. <b>Undo last fix</b> puts everything back.</li><li>tFolderAudit is <b' +
    '>not an antivirus</b> – after recovering, click <b>Open Windows Security</b> to scan the USB. Free.</li></ul>' + #10 +
    '<h2 id="export">Export report</h2>' + #10 +
    '<figure><img src="{IMG}export.png" alt="Export report" onerror="this.parentNode.remove()"><figcaption>Export report</figcaption></figure>' + #10 +
    '<p>The <b>Export report</b> button (Ctrl+E) – a full report following the selected <b>report profile</b>: HTML, PDF (fonts embedded, no PDF printer needed), CSV.</p>' + #10 +
    '<ul><li>Live <b>preview</b> on the right, updated as you change profile / options; <i>Open in browser</i> = the HTML version.</li><li><b>Split by data group</b>: one report per group (or per group of ' +
    'groups) plus a summary, or a single file with several parts.</li><li><b>Include permissions</b>, <b>Include size by owner</b>, <b>Include SHA-256 manifest</b> (PRO) – slow parts, read only when expo' +
    'rting.</li><li>The ▸ arrow next to the button: export the current tab as shown, folder tree diagram, <b>Scan schedule &amp; email reports…</b> (PRO – opens Settings › Schedules &amp; tasks wit' +
    'h a new schedule for the folder being viewed).</li><li><b>File server handover document…</b> (arrow ▸): one printable HTML page for whoever takes over – drives (size, BitLocker, Shadow Copy, quo' +
    'tas), shares &amp; share permissions, FSRM quotas, main folders (size, owner, explicit permissions, blocked inheritance, a <i>Responsible person</i> column to fill in), tFolderAudit schedules &amp; ta' +
    'sks, active temporary access, estimated cost and handover notes.</li></ul>' + #10 +
    '<h2 id="profiles">Report profile</h2>' + #10 +
    '<figure><img src="{IMG}profiles.png" alt="Report profiles" onerror="this.parentNode.remove()"><figcaption>Report profiles</figcaption></figure>' + #10 +
    '<p>Named report settings: <i>Detailed for IT</i>, <i>Executive summary</i>, <i>Cleanup &amp; archiving</i>, <i>By department</i> + your own.</p>' + #10 +
    '<ul><li>Choose report sections, tree depth, top N, old-file threshold, full-drive warning threshold, <b>scope</b> (everything / data groups only), data groups.</li><li><b>Doc no., date…</b>: title, ' +
    'period, document number, recipient, classification, organisation, author, logo; patterns <code class="s">{month}</code>, <code class="s">{year}</code>…</li><li><b>Layout…</b>: fonts, sizes, paper,' +
    ' margins, accent colour – with preview. <b>Unbranded report</b> (PRO): removes tFolderAudit branding.</li></ul>' + #10 +
    '<h2 id="settings">Settings</h2>' + #10 +
    '<figure><img src="{IMG}settings.png" alt="Settings" onerror="this.parentNode.remove()"><figcaption>Settings</figcaption></figure>' + #10 +
    '<p>The <b>Settings</b> tab at the end of the tab bar (gear button · Ctrl+,). Groups on the left, each page scrolls; changes apply immediately:</p>' + #10 +
    '<ul><li><b>View</b>: tree &amp; list, storage map, % of parent, units / decimals.</li><li><b>Scan</b>: folders always skipped, <b>scan history</b> (how many recent scans to keep per folder), source se' +
    'ts, remote connections, experimental features (remote sources – SFTP on Windows uses <code class="s">curl\curl.exe</code> bundled with the portable package).</li><li><b>Email &amp; alerts</b> · <b>' +
    'Schedules &amp; tasks</b> · <b>Report recipients</b> (PRO) – see below.</li><li><b>Context menu</b>: compact / extended tFolderAudit menu, Windows menu, and the <b>t F o l d e r A u d i t ▸</b> m' +
    'enu in Explorer (right-click a folder, drive, folder background or file – Windows 11: <i>Show more options</i>). Turn each command on / off: - Order (separators between groups): <b>Storage scan</b> ' +
    '· <b>Find duplicates</b> · <b>Recent growth</b> ─ <b>Who has this folder open</b> ─ <b>Access check…</b> · <b>Permission matrix</b> · <b>Back up &amp; repair permissions…</b> ─ <b>Copy p' +
    'ath</b> · <b>Copy network path (UNC)</b> · <b>Open command line here ▸</b> ─ <b>Attributes &amp; dates…</b> · <b>Copy / move to…</b> · <b>Delete empty folders…</b> ─ <b>Place ransomwar' +
    'e canaries…</b> (look first – who has it open – permissions – paths &amp; command line – commands that change data – rarely used setup last). - Files only show: <b>Access check…</b> ─ ' +
    '<b>Copy path</b> · <b>Copy network path (UNC)</b> · <b>SHA-256 hash…</b> (paste the vendor&#x27;s hash to compare: MATCH / NO MATCH) ─ <b>Attributes &amp; dates…</b>. - <b>Copy network path (U' +
    'NC)</b>: mapped Z: → <code class="s">\\server\share\…</code>; folders inside a share of this computer → <code class="s">\\computer\share\…</code>. <b>Attributes &amp; dates…</b>: Read-only /' +
    ' Hidden / System / Archive, created / modified / accessed; optionally for all subfolders – only what you changed is applied. <b>Delete empty folders…</b>: lists them and asks; folders with desktop' +
    '.ini / Thumbs.db are kept. - <b>Open command line here ▸</b>: Command Prompt · PowerShell (PowerShell 7 when installed) · Windows Terminal – normal or <b>as administrator</b> (shield icon, UAC p' +
    'rompt); network folders <code class="s">\\server\share</code> work too (Command Prompt maps a temporary drive with <code class="s">pushd</code>). - <b>One window</b>: commands that open a tab (scan, d' +
    'uplicates, permissions, who has it open…) go to the tFolderAudit window already open – a folder inside the scanned tree jumps to that branch without rescanning; selecting several folders and Scan ' +
    '= one combined scan (Multi-source – PRO); while scanning you are asked <i>Stop &amp; scan the new folder / Open a new window / Cancel</i>. <b>Hold Shift</b> = new window; Settings has <i>Always open' +
    ' a new window</i>. Quick commands (copy path, SHA-256, attributes, empty folders, command line) always run on their own. - Computers with the old &quot;Scan with tFolderAudit&quot; item (≤ 1.0.22) s' +
    'witch to the new menu the next time the app opens. Command line / mass deployment: <code>tFolderAudit-cli.exe --explorer-menu on [--off 11hash,14empty]</code> · <code class="s">--explorer-menu off</c' +
    'ode>.</li><li><b>AI assistant (MCP)</b> (PRO): connect Claude Desktop, Claude Code, VS Code, Cursor and ask in plain words (&quot;which folders take the most space?&quot;, &quot;how much can be cleane' +
    'd up?&quot;, &quot;who can write to the Accounting folder?&quot;) – the assistant calls <code class="s">tFolderAudit-cli --mcp</code> (read-only by default), log <code class="s">mcp-log.csv</code>. ' +
    'The <b>Add to every AI assistant on this computer</b> button (and <i>Add / fix</i> · <i>Remove</i> per row: Claude Desktop, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Cod' +
    'ex, LM Studio) writes the right config file. The page also has <b>step-by-step instructions for Claude Desktop</b> (Settings › Developer › Edit Config; if the file already has content, add only <c' +
    'ode class="s">&quot;mcpServers&quot;</code> <b>inside</b> the outer <code class="s">{ }</code> pair with a comma – do not paste a second <code class="s">{ }</code> block), the snippet with your path' +
    ' (Copy button), the Claude Code command and <b>example questions</b>. Details and common errors: CLI guide, section <i>AI assistants</i>.</li><li><b>Linked apps</b>: whether tNetKit and tVideoAuto are' +
    ' on this machine (version, path) – buttons <b>Open</b>, <b>Install / reinstall…</b> (downloads the latest version from the official release page, SHA-256 checked, installs <b>straight into the fol' +
    'der you choose</b> – no extra subfolder; suggested next to tinsoftware apps you already have, e.g. <code class="s">E:\SOFTWARE\tFolderAudit</code> → <code class="s">E:\SOFTWARE\tNetKit</code>, oth' +
    'erwise <code class="s">%LOCALAPPDATA%\tinsoftware\&lt;app&gt;</code>; a folder holding other files offers a subfolder – no admin rights), <b>Choose path…</b> (app kept elsewhere), <b>Move…</b> (' +
    'when installed: moves its whole install folder, keeping settings and fixing shortcuts; the app fixes its Explorer menu and schedules on its first start there), <b>About</b>. Drives tab › <i>Find net' +
    'work shared folders with tNetKit…</i> opens tNetKit to pick shares and send them back to tFolderAudit for scanning. - <b>Browser – tKit tinsoftware extension</b> (bottom of the page): <b>CONNECT B' +
    'ROWSERS</b> registers tFolderAudit with Chrome, Edge, Chromium, Brave, Cốc Cốc and Firefox found on this computer (current user only, no admin rights) · <b>Disconnect</b>; the status line shows w' +
    'hich browsers are connected. Install the <i>tKit tinsoftware</i> extension and click <i>Refresh</i> in it: select / right-click a folder path (<code class="s">D:\Data\Accounting</code>, <code class="s' +
    '">\\fs01\Data</code>) or a <code class="s">file:///…</code> link › <b>Open in tFolderAudit</b> (scans, then opens the page straight away – Folder tree by default); the popup has a <b>Clean up Do' +
    'wnloads</b> button (opens <i>Largest files</i> of your Downloads folder, with <i>By file age</i> · <i>Duplicates</i> buttons). The extension only opens the app with the folder you chose – it does n' +
    'ot read files, open network ports or read your browsing history; any deleting / cleaning is done in the tFolderAudit window. After <b>Move…</b> of the install folder the registration points to the n' +
    'ew place automatically.</li><li><b>License &amp; updates</b>: Pro status, Activate Pro, Buy a license, automatic updates, check for updates. Automatic updates work on Windows and Linux: the <code clas' +
    's="s">.tar.gz</code> edition replaces its files in the background; the <code class="s">.deb</code> edition asks for the administrator password and installs with apt. <b>Install folder</b> of tFolderAu' +
    'dit + <b>Open folder</b> · <b>Move…</b>: copies the whole install folder (settings, license, portable data) to the new location, reopens the app there and deletes the old one; Desktop / Start menu ' +
    'shortcuts, the Explorer context menu, schedules (Task Scheduler), AI assistants (MCP) and start-with-Windows are updated. Schedules running under an account with a password: open Schedules &amp; jobs ' +
    '› Edit › Save. Installs under Program Files keep settings in <code class="s">%APPDATA%</code> – those are not moved.</li></ul>' + #10 +
    '<h3 id="cost">Storage cost</h3>' + #10 +
    '<p>Enter the <b>price per TB per month</b> (₫, USD…) and <b>copies kept</b> (1 primary + number of backups) → tFolderAudit turns storage into <b>money per year (estimate)</b>: in the summary bar' +
    ', the <i>Cost/year</i> column of Data groups, Duplicates (<i>costs ≈ …</i>), Recent growth and the File server handover document – for management reports. Empty = no money shown. CLI: <code>--co' +
    'st-set &lt;price&gt; [--copies N] [--currency ₫]</code>.</p>' + #10 +
    '<h3 id="mail">Email &amp; alerts</h3>' + #10 +
    '<figure><img src="{IMG}mail.png" alt="Email &amp; alerts" onerror="this.parentNode.remove()"><figcaption>Email &amp; alerts</figcaption></figure>' + #10 +
    '<ul><li>Mail server: pick a preset (Gmail, Microsoft 365, …) or <b>Microsoft 365 – send via Microsoft Graph</b> (experimental): no SMTP password; click Save → the Microsoft sign-in page opens, e' +
    'nter the code shown (needs your organization&#x27;s app Client ID).</li><li><b>Gmail / Google Workspace</b>: the password box takes a 16-character <b>App password</b> (myaccount.google.com › Securit' +
    'y › turn on 2-Step Verification › App passwords), not your Google password; Yahoo / Zoho likewise; Microsoft 365 needs <i>Authenticated SMTP</i> enabled or sending via Graph. The note under the pa' +
    'ssword box changes with the selected service.</li><li>Thresholds: drive almost full (% or forecast), sudden growth, data group / folder over quota, ransomware indicators.</li><li><b>Noise control</b>:' +
    ' the same alert is sent only when it is <b>new</b>, gets <b>worse</b> or is due for a <b>reminder</b> (N days); cleared alerts are listed as &quot;resolved&quot; in the next email. <b>URGENT</b> alert' +
    's also go to a separate list. Get notified when a schedule fails or does not run on time.</li></ul>' + #10 +
    '<h3 id="jobs">Scheduled jobs</h3>' + #10 +
    '<figure><img src="{IMG}jobs.png" alt="Scheduled jobs" onerror="this.parentNode.remove()"><figcaption>Scheduled jobs</figcaption></figure>' + #10 +
    '<p>Every schedule in one place: <b>Storage scan</b>, <b>Permission audit</b>, <b>Storage + permissions</b>, <b>SHA-256 verification</b>, <b>Copy &amp; move</b>, <b>Organize by rules</b>.</p>' + #10 +
    '<ul><li><b>New schedule ▾</b> → choose the type; the dialog: source / task, profile, <b>repeat</b> (every few hours · daily · days of the week · day N or last day of month), output folder (one ' +
    'date-time subfolder per run, <b>keep N</b> most recent), email (never / always / only on new alerts), attach or list paths only, own recipients, <b>send each data group its own report</b>, <b>run as</' +
    'b> (Windows: run whether signed in or not – the password is passed to Windows only).</li><li>The list shows last run, result, next run (<b>overdue!</b> when late) and email. <b>Run now</b> (in the b' +
    'ackground), <b>Pause</b> / <b>Resume</b>, <b>Modify</b>, <b>Delete</b>, <b>Report folder</b>. Below: the <b>run history</b> – double-click opens that run&#x27;s folder.</li><li>Windows: runs through' +
    ' Task Scheduler (<i>tFolderAudit</i> folder) – the app does not need to be open; a run missed because the computer was off starts when it is back on; no overlapping runs (schedules wait for each oth' +
    'er). Linux / NAS: the crontab line is shown when saving, or use the server edition (<code class="s">--serve</code>).</li><li>Command line: <code class="s">--list-jobs</code>, <code class="s">--job &lt' +
    ';ID | name&gt;</code> (exactly what Task Scheduler / cron calls).</li></ul>' + #10 +
    '<h3 id="unitmail">Recipients by data group</h3>' + #10 +
    '<figure><img src="{IMG}unitmail.png" alt="Recipients by data group" onerror="this.parentNode.remove()"><figcaption>Recipients by data group</figcaption></figure>' + #10 +
    '<p>The second tab in <b>Email &amp; alerts</b>. One recipient list per <b>data group</b> (department…). When a scan schedule has <i>Send each data group its own report</i> on, each manager receives ' +
    'only their group&#x27;s report (with the group&#x27;s quota alerts); IT still gets the summary. <b>Send a test email to the selected row</b> checks the address.</p>' + #10 +
    '<h2 id="pro">Activate Pro</h2>' + #10 +
    '<figure><img src="{IMG}pro.png" alt="Activate Pro" onerror="this.parentNode.remove()"><figcaption>Activate Pro</figcaption></figure>' + #10 +
    '<p><b>PRO</b> features have a 30-day trial; after that a key is needed – the free features keep working. Open <b>ⓘ › Activate Pro</b>.</p>' + #10 +
    '<ul><li><b>Short key</b> <code class="s">TFA-XXXX-XXXX-XXXX-XXXX</code>: paste it and click <b>Activate</b> (needs Internet – the tinsoftware server counts computers).</li><li>Computers without Inte' +
    'rnet: <b>Copy machine ID</b>, then on a phone or another computer open <b>tbox.tinsoftware.net/en/activate/tfolderaudit</b>, enter the short key + machine ID → get a <b>long key</b> <code class="s">' +
    'TFA1-…</code> (or a <b>.lic</b> file) for that computer only (uses one seat, like online activation). Paste it or <b>Open .lic file…</b>. <b>Remove key from this computer</b> frees its seat before' +
    ' moving to another computer.</li><li>Perpetual (use forever, updates until the update date) or annual plans.</li><li><b>tKit Suite key</b> <code class="s">TKS-XXXX-XXXX-XXXX-XXXX</code> (long key <cod' +
    'e class="s">TKS1-…</code>): one key unlocks Pro in <b>every tKit app</b> (tFolderAudit, tNetKit, tCleanKit, tVideoAuto… and future apps), annual, counted <b>per computer</b> – one computer using' +
    ' several apps is still one seat. Activate it in one app and the other tKit apps on the computer pick it up (<i>tKit Pro already on this computer</i>). Offline: get the long key with the <b>&quot;for T' +
    'KS keys&quot; machine ID</b> shown in Activate Pro. Settings › License &amp; updates shows <b>Applies to: …</b>.</li></ul>' + #10 +
    '<h2 id="keys">Keyboard shortcuts</h2>' + #10 +
    '<table><tr><th>Key</th><th>Action</th></tr><tr><td>F1</td><td>User guide – section for the current tab</td></tr><tr><td>F5 / Shift+F5</td><td>Rescan the whole root / rescan only the selected branch<' +
    '/td></tr><tr><td>Esc</td><td>Stop scanning</td></tr><tr><td>Enter</td><td>Open</td></tr><tr><td>Del / Shift+Del</td><td>Delete to Recycle Bin / delete permanently</td></tr><tr><td>Ctrl+C</td><td>Copy ' +
    'path</td></tr><tr><td>Ctrl+F · F3</td><td>Find in tree · next match</td></tr><tr><td>Alt+← / Alt+→ / Alt+↑</td><td>Back / forward / parent folder</td></tr><tr><td>Ctrl+E</td><td>Export full re' +
    'port</td></tr><tr><td>Ctrl+Shift+F</td><td>Quick search by name across drives</td></tr><tr><td>Ctrl+Shift+E</td><td>Export the current tab as shown</td></tr><tr><td>Ctrl+,</td><td>Settings</td></tr><t' +
    'r><td>Menu / Shift+F10</td><td>Context menu</td></tr></table>' + #10 +
    '<h2 id="data">Data &amp; privacy</h2>' + #10 +
    '<ul><li>The portable edition keeps settings, profiles, scan history and logs <b>next to the exe</b> (works from a USB drive); if the exe folder is not writable they go to <code class="s">%APPDATA%\tin' +
    'software\tFolderAudit</code>. The location is shown in <b>ⓘ</b>.</li><li>Scanning happens entirely on this computer – no file names, paths or reports are sent anywhere. Only the update check and o' +
    'nline Pro activation contact a server (details in <b>ⓘ › Privacy</b>).</li></ul></main><footer>tFolderAudit · tinsoftware.net</footer></body></html>' + #10;

const
  USER_GUIDE_DOC_EN: string =
    'H1	tFolderAudit user guide' + #10 +
    'P	A tab-by-tab guide to the interface. In the app, press **F1** to open the section for the current tab, or use **ⓘ › User guide**. The guide window has the contents on the left (click to jump), a' +
    ' search box (Ctrl+F, Enter / F3 for the next match), a guide language picker, a **Copy** button on every command block and **Open in browser** for printing. The command line (Task Scheduler, Server Co' +
    're, NAS) has its own guide: **ⓘ › Command-line guide**.' + #10 +
    'P	The **audit** tabs (Folder tree → Shared folders) are **read-only**: they never rename, delete, change permissions or Active Directory, close files or disconnect sessions. Only the **Tools** tab c' +
    'hanges data – always with a dry run, a confirmation, a log and undo where possible.' + #10 +
    'H2	start	Getting started: scan a drive / folder' + #10 +
    'IMG	tree	Main window after a scan' + #10 +
    'OL	1.	Pick a source in the **Drive / folder** box: type a path (`D:\Data`, `\\server\share`), click **Sources ▾** to choose a drive / share, or **Browse folder…** – quickest: **drag & drop** a f' +
    'older / drive from Explorer onto the window to scan it right away (dropping a file scans its folder; dropping several folders scans them together as multiple sources – PRO).' + #10 +
    'OL	2.	Click **SCAN** (F5). The status bar shows progress; **Stop** (Esc) ends the scan – what has been scanned stays available.' + #10 +
    'OL	3.	All tabs below share the scan result. F5 rescans the whole root; Shift+F5 rescans only the branch selected in the tree (faster right after cleaning up one folder).' + #10 +
    'LI	**Run as administrator**: the button in the top bar restarts the app through UAC so it can read folders you are denied (enables `SeBackupPrivilege`).' + #10 +
    'LI	**Multi-source scan** (PRO): **Sources ▾ › Source sets…** groups several drives / shares into a named set, scanned as one tree with one level-1 branch per source. The path box also accepts `s' +
    'ource 1|source 2`.' + #10 +
    'LI	**From tNetKit**: endpoints / shared folders found by tNetKit offer **Open in tFolderAudit** (scans that share and opens the Permissions or Largest files tab) and **Export shares for tFolderAudit' +
    '…** (saved as a source set, scanned as one tree).' + #10 +
    'LI	**Remote sources** (experimental, enable in Settings): **Sources ▾ › FTP / SFTP · OneDrive / SharePoint…**.' + #10 +
    'LI	**Click the tFolderAudit logo / name** (top left) to open About.' + #10 +
    'LI	**Version button** (always shown, first of the right-hand buttons – next to Administrator): **green** = latest version · **orange** = an update is available (*1.0.25 available*), downloading, or' +
    ' downloaded and waiting for a restart · **red** = the version in use is **outdated** (a newer one has been out for 30 days, or it is 2+ releases behind) · dark = not checked yet. Clicking does the r' +
    'ight thing: About, the update window (what''s new + Update now), restart into the new version, or check now.' + #10 +
    'LI	The top bar also has the language button, font size **Aa** (language / font size changes **apply instantly**, no restart – scan results, the open tab and running tasks such as scans, copies and f' +
    'older watching are kept; if a dialog is open, it applies as soon as the dialog closes), **Guide** (F1 – opens the section for the current tab), **ⓘ** About & Pro activation and **Settings** (Ctrl+' +
    ', – far right).' + #10 +
    'LI	Each scan saves a small summary on this computer for later comparison (trend, growth / shrink).' + #10 +
    'H2	tree	Folder tree' + #10 +
    'P	The size tree: one row per folder (optionally files too), a % bar relative to the parent folder, file / folder counts, modified date.' + #10 +
    'LI	Click a column header to sort; right-click a header to show / hide columns.' + #10 +
    'LI	Expand-level button (1, 2, 3 levels / *Expand all*), back / forward / parent folder (Alt+← / Alt+→ / Alt+↑), path bar, **Ctrl+F** to find in the tree (F3 / Shift+F3 next / previous match).' + #10 +
    'LI	**Filter** (View menu): hide empty folders, show only one file category (images, video…), filter by name pattern.' + #10 +
    'LI	**Storage map** on the right (treemap): bigger boxes are heavier; click a box to select that folder in the tree.' + #10 +
    'LI	**Right-click** a folder: Open, Show in Explorer, Copy path, Scan this folder, Rescan branch, Export report for this folder, Export folder tree diagram, Set as data group, Exclude from results, CMD' +
    ' / PowerShell here, Delete… – plus the Windows context menu (Shift + right-click: extended commands).' + #10 +
    'LI	**Del** = Recycle Bin, **Shift+Del** = delete permanently (asks first). Results update without rescanning.' + #10 +
    'LI	**Export this table as shown** (Ctrl+Shift+E): PDF / HTML / CSV with exactly the visible columns, order, sorting, filters and expanded branches.' + #10 +
    'H2	units	Data groups' + #10 +
    'IMG	units	Data groups tab' + #10 +
    'P	Data groups are the folders a report is keyed on (departments, projects…), at any level.' + #10 +
    'LI	Quick setup: right-click a folder in the tree › **Set as data group** / **Set subfolders as data groups**.' + #10 +
    'LI	**Edit data groups…**: a *Folder → Display name → Group* grid (e.g. `Accounting` → *Accounting Dept.* → *Back office*); pick many folders at once with **Browse folder…**. Data groups sh' +
    'aring a group get an extra table in the report.' + #10 +
    'LI	**Exclude nested groups from parent** (on by default): when both `Accounting` and `Accounting\Invoices` are chosen, each byte counts for one group only and the total is 100%. Turn it off to count t' +
    'he parent like Windows Properties does.' + #10 +
    'LI	The **vs. previous** column shows growth / shrink since the previous scan.' + #10 +
    'LI	At the bottom: **Storage trend** – total and largest groups (up to 180 days), growth per month, predicted date the drive fills up.' + #10 +
    'LI	Data groups are stored in the selected **report profile** (the *Profile* box on the tab).' + #10 +
    'H2	class	File breakdown' + #10 +
    'P	Three sub-tabs: **By file type**, **By file age** (with a storage map, export as shown) and **By owner**.' + #10 +
    'H3	types	By file type' + #10 +
    'IMG	types	By file type' + #10 +
    'P	Size and file count by category (documents, images, video, audio, archives & backups, source code…) and by extension. Open a category to see its extensions; right-click to filter the tree by that ' +
    'type.' + #10 +
    'H3	ages	By file age' + #10 +
    'P	Size by last-modified date (under 30 days, 1–6 months, 6–12 months, 1–2 years, 2–5 years, over 5 years) – for archiving plans or cleaning up old data. The "old file" threshold is set in th' +
    'e report profile.' + #10 +
    'H3	owners	By owner' + #10 +
    'P	Who uses how much space: click **Read owners** – reads the owner of every file in the scan (in the background; slow on large folders / network drives). Table: owner, size, %, files, cost / year (w' +
    'hen Storage cost is on). **Unknown accounts (orphaned SIDs)** are shown in orange – **Fix unknown accounts…** opens Permissions › Back up & repair permissions. Export CSV.' + #10 +
    'H2	findgrp	Find files' + #10 +
    'H3	quick	Quick search' + #10 +
    'IMG	quick	Quick search' + #10 +
    'P	Search by **name** across whole drives with results as you type – **no scan needed** ("Everything"-style). Open it with **Ctrl+Shift+F**.' + #10 +
    'LI	Windows + **NTFS** drive + running **as administrator**: reads the MFT directly via the USN change journal – seconds for a million files, then keeps itself up to date from the journal (new / rena' +
    'med / deleted files show up at once). Other drives (FAT, exFAT, network), no admin rights, Linux / NAS: walks the folders once and keeps the index in memory (click **Rebuild index** to re-read).' + #10 +
    'LI	Scope: **All hard drives** or one drive. Only names are indexed – size and modified time are read for the shown results only. Files with several names (hard links, e.g. system files in `System32`' +
    ' that also live in `WinSxS`) show one path when read via the MFT.' + #10 +
    'LI	Syntax (the **?** button): `contract` (all words, case-insensitive, accents optional) · `"monthly report"` (exact phrase) · `*.bak`, `~$*` (name patterns) · `ext:pdf,docx` · `path:Accounting` ' +
    '· `folder:` / `file:` · `size:>1gb`, `size:<10kb` · `modified:>2026-01-01` · `!temp` (exclude).' + #10 +
    'LI	Right-click a result: **Open**, **Open containing folder**, **Copy path**, **Scan the size of this folder**.' + #10 +
    'LI	Unlike **By conditions** next to it (which filters the *scan result* – folder sizes, attributes, file age…), Quick search finds names on whole drives without scanning first.' + #10 +
    'H3	find	By conditions' + #10 +
    'IMG	findq	Find files by conditions' + #10 +
    'P	Searches the scan result (no extra disk reads): name / exclude name (`* ?` patterns), extension, containing folder, size, modified date, attributes (hidden, system, read-only, online-only…) – al' +
    'l conditions must match.' + #10 +
    'LI	10 built-in sets (Outlook .pst, large videos, files older than 1 year…); **Save** your own sets.' + #10 +
    'LI	Type the short syntax directly, e.g. `ext=pst,ost; size>=1GB; age>=365` (same as the `--find` command-line option).' + #10 +
    'LI	Right-click a result: open, show in Explorer, copy path, delete… Export PDF / HTML / CSV.' + #10 +
    'H3	ftype	By format' + #10 +
    'P	Lists files by **group**: Video, Images, Music & audio, Documents, Spreadsheets, Presentations, PDF, E-books, Archives, Disk images & ISO, Backups, Email, Databases, Programs & installers, Scripts &' +
    ' shortcuts, Source code, Fonts, Design & CAD.' + #10 +
    'LI	**Basic (free)**: by file extension, straight from the scan – no file is read. Minimum size, filter by name / folder, sort by column, CSV export.' + #10 +
    'LI	**Detect real type (PRO)**: reads the first 64 KB of each file and identifies it by its content signature (like `file` / libmagic) – finds files whose **extension was changed** or that have **no ' +
    'extension**. Status of each file: - **Wrong extension** – e.g. `movie.dat` is really an MP4 video, `report.xlsx` is really a Word document. - **No extension** – the type is known but the name has ' +
    'no extension. - **Disguised – dangerous** – a program / script with an image or document extension (`invoice.jpg` is an exe), a double extension (`invoice.pdf.exe`), a right-to-left override chara' +
    'cter in the name. Do not open it – check it with your antivirus. - **Content does not match extension** – `.docx`, `.jpg`, `.pdf`… but the content is not that type: a damaged file; random-lookin' +
    'g content may mean it was **encrypted by ransomware**.' + #10 +
    'LI	**Show** filters by status (default *Issues* when *All groups* is selected). **Info** column: images – size, date taken, camera (EXIF); video – frame size, duration (MP4 / MOV / AVI).' + #10 +
    'LI	**Fix extensions…** renames *Wrong extension* / *No extension* files to the right extension (`movie.dat` → `movie.mp4`) – rename only, logged in `type-log\`, right-click › *Undo the last ex' +
    'tension fix*. Never renames to a program extension; disguised files are not fixed and cannot be opened from here.' + #10 +
    'LI	Results are cached (`typecache.tsv`) – later runs only read new / changed files; online-only cloud files are skipped (no download is triggered).' + #10 +
    'H3	files	Largest files' + #10 +
    'P	The 1,000 largest files in the scan result, sorted by size; same context menu as *By conditions*.' + #10 +
    'H3	dup	Duplicates' + #10 +
    'IMG	dup	Find duplicate files' + #10 +
    'P	Finds files with **identical content** (byte for byte, regardless of name or date). Click **Find duplicates**.' + #10 +
    'LI	Reads as little as possible: same size → hash of start / middle / end → full hash (xxHash64). A hash cache means later runs only hash changed files.' + #10 +
    'LI	No false matches: hard links, online-only files (OneDrive not downloaded) and system files are skipped.' + #10 +
    'LI	Files < 500 KB are skipped by default; filter by category. **Wasted space** = (copies − 1) × size, also per data group.' + #10 +
    'LI	The **copy to keep** follows a rule (oldest, newest, shortest path, preferred folder); right-click › *Keep this copy* to choose manually.' + #10 +
    'LI	Default is **report only**. **Process…** acts only on the ticked surplus copies, by level: move to a quarantine folder (undoable) · Recycle Bin · replace with a hard link · delete permanently.' +
    ' Every level shows a warning and needs a tick; the heavy ones need you to type the number of files. Files are re-hashed right before processing – changed / locked files are skipped. Logs in `dup-log' +
    '\`.' + #10 +
    'P	**Modes** (PRO – no content is read, only name, size and date from the scan, so they are very fast):' + #10 +
    'LI	**Same name** – same file name in different folders (ignoring case and Vietnamese accents); flags *same size* (likely duplicates) or *different size*.' + #10 +
    'LI	**Similar names** – removes accents, separators and copy suffixes (`Copy`, `(1)`, `final`, `_v2`…) and compares name similarity within the same extension; set **Similar ≥** (default 85%).' + #10 +
    'LI	**Backup / version series** – same base name, different timestamp (`accounting_2026-12-01.bak`, `site_20261201_2300.zip`, `01-12-2026`…) or version number (`_v2`, `(3)`, `.001`, `.bak`). The ti' +
    'mestamp comes from the name, otherwise the modified date. **Retention policy**: N newest · copies from N days (min. M) · GFS (newest per day / week / month / year) – type your own, change it any t' +
    'ime without searching again; copies **outside the policy** can be cleaned up. **Backup health** warns about a stale newest copy, missing backups and unusually small copies. Each folder is its own seri' +
    'es by default – tick *Merge series across folders* to merge.' + #10 +
    'LI	**Sort** groups: most wasted · name · file size · newest · most copies · path. Right-click › **Not a duplicate** hides a group (it won''t show again – `dup-ignore.txt`).' + #10 +
    'LI	Name-based groups may differ in content → only **Quarantine** / **Recycle Bin**; size & modified date are re-checked right before acting.' + #10 +
    'LI	Scheduled runs: **Settings › Schedules & tasks › New schedule › Check backup series** (report + *Backup health* email alert).' + #10 +
    'H2	perm	Permissions' + #10 +
    'IMG	perm	Permission matrix' + #10 +
    'P	An **account × folder** matrix of NTFS permissions (read-only). Choose a depth and click **Build matrix**.' + #10 +
    'LI	icacls codes: **F** Full control · **M** Modify · **RX** Read & execute · **R** Read · **W** Write; **`*`** = special permissions / partial Deny (click the cell for details); **✕** = denied. ' +
    'Cells are coloured by the level where the permission is set.' + #10 +
    'LI	**Query Active Directory**: expands groups into members (including nested groups) and reads names / departments. Untick to use local groups only.' + #10 +
    'LI	On the matrix: **▸N** on a header = N more subfolders → double-click to go one level deeper; right-click a header to collapse a branch or exclude a folder; double-click a name / department cell' +
    ' to edit it, then **Save names** (CSV mapping file).' + #10 +
    'LI	**Sort & hide**: reorder accounts / folders (Alt+arrows), hide temporarily, show / hide the *Name*, *Department*, *Note* columns.' + #10 +
    'LI	**Excluded (N)**: folders / accounts left out of the audit (e.g. a backup service account) – reports always state the scope.' + #10 +
    'LI	**Exceptions & risks** view: broad groups with write access, permissions granted directly to users, Full control for normal accounts, orphaned SIDs, disabled accounts, Deny, inheritance turned off' +
    '… with recommendations.' + #10 +
    'LI	**Changes** view: compared with the previous audit (newly granted, revoked, new / removed accounts).' + #10 +
    'LI	Permission **profiles** (*Profile* box, ⋯ button) remember depth, per-branch depth, names, scope, colours and view settings.' + #10 +
    'LI	**Export…**: colour Excel (.xlsx), HTML, CSV – *as shown* or *full*, choose columns / accounts / folders, with preview. **Report details…** sets title, document number, recipient, classificat' +
    'ion; **Unbranded report** (PRO) removes tFolderAudit branding.' + #10 +
    'LI	If the same root has been scanned for size, folder headers also show the size of each branch.' + #10 +
    'P	The **Permissions** tab has 4 sub-tabs: **Permission matrix** (above) · **Access check** · **Temporary access** · **Back up & repair permissions**.' + #10 +
    'H3	access	Access check' + #10 +
    'IMG	access	Access check' + #10 +
    'P	"Why can''t this person open the folder?" – type or **pick the account** (▾ button: recently used, already has access to the folder, built-in groups, this computer''s accounts; type 2+ letters to ' +
    'search Active Directory) – user or group: `COMPANY\lan.nguyen`, `lan.nguyen`, a group name – and the **folder**, click **Why is access denied?**. Right-click a folder in the tree › *Access check' +
    '…* opens this tab too.' + #10 +
    'LI	tFolderAudit computes **effective access** like Windows'' *Effective Access* tab: all of the user''s groups (including nested AD groups, Everyone, Authenticated Users), **share** permissions (when ac' +
    'cessed through `\\server\share` – or a local share containing the folder) and **NTFS** permissions, taking the overlap.' + #10 +
    'LI	Verdict: *Full control / Modify / Read only / No access* + **what blocks it**: share permissions lower than NTFS · a **Deny** entry of which group (inherited from which folder) · no permission en' +
    'try at all · the folder **blocks inheritance**. The table lists every entry that applies to the user (layer, allow / deny, rights, account / group, inherited from) and the user''s groups.' + #10 +
    'LI	Quick fix: **Grant Read… / Grant Modify…** (adds exactly one entry, logged in `perm-fix-log.csv`) or **Grant temporarily…** (PRO). Prefer granting a department **group** instead of individual' +
    's.' + #10 +
    'LI	Linux / NAS: uses the uid + groups (`id` command) against POSIX ACLs / owner – group – others. Free.' + #10 +
    'H3	tempaccess	Temporary access' + #10 +
    'IMG	tempaccess	Temporary access' + #10 +
    'P	Grant access **with an expiry date** (e.g. a 7-day audit, a 2-week stand-in): folder, account, **Read / Modify**, duration (1 – 90 days), reason → **Grant temporary access**.' + #10 +
    'LI	When it expires tFolderAudit **revokes exactly the entry it added** (other permissions untouched): the *Revoke temporary access* schedule runs every hour (created automatically in Settings › Sche' +
    'dules & tasks); opening the tab also revokes overdue entries. Email reminder 1 day before (if email is set up).' + #10 +
    'LI	List: folder, account, access, from – expires, time left, state, granted by, reason; **Revoke now…**, **Extend 7 days**, *Show revoked entries too*. Every grant / revoke is logged. PRO.' + #10 +
    'H3	denied	Denied during scan' + #10 +
    'P	Folders / files whose access was denied (*Access denied*) or that failed during the scan (broken path, locked) with the reason. Many *Access denied* rows → scan again with **Run as administrator**' +
    ', or use **Access check** to see where the account is blocked.' + #10 +
    'H3	review	Access review' + #10 +
    'IMG	review	Access review' + #10 +
    'P	Periodic user access review (ISO/IEC 27001 A.5.18): the owner of each data group confirms who keeps access and who must be revoked – best done every quarter.' + #10 +
    'OL	1.	**New review campaign**: reads the folder permissions of every **data group** (no groups → pick the shared data folder, each subfolder is a group) – one row per account / group: highest acce' +
    'ss, granted directly or inherited, Deny. **Unknown** or **disabled** accounts are pre-marked REVOKE.' + #10 +
    'OL	2.	**Send to owners…** (PRO): each group goes to the group''s recipients (Settings › Email & alerts › Recipients by data group) with a CSV file – the owner fills the *Decision* column with *' +
    '*KEEP** (GIỮ) or **REVOKE** (THU HỒI) and sends it back.' + #10 +
    'OL	3.	**Import filled files…** (several at once) – or right-click rows › KEEP / REVOKE inside the app.' + #10 +
    'OL	4.	**Revoke the REVOKE rows…** (PRO): **backs up the folder permissions** first, then removes the account''s explicit entries. **Inherited** access is not removed here – it is flagged to be revo' +
    'ked on the parent folder (where it was granted).' + #10 +
    'OL	5.	**Minutes…**: HTML minutes (print / save PDF) – per group, decision, who decided, when, result, signature lines.' + #10 +
    'P	**Review schedule…** (PRO): starts a new campaign and mails the owners every 3 / 6 / 12 months. Command line: `--access-review`, `--access-review-import`, `--access-review-apply`, `--access-review' +
    '-minutes`.' + #10 +
    'H3	permfix	Back up & repair permissions' + #10 +
    'IMG	permfix	Back up & repair permissions' + #10 +
    'P	Three sub-tabs – for when folder permissions were changed by mistake, before moving data to a new server, or on "Access denied".' + #10 +
    'LI	**Permission backup**: saves owner + permission list (ACL) of the whole folder tree (optionally files too, plus SACL – needs admin rights) into 2 files: `.tfaacl` (tFolderAudit reads, compares, r' +
    'estores it) and `.icacls` – restorable with the built-in Windows command on a machine without tFolderAudit: `icacls "<parent of the root>" /restore "<file>.icacls"`. Linux: POSIX ACLs via `getfacl` ' +
    '(restore with `setfacl --restore`). The **recent backups** list – double-click to restore. **Schedule…** (PRO): a daily *Permission backup* job that keeps several copies.' + #10 +
    'LI	**Restore permissions**: choose a backup, **Compare with current** (which items differ: current ↔ in the backup), then **Restore permissions…** – only differing items are written, parents bef' +
    'ore children. *Restore into* another folder after moving the data to another drive / machine; optionally restore the owner too.' + #10 +
    'LI	**Repair permissions** (Windows / NTFS): **Enable inheritance** (folder blocking inheritance) · **Reset permissions of all children to the parent** (like `icacls /reset /t` – PRO) · **Remove un' +
    'known accounts** (permissions of deleted accounts, shown as `S-1-5-21-…`) · **Take ownership** (owner → Administrators + Full control for Administrators, like `takeown` + `icacls /grant`). **Dry ' +
    'run** lists what would change; **Repair permissions…** always **backs up** the current permissions first (`perm-backups` in the config folder) – **Undo last repair** restores that backup. Every ch' +
    'ange is logged to `perm-fix-log.csv`. Whole-tree changes are refused on system folders (Windows, Program Files, ProgramData) and drive roots.' + #10 +
    'LI	Free: backup, restore, repairing a single folder. PRO: **Include subfolders**, reset, scheduled permission backups, MCP `perm_fix`.' + #10 +
    'H2	sec	Security' + #10 +
    'P	Two sub-tabs: **Security findings** (read-only) and **Ransomware canaries**.' + #10 +
    'IMG	security	Security tab' + #10 +
    'P	**Security findings** – a quick check runs from the scan result (no extra disk reads); **Deep check** reads more (in the background, some items need administrator rights). Select a group / row for' +
    ' its meaning and recommendation. Findings are hints to investigate – false positives are possible.' + #10 +
    'LI	**Ransomware** signs: extensions of known families, ransom-note files, many documents with the same odd extension added, many files modified within one hour.' + #10 +
    'LI	**EFS encryption** (high if there is no recovery agent), **CLSID-disguised folders**, **alternate data streams (ADS)**, **owners** that are deleted accounts, **hidden** files / folders, over-long p' +
    'aths, invalid names, links, compressed / sparse / cloud files.' + #10 +
    'LI	**Access auditing (SACL)** (deep check, needs administrator): audit entries of the folders, compared with the computer''s *Audit File System* policy.' + #10 +
    'LI	Export HTML / CSV.' + #10 +
    'H3	canary	Ransomware canaries' + #10 +
    'IMG	canary	Ransomware canaries' + #10 +
    'P	Detect ransomware **as soon as it starts encrypting**, before it reaches all data: place **canary files** (honeyfiles) in important shared folders – 2 files per folder, named to sort **first** and' +
    ' **last** (ransomware usually encrypts in name order). Real users never need them; a canary that is **modified, deleted or renamed** (odd extension added) raises the alarm.' + #10 +
    'LI	**Place canaries** / **Remove** / **Re-arm** (after the incident is handled) / **Check now**. While the app is open it checks every 15 seconds and shows an alarm window + log (even on other tabs) ' +
    '– free.' + #10 +
    'LI	**Urgent email** (PRO): to the normal recipients + the *urgent alert* recipients (Settings › Email & alerts).' + #10 +
    'LI	**Disconnect the suspect''s SMB sessions** (PRO, Windows, administrator on the server): the user holding the canary / most files open for writing on the server loses all share connections – stoppi' +
    'ng the encryption from spreading. **Disconnect suspect** does it by hand.' + #10 +
    'LI	**Watch continuously (app closed)…** (PRO): a background schedule every hour, each run watches for 59 minutes (checks every 30 seconds).' + #10 +
    'LI	When the alarm fires: unplug the suspect computer, pause the shares, check **Shadow Copies** / backups (Drives › Overview).' + #10 +
    'LI	Command line: `--canary-place`, `--canary-check` (exit code 3 = tripped), `--canary-watch <minutes>`, `--canary-list`, `--canary-rearm`, `--canary-remove`. AI assistant tool: `ransomware_canaries`.' + #10 +
    'H2	vol	Drives' + #10 +
    'P	Four sub-tabs: **Drive overview** · **Recent growth** · **Disk health** · **Recycle Bin**.' + #10 +
    'IMG	volume	Drives tab' + #10 +
    'P	**Drive overview** (Windows): the drive / server holding the selected folder (for `\\server\share` the server is queried – needs administrator rights). Click **Check**.' + #10 +
    'LI	**BitLocker**: status, algorithm, protectors – warns about unencrypted data drives or missing recovery passwords.' + #10 +
    'LI	**Shadow Copy / VSS**: number of copies, oldest / newest. NTFS and FSRM **quotas**.' + #10 +
    'LI	Top: **Needs attention** (severity, area, finding, recommendation – shares included); below: the drive table.' + #10 +
    'H2	shares	Shared folders' + #10 +
    'IMG	shares	Shared folders' + #10 +
    'P	Like Windows *Computer Management › Shared Folders*, sharing the same **Check** as Drives › Overview:' + #10 +
    'LI	**Shares & effective access**: SMB shares; network access = the stricter of share and NTFS permissions at the share root.' + #10 +
    'LI	**SMB sessions**: computer, user, open files, connected / idle time.' + #10 +
    'LI	**Open files** (listing only): files open over the network by folder, who opened them, mode, locks.' + #10 +
    'LI	**File locks**: apps / services holding files on this computer.' + #10 +
    'H3	growth	Recent growth' + #10 +
    'IMG	growth	Recent growth' + #10 +
    'P	"Who just filled the drive?" – choose a drive / folder / `\\server\share` and a period (**last hour / 24 hours / 7 days**) → **Show**: **new or grown** files grouped by **owner** (usually the cr' +
    'eator) and by **folder**, plus the largest files – no full rescan.' + #10 +
    'LI	Windows + NTFS drive + administrator: reads the **USN change journal** – seconds. Network shares, no admin rights, Linux / NAS: walks folders by modified time (slower). The USN journal only keeps' +
    ' recent changes (limited by its size).' + #10 +
    'LI	Right-click a folder in the tree › *Recent growth…*. Double-click a file = show in Explorer.' + #10 +
    'LI	PRO: **Scheduled alert…** (daily, email when one person adds more than N GB), **Export HTML…**. Viewing is free.' + #10 +
    'H3	disk	Disk health' + #10 +
    'IMG	disk	Disk health' + #10 +
    'P	The **Disk health** sub-tab reads S.M.A.R.T. of every physical disk (HDD, SATA SSD, NVMe, USB disks if the enclosure supports it) – **read-only**, no self-test, nothing is written to the disk. Win' +
    'dows needs **administrator rights**; Linux / NAS needs `smartctl` (smartmontools package) and root.' + #10 +
    'LI	Top table: **Health** (Good · Needs attention · Danger), volumes (C: D:), model, type, size, **life left**, temperature, power-on time, **data written / warranty write limit (TBW)**, a **plain-la' +
    'nguage verdict** (e.g. "No errors yet but heavily used – plan to replace it within the next 6–12 months").' + #10 +
    'LI	Below: findings of the selected disk (reallocated / pending sectors, uncorrectable errors, NVMe critical warnings, overheating, unexpected power losses, SATA cable errors…) and the S.M.A.R.T. **a' +
    'ttribute table** (ID, Current, Worst, Threshold, Raw, decoded value, meaning).' + #10 +
    'LI	**Warranty TBW…**: TBW comes from tFolderAudit''s table of manufacturer specs (for reference); enter it yourself for unknown models.' + #10 +
    'LI	PRO: **trend** (TB written per month, % life lost per year), **forecast** of when the warranty limit / NAND life will be reached, **new errors** since the previous reading, **Export report** HTML /' +
    ' CSV, **Track on a schedule…** (a daily "Disk health" schedule that emails you when a disk needs attention / is in danger / gets new errors / nears its warranty limit). Every reading is recorded (al' +
    'so in the free edition), so the history is ready when you activate PRO.' + #10 +
    'LI	Disks behind a hardware RAID controller, virtual disks (VMs) or unsupported USB enclosures cannot be read – use the vendor''s tool.' + #10 +
    'H3	recycle	Recycle Bin' + #10 +
    'IMG	recycle	Recycle Bin' + #10 +
    'P	The **Recycle Bin** sub-tab shows how much each drive''s Recycle Bin holds (size, item count, oldest item) – Windows (`$Recycle.Bin`), Linux (Trash) and NAS share recycle bins (`#recycle`, `@Recycl' +
    'e`, `.recycle`). The drive bar at the top also shows *"Recycle Bin 12.4 GB"*; in the folder tree `$Recycle.Bin` / `#recycle` appear as "Recycle Bin (…)".' + #10 +
    'LI	Item list: name, original location, deletion date, size – filter *In the Recycle Bin for more than 7 / 14 / 30 / 60 / 90 days* (PRO).' + #10 +
    'LI	**Restore** puts items back where they were (an existing name gets "(restored N)"). **Delete permanently…** the selected items.' + #10 +
    'LI	**Empty Recycle Bin…** asks for confirmation (drive, owner, how many items / GB, *cannot be undone*); select a row above to empty only that Recycle Bin; pick an age filter to delete only old item' +
    's. Every emptying / restore is logged in `recycle-log.csv` (config folder).' + #10 +
    'LI	PRO: **Every user** (every account on the computer – needs administrator rights; other users'' item names are not listed by default for privacy, only counts & sizes; emptying someone else''s bin ne' +
    'eds an extra confirmation), **server / NAS** (path box – `\\fs01\Data` reads the server''s local Recycle Bin via `\\fs01\D$`; deleting over SMB does **not** use the Recycle Bin), age filter, **Schedu' +
    'le…** (an *Empty Recycle Bin* schedule: items older than N days, weekly), alerts when a drive''s Recycle Bin gets too large.' + #10 +
    'LI	**Clean other junk…** opens **tCleanKit** (tinsoftware''s cleanup app – temp files, browser caches, Windows Update, Zalo, AI & developer caches; preview, quarantine, undo). In the folder tree, r' +
    'ight-click a junk / cache folder (Temp, Cache, `node_modules`, `.ollama`, Zalo…) › **Clean with tCleanKit…** opens the matching tCleanKit tab. If tCleanKit is missing, tFolderAudit offers to dow' +
    'nload & install it.' + #10 +
    'H2	tools	Tools' + #10 +
    'P	Six tools – the ones that **change data / permissions** always offer a **Dry run** to see the plan first, ask again with a summary before acting, log every operation and can be reverted with **Und' +
    'o**.' + #10 +
    'H3	mk	Create folders' + #10 +
    'IMG	mkdir	Create folders in bulk' + #10 +
    'P	Builds whole folder trees from a **template** + a **list** (pasted from Excel, opened from CSV or taken from data groups).' + #10 +
    'LI	One folder per template line, indentation = subfolder; variables `{ten}`, `{yyyy}`, `{t:00}`…; line suffixes `[loop: t = 1..12]`, `[if: store = yes]`, `[sort: column]`.' + #10 +
    'LI	Preview: green = will be created · grey = exists · red = error. Only **creates** new folders – never touches files or permissions.' + #10 +
    'LI	**Undo** the last run = remove the folders it created **if they are still empty**. Save templates for reuse (3 examples included).' + #10 +
    'H3	copy	Copy & move' + #10 +
    'IMG	copy	Copy & move' + #10 +
    'P	Many sources → one destination: **Copy**, **Move** (copies everything before deleting the source) or **One-way sync (mirror)** (PRO).' + #10 +
    'LI	Name conflicts: skip · overwrite if source is newer · if different · always overwrite · keep both. Filter files with the Find-files syntax, skip folders.' + #10 +
    'LI	Keep NTFS permissions, SHA-256 verification (PRO), keep overwritten copies. On Windows robocopy is used when possible (multi-threaded).' + #10 +
    'LI	Save jobs; selecting several jobs = a queue; **Schedule…** (PRO) opens **Settings › Schedules & tasks** with the selected job.' + #10 +
    'H3	org	Organize by rules' + #10 +
    'IMG	organize	Organize files by rules' + #10 +
    'P	**IF – AND / OR – THEN** rule sets for one or more folders (e.g. Downloads).' + #10 +
    'LI	Conditions: name, extension, category, size, modified / created date, path, attributes. Actions: move / copy to a folder, rename, quarantine, Recycle Bin, leave as is. Destinations use patterns suc' +
    'h as `{year} {month} {category}…`. Each file follows the first matching rule.' + #10 +
    'LI	Built-in presets: sort by type, photos & videos by year/month, old files → Archive, old temp files → Recycle Bin.' + #10 +
    'LI	Run manually (free), **Schedule…** (opens Settings › Schedules & tasks) or **Watch folders** (PRO – runs in the background from the system tray).' + #10 +
    'H3	cmp	Compare folders' + #10 +
    'IMG	cmp	Compare folders' + #10 +
    'P	Compares **A ↔ B** (read-only) by name + size + modified date; by byte content or NTFS permissions (PRO); or verifies against a previously exported **SHA-256 manifest** (match / modified / missing' +
    ' / new).' + #10 +
    'LI	Filter by status, sort by column, export HTML / CSV.' + #10 +
    'LI	**Verdict** right below the info line: **COMPLETE** (green – every file of A is in B; states whether contents match byte for byte or only name + size + modified date) or **INCOMPLETE** (amber –' +
    ' how many files are only in A, different, read errors). Files only in B do not affect the verdict. The HTML report includes the verdict – use it as *reconciliation evidence* before deleting the orig' +
    'inals.' + #10 +
    'LI	When comparing contents, files with **identical contents and only a different modified date** (copies that did not keep the date) count as Same.' + #10 +
    'LI	**Search anywhere in B** (PRO): files only in A / different are matched byte for byte against every folder of B – for when B was reorganized (e.g. `Photos\2024` → `Archive\Photos`). Status **In' +
    ' B (elsewhere)**, the *Differences* column shows the path in B. Always compares contents.' + #10 +
    'LI	**Copy missing…** opens *Copy & move* with exactly the items found only in A.' + #10 +
    'LI	**Delete from A files already in B…** (PRO) – free up A after saving it to B: only files **verified byte for byte** against the copy in B are processed (needs *Compare contents* or *Search anyw' +
    'here in B*). Choose **Move to quarantine** (undoable) · **Recycle Bin** (local drives only) · **Delete permanently**; the critical warning dialog needs a confirmation tick (permanent delete: type th' +
    'e file count). Right before each file, both sides are re-read and compared – files just changed, locked, missing from B or system files are skipped; **B is never touched**. With an INCOMPLETE verdic' +
    't you are asked again (only verified files are processed, the rest stays). Refused when A and B are nested. Empty folders on processed paths are removed; log in `cmp-log\`. **Undo a quarantine run…*' +
    '* is on the same button.' + #10 +
    'H3	migrate	File server migration' + #10 +
    'IMG	migrate	File server migration' + #10 +
    'P	Move data to a new server / NAS in **7 steps** – select a step and click **Run selected step** (or double-click); progress is saved, so you can continue the next day:' + #10 +
    'OL	1.	**Pre-check** (read-only, free): file count, size, free space on the target, paths over 255 characters, invalid names, links (junctions), unreadable folders, shares pointing into the source, fil' +
    'es open over the network.' + #10 +
    'OL	2.	**Back up permissions** (a `.tfaacl` backup – to restore / compare permissions on the target).' + #10 +
    'OL	3.	**Copy**: Windows `robocopy /E /COPY:DATSO /DCOPY:DAT /MT:16` (as administrator also `/COPY:DATSOU /B`; keeps permissions, owner, timestamps); Linux `rsync -aAXH`. Own log.' + #10 +
    'OL	4.	**Delta sync**: run again right before cutover (outside working hours) – copies changes only.' + #10 +
    'OL	5.	**Verify**: file count, size, files missing / different size / extra on the target; target permissions vs. the backup.' + #10 +
    'OL	6.	**Cutover shares**: PowerShell `New-SmbShare` commands to recreate the shares on the target (copied) + notes on turning off old shares, updating DFS / drive mappings.' + #10 +
    'OL	7.	**Record**: printable HTML (steps, results, differences, signature boxes).' + #10 +
    'P	Steps 2 – 7 are PRO.' + #10 +
    'H3	usbfix	Recover hidden files (USB)' + #10 +
    'IMG	usbfix	Recover hidden files (USB)' + #10 +
    'P	USB stick / memory card hit by the **"shortcut virus"**: folders and files vanish, only shortcuts with the same names remain (clicking them runs the virus).' + #10 +
    'LI	Choose the USB drive (removable drives are listed) or any folder → **Check** (read-only): folders / files set *Hidden + System* (real system folders are skipped), **fake shortcuts** (named like a' +
    ' hidden folder, or running `cmd`, `wscript`, `rundll32`, `powershell`, `.vbs`, `.js`…), `autorun.inf`, scripts at the drive root. Items to quarantine are pre-ticked.' + #10 +
    'LI	**Unhide hidden files**: removes the Hidden / System / Read-only attributes (like `attrib -h -s -r /s /d`). **Quarantine selected…**: moves fake shortcuts / `autorun.inf` / scripts into a quarant' +
    'ine folder (`usb-fix` in the config folder, renamed `.quarantine` – cannot run), **never deleted**. **Undo last fix** puts everything back.' + #10 +
    'LI	tFolderAudit is **not an antivirus** – after recovering, click **Open Windows Security** to scan the USB. Free.' + #10 +
    'H2	export	Export report' + #10 +
    'IMG	export	Export report' + #10 +
    'P	The **Export report** button (Ctrl+E) – a full report following the selected **report profile**: HTML, PDF (fonts embedded, no PDF printer needed), CSV.' + #10 +
    'LI	Live **preview** on the right, updated as you change profile / options; *Open in browser* = the HTML version.' + #10 +
    'LI	**Split by data group**: one report per group (or per group of groups) plus a summary, or a single file with several parts.' + #10 +
    'LI	**Include permissions**, **Include size by owner**, **Include SHA-256 manifest** (PRO) – slow parts, read only when exporting.' + #10 +
    'LI	The ▸ arrow next to the button: export the current tab as shown, folder tree diagram, **Scan schedule & email reports…** (PRO – opens Settings › Schedules & tasks with a new schedule for th' +
    'e folder being viewed).' + #10 +
    'LI	**File server handover document…** (arrow ▸): one printable HTML page for whoever takes over – drives (size, BitLocker, Shadow Copy, quotas), shares & share permissions, FSRM quotas, main fol' +
    'ders (size, owner, explicit permissions, blocked inheritance, a *Responsible person* column to fill in), tFolderAudit schedules & tasks, active temporary access, estimated cost and handover notes.' + #10 +
    'H2	profiles	Report profile' + #10 +
    'IMG	profiles	Report profiles' + #10 +
    'P	Named report settings: *Detailed for IT*, *Executive summary*, *Cleanup & archiving*, *By department* + your own.' + #10 +
    'LI	Choose report sections, tree depth, top N, old-file threshold, full-drive warning threshold, **scope** (everything / data groups only), data groups.' + #10 +
    'LI	**Doc no., date…**: title, period, document number, recipient, classification, organisation, author, logo; patterns `{month}`, `{year}`…' + #10 +
    'LI	**Layout…**: fonts, sizes, paper, margins, accent colour – with preview. **Unbranded report** (PRO): removes tFolderAudit branding.' + #10 +
    'H2	settings	Settings' + #10 +
    'IMG	settings	Settings' + #10 +
    'P	The **Settings** tab at the end of the tab bar (gear button · Ctrl+,). Groups on the left, each page scrolls; changes apply immediately:' + #10 +
    'LI	**View**: tree & list, storage map, % of parent, units / decimals.' + #10 +
    'LI	**Scan**: folders always skipped, **scan history** (how many recent scans to keep per folder), source sets, remote connections, experimental features (remote sources – SFTP on Windows uses `curl\' +
    'curl.exe` bundled with the portable package).' + #10 +
    'LI	**Email & alerts** · **Schedules & tasks** · **Report recipients** (PRO) – see below.' + #10 +
    'LI	**Context menu**: compact / extended tFolderAudit menu, Windows menu, and the **t F o l d e r A u d i t ▸** menu in Explorer (right-click a folder, drive, folder background or file – Windows 11' +
    ': *Show more options*). Turn each command on / off: - Order (separators between groups): **Storage scan** · **Find duplicates** · **Recent growth** ─ **Who has this folder open** ─ **Access chec' +
    'k…** · **Permission matrix** · **Back up & repair permissions…** ─ **Copy path** · **Copy network path (UNC)** · **Open command line here ▸** ─ **Attributes & dates…** · **Copy / move' +
    ' to…** · **Delete empty folders…** ─ **Place ransomware canaries…** (look first – who has it open – permissions – paths & command line – commands that change data – rarely used setu' +
    'p last). - Files only show: **Access check…** ─ **Copy path** · **Copy network path (UNC)** · **SHA-256 hash…** (paste the vendor''s hash to compare: MATCH / NO MATCH) ─ **Attributes & dates' +
    '…**. - **Copy network path (UNC)**: mapped Z: → `\\server\share\…`; folders inside a share of this computer → `\\computer\share\…`. **Attributes & dates…**: Read-only / Hidden / System / A' +
    'rchive, created / modified / accessed; optionally for all subfolders – only what you changed is applied. **Delete empty folders…**: lists them and asks; folders with desktop.ini / Thumbs.db are ke' +
    'pt. - **Open command line here ▸**: Command Prompt · PowerShell (PowerShell 7 when installed) · Windows Terminal – normal or **as administrator** (shield icon, UAC prompt); network folders `\\se' +
    'rver\share` work too (Command Prompt maps a temporary drive with `pushd`). - **One window**: commands that open a tab (scan, duplicates, permissions, who has it open…) go to the tFolderAudit window ' +
    'already open – a folder inside the scanned tree jumps to that branch without rescanning; selecting several folders and Scan = one combined scan (Multi-source – PRO); while scanning you are asked *' +
    'Stop & scan the new folder / Open a new window / Cancel*. **Hold Shift** = new window; Settings has *Always open a new window*. Quick commands (copy path, SHA-256, attributes, empty folders, command l' +
    'ine) always run on their own. - Computers with the old "Scan with tFolderAudit" item (≤ 1.0.22) switch to the new menu the next time the app opens. Command line / mass deployment: `tFolderAudit-cli.' +
    'exe --explorer-menu on [--off 11hash,14empty]` · `--explorer-menu off`.' + #10 +
    'LI	**AI assistant (MCP)** (PRO): connect Claude Desktop, Claude Code, VS Code, Cursor and ask in plain words ("which folders take the most space?", "how much can be cleaned up?", "who can write to the' +
    ' Accounting folder?") – the assistant calls `tFolderAudit-cli --mcp` (read-only by default), log `mcp-log.csv`. The **Add to every AI assistant on this computer** button (and *Add / fix* · *Remove*' +
    ' per row: Claude Desktop, Claude Code, Cursor, Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio) writes the right config file. The page also has **step-by-step instructions for Clau' +
    'de Desktop** (Settings › Developer › Edit Config; if the file already has content, add only `"mcpServers"` **inside** the outer `{ }` pair with a comma – do not paste a second `{ }` block), the ' +
    'snippet with your path (Copy button), the Claude Code command and **example questions**. Details and common errors: CLI guide, section *AI assistants*.' + #10 +
    'LI	**Linked apps**: whether tNetKit and tVideoAuto are on this machine (version, path) – buttons **Open**, **Install / reinstall…** (downloads the latest version from the official release page, SH' +
    'A-256 checked, installs **straight into the folder you choose** – no extra subfolder; suggested next to tinsoftware apps you already have, e.g. `E:\SOFTWARE\tFolderAudit` → `E:\SOFTWARE\tNetKit`, ' +
    'otherwise `%LOCALAPPDATA%\tinsoftware\<app>`; a folder holding other files offers a subfolder – no admin rights), **Choose path…** (app kept elsewhere), **Move…** (when installed: moves its whol' +
    'e install folder, keeping settings and fixing shortcuts; the app fixes its Explorer menu and schedules on its first start there), **About**. Drives tab › *Find network shared folders with tNetKit…' +
    '* opens tNetKit to pick shares and send them back to tFolderAudit for scanning. - **Browser – tKit tinsoftware extension** (bottom of the page): **CONNECT BROWSERS** registers tFolderAudit with Chro' +
    'me, Edge, Chromium, Brave, Cốc Cốc and Firefox found on this computer (current user only, no admin rights) · **Disconnect**; the status line shows which browsers are connected. Install the *tKit ' +
    'tinsoftware* extension and click *Refresh* in it: select / right-click a folder path (`D:\Data\Accounting`, `\\fs01\Data`) or a `file:///…` link › **Open in tFolderAudit** (scans, then opens the p' +
    'age straight away – Folder tree by default); the popup has a **Clean up Downloads** button (opens *Largest files* of your Downloads folder, with *By file age* · *Duplicates* buttons). The extension' +
    ' only opens the app with the folder you chose – it does not read files, open network ports or read your browsing history; any deleting / cleaning is done in the tFolderAudit window. After **Move…*' +
    '* of the install folder the registration points to the new place automatically.' + #10 +
    'LI	**License & updates**: Pro status, Activate Pro, Buy a license, automatic updates, check for updates. Automatic updates work on Windows and Linux: the `.tar.gz` edition replaces its files in the ba' +
    'ckground; the `.deb` edition asks for the administrator password and installs with apt. **Install folder** of tFolderAudit + **Open folder** · **Move…**: copies the whole install folder (settings, ' +
    'license, portable data) to the new location, reopens the app there and deletes the old one; Desktop / Start menu shortcuts, the Explorer context menu, schedules (Task Scheduler), AI assistants (MCP) a' +
    'nd start-with-Windows are updated. Schedules running under an account with a password: open Schedules & jobs › Edit › Save. Installs under Program Files keep settings in `%APPDATA%` – those are ' +
    'not moved.' + #10 +
    'H3	cost	Storage cost' + #10 +
    'P	Enter the **price per TB per month** (₫, USD…) and **copies kept** (1 primary + number of backups) → tFolderAudit turns storage into **money per year (estimate)**: in the summary bar, the *Cos' +
    't/year* column of Data groups, Duplicates (*costs ≈ …*), Recent growth and the File server handover document – for management reports. Empty = no money shown. CLI: `--cost-set <price> [--copies ' +
    'N] [--currency ₫]`.' + #10 +
    'H3	mail	Email & alerts' + #10 +
    'IMG	mail	Email & alerts' + #10 +
    'LI	Mail server: pick a preset (Gmail, Microsoft 365, …) or **Microsoft 365 – send via Microsoft Graph** (experimental): no SMTP password; click Save → the Microsoft sign-in page opens, enter the' +
    ' code shown (needs your organization''s app Client ID).' + #10 +
    'LI	**Gmail / Google Workspace**: the password box takes a 16-character **App password** (myaccount.google.com › Security › turn on 2-Step Verification › App passwords), not your Google password;' +
    ' Yahoo / Zoho likewise; Microsoft 365 needs *Authenticated SMTP* enabled or sending via Graph. The note under the password box changes with the selected service.' + #10 +
    'LI	Thresholds: drive almost full (% or forecast), sudden growth, data group / folder over quota, ransomware indicators.' + #10 +
    'LI	**Noise control**: the same alert is sent only when it is **new**, gets **worse** or is due for a **reminder** (N days); cleared alerts are listed as "resolved" in the next email. **URGENT** alerts' +
    ' also go to a separate list. Get notified when a schedule fails or does not run on time.' + #10 +
    'H3	jobs	Scheduled jobs' + #10 +
    'IMG	jobs	Scheduled jobs' + #10 +
    'P	Every schedule in one place: **Storage scan**, **Permission audit**, **Storage + permissions**, **SHA-256 verification**, **Copy & move**, **Organize by rules**.' + #10 +
    'LI	**New schedule ▾** → choose the type; the dialog: source / task, profile, **repeat** (every few hours · daily · days of the week · day N or last day of month), output folder (one date-time s' +
    'ubfolder per run, **keep N** most recent), email (never / always / only on new alerts), attach or list paths only, own recipients, **send each data group its own report**, **run as** (Windows: run whe' +
    'ther signed in or not – the password is passed to Windows only).' + #10 +
    'LI	The list shows last run, result, next run (**overdue!** when late) and email. **Run now** (in the background), **Pause** / **Resume**, **Modify**, **Delete**, **Report folder**. Below: the **run hi' +
    'story** – double-click opens that run''s folder.' + #10 +
    'LI	Windows: runs through Task Scheduler (*tFolderAudit* folder) – the app does not need to be open; a run missed because the computer was off starts when it is back on; no overlapping runs (schedule' +
    's wait for each other). Linux / NAS: the crontab line is shown when saving, or use the server edition (`--serve`).' + #10 +
    'LI	Command line: `--list-jobs`, `--job <ID | name>` (exactly what Task Scheduler / cron calls).' + #10 +
    'H3	unitmail	Recipients by data group' + #10 +
    'IMG	unitmail	Recipients by data group' + #10 +
    'P	The second tab in **Email & alerts**. One recipient list per **data group** (department…). When a scan schedule has *Send each data group its own report* on, each manager receives only their group' +
    '''s report (with the group''s quota alerts); IT still gets the summary. **Send a test email to the selected row** checks the address.' + #10 +
    'H2	pro	Activate Pro' + #10 +
    'IMG	pro	Activate Pro' + #10 +
    'P	**PRO** features have a 30-day trial; after that a key is needed – the free features keep working. Open **ⓘ › Activate Pro**.' + #10 +
    'LI	**Short key** `TFA-XXXX-XXXX-XXXX-XXXX`: paste it and click **Activate** (needs Internet – the tinsoftware server counts computers).' + #10 +
    'LI	Computers without Internet: **Copy machine ID**, then on a phone or another computer open **tbox.tinsoftware.net/en/activate/tfolderaudit**, enter the short key + machine ID → get a **long key** ' +
    '`TFA1-…` (or a **.lic** file) for that computer only (uses one seat, like online activation). Paste it or **Open .lic file…**. **Remove key from this computer** frees its seat before moving to ano' +
    'ther computer.' + #10 +
    'LI	Perpetual (use forever, updates until the update date) or annual plans.' + #10 +
    'LI	**tKit Suite key** `TKS-XXXX-XXXX-XXXX-XXXX` (long key `TKS1-…`): one key unlocks Pro in **every tKit app** (tFolderAudit, tNetKit, tCleanKit, tVideoAuto… and future apps), annual, counted **pe' +
    'r computer** – one computer using several apps is still one seat. Activate it in one app and the other tKit apps on the computer pick it up (*tKit Pro already on this computer*). Offline: get the lo' +
    'ng key with the **"for TKS keys" machine ID** shown in Activate Pro. Settings › License & updates shows **Applies to: …**.' + #10 +
    'H2	keys	Keyboard shortcuts' + #10 +
    'TR	Key	Action' + #10 +
    'TR	F1	User guide – section for the current tab' + #10 +
    'TR	F5 / Shift+F5	Rescan the whole root / rescan only the selected branch' + #10 +
    'TR	Esc	Stop scanning' + #10 +
    'TR	Enter	Open' + #10 +
    'TR	Del / Shift+Del	Delete to Recycle Bin / delete permanently' + #10 +
    'TR	Ctrl+C	Copy path' + #10 +
    'TR	Ctrl+F · F3	Find in tree · next match' + #10 +
    'TR	Alt+← / Alt+→ / Alt+↑	Back / forward / parent folder' + #10 +
    'TR	Ctrl+E	Export full report' + #10 +
    'TR	Ctrl+Shift+F	Quick search by name across drives' + #10 +
    'TR	Ctrl+Shift+E	Export the current tab as shown' + #10 +
    'TR	Ctrl+,	Settings' + #10 +
    'TR	Menu / Shift+F10	Context menu' + #10 +
    '/T' + #10 +
    'H2	data	Data & privacy' + #10 +
    'LI	The portable edition keeps settings, profiles, scan history and logs **next to the exe** (works from a USB drive); if the exe folder is not writable they go to `%APPDATA%\tinsoftware\tFolderAudit`.' +
    ' The location is shown in **ⓘ**.' + #10 +
    'LI	Scanning happens entirely on this computer – no file names, paths or reports are sent anywhere. Only the update check and online Pro activation contact a server (details in **ⓘ › Privacy**).' + #10;
