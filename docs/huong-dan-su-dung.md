# Hướng dẫn sử dụng tFolderAudit

Hướng dẫn từng thẻ của giao diện. Trong app: bấm **F1** để mở đúng mục của thẻ đang xem, hoặc **ⓘ › Hướng dẫn sử dụng**.
Cửa sổ hướng dẫn: mục lục bên trái (nhấp để nhảy tới mục), ô tìm (Ctrl+F, Enter / F3 kết quả kế), chọn ngôn ngữ hướng dẫn,
nút **Sao chép** ở mỗi khối lệnh, **Mở trong trình duyệt** để in.
Dòng lệnh (Task Scheduler, Server Core, NAS) có tài liệu riêng: **ⓘ › Hướng dẫn dòng lệnh**.

Các thẻ **kiểm tra** (Cây thư mục → Thư mục chia sẻ) **chỉ đọc**: không đổi tên, không xoá, không sửa quyền / Active Directory,
không đóng file, không ngắt phiên. Chỉ thẻ **Công cụ** thay đổi dữ liệu – luôn có chạy thử, hỏi lại, nhật ký và hoàn tác khi làm được.

## Bắt đầu: quét một ổ đĩa / thư mục {#start}

![Màn hình chính sau khi quét](tree)

1. Chọn nguồn ở ô **Ổ đĩa / thư mục**: gõ đường dẫn (`D:\Data`, `\\maychu\share`), bấm **Nguồn quét ▾** để chọn ổ đĩa / chia sẻ,
   hoặc **Chọn thư mục…** – nhanh nhất: **kéo thả** thư mục / ổ đĩa từ Explorer vào cửa sổ là quét ngay (thả file = quét thư mục
   chứa file; thả nhiều thư mục = quét chung nhiều nguồn – PRO).
2. Bấm **QUÉT** (F5). Thanh trạng thái hiện tiến độ; **Dừng** (Esc) để ngừng – phần đã quét vẫn xem được.
3. Xong, các thẻ phía dưới dùng chung kết quả quét. F5 = quét lại cả thư mục gốc; Shift+F5 = chỉ quét lại nhánh đang chọn
   trong cây (nhanh hơn khi vừa dọn một thư mục).

- **Chạy quyền quản trị**: nút trên thanh đầu mở lại app bằng UAC – đọc được cả thư mục bị chặn quyền (bật `SeBackupPrivilege`).
- **Quét nhiều nguồn** (PRO): **Nguồn quét ▾ › Bộ nguồn quét…** gom nhiều ổ / chia sẻ thành một bộ có tên; quét chung thành một cây,
  mỗi nguồn một nhánh cấp 1. Ô đường dẫn cũng nhận `nguồn 1|nguồn 2`.
- **Từ tNetKit**: máy trạm / thư mục chia sẻ tNetKit tìm thấy có nút **Mở bằng tFolderAudit** (quét chia sẻ đó, mở thẳng thẻ
  Phân quyền hoặc File lớn nhất) và **Xuất chia sẻ cho tFolderAudit…** (lưu thành bộ nguồn rồi quét chung một cây).
- **Nguồn từ xa** (thử nghiệm, bật ở Cài đặt): **Nguồn quét ▾ › FTP / SFTP · OneDrive / SharePoint…**.
- **Bấm logo / tên tFolderAudit** (góc trái) = mở Giới thiệu.
- **Nút phiên bản** (luôn có, đầu dãy nút bên phải – cạnh nút Quyền quản trị): **xanh** = đang dùng bản mới nhất · **cam** = có bản mới (*Có bản 1.0.25*), đang tải, hoặc đã tải xong chờ khởi động lại · **đỏ** = bản đang dùng **đã cũ** (bản mới hơn đã ra từ 30 ngày, hoặc cách từ 2 bản) · tối = chưa kiểm tra. Bấm vào tuỳ tình huống: xem Giới thiệu, mở bảng cập nhật (có gì mới + Cập nhật ngay), khởi động lại để dùng bản mới, hoặc kiểm tra ngay.
- Thanh đầu còn có: ngôn ngữ, cỡ chữ **Aa** (đổi ngôn ngữ / cỡ chữ **áp dụng ngay**, không cần mở lại app – kết quả quét, thẻ đang xem, việc đang chạy như quét, sao chép, theo dõi thư mục vẫn giữ nguyên; đang mở hộp thoại thì tự áp dụng khi hộp đóng), **Hướng dẫn** (F1 – mở đúng mục của thẻ đang xem), **ⓘ** Giới thiệu & kích hoạt Pro, **Cài đặt** (Ctrl+, – ngoài cùng bên phải, mở thẻ **Cài đặt** cuối dãy thẻ).
- Mỗi lần quét lưu một bản tóm tắt nhỏ trên máy để so sánh lần sau (xu hướng, tăng / giảm).

## Cây thư mục {#tree}

Cây dung lượng: mỗi dòng một thư mục (tuỳ chọn hiện cả file), thanh % so với thư mục cha, số file / thư mục, ngày sửa.

- Bấm tiêu đề cột để sắp xếp; chuột phải tiêu đề cột để chọn cột hiện / ẩn.
- Nút mở rộng theo cấp (1, 2, 3 cấp / *Mở rộng hết*), lùi / tiến / lên thư mục cha (Alt+← / Alt+→ / Alt+↑), thanh đường dẫn,
  **Ctrl+F** tìm trong cây (F3 / Shift+F3 kết quả kế / trước).
- **Lọc** (menu Hiển thị): ẩn thư mục rỗng, chỉ hiện một loại file (ảnh, video…), lọc theo mẫu tên.
- **Bản đồ dung lượng** bên phải (treemap): ô càng to càng nặng; nhấp ô để chọn thư mục trong cây.
- **Chuột phải** một thư mục: Mở, Hiện trong Explorer, Sao chép đường dẫn, Quét thư mục này, Quét lại nhánh, Xuất báo cáo thư mục này,
  Xuất sơ đồ cây thư mục, Đặt làm nhóm dữ liệu, Loại khỏi kết quả, CMD / PowerShell tại đây, Xoá… – kèm menu chuột phải của Windows
  (Shift + chuột phải: thêm lệnh mở rộng).
- **Del** = vào Thùng rác, **Shift+Del** = xoá vĩnh viễn (có hỏi lại). Kết quả tự cập nhật, không cần quét lại.
- **Xuất bảng như đang hiển thị** (Ctrl+Shift+E): PDF / HTML / CSV đúng các cột, thứ tự, sắp xếp, bộ lọc và các nhánh đang mở.

## Nhóm dữ liệu {#units}

![Thẻ Nhóm dữ liệu](units)

Nhóm dữ liệu = các thư mục là "khoá" của báo cáo (phòng ban, dự án…), ở cấp nào cũng được.

- Đặt nhanh: chuột phải thư mục trong cây › **Đặt làm nhóm dữ liệu** / **Đặt các thư mục con làm nhóm dữ liệu**.
- **Sửa nhóm dữ liệu…**: lưới *Thư mục → Tên hiển thị → Nhóm* (VD `Ke toan` → *Phòng Kế toán* → *Khối Văn phòng*); chọn nhiều
  thư mục một lần bằng **Chọn thư mục…**. Các nhóm dữ liệu cùng nhóm được gom thêm một bảng trên báo cáo.
- **Trừ nhóm con khỏi nhóm cha** (mặc định bật): khi chọn cả `Ke toan` và `Ke toan\Hoa don`, mỗi byte chỉ tính cho một nhóm,
  tổng = 100%. Bỏ chọn để nhóm cha tính cả thư mục như Properties của Windows.
- Cột **So với lần trước** cho biết tăng / giảm từ lần quét trước.
- Cuối thẻ: **Xu hướng dung lượng** – biểu đồ tổng và các nhóm lớn nhất (tối đa 180 ngày), tốc độ tăng / tháng, ngày ổ dự kiến đầy.
- Nhóm dữ liệu lưu trong **hồ sơ báo cáo** đang chọn (ô *Hồ sơ* trên thẻ).

## Phân loại file {#class}

Ba thẻ con: **Theo loại file**, **Theo tuổi file** (có bản đồ dung lượng, xuất như đang hiển thị) và **Theo chủ sở hữu**.

### Theo loại file {#types}

![Theo loại file](types)

Dung lượng & số file theo nhóm loại (tài liệu, ảnh, video, âm thanh, nén & sao lưu, mã nguồn…) và theo từng đuôi file.
Mở một nhóm để xem các đuôi bên trong; chuột phải để lọc cây theo loại đó.

### Theo tuổi file {#ages}

Dung lượng theo ngày sửa cuối (dưới 30 ngày, 1–6 tháng, 6–12 tháng, 1–2 năm, 2–5 năm, trên 5 năm) – để lên kế hoạch lưu trữ
hoặc dọn dữ liệu cũ. Ngưỡng "file cũ" đặt trong hồ sơ báo cáo.

### Theo chủ sở hữu {#owners}

Ai đang chiếm bao nhiêu dung lượng: bấm **Đọc chủ sở hữu** – đọc chủ sở hữu (Owner) từng file của lần quét (chạy nền, chậm với
thư mục lớn / ổ mạng). Bảng: chủ sở hữu, dung lượng, %, số file, chi phí / năm (nếu bật Chi phí lưu trữ). Dòng **tài khoản không
xác định (SID mồ côi)** tô cam – **Sửa tài khoản không xác định…** mở Phân quyền › Sao lưu & sửa quyền. Xuất CSV.

## Tìm file {#findgrp}

### Tìm nhanh {#quick}

![Tìm nhanh](quick)

Tìm theo **tên** trên cả ổ, gõ tới đâu ra tới đó – **không cần quét** (kiểu "Everything"). Mở bằng **Ctrl+Shift+F**.

- Windows + ổ **NTFS** + chạy bằng **Quyền quản trị**: đọc thẳng bảng MFT qua nhật ký thay đổi USN – vài giây cho cả triệu file, sau đó
  tự cập nhật theo nhật ký (file mới tạo / đổi tên / xoá hiện ngay). Ổ khác (FAT, exFAT, mạng), không có quyền quản trị, Linux / NAS:
  duyệt thư mục một lần rồi giữ chỉ mục trong bộ nhớ (bấm **Lập lại chỉ mục** để đọc lại).
- Chọn phạm vi: **Mọi ổ cứng** hoặc một ổ. Chỉ đọc tên – dung lượng, ngày sửa chỉ lấy cho kết quả hiện ra. File có nhiều tên
  (liên kết cứng – hard link, VD file hệ thống trong `System32` cũng nằm ở `WinSxS`) chỉ hiện một đường dẫn khi đọc qua MFT.
- Cú pháp (nút **?**): `hop dong` (đủ các từ, không phân biệt hoa thường, gõ không dấu cũng được) · `"bao cao thang"` (cả cụm) ·
  `*.bak`, `~$*` (mẫu tên) · `ext:pdf,docx` · `path:KeToan` · `folder:` / `file:` · `size:>1gb`, `size:<10kb` ·
  `modified:>2026-01-01` · `!tam` (loại trừ).
- Chuột phải kết quả: **Mở**, **Mở thư mục chứa**, **Sao chép đường dẫn**, **Quét dung lượng thư mục này**.
- Khác **Theo điều kiện** bên cạnh: thẻ đó lọc trong *kết quả quét* (có dung lượng thư mục, thuộc tính, tuổi file…); Tìm nhanh tìm tên
  trên cả ổ, không cần quét trước.

### Theo điều kiện {#find}

![Tìm file theo điều kiện](findq)

Tìm trong kết quả quét (không đọc lại đĩa): tên / trừ tên (mẫu `* ?`), đuôi, thư mục chứa, dung lượng, ngày sửa, thuộc tính
(ẩn, hệ thống, chỉ đọc, chỉ lưu trên mây…) – mọi điều kiện cùng đúng.

- 10 bộ có sẵn (Outlook .pst, video lớn, file cũ hơn 1 năm…); **Lưu** bộ điều kiện riêng để dùng lại.
- Gõ thẳng cú pháp ngắn, VD `ext=pst,ost; size>=1GB; age>=365` (giống dòng lệnh `--find`).
- Chuột phải kết quả: mở, hiện trong Explorer, sao chép đường dẫn, xoá… Xuất PDF / HTML / CSV.

### Theo định dạng {#ftype}

Liệt kê file theo **nhóm**: Video, Ảnh, Nhạc & âm thanh, Văn bản, Bảng tính, Trình chiếu, PDF, Sách điện tử, Nén, Đĩa ảo & ISO,
Bản sao lưu, Email, Cơ sở dữ liệu, Chương trình & cài đặt, Script & lối tắt, Mã nguồn, Font, Thiết kế & CAD.

- **Cơ bản (miễn phí)**: theo đuôi file, lấy ngay từ kết quả quét – không đọc file. Lọc cỡ tối thiểu, lọc theo tên / thư mục, sắp theo cột, xuất CSV.
- **Nhận diện loại thật (PRO)**: đọc 64 KB đầu mỗi file, nhận diện theo chữ ký nội dung (như lệnh `file` / libmagic) – tìm được cả
  file đã **đổi đuôi** hoặc **không có đuôi**. Trạng thái từng file:
  - **Đuôi sai** – VD `phim.dat` thật ra là video MP4, `baocao.xlsx` thật ra là Word.
  - **Không có đuôi** – nhận diện được loại nhưng tên không có đuôi.
  - **Giả dạng – nguy hiểm** – chương trình / script mang đuôi ảnh, tài liệu (`hoadon.jpg` là exe), tên hai đuôi (`hoadon.pdf.exe`),
    tên có ký tự đảo chiều. Không mở – kiểm tra bằng phần mềm diệt virus.
  - **Nội dung không khớp đuôi** – đuôi `.docx`, `.jpg`, `.pdf`… nhưng nội dung không phải loại đó: file hỏng; nội dung toàn dữ liệu
    ngẫu nhiên thì có thể đã **bị mã hoá (mã độc tống tiền)**.
- Ô **Hiện** lọc theo trạng thái (mặc định *Có vấn đề* khi chọn *Tất cả nhóm*). Cột **Thông tin**: ảnh – cỡ, ngày chụp, máy ảnh (EXIF);
  video – cỡ khung hình, thời lượng (MP4 / MOV / AVI).
- **Sửa đuôi…** đổi đuôi các file *Đuôi sai* / *Không có đuôi* về đúng loại (`phim.dat` → `phim.mp4`) – chỉ đổi tên, ghi nhật ký
  `type-log\`, chuột phải › *Hoàn tác lần sửa đuôi gần nhất*. Không bao giờ đổi thành đuôi chương trình; file giả dạng không sửa, không mở được từ đây.
- Có bộ nhớ đệm (`typecache.tsv`) – lần sau chỉ đọc file mới / đã đổi; bỏ qua file chỉ có trên mây (không kích hoạt tải về).

### File lớn nhất {#files}

1.000 file lớn nhất trong kết quả quét, sắp theo dung lượng; dùng chung menu chuột phải với *Theo điều kiện*.

### Trùng lặp {#dup}

![Tìm file trùng lặp](dup)

Tìm file **trùng nội dung** (giống từng byte, không xét tên hay ngày). Bấm **Tìm trùng**.

- Cách tìm đọc đĩa ít nhất: cùng kích thước → băm phần đầu / giữa / cuối → băm toàn bộ (xxHash64). Có bộ nhớ đệm – lần sau chỉ băm file đã đổi.
- Không tính nhầm: hard link, file chỉ có trên mây (OneDrive chưa tải về), file hệ thống được bỏ qua.
- Mặc định bỏ file < 500 KB, lọc được theo loại. **Dung lượng lãng phí** = (số bản − 1) × kích thước, xem theo nhóm dữ liệu.
- **Bản giữ lại** theo quy tắc (cũ nhất, mới nhất, đường dẫn ngắn nhất, thư mục ưu tiên); chuột phải › *Giữ lại bản này* để chọn tay.
- Mặc định **chỉ báo cáo**. **Xử lý…** chỉ áp cho bản thừa đã tích chọn, theo bậc: dời vào thư mục cách ly (hoàn tác được) ·
  Thùng rác · thay bằng hard link · xoá vĩnh viễn. Mỗi bậc có cảnh báo, phải tích xác nhận; bậc nặng phải gõ số file.
  Ngay trước khi xử lý, file được băm lại – file đã đổi / đang khoá bị bỏ qua. Nhật ký ở `dup-log\`.

**Kiểu tìm** (PRO – không đọc nội dung, chỉ dùng tên, cỡ, ngày từ lần quét nên rất nhanh):

- **Trùng tên** – cùng tên file ở các thư mục khác nhau (không phân biệt hoa thường, dấu tiếng Việt); ghi rõ *cùng cỡ* (nhiều khả năng trùng) hay *khác cỡ*.
- **Tên gần giống** – bỏ dấu, ký tự ngăn cách và đuôi kiểu bản sao (`Copy`, `(1)`, `final`, `_v2`…) rồi so độ giống tên trong cùng đuôi file; chọn mức **Giống ≥** (mặc định 85%).
- **Chuỗi bản sao lưu / phiên bản** – cùng gốc tên, khác mốc thời gian (`ketoan_2026-12-01.bak`, `site_20261201_2300.zip`, `01-12-2026`…) hoặc số phiên bản (`_v2`, `(3)`, `.001`, `.bak`).
  Mốc lấy từ tên, không có thì ngày sửa. **Chính sách giữ**: N bản mới nhất · bản trong N ngày (tối thiểu M) · GFS (bản mới nhất mỗi ngày / tuần / tháng / năm) – gõ được chính sách riêng, đổi lúc nào cũng được không cần tìm lại; bản **ngoài chính sách** là bản có thể dọn. **Sức khoẻ sao lưu** cảnh báo bản mới nhất quá cũ, thiếu lần sao lưu, bản nhỏ bất thường. Mặc định mỗi thư mục một chuỗi – bật *Gộp chuỗi ở nhiều thư mục* để gộp.
- **Sắp xếp** nhóm: lãng phí nhiều nhất · tên · cỡ file · mới nhất · nhiều bản nhất · đường dẫn. Chuột phải › **Không phải trùng** để ẩn nhóm (lần sau không hiện – `dup-ignore.txt`).
- Nhóm theo tên không chắc trùng nội dung → chỉ cho **Cách ly** / **Thùng rác**; ngay trước khi xử lý kiểm lại cỡ & ngày sửa.
- Chạy định kỳ: **Cài đặt › Lịch & tác vụ › Lịch mới › Kiểm tra chuỗi sao lưu** (báo cáo + email cảnh báo *Sức khoẻ sao lưu*).

## Phân quyền {#perm}

![Ma trận phân quyền](perm)

Ma trận **tài khoản × thư mục** theo quyền NTFS (chỉ đọc). Chọn độ sâu rồi bấm **Lập ma trận**.

- Mã quyền theo chuẩn icacls: **F** Toàn quyền · **M** Sửa · **RX** Đọc & thực thi · **R** Đọc · **W** Ghi; **`*`** = có quyền đặc biệt /
  Deny một phần (bấm ô để xem chi tiết); **✕** = bị từ chối. Ô tô màu theo level nơi quyền được đặt.
- **Tra Active Directory**: mở nhóm thành thành viên (kể cả nhóm lồng nhau), lấy họ tên / phòng ban. Bỏ chọn để chỉ dùng nhóm cục bộ.
- Thao tác trên ma trận: tiêu đề có **▸N** = còn N thư mục con → nhấp đúp để xem sâu thêm; chuột phải tiêu đề để thu gọn nhánh,
  đưa thư mục ra ngoài phạm vi; nhấp đúp ô họ tên / phòng ban để sửa rồi **Lưu họ tên** (file CSV ánh xạ).
- **Sắp xếp & ẩn**: đổi thứ tự tài khoản / thư mục (Alt+mũi tên), tạm ẩn, ẩn / hiện cột *Họ tên*, *Phòng ban*, *Ghi chú*.
- **Ngoài phạm vi (N)**: thư mục / tài khoản không đưa vào kiểm tra (VD tài khoản sao lưu) – báo cáo luôn ghi rõ phạm vi.
- Chế độ xem **Ngoại lệ & rủi ro**: nhóm chung có quyền ghi, cấp quyền trực tiếp cho người dùng, Toàn quyền cho tài khoản thường,
  không xác định, tài khoản bị vô hiệu hoá, Deny, tắt kế thừa… kèm khuyến nghị.
- Chế độ xem **Thay đổi**: so với lần kiểm tra trước (quyền mới cấp, bị thu hồi, tài khoản mới / không còn).
- **Hồ sơ** phân quyền (ô *Hồ sơ*, nút ⋯) ghi nhớ độ sâu, nhánh riêng, họ tên, phạm vi, màu và cách hiển thị.
- **Xuất…**: Excel (.xlsx) có màu, HTML, CSV – *như đang hiển thị* hoặc *đầy đủ*, chọn cột / tài khoản / thư mục, có xem trước.
  **Thông tin báo cáo…** để đặt tiêu đề, số hiệu, kính gửi, mức độ mật; **Báo cáo sạch** (PRO) bỏ thương hiệu tFolderAudit.
- Đã quét dung lượng cùng thư mục gốc thì tiêu đề thư mục ghi thêm dung lượng cả nhánh.

Thẻ **Phân quyền** có 4 thẻ con: **Ma trận quyền** (ở trên) · **Kiểm tra truy cập** · **Quyền tạm thời** · **Sao lưu & sửa quyền**.

### Kiểm tra truy cập {#access}

![Kiểm tra truy cập](access)

"Vì sao người này không vào được thư mục?" – nhập hoặc **chọn tài khoản** (nút ▾: vừa dùng, đang có quyền ở thư mục, nhóm có sẵn, tài khoản của máy; gõ từ 2 chữ để tìm trong Active Directory) – người hoặc nhóm: `CONGTY\lan.nguyen`, `lan.nguyen`, tên nhóm – và
**thư mục**, bấm **Vì sao bị từ chối?**. Chuột phải thư mục trong cây › *Kiểm tra truy cập…* cũng mở thẻ này.

- tFolderAudit tính **quyền hiệu lực** như tab *Effective Access* của Windows: mọi nhóm của người đó (kể cả nhóm AD lồng nhau, Everyone,
  Authenticated Users), quyền **chia sẻ** (khi vào qua `\\máy\chia sẻ` – hoặc chia sẻ cục bộ chứa thư mục) và quyền **NTFS**, lấy phần chung.
- Kết luận: *Toàn quyền / Sửa / Chỉ đọc / Không vào được* + **chỗ đang chặn**: quyền chia sẻ thấp hơn NTFS · mục **Từ chối (Deny)** của
  nhóm nào (kế thừa từ thư mục nào) · không có mục quyền nào · thư mục **chặn kế thừa**. Bảng dưới liệt kê từng mục quyền khớp với người
  đó (lớp, cho phép / từ chối, quyền, tài khoản / nhóm, kế thừa từ đâu) và danh sách nhóm của người đó.
- Sửa nhanh: **Cấp quyền Đọc… / Cấp quyền Sửa…** (thêm đúng một mục quyền, ghi `perm-fix-log.csv`) hoặc **Cấp tạm thời…** (PRO). Nên cấp
  cho **nhóm** phòng ban thay vì từng người.
- Linux / NAS: tính theo uid + các nhóm (lệnh `id`) với ACL POSIX / quyền chủ – nhóm – người khác. Miễn phí.

### Quyền tạm thời {#tempaccess}

![Quyền tạm thời](tempaccess)

Cấp quyền **có ngày hết hạn** (VD kiểm toán 7 ngày, người làm thay 2 tuần): thư mục, tài khoản, **Đọc / Sửa**, thời hạn (1 – 90 ngày),
lý do → **Cấp quyền tạm thời**.

- Hết hạn thì tFolderAudit **tự thu hồi đúng mục quyền đã cấp** (không đụng quyền khác): lịch *Thu hồi quyền tạm thời* chạy mỗi giờ
  (tự tạo ở Cài đặt › Lịch & tác vụ); mở thẻ cũng tự thu hồi mục quá hạn. Email nhắc trước 1 ngày (nếu đã cài email).
- Danh sách: thư mục, tài khoản, quyền, từ – hết hạn, còn lại, trạng thái, người cấp, lý do; **Thu hồi ngay…**, **Gia hạn 7 ngày**,
  *Hiện cả mục đã thu hồi*. Mọi lần cấp / thu hồi ghi nhật ký. PRO.

### Bị từ chối khi quét {#denied}

Thư mục / file bị từ chối truy cập (*Access denied*) hoặc lỗi khi quét (đường dẫn hỏng, đang khoá) kèm lý do. Nhiều dòng
*Access denied* → quét lại bằng **Chạy quyền quản trị**, hoặc dùng **Kiểm tra truy cập** để xem tài khoản đang bị chặn ở đâu.

### Rà soát quyền định kỳ {#review}

![Rà soát quyền định kỳ](review)

Rà soát quyền truy cập định kỳ (*Access review* – ISO/IEC 27001 A.5.18): người phụ trách từng nhóm dữ liệu xác nhận ai được
giữ quyền, ai phải thu hồi – nên làm mỗi quý.

1. **Lập đợt rà soát**: đọc quyền thư mục của từng **nhóm dữ liệu** (chưa có nhóm → chọn thư mục dữ liệu chung, mỗi thư mục con
   là một nhóm) – mỗi tài khoản / nhóm một dòng: quyền cao nhất, cấp trực tiếp hay kế thừa, có Từ chối. Tài khoản **không xác
   định** hoặc **đã vô hiệu hoá** được gợi ý sẵn THU HỒI.
2. **Gửi người phụ trách…** (PRO): mỗi nhóm gửi cho người nhận của nhóm (Cài đặt › Email & cảnh báo › Người nhận theo nhóm dữ
   liệu) kèm file CSV – người phụ trách điền cột *Quyết định* **GIỮ** hoặc **THU HỒI** rồi gửi lại.
3. **Nhập file đã điền…** (chọn nhiều file một lần) – hoặc chuột phải các dòng › GIỮ / THU HỒI ngay trong app.
4. **Thu hồi các mục THU HỒI…** (PRO): tự **sao lưu quyền** thư mục trước, rồi gỡ quyền ghi trực tiếp của tài khoản đó. Quyền
   **kế thừa** không gỡ ở đây – ghi rõ để thu hồi ở thư mục cha (nơi cấp).
5. **Biên bản…**: biên bản HTML (in / lưu PDF) – từng nhóm, quyết định, người quyết định, thời điểm, kết quả thực hiện, chỗ ký.

**Lịch rà soát…** (PRO): tự lập đợt mới và gửi người phụ trách mỗi 3 / 6 / 12 tháng. Dòng lệnh: `--access-review`,
`--access-review-import`, `--access-review-apply`, `--access-review-minutes`.

### Sao lưu & sửa quyền {#permfix}

![Sao lưu & sửa quyền](permfix)

Ba thẻ con – dùng khi quyền thư mục bị sửa nhầm, trước khi chuyển dữ liệu sang máy chủ mới, hoặc khi gặp "Access denied".

- **Sao lưu quyền**: lưu chủ sở hữu + danh sách quyền (ACL) của cả cây thư mục (tuỳ chọn cả file, kèm SACL – cần Quyền quản trị) thành
  2 tệp: `.tfaacl` (tFolderAudit đọc, so sánh, khôi phục) và `.icacls` – khôi phục được bằng lệnh có sẵn của Windows trên máy không có
  tFolderAudit: `icacls "<thư mục cha của gốc>" /restore "<tệp>.icacls"`. Linux: ACL POSIX qua `getfacl` (khôi phục `setfacl --restore`).
  Danh sách **bản sao lưu gần đây** – bấm đúp để khôi phục. **Đặt lịch…** (PRO): lịch *Sao lưu quyền* hằng ngày, giữ nhiều bản.
- **Khôi phục quyền**: chọn bản sao lưu, **So sánh với hiện tại** (mục nào đã khác: hiện tại ↔ trong bản sao lưu) rồi **Khôi phục quyền…** –
  chỉ ghi lại các mục khác, cha trước con. *Khôi phục vào* thư mục khác khi đã chuyển dữ liệu sang ổ / máy khác; tuỳ chọn khôi phục cả
  chủ sở hữu.
- **Sửa quyền** (Windows / NTFS): **Bật kế thừa** (thư mục đang chặn kế thừa) · **Đặt lại quyền mọi mục con theo thư mục cha** (như
  `icacls /reset /t` – PRO) · **Xoá tài khoản không xác định** (quyền cấp cho tài khoản đã bị xoá, hiện dạng `S-1-5-21-…`) ·
  **Nhận quyền sở hữu** (chủ sở hữu → Administrators + Toàn quyền cho Administrators, như `takeown` + `icacls /grant`). **Chạy thử** liệt
  kê mục sẽ thay đổi; **Sửa quyền…** luôn **tự sao lưu** quyền hiện tại trước (thư mục `perm-backups` trong cấu hình) – **Hoàn tác lần sửa
  trước** = khôi phục bản đó. Mỗi thay đổi ghi `perm-fix-log.csv`. Không cho sửa cả cây ở thư mục hệ thống (Windows, Program Files,
  ProgramData) và gốc ổ.
- Miễn phí: sao lưu, khôi phục, sửa riêng một thư mục. PRO: **Cả thư mục con**, đặt lại quyền, lịch sao lưu quyền, MCP `perm_fix`.

## Bảo mật {#sec}

Hai thẻ con: **Dấu hiệu bất thường** (chỉ đọc) và **Bẫy mã độc tống tiền**.

![Thẻ Bảo mật](security)

**Dấu hiệu bất thường** – kiểm tra nhanh tự chạy từ kết quả quét (không đọc thêm đĩa); **Kiểm tra sâu** đọc thêm (chạy nền, có việc cần quyền quản trị).
Chọn một nhóm / dòng để xem ý nghĩa & khuyến nghị. Các dấu hiệu là gợi ý để kiểm tra – có thể báo nhầm.

- Dấu hiệu **mã độc tống tiền**: đuôi của họ mã độc đã biết, file "hướng dẫn chuộc dữ liệu", nhiều tài liệu cùng bị thêm một đuôi lạ,
  nhiều file bị sửa trong cùng một giờ.
- **Mã hoá EFS** (cao nếu không có tác nhân khôi phục), **thư mục ngụy trang CLSID**, **luồng dữ liệu phụ (ADS)**,
  **chủ sở hữu** là tài khoản đã xoá, file / thư mục **ẩn**, đường dẫn quá dài, tên lỗi, liên kết, file nén / thưa / trên mây.
- **Kiểm toán truy cập (Auditing – SACL)** (kiểm tra sâu, cần quyền quản trị): mục kiểm toán của thư mục, đối chiếu chính sách
  *Audit File System* của máy.
- Xuất HTML / CSV.

### Bẫy mã độc tống tiền {#canary}

![Bẫy mã độc tống tiền](canary)

Phát hiện mã độc tống tiền (*ransomware*) **ngay khi nó bắt đầu mã hoá**, trước khi lan hết dữ liệu: đặt **file mồi**
(*canary / honeyfile*) vào các thư mục chia sẻ quan trọng – 2 file mỗi thư mục, tên đứng **đầu** và **cuối** danh sách (mã độc
thường mã hoá theo thứ tự tên). Người dùng thật không cần mở; file mồi bị **sửa, xoá hoặc đổi tên** (thêm đuôi lạ) là báo động.

- **Đặt file mồi** / **Gỡ** / **Đặt lại** (sau khi xử lý xong sự cố) / **Kiểm tra ngay**. Khi app đang mở: kiểm tra mỗi 15 giây,
  báo động thì hiện cửa sổ cảnh báo + nhật ký (kể cả khi đang ở thẻ khác) – miễn phí.
- **Gửi email khẩn** (PRO): tới người nhận chung + người nhận *cảnh báo khẩn* (Cài đặt › Email & cảnh báo).
- **Tự ngắt phiên SMB của người nghi ngờ** (PRO, Windows, cần quyền quản trị máy chủ): người đang mở file mồi / nhiều file để ghi
  nhất trên máy chủ bị ngắt mọi kết nối chia sẻ – chặn mã hoá lan tiếp. Nút **Ngắt phiên người nghi ngờ** làm tay.
- **Theo dõi liên tục (khi app đóng)…** (PRO): lịch chạy nền mỗi giờ, mỗi lần canh 59 phút (kiểm tra mỗi 30 giây).
- Việc cần làm khi báo động: ngắt mạng máy nghi nhiễm, tạm dừng chia sẻ, kiểm tra **Shadow Copy** / bản sao lưu (Ổ đĩa › Tổng quan).
- Dòng lệnh: `--canary-place`, `--canary-check` (mã thoát 3 = bị tác động), `--canary-watch <phút>`, `--canary-list`,
  `--canary-rearm`, `--canary-remove`. Trợ lý AI: công cụ `ransomware_canaries`.

## Ổ đĩa {#vol}

Bốn thẻ con: **Tổng quan ổ đĩa** · **Tăng trưởng gần đây** · **Sức khoẻ ổ đĩa** · **Thùng rác**.

![Thẻ Ổ đĩa](volume)

**Tổng quan ổ đĩa** (Windows): thông tin ổ / máy chủ chứa thư mục đang chọn (thư mục `\\máy\chia sẻ` thì hỏi máy chủ đó – cần
quyền quản trị). Bấm **Kiểm tra**.

- **BitLocker**: trạng thái, thuật toán, khoá bảo vệ – cảnh báo ổ dữ liệu không mã hoá, không có mật khẩu khôi phục.
- **Shadow Copy / VSS**: số bản, cũ nhất / mới nhất. **Hạn mức** NTFS và FSRM.
- Trên: **Cần chú ý** (mức, mục, phát hiện, khuyến nghị – gồm cả chia sẻ); dưới: bảng ổ đĩa.

## Thư mục chia sẻ {#shares}

![Thư mục chia sẻ](shares)

Như *Computer Management › Shared Folders* của Windows, dùng chung lần **Kiểm tra** với Ổ đĩa › Tổng quan:

- **Chia sẻ & quyền hiệu lực**: các chia sẻ SMB; quyền qua mạng = chặt hơn giữa quyền chia sẻ và quyền NTFS ở gốc chia sẻ.
- **Phiên SMB**: máy, người dùng, số file mở, thời gian kết nối / không hoạt động.
- **File đang mở** (chỉ liệt kê): file đang mở qua mạng theo thư mục, ai mở, chế độ, khoá.
- **Tiến trình khoá file**: ứng dụng / dịch vụ đang giữ file trên chính máy này.

### Tăng trưởng gần đây {#growth}

![Tăng trưởng gần đây](growth)

"Ai vừa làm đầy ổ?" – chọn ổ / thư mục / `\\máy\chia sẻ` và khoảng thời gian (**1 giờ / 24 giờ / 7 ngày qua**) → **Xem**: file **mới
hoặc to lên** gom theo **chủ sở hữu** (thường là người tạo) và theo **thư mục**, cùng danh sách file lớn nhất – không cần quét lại cả ổ.

- Windows + ổ NTFS + Quyền quản trị: đọc **nhật ký thay đổi USN** – vài giây. Chia sẻ mạng, không quyền quản trị, Linux / NAS: duyệt thư
  mục theo ngày sửa (chậm hơn). Nhật ký USN chỉ giữ thay đổi gần đây (theo dung lượng nhật ký).
- Chuột phải thư mục trong cây › *Tăng trưởng gần đây…*. Bấm đúp file = hiện trong Explorer.
- PRO: **Cảnh báo theo lịch…** (mỗi ngày, email khi một người thêm quá N GB), **Xuất HTML…**. Xem thì miễn phí.

### Sức khoẻ ổ đĩa {#disk}

![Sức khoẻ ổ đĩa](disk)

Thẻ con **Sức khoẻ ổ đĩa** đọc S.M.A.R.T. của mọi ổ vật lý trên máy (HDD, SSD SATA, NVMe, ổ USB nếu hộp hỗ trợ) – **chỉ đọc**,
không chạy self-test, không ghi gì lên ổ. Windows cần **Quyền quản trị**; Linux / NAS cần `smartctl` (gói smartmontools) và quyền root.

- Bảng trên: **Sức khoẻ** (Tốt · Cần chú ý · Nguy hiểm), ổ logic (C: D:), model, loại, dung lượng, **tuổi thọ còn lại**, nhiệt độ,
  thời gian đã chạy, **dữ liệu đã ghi / mức ghi bảo hành (TBW)**, **kết luận bằng lời** (VD "Ổ chưa có lỗi nhưng đã dùng nhiều – nên lên
  kế hoạch thay trong 6–12 tháng tới").
- Bên dưới: các phát hiện của ổ đang chọn (sector thay thế / chờ thay, lỗi không sửa được, NVMe báo nghiêm trọng, quá nóng, mất điện
  đột ngột, lỗi cáp SATA…) và **bảng thuộc tính** S.M.A.R.T. (ID, Hiện tại, Tệ nhất, Ngưỡng, Raw, giá trị đã giải mã, ý nghĩa).
- **Mức ghi bảo hành…**: TBW lấy theo bảng thông số hãng của tFolderAudit (tham khảo); model chưa có hoặc muốn sửa thì nhập tay.
- PRO: **xu hướng** (ghi trung bình bao nhiêu TB / tháng, tuổi thọ giảm bao nhiêu % / năm), **dự báo** ngày chạm mức ghi bảo hành /
  hết tuổi thọ, **lỗi mới phát sinh** so với lần đọc trước, **Xuất báo cáo** HTML / CSV, **Theo dõi theo lịch…** (lịch "Sức khoẻ ổ
  cứng" đọc mỗi ngày, gửi email khi ổ cần chú ý / nguy hiểm / lỗi mới / gần mức bảo hành). Mỗi lần đọc đều được ghi lại (kể cả bản
  miễn phí) nên khi kích hoạt PRO đã có sẵn lịch sử.
- Ổ sau bộ điều khiển RAID cứng, ổ ảo (máy ảo) hoặc hộp USB không hỗ trợ thì không đọc được – dùng công cụ của hãng.

### Thùng rác {#recycle}

![Thùng rác](recycle)

Thẻ con **Thùng rác** cho biết Thùng rác từng ổ đang chứa bao nhiêu (dung lượng, số mục, mục cũ nhất) – Windows (`$Recycle.Bin`),
Linux (Trash), Thùng rác của thư mục chia sẻ NAS (`#recycle`, `@Recycle`, `.recycle`). Thanh thông tin ổ ở đầu cửa sổ cũng hiện
*"Thùng rác 12,4 GB"*; trong cây thư mục, `$Recycle.Bin` / `#recycle` hiện là "Thùng rác (…)".

- Danh sách mục: tên, chỗ cũ, ngày xoá, dung lượng – lọc *Đã nằm trong Thùng rác hơn 7 / 14 / 30 / 60 / 90 ngày* (PRO).
- **Khôi phục**: trả mục về chỗ cũ (trùng tên thì thêm "(khôi phục N)"). **Xoá vĩnh viễn…** mục đang chọn.
- **Làm trống Thùng rác…**: hỏi xác nhận (ổ nào, của ai, bao nhiêu mục / GB, *không khôi phục được*); chọn một dòng ở bảng trên để chỉ
  làm trống Thùng rác đó; chọn lọc tuổi để chỉ xoá mục cũ. Mỗi lần làm trống / khôi phục ghi `recycle-log.csv` (thư mục cấu hình).
- PRO: **Mọi người dùng** (Thùng rác của mọi tài khoản trên máy – cần Quyền quản trị; mặc định không liệt kê tên mục của người khác
  vì riêng tư, chỉ số mục & dung lượng; làm trống của người khác phải xác nhận thêm), **máy chủ / NAS** (ô đường dẫn – `\\fs01\Data`
  đọc Thùng rác cục bộ của máy chủ qua `\\fs01\D$`; xoá qua mạng SMB **không** vào Thùng rác), lọc tuổi, **Đặt lịch…** (lịch *Làm trống
  Thùng rác*: mục cũ hơn N ngày, mỗi tuần), cảnh báo khi Thùng rác một ổ quá lớn.
- **Dọn rác khác…** mở **tCleanKit** (app dọn rác của tinsoftware – file tạm, cache trình duyệt, Windows Update, Zalo, cache AI &
  lập trình; xem trước, cách ly, hoàn tác). Trong cây thư mục, chuột phải thư mục rác / cache (Temp, Cache, `node_modules`, `.ollama`,
  Zalo…) › **Dọn bằng tCleanKit…** mở đúng thẻ của tCleanKit. Chưa có tCleanKit thì tFolderAudit đề nghị tải & cài tự động.

## Công cụ {#tools}

Sáu công cụ – các công cụ **thay đổi dữ liệu / quyền** luôn có **Chạy thử** để xem kế hoạch trước, hỏi lại kèm tóm tắt trước khi làm,
mọi thao tác ghi nhật ký và **Hoàn tác** được.

### Tạo thư mục {#mk}

![Tạo thư mục hàng loạt](mkdir)

Dựng cả cây thư mục theo **mẫu** + **danh sách** (dán từ Excel, mở CSV hoặc lấy từ nhóm dữ liệu).

- Mỗi dòng mẫu một thư mục, thụt lề = thư mục con; biến `{ten}`, `{yyyy}`, `{t:00}`…; cuối dòng `[lặp: t = 1..12]`, `[nếu: kho = có]`, `[sắp: cột]`.
- Xem trước: xanh = sẽ tạo · xám = đã có · đỏ = lỗi. Chỉ **tạo** thư mục mới, không đụng file, không sửa quyền.
- **Hoàn tác** lần tạo gần nhất = xoá các thư mục do lần đó tạo **nếu vẫn rỗng**. Lưu mẫu để dùng lại (có 3 mẫu ví dụ).

### Sao chép & di chuyển {#copy}

![Sao chép & di chuyển](copy)

Nhiều nguồn → một đích: **Sao chép**, **Di chuyển** (chép đủ rồi mới xoá nguồn) hoặc **Đồng bộ một chiều** (PRO).

- Trùng tên: bỏ qua · ghi đè nếu nguồn mới hơn · nếu khác · luôn ghi đè · giữ cả hai. Lọc file theo cú pháp Tìm file, bỏ qua thư mục.
- Giữ quyền NTFS, xác minh SHA-256 (PRO), cất bản bị ghi đè. Trên Windows dùng robocopy khi được (đa luồng).
- Lưu tác vụ; chọn nhiều tác vụ = hàng đợi; **Lịch…** (PRO) mở **Cài đặt › Lịch & tác vụ** với tác vụ đã chọn.

### Sắp xếp theo quy tắc {#org}

![Sắp xếp file theo quy tắc](organize)

Bộ quy tắc **NẾU – VÀ / HOẶC – THÌ** cho một hay nhiều thư mục (VD Downloads).

- Điều kiện: tên, đuôi, loại, dung lượng, ngày sửa / tạo, đường dẫn, thuộc tính. Hành động: dời / chép vào thư mục, đổi tên,
  cách ly, Thùng rác, giữ nguyên. Đích dùng mẫu `{year} {month} {category}…`. Mỗi file theo quy tắc khớp đầu tiên.
- Mẫu dựng sẵn: xếp theo loại, ảnh & video theo năm/tháng, file cũ → Lưu trữ, file tạm cũ → Thùng rác.
- Chạy tay (miễn phí), **Lịch…** (mở Cài đặt › Lịch & tác vụ) hoặc **Theo dõi thư mục** (PRO – chạy nền ở khay hệ thống).

### So sánh thư mục {#cmp}

![So sánh thư mục](cmp)

So **A ↔ B** (chỉ đọc) theo tên + dung lượng + ngày sửa; theo nội dung từng byte hoặc theo quyền NTFS (PRO);
hoặc kiểm tra theo **danh mục SHA-256** đã xuất trước đó (khớp / đã sửa / thiếu / mới).

- Lọc theo trạng thái, sắp xếp theo cột, xuất HTML / CSV.
- **Kết luận** ngay dưới dòng thông tin: **ĐÃ ĐỦ** (nền xanh – mọi file của A đều có ở B; ghi rõ khớp nội dung từng byte hay mới
  khớp tên + dung lượng + ngày sửa) hoặc **CHƯA ĐỦ** (nền vàng – còn bao nhiêu file chỉ có ở A, khác nhau, lỗi đọc). File chỉ có ở B
  không ảnh hưởng kết luận. Báo cáo HTML ghi kèm kết luận – dùng làm *biên bản đối chiếu* trước khi xoá bản gốc.
- Khi so nội dung, file **cùng nội dung chỉ khác ngày sửa** (bản chép không giữ ngày sửa) được tính là Giống nhau.
- **Tìm ở bất kỳ đâu trong B** (PRO): file chỉ có ở A / khác nhau được tìm bản trùng từng byte ở mọi thư mục của B – dùng khi ở B
  đã sắp xếp lại (VD `Ảnh\2024` → `Lưu trữ\Ảnh`). Trạng thái **Có ở B (chỗ khác)**, cột *Khác biệt* ghi đường dẫn ở B. Luôn so nội dung.
- **Chép phần thiếu…** mở *Sao chép & di chuyển* với đúng các mục chỉ có ở A.
- **Xoá ở A các file đã có ở B…** (PRO) – giải phóng A sau khi đã lưu sang B: chỉ xử lý file **đã xác minh trùng từng byte** với
  bản ở B (cần *So nội dung* hoặc *Tìm ở bất kỳ đâu trong B*). Chọn **Dời vào thư mục cách ly** (hoàn tác được) · **Thùng rác** (chỉ
  ổ trên máy) · **Xoá vĩnh viễn**; hộp cảnh báo nghiêm trọng phải tích xác nhận (xoá vĩnh viễn: gõ số file). Ngay trước khi xử lý
  đọc lại và so từng byte cả hai bên – file vừa sửa, đang khoá, bản ở B không còn, file hệ thống được bỏ qua; **B không bao giờ bị
  đụng tới**. Kết luận CHƯA ĐỦ thì hỏi lại (chỉ xử lý phần đã xác minh, phần còn lại giữ nguyên). Từ chối khi A và B lồng nhau.
  Xong thì dọn thư mục rỗng trên đường dẫn đã xử lý; nhật ký ở `cmp-log\`. **Hoàn tác một lần cách ly…** ở cùng nút.

### Chuyển máy chủ file {#migrate}

![Chuyển máy chủ file](migrate)

Chuyển dữ liệu sang máy chủ / NAS mới theo **7 bước** – chọn bước rồi bấm **Chạy bước đã chọn** (hoặc bấm đúp); trạng thái được lưu, làm
tiếp hôm sau được:

1. **Kiểm tra trước** (chỉ đọc, miễn phí): số file, dung lượng, chỗ trống ở đích, đường dẫn quá 255 ký tự, tên không hợp lệ, liên kết
   (junction), thư mục không đọc được, chia sẻ đang trỏ vào nguồn, file đang mở qua mạng.
2. **Sao lưu quyền** (bản `.tfaacl` – khôi phục / so sánh quyền ở đích).
3. **Chép**: Windows `robocopy /E /COPY:DATSO /DCOPY:DAT /MT:16` (quyền quản trị: thêm `/COPY:DATSOU /B`; giữ quyền, chủ sở hữu, thời gian); Linux `rsync -aAXH`. Nhật ký riêng.
4. **Chép bù**: chạy lại ngay trước khi chuyển (ngoài giờ làm việc) – chỉ chép phần thay đổi.
5. **Xác minh**: số file, dung lượng, file thiếu / khác cỡ / thừa ở đích; quyền ở đích so với bản sao lưu.
6. **Chuyển chia sẻ**: lệnh PowerShell `New-SmbShare` tạo lại các chia sẻ ở đích (đã sao chép) + lưu ý tắt chia sẻ cũ, cập nhật DFS /
   ánh xạ ổ.
7. **Biên bản**: HTML in được (các bước, kết quả, khác biệt, chỗ ký xác nhận).

Bước 2 – 7 là PRO.

### Khôi phục file ẩn (USB) {#usbfix}

![Khôi phục file ẩn (USB)](usbfix)

USB / thẻ nhớ bị **"virus shortcut"**: thư mục, file biến mất, chỉ còn các shortcut cùng tên (bấm vào là chạy virus).

- Chọn ổ USB (tự liệt kê ổ rời) hoặc thư mục bất kỳ → **Kiểm tra** (chỉ đọc): thư mục / file bị bật thuộc tính *Ẩn + Hệ thống* (bỏ qua
  thư mục hệ thống thật), **shortcut giả** (trùng tên thư mục bị ẩn, hoặc chạy `cmd`, `wscript`, `rundll32`, `powershell`, `.vbs`, `.js`…),
  `autorun.inf`, script ở gốc ổ. Mục nên cách ly được tích sẵn.
- **Khôi phục file bị ẩn**: bỏ thuộc tính Ẩn / Hệ thống / Chỉ đọc (như `attrib -h -s -r /s /d`). **Cách ly mục đã chọn…**: chuyển
  shortcut giả / `autorun.inf` / script vào thư mục cách ly (`usb-fix` trong cấu hình, đổi đuôi `.quarantine` – không chạy được),
  **không xoá thẳng**. **Hoàn tác lần trước** trả lại như cũ.
- tFolderAudit **không phải phần mềm diệt virus** – sau khi khôi phục, bấm **Mở Windows Security** để quét USB. Miễn phí.

## Xuất báo cáo {#export}

![Xuất báo cáo](export)

Nút **Xuất báo cáo** (Ctrl+E) – báo cáo đầy đủ theo **hồ sơ báo cáo** đang chọn: HTML, PDF (nhúng phông, không cần máy in ảo), CSV.

- **Xem trước** bên phải, đổi hồ sơ / tuỳ chọn là cập nhật ngay; *Mở trên trình duyệt* = bản HTML.
- **Tách theo nhóm dữ liệu**: mỗi nhóm (hoặc mỗi khối) một báo cáo riêng + báo cáo tổng hợp, hoặc một file nhiều phần.
- Ô **Kèm phân quyền**, **Kèm dung lượng theo chủ sở hữu**, **Kèm danh mục SHA-256** (PRO) – các phần chậm, chỉ đọc khi xuất.
- Mũi tên ▸ cạnh nút: xuất thẻ đang xem như đang hiển thị, sơ đồ cây thư mục, **Lịch quét & gửi báo cáo qua email…** (PRO –
  mở Cài đặt › Lịch & tác vụ, lịch mới điền sẵn thư mục đang xem).
- **Tài liệu bàn giao máy chủ file…** (mũi tên ▸): một trang HTML in được cho người tiếp nhận – ổ đĩa (dung lượng, BitLocker, Shadow Copy,
  hạn mức), chia sẻ & quyền chia sẻ, hạn mức FSRM, các thư mục chính (dung lượng, chủ sở hữu, quyền ghi trực tiếp, chặn kế thừa, cột
  *Người phụ trách* để điền), lịch & tác vụ của tFolderAudit, quyền tạm thời đang hiệu lực, chi phí ước tính và phần ghi chú bàn giao.

## Hồ sơ báo cáo {#profiles}

![Hồ sơ báo cáo](profiles)

Bộ thiết lập báo cáo có tên: *Chi tiết cho IT*, *Tóm tắt cho lãnh đạo*, *Dọn dẹp & lưu trữ*, *Theo phòng ban* + tự tạo.

- Chọn phần báo cáo, số cấp cây, top N, ngưỡng file cũ, ngưỡng cảnh báo ổ đầy, **phạm vi** (toàn bộ / chỉ nhóm dữ liệu), nhóm dữ liệu.
- **Số hiệu, ngày…**: tiêu đề, kỳ báo cáo, số hiệu, kính gửi, mức độ mật, đơn vị, người lập, logo; mẫu `{month}`, `{year}`…
- **Trình bày…**: phông, cỡ chữ, khổ giấy, lề, màu chủ đạo – có xem trước. **Báo cáo sạch** (PRO): bỏ thương hiệu tFolderAudit.

## Cài đặt {#settings}

![Cài đặt](settings)

Thẻ **Cài đặt** cuối dãy thẻ (nút bánh răng · Ctrl+,). Cột trái chia nhóm, mỗi trang tự cuộn; đổi là áp dụng ngay:

- **Hiển thị**: cây & danh sách, bản đồ dung lượng, % thư mục cha, đơn vị / số thập phân.
- **Quét**: thư mục luôn bỏ qua, **lịch sử quét** (giữ bao nhiêu lần gần nhất cho mỗi thư mục), bộ nguồn quét, kết nối từ xa,
  tính năng thử nghiệm (nguồn quét từ xa – SFTP trên Windows dùng `curl\curl.exe` đi kèm gói portable).
- **Email & cảnh báo** · **Lịch & tác vụ** · **Người nhận báo cáo** (PRO) – xem bên dưới.
- **Menu chuột phải**: menu tFolderAudit gọn / mở rộng, menu Windows, và menu **t F o l d e r A u d i t ▸** trong Explorer
  (chuột phải thư mục, ổ đĩa, nền thư mục đang mở hoặc file – Windows 11: *Hiện thêm tuỳ chọn*). Bật / tắt từng lệnh:
  - Thứ tự (vạch ngăn giữa các nhóm): **Quét dung lượng** · **Tìm file trùng lặp** · **Tăng trưởng gần đây** ─ **Ai đang mở thư
    mục này** ─ **Kiểm tra truy cập…** · **Ma trận quyền** · **Sao lưu & sửa quyền…** ─ **Sao chép đường dẫn** · **Sao chép đường dẫn
    mạng (UNC)** · **Mở dòng lệnh tại đây ▸** ─ **Thuộc tính & ngày giờ…** · **Sao chép / di chuyển tới…** · **Xoá thư mục rỗng…** ─
    **Đặt file mồi chống mã độc tống tiền…** (xem trước – ai đang mở – phân quyền – đường dẫn & dòng lệnh – lệnh thay đổi dữ liệu –
    thiết lập ít dùng ở cuối).
  - File chỉ có: **Kiểm tra truy cập…** ─ **Sao chép đường dẫn** · **Sao chép đường dẫn mạng (UNC)** · **Mã băm SHA-256…** (dán mã
    nhà cung cấp để so: KHỚP / KHÔNG KHỚP) ─ **Thuộc tính & ngày giờ…**.
  - **Sao chép đường dẫn mạng (UNC)**: ổ ánh xạ Z: → `\\máy chủ\chia sẻ\…`; thư mục trong chia sẻ của máy này → `\\tên máy\chia sẻ\…`.
    **Thuộc tính & ngày giờ…**: Chỉ đọc / Ẩn / Hệ thống / Lưu trữ, ngày tạo / sửa / truy cập; tuỳ chọn áp cho cả thư mục con – chỉ đổi
    đúng mục bạn sửa. **Xoá thư mục rỗng…**: liệt kê & hỏi lại; giữ thư mục có desktop.ini / Thumbs.db.
  - **Mở dòng lệnh tại đây ▸**: Command Prompt · PowerShell (PowerShell 7 nếu có) · Windows Terminal – thường hoặc **quyền quản trị**
    (biểu tượng khiên, hỏi UAC); thư mục mạng `\\máy chủ\chia sẻ` vẫn mở được (Command Prompt tự gán ổ tạm bằng `pushd`).
  - **Một cửa sổ**: lệnh mở thẻ (quét, trùng lặp, quyền, ai đang mở…) chuyển sang cửa sổ tFolderAudit đang mở – thư mục nằm trong
    cây đã quét thì nhảy tới nhánh đó, không quét lại; chọn nhiều thư mục rồi Quét = quét chung (Quét nhiều nguồn – PRO); đang quét thì
    hỏi *Dừng & quét thư mục mới / Mở cửa sổ mới / Huỷ*. **Giữ Shift** khi bấm = cửa sổ mới; Cài đặt có tuỳ chọn *Luôn mở cửa sổ
    mới*. Lệnh nhanh (sao chép đường dẫn, SHA-256, thuộc tính, xoá thư mục rỗng, dòng lệnh) luôn chạy riêng.
  - Máy đã bật mục cũ "Quét bằng tFolderAudit" (bản ≤ 1.0.22): mở app một lần là tự chuyển sang menu mới. Dòng lệnh / triển khai
    hàng loạt: `tFolderAudit-cli.exe --explorer-menu on [--off 11hash,14empty]` · `--explorer-menu off`.
- **Trợ lý AI (MCP)** (PRO): kết nối Claude Desktop, Claude Code, VS Code, Cursor để hỏi bằng lời ("thư mục nào chiếm nhiều nhất?",
  "dọn được bao nhiêu?", "ai ghi được thư mục Kế toán?") – trợ lý AI tự gọi `tFolderAudit-cli --mcp` (mặc định chỉ đọc), nhật ký
  `mcp-log.csv`. Nút **Thêm vào mọi trợ lý AI có trên máy** (và *Thêm / sửa* · *Gỡ* từng dòng: Claude Desktop, Claude Code, Cursor,
  Windsurf, Antigravity, Gemini CLI, VS Code, Cline, Codex, LM Studio) tự ghi đúng tệp cấu hình. Trang này cũng có **từng bước cho Claude Desktop** (Settings › Developer › Edit Config; tệp đã có nội dung thì chỉ thêm
  `"mcpServers"` vào **bên trong** cặp `{ }` ngoài cùng, có dấu phẩy – không dán khối `{ }` thứ hai), đoạn cấu hình đúng đường dẫn máy
  bạn (nút Sao chép), lệnh Claude Code và **câu hỏi mẫu**. Chi tiết, lỗi thường gặp: Hướng dẫn dòng lệnh, mục *Trợ lý AI*.
- **Ứng dụng liên kết**: tNetKit, tVideoAuto có trên máy chưa (phiên bản, đường dẫn) – nút **Mở**, **Cài / cài lại…** (tải bản mới
  nhất từ trang phát hành chính thức, kiểm tra SHA-256, cài **thẳng vào thư mục bạn chọn** – không lồng thêm thư mục con; gợi ý cạnh
  các app tinsoftware đã có, VD `E:\SOFTWARE\tFolderAudit` → `E:\SOFTWARE\tNetKit`, không có thì `%LOCALAPPDATA%\tinsoftware\<app>`;
  thư mục đã có tệp khác thì hỏi cài vào thư mục con – không cần quyền quản trị), **Chọn đường dẫn…** (app để ở chỗ khác),
  **Di chuyển…** (khi app đã có: chuyển cả thư mục cài sang chỗ mới, giữ cấu hình, sửa lối tắt; app đó tự sửa menu Explorer, lịch chạy
  khi mở lần đầu ở chỗ mới), **Giới thiệu**. Thẻ Ổ đĩa › *Tìm thư mục chia sẻ trong mạng bằng tNetKit…* mở tNetKit
  để chọn chia sẻ rồi gửi về tFolderAudit quét.
  - **Trình duyệt – extension tKit tinsoftware** (cuối trang): **KẾT NỐI TRÌNH DUYỆT** đăng ký tFolderAudit cho Chrome, Edge,
    Chromium, Brave, Cốc Cốc, Firefox có trên máy (chỉ của tài khoản đang dùng, không cần quyền quản trị) · **Gỡ kết nối**; dòng trạng
    thái cho biết trình duyệt nào đã kết nối. Cài extension *tKit tinsoftware* rồi bấm *Làm mới* trong extension: bôi đen / chuột phải
    lên đường dẫn thư mục (`D:\Data\Kế toán`, `\\fs01\Data`) hoặc link `file:///…` › **Mở trong tFolderAudit** (quét rồi mở thẳng
    trang – mặc định Cây thư mục); popup có nút **Dọn thư mục Tải về** (mở *File lớn nhất* của thư mục Tải về, kèm nút *Theo tuổi
    file* · *Trùng lặp*). Extension chỉ mở app với thư mục bạn chọn – không đọc tệp, không mở cổng mạng, không đọc lịch sử duyệt web;
    mọi thao tác xoá / dọn làm trong cửa sổ tFolderAudit. Sau **Di chuyển…** thư mục cài, đăng ký tự trỏ sang chỗ mới.
- **Bản quyền & cập nhật**: trạng thái Pro, Kích hoạt Pro, Mua bản quyền, tự cập nhật, kiểm tra bản mới. Tự cập nhật chạy trên Windows
  và Linux: bản `.tar.gz` tự thay file ở nền; bản `.deb` hỏi mật khẩu quản trị rồi cài bằng apt. **Thư mục cài** của tFolderAudit +
  **Mở thư mục** · **Di chuyển…**: chép cả thư mục cài (cấu hình, giấy phép, dữ liệu portable) sang chỗ mới, mở lại app ở đó rồi xoá chỗ
  cũ; tự sửa lối tắt Desktop / Start menu, menu chuột phải Explorer, lịch chạy (Task Scheduler), trợ lý AI (MCP), khởi động cùng Windows.
  Lịch chạy bằng tài khoản có mật khẩu: mở Lịch & tác vụ › Sửa › Lưu lại. Bản cài trong Program Files (cấu hình ở `%APPDATA%`) – cấu hình
  không di chuyển.

### Chi phí lưu trữ {#cost}

Nhập **đơn giá mỗi TB mỗi tháng** (₫, USD…) và **số bản lưu** (1 bản chính + số bản sao lưu) → tFolderAudit quy dung lượng ra **tiền mỗi
năm (ước tính)**: ở thanh tổng, cột *Chi phí/năm* của Nhóm dữ liệu, Trùng lặp (*tốn ≈ …*), Tăng trưởng gần đây và Tài liệu bàn giao máy chủ file –
dùng để báo cáo lãnh đạo. Để trống = không hiện tiền. Dòng lệnh: `--cost-set <đơn giá> [--copies N] [--currency ₫]`.

### Email & cảnh báo {#mail}

![Email & cảnh báo](mail)

- Máy chủ gửi thư: chọn mẫu (Gmail, Microsoft 365, …) hoặc **Microsoft 365 – gửi qua Microsoft Graph** (thử nghiệm): không cần
  mật khẩu SMTP, bấm Lưu → mở trang đăng nhập Microsoft, nhập mã hiện trên màn hình (cần Client ID ứng dụng của tổ chức).
- **Gmail / Google Workspace**: ô mật khẩu là **Mật khẩu ứng dụng** 16 ký tự (myaccount.google.com › Bảo mật › bật Xác minh 2 bước
  › Mật khẩu ứng dụng), không phải mật khẩu Google; Yahoo / Zoho tương tự; Microsoft 365 cần bật *Authenticated SMTP* hoặc gửi qua Graph.
  Chú thích dưới ô mật khẩu đổi theo dịch vụ đang chọn.
- Ngưỡng: ổ sắp đầy (% hoặc dự báo đầy), tăng đột biến, nhóm dữ liệu / thư mục vượt hạn mức, dấu hiệu mã độc tống tiền.
- **Chống làm phiền**: cùng một cảnh báo chỉ báo khi **mới**, **nặng hơn** hoặc tới hạn **nhắc lại** (N ngày); cảnh báo đã hết
  ghi "đã hết" trong thư sau. Cảnh báo **KHẨN** gửi thêm danh sách riêng. Báo khi lịch chạy lỗi / một lịch không chạy đúng hẹn.

### Lịch & tác vụ {#jobs}

![Lịch & tác vụ](jobs)

Mọi lịch của app ở một nơi: **Quét dung lượng**, **Kiểm tra quyền**, **Dung lượng + phân quyền**, **Kiểm tra SHA-256**,
**Sao chép & di chuyển**, **Sắp xếp theo quy tắc**.

- **Lịch mới ▾** → chọn loại; hộp thoại: nguồn / tác vụ, hồ sơ, **lặp lại** (mỗi vài giờ · hằng ngày · các thứ trong tuần ·
  ngày N hoặc ngày cuối tháng), thư mục lưu (mỗi lần chạy một thư mục con theo ngày giờ, **giữ N lần** gần nhất),
  email (không / luôn / chỉ khi có cảnh báo mới), đính kèm hay chỉ ghi đường dẫn, người nhận riêng,
  **gửi riêng báo cáo từng nhóm dữ liệu**, **tài khoản chạy** (Windows: chạy cả khi không đăng nhập – mật khẩu chỉ đưa cho Windows).
- Danh sách: lần chạy gần nhất, kết quả, lần kế tiếp (**trễ lịch!** khi quá hẹn), email. **Chạy ngay** (ở nền), **Tạm dừng** /
  **Bật lại**, **Sửa**, **Xoá**, **Thư mục báo cáo**. Dưới: **nhật ký chạy** – nhấp đúp mở thư mục của lần chạy.
- Windows: chạy bằng Task Scheduler (thư mục *tFolderAudit*) – không cần mở app; máy tắt đúng giờ thì **chạy bù** khi bật lại;
  không chạy chồng (các lịch chờ nhau). Linux / NAS: dòng crontab hiện khi lưu, hoặc dùng bản máy chủ (`--serve`).
- Dòng lệnh: `--list-jobs`, `--job <mã | tên>` (Task Scheduler / cron gọi đúng lệnh này).

### Người nhận theo nhóm dữ liệu {#unitmail}

![Người nhận theo nhóm dữ liệu](unitmail)

Thẻ thứ hai trong **Email & cảnh báo**. Mỗi **nhóm dữ liệu** (phòng ban…) một danh sách người nhận. Lịch quét bật *Gửi riêng báo cáo từng nhóm dữ liệu* thì mỗi trưởng
phòng chỉ nhận báo cáo của phòng mình (kèm cảnh báo vượt hạn mức của nhóm); IT vẫn nhận bản tổng hợp. **Gửi thư thử tới dòng
đang chọn** để kiểm tra địa chỉ.

## Kích hoạt Pro {#pro}

![Kích hoạt Pro](pro)

Tính năng **PRO** dùng thử 30 ngày; hết hạn thì cần mã – phần miễn phí vẫn dùng bình thường. Mở **ⓘ › Kích hoạt Pro**.

- **Mã ngắn** `TFA-XXXX-XXXX-XXXX-XXXX`: dán vào ô rồi bấm **Kích hoạt** (cần Internet – máy chủ tinsoftware đếm số máy).
- Máy không ra Internet: **Chép mã máy**, rồi dùng điện thoại / máy khác mở **tbox.tinsoftware.net/activate/tfolderaudit**,
  nhập mã ngắn + mã máy → nhận **mã dài** `TFA1-…` (hoặc file **.lic**) chỉ dùng cho đúng máy đó (tính 1 chỗ như kích hoạt online).
  Dán vào ô hoặc **Mở file .lic…**. **Gỡ mã khỏi máy này** để trả lại chỗ trước khi chuyển sang máy khác.
- Gói vĩnh viễn (dùng mãi, được cập nhật tới hạn cập nhật) hoặc theo năm.
- **Mã tKit Trọn bộ** `TKS-XXXX-XXXX-XXXX-XXXX` (mã dài `TKS1-…`): một mã mở Pro **mọi app tKit** (tFolderAudit, tNetKit, tCleanKit,
  tVideoAuto… cả app ra sau), bán theo năm, đếm **theo máy** – một máy dùng nhiều app vẫn tính 1 chỗ. Kích hoạt ở một app thì các app
  tKit khác trên máy tự nhận (*Đã có tKit Pro trên máy này*). Máy không có Internet: lấy mã dài bằng **mã máy "với mã TKS"** hiện trong
  hộp Kích hoạt Pro. Cài đặt › Bản quyền & cập nhật ghi **Áp dụng cho: …**.

## Phím tắt {#keys}

| Phím | Tác dụng |
|---|---|
| F1 | Hướng dẫn sử dụng – mục của thẻ đang xem |
| F5 / Shift+F5 | Quét lại cả thư mục gốc / chỉ quét lại nhánh đang chọn |
| Esc | Dừng quét |
| Enter | Mở |
| Del / Shift+Del | Xoá vào Thùng rác / xoá vĩnh viễn |
| Ctrl+C | Sao chép đường dẫn |
| Ctrl+F · F3 | Tìm trong cây · kết quả kế |
| Ctrl+Shift+F | Tìm nhanh theo tên trên cả ổ |
| Alt+← / Alt+→ / Alt+↑ | Lùi / tiến / thư mục cha |
| Ctrl+E | Xuất báo cáo đầy đủ |
| Ctrl+Shift+E | Xuất thẻ đang xem như đang hiển thị |
| Ctrl+, | Cài đặt |
| Menu / Shift+F10 | Menu chuột phải |

## Dữ liệu & quyền riêng tư {#data}

- Bản portable lưu cài đặt, hồ sơ, lịch sử quét, nhật ký **cạnh file exe** (mang theo USB được); thư mục exe không ghi được
  thì lưu ở `%APPDATA%\tinsoftware\tFolderAudit`. Đường dẫn xem ở **ⓘ**.
- Quét hoàn toàn trên máy – không gửi tên file, đường dẫn hay báo cáo lên mạng. Chỉ kiểm tra bản mới và kích hoạt Pro online
  mới liên lạc máy chủ (chi tiết ở **ⓘ › Quyền riêng tư**).
